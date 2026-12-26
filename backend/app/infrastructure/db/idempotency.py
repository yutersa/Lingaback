import hashlib
import json
from collections.abc import Awaitable, Callable
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from uuid import UUID

import asyncpg

from app.errors import CatalogException, ErrorDetailItem
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.transactions import retry_deadlock

_MAX_KEY_FUTURE_SKEW: timedelta = timedelta(minutes=5)
_MAX_OFFLINE_KEY_FUTURE_SKEW: timedelta = timedelta(minutes=15)
_DEFAULT_OFFLINE_KEY_MAX_AGE_SECONDS: int = 30 * 86400


def _extract_uuidv7_utc(key: UUID) -> datetime:
    unix_ms = key.int >> 80
    return datetime.fromtimestamp(unix_ms / 1000.0, tz=UTC)


def _validate_mutation_key_window(
    *,
    key: UUID,
    now: datetime,
    max_age_seconds: int,
    max_future_skew: timedelta,
) -> None:
    if key.version != 7:
        return
    key_ts = _extract_uuidv7_utc(key)
    if key_ts < now - timedelta(seconds=max_age_seconds) or key_ts > now + max_future_skew:
        raise CatalogException(
            "INVALID_IDEMPOTENCY_KEY",
            details=(
                ErrorDetailItem(
                    field="Idempotency-Key",
                    issue="UUIDv7 timestamp out of window",
                ),
            ),
        )


def validate_fresh_mutation_key(*, key: UUID, now: datetime, ttl_seconds: int) -> None:
    _validate_mutation_key_window(
        key=key,
        now=now,
        max_age_seconds=ttl_seconds,
        max_future_skew=_MAX_KEY_FUTURE_SKEW,
    )


@dataclass(frozen=True, slots=True)
class StoredReceipt:
    operation: str
    payload_hash: bytes
    response_bytes: bytes
    expires_at: datetime | None


@dataclass(frozen=True, slots=True)
class ReplayResult[T]:
    value: T
    replayed: bool


def payload_digest(payload: object) -> bytes:
    canonical = json.dumps(
        payload,
        sort_keys=True,
        separators=(",", ":"),
        ensure_ascii=False,
        default=str,
    )
    return hashlib.sha256(canonical.encode("utf-8")).digest()


def _lock_token(scope: str, key: UUID) -> str:
    return f"{scope}:{key}"


async def claim_in_flight_key(
    conn: DbConnection,
    *,
    scope: str,
    key: UUID,
) -> bool:
    acquired: object = await conn.fetchval(
        "SELECT pg_try_advisory_xact_lock(hashtextextended($1, 0))",
        _lock_token(scope, key),
    )
    return bool(acquired)


async def wait_for_in_flight_key(
    conn: DbConnection,
    *,
    scope: str,
    key: UUID,
) -> None:
    await conn.execute(
        "SELECT pg_advisory_xact_lock(hashtextextended($1, 0))",
        _lock_token(scope, key),
    )


async def purge_expired_receipts(
    conn: DbConnection,
    *,
    now: datetime | None = None,
    limit: int = 500,
) -> int:
    cutoff = now if now is not None else datetime.now(UTC)
    safe_limit = max(1, limit)
    status = await conn.execute(
        "WITH doomed AS ("
        "SELECT scope, key FROM backend_internal.mutation_receipts "
        "WHERE expires_at IS NOT NULL AND expires_at <= $1 "
        "LIMIT $2"
        ") "
        "DELETE FROM backend_internal.mutation_receipts r "
        "USING doomed d "
        "WHERE r.scope = d.scope AND r.key = d.key",
        cutoff,
        safe_limit,
    )
    if not isinstance(status, str):
        return 0
    parts = status.split()
    if len(parts) >= 2 and parts[0] == "DELETE" and parts[-1].isdigit():
        return int(parts[-1])
    return 0


def _coerce_bytes(value: object, field: str) -> bytes:
    if isinstance(value, bytes):
        return value
    if isinstance(value, bytearray):
        return bytes(value)
    if isinstance(value, memoryview):
        return value.tobytes()
    raise TypeError(f"mutation_receipts.{field} must be bytes")


