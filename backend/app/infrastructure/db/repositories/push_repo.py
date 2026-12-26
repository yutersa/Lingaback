from collections.abc import Sequence
from dataclasses import dataclass
from datetime import date, datetime
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_date,
    req_bool,
    req_datetime,
    req_int,
    req_str,
    req_uuid,
)

_SQL_LIST_DISPATCH_CANDIDATES: Final[str] = (
    "WITH active_devices AS ("
    "    SELECT user_id, fcm_token, locale, updated_at "
    "    FROM user_push_devices "
    "    WHERE notifications_enabled = TRUE"
    "), "
    "due_counts AS ("
    "    SELECT v.user_id, COUNT(*)::int AS due_count "
    "    FROM vocab_items v "
    "    WHERE v.next_review_at <= $1 "
    "      AND v.user_id IN (SELECT DISTINCT user_id FROM active_devices) "
    "    GROUP BY v.user_id"
    ") "
    "SELECT "
    "    u.id AS user_id, "
    "    u.timezone, "
    "    u.current_streak, "
    "    u.last_activity_date, "
    "    u.last_streak_push_date, "
    "    u.last_srs_push_date, "
    "    ad.fcm_token, "
    "    ad.locale, "
    "    COALESCE(dc.due_count, 0) AS due_vocab_count "
    "FROM users u "
    "JOIN active_devices ad ON ad.user_id = u.id "
    "LEFT JOIN due_counts dc ON dc.user_id = u.id "
    "ORDER BY u.id ASC, ad.updated_at DESC"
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


@dataclass(frozen=True, slots=True)
class PushRecipientDevice:
    fcm_token: str
    locale: str


@dataclass(frozen=True, slots=True)
class PushDispatchCandidateRow:
    user_id: UUID
    timezone: str
    current_streak: int
    last_activity_date: date | None
    last_streak_push_date: date | None
    last_srs_push_date: date | None
    due_vocab_count: int
    devices: tuple[PushRecipientDevice, ...]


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


async def list_push_dispatch_candidates(
    conn: DbConnection,
    *,
    now: datetime,
) -> tuple[PushDispatchCandidateRow, ...]:
    rows = await conn.fetch(_SQL_LIST_DISPATCH_CANDIDATES, now)
    grouped: dict[
        UUID,
        tuple[str, int, date | None, date | None, date | None, int, list[PushRecipientDevice]],
    ] = {}
    for record in rows:
        uid = req_uuid(record, "user_id")
        device = PushRecipientDevice(
            fcm_token=req_str(record, "fcm_token"),
            locale=req_str(record, "locale"),
        )
        existing = grouped.get(uid)
        if existing is not None:
            existing[6].append(device)
            continue
        grouped[uid] = (
            req_str(record, "timezone"),
            req_int(record, "current_streak"),
            opt_date(record, "last_activity_date"),
            opt_date(record, "last_streak_push_date"),
            opt_date(record, "last_srs_push_date"),
            req_int(record, "due_vocab_count"),
            [device],
        )
    return tuple(
        PushDispatchCandidateRow(
            user_id=uid,
            timezone=tz,
            current_streak=streak,
            last_activity_date=last_act,
            last_streak_push_date=last_streak_push,
            last_srs_push_date=last_srs_push,
            due_vocab_count=due_count,
            devices=tuple(devices),
        )
        for uid, (
            tz,
            streak,
            last_act,
            last_streak_push,
            last_srs_push,
            due_count,
            devices,
        ) in grouped.items()
    )


async def mark_streak_push_sent(
    conn: DbConnection,
    *,
    user_id: UUID,
    push_date: date,
) -> None:
    await conn.execute(
        "UPDATE users SET last_streak_push_date = $2, updated_at = NOW() WHERE id = $1",
        user_id,
        push_date,
    )


async def mark_srs_push_sent(
    conn: DbConnection,
    *,
    user_id: UUID,
    push_date: date,
) -> None:
    await conn.execute(
        "UPDATE users SET last_srs_push_date = $2, updated_at = NOW() WHERE id = $1",
        user_id,
        push_date,
    )


async def delete_push_devices_by_tokens(
    conn: DbConnection,
    *,
    tokens: Sequence[str],
) -> int:
    if not tokens:
        return 0
    unique_tokens = list(dict.fromkeys(tokens))
    rows = await conn.fetch(
        "DELETE FROM user_push_devices WHERE fcm_token = ANY($1::text[]) RETURNING id",
        unique_tokens,
    )
    return len(rows)
