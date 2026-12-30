from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_datetime,
    opt_inet_str,
    opt_str,
    opt_uuid,
    req_datetime,
    req_str,
    req_uuid,
)

_SQL_INSERT_SESSION: Final[str] = (
    "INSERT INTO auth_refresh_sessions "
    "(id, user_id, family_id, token_hash, device_fingerprint, user_agent, ip_address, expires_at) "
    "VALUES ($1, $2, $3, $4, $5, $6, $7::inet, $8) "
    "RETURNING id, user_id, family_id, token_hash, device_fingerprint, user_agent, "
    "ip_address, expires_at, revoked_at, replaced_by, created_at"
)

_SQL_GET_BY_HASH: Final[str] = (
    "SELECT id, user_id, family_id, token_hash, device_fingerprint, user_agent, "
    "ip_address, expires_at, revoked_at, replaced_by, created_at "
    "FROM auth_refresh_sessions WHERE token_hash = $1"
)

_SQL_GET_BY_HASH_LOCK: Final[str] = (
    "SELECT id, user_id, family_id, token_hash, device_fingerprint, user_agent, "
    "ip_address, expires_at, revoked_at, replaced_by, created_at "
    "FROM auth_refresh_sessions WHERE token_hash = $1 FOR UPDATE"
)


@dataclass(frozen=True, slots=True)
class RefreshSessionRow:
    id: UUID
    user_id: UUID
    family_id: UUID
    token_hash: str
    device_fingerprint: str
    user_agent: str | None
    ip_address: str | None
    expires_at: datetime
    revoked_at: datetime | None
    replaced_by: UUID | None
    created_at: datetime


def _map_session(record: asyncpg.Record) -> RefreshSessionRow:
    return RefreshSessionRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        family_id=req_uuid(record, "family_id"),
        token_hash=req_str(record, "token_hash"),
        device_fingerprint=req_str(record, "device_fingerprint"),
        user_agent=opt_str(record, "user_agent"),
        ip_address=opt_inet_str(record, "ip_address"),
        expires_at=req_datetime(record, "expires_at"),
        revoked_at=opt_datetime(record, "revoked_at"),
        replaced_by=opt_uuid(record, "replaced_by"),
        created_at=req_datetime(record, "created_at"),
    )


async def _insert_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    family_id: UUID,
    token_hash: str,
    device_fingerprint: str,
    expires_at: datetime,
    user_agent: str | None = None,
    ip_address: str | None = None,
    session_id: UUID | None = None,
) -> RefreshSessionRow:
    target_id = session_id if session_id is not None else uuid7()
    row = await conn.fetchrow(
        _SQL_INSERT_SESSION,
        target_id,
        user_id,
        family_id,
        token_hash,
        device_fingerprint,
        user_agent,
        ip_address,
        expires_at,
    )
    if row is None:
        raise RuntimeError("INSERT INTO auth_refresh_sessions returned no row")
    return _map_session(row)


async def get_refresh_session_by_token_hash(
    conn: DbConnection,
    token_hash: str,
    *,
    for_update: bool = False,
) -> RefreshSessionRow | None:
    query = _SQL_GET_BY_HASH_LOCK if for_update else _SQL_GET_BY_HASH
    row = await conn.fetchrow(query, token_hash)
    return _map_session(row) if row is not None else None


async def is_session_active(
    conn: DbConnection,
    *,
    session_id: UUID,
    user_id: UUID,
) -> bool:
    found: object = await conn.fetchval(
        "SELECT 1 FROM auth_refresh_sessions "
        "WHERE id = $1 AND user_id = $2 AND revoked_at IS NULL AND expires_at > NOW()",
        session_id,
        user_id,
    )
    return found is not None


async def _revoke_session_by_id(conn: DbConnection, session_id: UUID) -> int:
    revoked: object = await conn.fetchval(
        "UPDATE auth_refresh_sessions "
        "SET revoked_at = COALESCE(revoked_at, NOW()) "
        "WHERE id = $1 RETURNING id",
        session_id,
    )
    return 1 if revoked is not None else 0


async def _revoke_family(conn: DbConnection, family_id: UUID) -> int:
    rows = await conn.fetch(
        "UPDATE auth_refresh_sessions "
        "SET revoked_at = NOW() "
        "WHERE family_id = $1 AND revoked_at IS NULL "
        "RETURNING id",
        family_id,
    )
    return len(rows)


async def revoke_all_user_sessions(conn: DbConnection, user_id: UUID) -> int:
    rows = await conn.fetch(
        "UPDATE auth_refresh_sessions "
        "SET revoked_at = NOW() "
        "WHERE user_id = $1 AND revoked_at IS NULL "
        "RETURNING id",
        user_id,
    )
    return len(rows)


async def revoke_sessions(
    conn: DbConnection,
    *,
    session_id: UUID | None = None,
    family_id: UUID | None = None,
) -> int:
    if family_id is not None:
        return await _revoke_family(conn, family_id)
    if session_id is not None:
        return await _revoke_session_by_id(conn, session_id)
    raise ValueError("revoke_sessions requires session_id or family_id")


