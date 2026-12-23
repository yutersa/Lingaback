from dataclasses import dataclass
from datetime import datetime
from uuid import UUID, uuid7

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    req_bool,
    req_datetime,
    req_str,
    req_uuid,
)


@dataclass(frozen=True, slots=True)
class PushDeviceRow:
    id: UUID
    user_id: UUID
    device_fingerprint: str
    platform: str
    fcm_token: str
    locale: str
    notifications_enabled: bool
    created_at: datetime
    updated_at: datetime


def _map_push_device(record: asyncpg.Record) -> PushDeviceRow:
    return PushDeviceRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        device_fingerprint=req_str(record, "device_fingerprint"),
        platform=req_str(record, "platform"),
        fcm_token=req_str(record, "fcm_token"),
        locale=req_str(record, "locale"),
        notifications_enabled=req_bool(record, "notifications_enabled"),
        created_at=req_datetime(record, "created_at"),
        updated_at=req_datetime(record, "updated_at"),
    )


async def upsert_push_device(
    conn: DbConnection,
    *,
    user_id: UUID,
    device_fingerprint: str,
    platform: str,
    fcm_token: str,
    locale: str,
    notifications_enabled: bool,
) -> PushDeviceRow:
    await conn.execute(
        "DELETE FROM user_push_devices "
        "WHERE fcm_token = $1 AND NOT (user_id = $2 AND device_fingerprint = $3)",
        fcm_token,
        user_id,
        device_fingerprint,
    )
    row = await conn.fetchrow(
        "INSERT INTO user_push_devices "
        "(id, user_id, device_fingerprint, platform, fcm_token, locale, notifications_enabled) "
        "VALUES ($1, $2, $3, $4::push_platform, $5, $6, $7) "
        "ON CONFLICT (user_id, device_fingerprint) DO UPDATE SET "
        "platform = EXCLUDED.platform, "
        "fcm_token = EXCLUDED.fcm_token, "
        "locale = EXCLUDED.locale, "
        "notifications_enabled = EXCLUDED.notifications_enabled, "
        "updated_at = NOW() "
        "RETURNING id, user_id, device_fingerprint, platform::text AS platform, "
        "fcm_token, locale, notifications_enabled, created_at, updated_at",
        uuid7(),
        user_id,
        device_fingerprint,
        platform,
        fcm_token,
        locale,
        notifications_enabled,
    )
    if row is None:
        raise RuntimeError("UPSERT INTO user_push_devices returned no row")
    return _map_push_device(row)


async def delete_push_device(
    conn: DbConnection,
    *,
    user_id: UUID,
    device_fingerprint: str,
) -> bool:
    deleted: object = await conn.fetchval(
        "DELETE FROM user_push_devices "
        "WHERE user_id = $1 AND device_fingerprint = $2 RETURNING id",
        user_id,
        device_fingerprint,
    )
    return deleted is not None


async def list_active_user_push_devices(
    conn: DbConnection,
    *,
    user_id: UUID,
) -> tuple[PushDeviceRow, ...]:
    rows = await conn.fetch(
        "SELECT id, user_id, device_fingerprint, platform::text AS platform, "
        "fcm_token, locale, notifications_enabled, created_at, updated_at "
        "FROM user_push_devices "
        "WHERE user_id = $1 AND notifications_enabled = TRUE "
        "ORDER BY updated_at DESC",
        user_id,
    )
    return tuple(_map_push_device(row) for row in rows)
