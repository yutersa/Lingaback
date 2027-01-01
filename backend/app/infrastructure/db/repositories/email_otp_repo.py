from dataclasses import dataclass
from datetime import datetime
from typing import Final
from uuid import UUID

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_datetime,
    req_datetime,
    req_int,
    req_str,
    req_uuid,
)

_SQL_INSERT_OTP: Final[str] = (
    "INSERT INTO auth_email_otp_codes "
    "(user_id, email, purpose, code_hash, max_attempts, created_at, expires_at) "
    "VALUES ($1, $2, $3, $4, $5, $6, $7) "
    "RETURNING id, user_id, email, purpose, code_hash, attempt_count, max_attempts, "
    "created_at, expires_at, consumed_at"
)

_SQL_GET_LATEST_OTP: Final[str] = (
    "SELECT id, user_id, email, purpose, code_hash, attempt_count, max_attempts, "
    "created_at, expires_at, consumed_at "
    "FROM auth_email_otp_codes "
    "WHERE user_id = $1 AND purpose = $2 "
    "ORDER BY created_at DESC, id DESC LIMIT 1"
)

_SQL_GET_LATEST_OTP_FOR_UPDATE: Final[str] = (
    "SELECT id, user_id, email, purpose, code_hash, attempt_count, max_attempts, "
    "created_at, expires_at, consumed_at "
    "FROM auth_email_otp_codes "
    "WHERE user_id = $1 AND purpose = $2 "
    "ORDER BY created_at DESC, id DESC LIMIT 1 FOR UPDATE"
)

_SQL_INVALIDATE_ACTIVE_OTPS: Final[str] = (
    "UPDATE auth_email_otp_codes "
    "SET consumed_at = $3 "
    "WHERE user_id = $1 AND purpose = $2 AND consumed_at IS NULL"
)

_SQL_INCREMENT_ATTEMPT: Final[str] = (
    "UPDATE auth_email_otp_codes "
    "SET attempt_count = attempt_count + 1, "
    "consumed_at = CASE WHEN attempt_count + 1 >= max_attempts THEN $2 ELSE consumed_at END "
    "WHERE id = $1 "
    "RETURNING attempt_count"
)

_SQL_MARK_CONSUMED: Final[str] = (
    "UPDATE auth_email_otp_codes "
    "SET consumed_at = $2 "
    "WHERE id = $1 AND consumed_at IS NULL"
)

_SQL_DELETE_OTP: Final[str] = "DELETE FROM auth_email_otp_codes WHERE id = $1"

_SQL_PURGE_EXPIRED: Final[str] = (
    "DELETE FROM auth_email_otp_codes "
    "WHERE id IN ("
    "SELECT id FROM auth_email_otp_codes WHERE expires_at < $1 LIMIT $2"
    ")"
)


@dataclass(frozen=True, slots=True)
class EmailOtpRow:
    id: UUID
    user_id: UUID
    email: str
    purpose: str
    code_hash: bytes
    attempt_count: int
    max_attempts: int
    created_at: datetime
    expires_at: datetime
    consumed_at: datetime | None


def _req_bytes(record: asyncpg.Record, field: str) -> bytes:
    value: object = record[field]
    if isinstance(value, bytes):
        return value
    if isinstance(value, bytearray):
        return bytes(value)
    if isinstance(value, memoryview):
        return value.tobytes()
    raise TypeError(f"Expected bytes for column '{field}'")


def _map_otp(record: asyncpg.Record) -> EmailOtpRow:
    return EmailOtpRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        email=req_str(record, "email"),
        purpose=req_str(record, "purpose"),
        code_hash=_req_bytes(record, "code_hash"),
        attempt_count=req_int(record, "attempt_count"),
        max_attempts=req_int(record, "max_attempts"),
        created_at=req_datetime(record, "created_at"),
        expires_at=req_datetime(record, "expires_at"),
        consumed_at=opt_datetime(record, "consumed_at"),
    )


async def get_latest_otp_for_user(
    conn: DbConnection,
    *,
    user_id: UUID,
    purpose: str,
    for_update: bool = False,
) -> EmailOtpRow | None:
    sql = _SQL_GET_LATEST_OTP_FOR_UPDATE if for_update else _SQL_GET_LATEST_OTP
    row = await conn.fetchrow(sql, user_id, purpose)
    return _map_otp(row) if row is not None else None


async def invalidate_active_otps(
    conn: DbConnection,
    *,
    user_id: UUID,
    purpose: str,
    consumed_at: datetime,
) -> None:
    await conn.execute(_SQL_INVALIDATE_ACTIVE_OTPS, user_id, purpose, consumed_at)


async def create_otp_code(
    conn: DbConnection,
    *,
    user_id: UUID,
    email: str,
    purpose: str,
    code_hash: bytes,
    max_attempts: int,
    created_at: datetime,
    expires_at: datetime,
) -> EmailOtpRow:
    row = await conn.fetchrow(
        _SQL_INSERT_OTP,
        user_id,
        email,
        purpose,
        code_hash,
        max_attempts,
        created_at,
        expires_at,
    )
    if row is None:
        raise RuntimeError("Failed to persist email OTP record")
    return _map_otp(row)


async def increment_otp_attempts(
    conn: DbConnection,
    *,
    otp_id: UUID,
    now_utc: datetime,
) -> int:
    row = await conn.fetchrow(_SQL_INCREMENT_ATTEMPT, otp_id, now_utc)
    return req_int(row, "attempt_count") if row is not None else 0


async def mark_otp_consumed(
    conn: DbConnection,
    *,
    otp_id: UUID,
    consumed_at: datetime,
) -> None:
    await conn.execute(_SQL_MARK_CONSUMED, otp_id, consumed_at)


async def delete_otp_by_id(conn: DbConnection, *, otp_id: UUID) -> None:
    await conn.execute(_SQL_DELETE_OTP, otp_id)


async def purge_expired_otps(
    conn: DbConnection,
    *,
    older_than: datetime,
    limit: int = 500,
) -> None:
    await conn.execute(_SQL_PURGE_EXPIRED, older_than, limit)