async def purge_expired_refresh_sessions(
    conn: DbConnection,
    *,
    now: datetime,
    limit: int = 500,
) -> int:
    rows = await conn.fetch(
        "DELETE FROM auth_refresh_sessions "
        "WHERE id IN ("
        "SELECT id FROM auth_refresh_sessions "
        "WHERE expires_at <= $1 "
        "ORDER BY expires_at ASC LIMIT $2"
        ") RETURNING id",
        now,
        limit,
    )
    return len(rows)


async def issue_refresh_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    family_id: UUID,
    token_hash: str,
    device_fingerprint: str,
    expires_at: datetime,
    user_agent: str | None = None,
    ip_address: str | None = None,
    session_id: UUID | None = None,
    replace_session_id: UUID | None = None,
    now: datetime | None = None,
) -> RefreshSessionRow:
    created = await _insert_session(
        conn,
        user_id=user_id,
        family_id=family_id,
        token_hash=token_hash,
        device_fingerprint=device_fingerprint,
        expires_at=expires_at,
        user_agent=user_agent,
        ip_address=ip_address,
        session_id=session_id,
    )
    if replace_session_id is not None:
        await conn.execute(
            "UPDATE auth_refresh_sessions SET revoked_at = NOW(), replaced_by = $2 WHERE id = $1",
            replace_session_id,
            created.id,
        )
    if (created.id.int & 0x3F) == 0:
        await purge_expired_refresh_sessions(
            conn,
            now=now if now is not None else datetime.now(UTC),
        )
    return created


@dataclass(frozen=True, slots=True)
class AuthIdentityRow:
    id: UUID
    user_id: UUID
    provider: str
    provider_subject: str
    provider_email: str | None
    created_at: datetime


def _map_identity(record: asyncpg.Record) -> AuthIdentityRow:
    return AuthIdentityRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        provider=req_str(record, "provider"),
        provider_subject=req_str(record, "provider_subject"),
        provider_email=opt_str(record, "provider_email"),
        created_at=req_datetime(record, "created_at"),
    )


async def find_auth_identity(
    conn: DbConnection,
    *,
    provider: str,
    provider_subject: str,
) -> AuthIdentityRow | None:
    row = await conn.fetchrow(
        "SELECT id, user_id, provider::text AS provider, provider_subject, "
        "provider_email, created_at "
        "FROM user_auth_identities "
        "WHERE provider = $1::auth_provider AND provider_subject = $2",
        provider,
        provider_subject,
    )
    return _map_identity(row) if row is not None else None


async def upsert_auth_identity(
    conn: DbConnection,
    *,
    user_id: UUID,
    provider: str,
    provider_subject: str,
    provider_email: str | None,
) -> AuthIdentityRow:
    existing = await conn.fetchrow(
        "SELECT id, user_id, provider::text AS provider, provider_subject, "
        "provider_email, created_at "
        "FROM user_auth_identities "
        "WHERE user_id = $1 AND provider = $2::auth_provider "
        "FOR UPDATE",
        user_id,
        provider,
    )
    if existing is not None:
        try:
            updated = await conn.fetchrow(
                "UPDATE user_auth_identities "
                "SET provider_subject = $3, "
                "provider_email = COALESCE($4, provider_email) "
                "WHERE user_id = $1 AND provider = $2::auth_provider "
                "RETURNING id, user_id, provider::text AS provider, provider_subject, "
                "provider_email, created_at",
                user_id,
                provider,
                provider_subject,
                provider_email,
            )
        except asyncpg.UniqueViolationError as exc:
            raise CatalogException("AUTH_EMAIL_ALREADY_EXISTS") from exc
        if updated is None:
            raise RuntimeError("UPDATE user_auth_identities returned no row")
        return _map_identity(updated)
    try:
        async with conn.transaction():
            row = await conn.fetchrow(
                "INSERT INTO user_auth_identities "
                "(id, user_id, provider, provider_subject, provider_email) "
                "VALUES ($1, $2, $3::auth_provider, $4, $5) "
                "ON CONFLICT (provider, provider_subject) "
                "DO UPDATE SET provider_email = COALESCE(EXCLUDED.provider_email, "
                "user_auth_identities.provider_email) "
                "RETURNING id, user_id, provider::text AS provider, provider_subject, "
                "provider_email, created_at",
                uuid7(),
                user_id,
                provider,
                provider_subject,
                provider_email,
            )
    except asyncpg.UniqueViolationError:
        row = await conn.fetchrow(
            "UPDATE user_auth_identities "
            "SET provider_subject = $3, "
            "provider_email = COALESCE($4, provider_email) "
            "WHERE user_id = $1 AND provider = $2::auth_provider "
            "RETURNING id, user_id, provider::text AS provider, provider_subject, "
            "provider_email, created_at",
            user_id,
            provider,
            provider_subject,
            provider_email,
        )
    if row is None:
        raise RuntimeError("UPSERT INTO user_auth_identities returned no row")
    return _map_identity(row)