def _decode_receipt(record: asyncpg.Record) -> StoredReceipt:
    raw_operation: object = record["operation"]
    raw_hash: object = record["payload_hash"]
    raw_response: object = record["response"]
    raw_expires: object = record["expires_at"]
    if not isinstance(raw_operation, str):
        raise TypeError("mutation_receipts.operation must be str")
    if raw_expires is not None and not isinstance(raw_expires, datetime):
        raise TypeError("mutation_receipts.expires_at must be datetime or None")
    return StoredReceipt(
        operation=raw_operation,
        payload_hash=_coerce_bytes(raw_hash, "payload_hash"),
        response_bytes=_coerce_bytes(raw_response, "response"),
        expires_at=raw_expires,
    )


async def _load_receipt(
    conn: DbConnection,
    *,
    scope: str,
    key: UUID,
) -> StoredReceipt | None:
    row = await conn.fetchrow(
        "SELECT operation, payload_hash, response, expires_at "
        "FROM backend_internal.mutation_receipts "
        "WHERE scope = $1 AND key = $2",
        scope,
        key,
    )
    if row is None:
        return None
    return _decode_receipt(row)


@retry_deadlock(max_attempts=3)
async def replay_mutation[T](
    conn: DbConnection,
    *,
    scope: str,
    key: UUID,
    operation: str,
    payload: object,
    execute: Callable[[], Awaitable[T]],
    encode: Callable[[T], bytes],
    decode: Callable[[bytes], T],
    user_id: UUID | None = None,
    resolve_user_id: Callable[[T], UUID | None] | None = None,
    ttl_seconds: int = 86400,
    max_key_age_seconds: int | None = None,
    fail_if_busy: bool = True,
) -> ReplayResult[T]:
    digest = payload_digest(payload)
    async with conn.transaction():
        if fail_if_busy:
            claimed = await claim_in_flight_key(conn, scope=scope, key=key)
            if not claimed:
                raise CatalogException("IDEMPOTENCY_IN_FLIGHT")
        else:
            await wait_for_in_flight_key(conn, scope=scope, key=key)

        now = datetime.now(UTC)
        existing = await _load_receipt(conn, scope=scope, key=key)
        if existing is not None:
            if existing.expires_at is None or existing.expires_at > now:
                if existing.operation != operation or existing.payload_hash != digest:
                    raise CatalogException("IDEMPOTENCY_KEY_PAYLOAD_MISMATCH")
                return ReplayResult(value=decode(existing.response_bytes), replayed=True)
            await conn.execute(
                "DELETE FROM backend_internal.mutation_receipts WHERE scope = $1 AND key = $2",
                scope,
                key,
            )

        if max_key_age_seconds is not None:
            effective_max_age = max_key_age_seconds
            future_skew = (
                _MAX_OFFLINE_KEY_FUTURE_SKEW if user_id is not None else _MAX_KEY_FUTURE_SKEW
            )
        elif user_id is not None:
            effective_max_age = max(ttl_seconds, _DEFAULT_OFFLINE_KEY_MAX_AGE_SECONDS)
            future_skew = _MAX_OFFLINE_KEY_FUTURE_SKEW
        else:
            effective_max_age = ttl_seconds
            future_skew = _MAX_KEY_FUTURE_SKEW
        _validate_mutation_key_window(
            key=key,
            now=now,
            max_age_seconds=effective_max_age,
            max_future_skew=future_skew,
        )
        result = await execute()
        response_bytes = encode(result)
        effective_user_id = resolve_user_id(result) if resolve_user_id is not None else user_id
        expires_at = now + timedelta(seconds=ttl_seconds)
        await conn.execute(
            "INSERT INTO backend_internal.mutation_receipts "
            "(scope, key, operation, payload_hash, response, user_id, expires_at) "
            "VALUES ($1, $2, $3, $4, $5, $6, $7)",
            scope,
            key,
            operation,
            digest,
            response_bytes,
            effective_user_id,
            expires_at,
        )
        if (key.int & 0x3F) == 0:
            await purge_expired_receipts(conn, now=now, limit=100)
        return ReplayResult(value=result, replayed=False)
