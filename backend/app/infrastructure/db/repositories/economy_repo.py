from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.domain.time_utils import next_local_midnight_utc
from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_str,
    opt_uuid,
    req_bool,
    req_datetime,
    req_int,
    req_str,
    req_uuid,
)

_SQL_INSERT_LEDGER: Final[str] = (
    "INSERT INTO economy_ledger "
    "(id, user_id, idempotency_key, operation_type, gems_delta, xp_delta, "
    "streak_freezes_delta, reference_entity_type, reference_entity_id, source_device_id) "
    "VALUES ($1, $2, $3, $4::economy_operation_type, $5, $6, $7, $8, $9, $10) "
    "RETURNING id, user_id, idempotency_key, operation_type::text AS operation_type, "
    "gems_delta, xp_delta, streak_freezes_delta, reference_entity_type, "
    "reference_entity_id, source_device_id, created_at"
)

_SQL_LIST_LEDGER: Final[str] = (
    "SELECT id, user_id, idempotency_key, operation_type::text AS operation_type, "
    "gems_delta, xp_delta, streak_freezes_delta, reference_entity_type, "
    "reference_entity_id, source_device_id, created_at "
    "FROM economy_ledger WHERE user_id = $1 "
    "ORDER BY created_at DESC, id DESC LIMIT $2 OFFSET $3"
)

_SQL_LIST_ALL_QUESTS: Final[str] = (
    "SELECT id, user_id, action_type::text AS action_type, target_amount, current_amount, "
    "reward_gems, is_completed, reward_claimed, expires_at "
    "FROM quests WHERE user_id = $1 ORDER BY expires_at ASC, id ASC"
)

_SQL_LIST_ACTIVE_QUESTS: Final[str] = (
    "SELECT id, user_id, action_type::text AS action_type, target_amount, current_amount, "
    "reward_gems, is_completed, reward_claimed, expires_at "
    "FROM quests WHERE user_id = $1 AND expires_at > $2 ORDER BY expires_at ASC, id ASC"
)

_SQL_INSERT_QUEST: Final[str] = (
    "INSERT INTO quests (id, user_id, action_type, target_amount, reward_gems, expires_at) "
    "VALUES ($1, $2, $3::quest_action_type, $4, $5, $6) "
    "ON CONFLICT (user_id, action_type, expires_at) DO NOTHING "
    "RETURNING id, user_id, action_type::text AS action_type, target_amount, current_amount, "
    "reward_gems, is_completed, reward_claimed, expires_at"
)

_SQL_GET_QUEST_BY_ID: Final[str] = (
    "SELECT id, user_id, action_type::text AS action_type, target_amount, current_amount, "
    "reward_gems, is_completed, reward_claimed, expires_at "
    "FROM quests WHERE user_id = $1 AND id = $2"
)

_SQL_GET_QUEST_BY_ID_LOCK: Final[str] = (
    "SELECT id, user_id, action_type::text AS action_type, target_amount, current_amount, "
    "reward_gems, is_completed, reward_claimed, expires_at "
    "FROM quests WHERE user_id = $1 AND id = $2 FOR UPDATE"
)

_SQL_UPDATE_QUEST: Final[str] = (
    "UPDATE quests "
    "SET current_amount = $3, is_completed = $4, reward_claimed = $5 "
    "WHERE user_id = $1 AND id = $2 "
    "RETURNING id, user_id, action_type::text AS action_type, target_amount, current_amount, "
    "reward_gems, is_completed, reward_claimed, expires_at"
)

_DEFAULT_QUEST_SPECS: Final[tuple[tuple[str, int, int], ...]] = (
    ("earn_xp", 50, 25),
    ("complete_lessons", 2, 30),
    ("perfect_answers", 5, 20),
    ("speak_words", 5, 25),
)


@dataclass(frozen=True, slots=True)
class LedgerEntryRow:
    id: UUID
    user_id: UUID
    idempotency_key: UUID
    operation_type: str
    gems_delta: int
    xp_delta: int
    streak_freezes_delta: int
    reference_entity_type: str | None
    reference_entity_id: UUID | None
    source_device_id: str | None
    created_at: datetime


@dataclass(frozen=True, slots=True)
class QuestRow:
    id: UUID
    user_id: UUID
    action_type: str
    target_amount: int
    current_amount: int
    reward_gems: int
    is_completed: bool
    reward_claimed: bool
    expires_at: datetime


def _map_ledger(record: asyncpg.Record) -> LedgerEntryRow:
    return LedgerEntryRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        idempotency_key=req_uuid(record, "idempotency_key"),
        operation_type=req_str(record, "operation_type"),
        gems_delta=req_int(record, "gems_delta"),
        xp_delta=req_int(record, "xp_delta"),
        streak_freezes_delta=req_int(record, "streak_freezes_delta"),
        reference_entity_type=opt_str(record, "reference_entity_type"),
        reference_entity_id=opt_uuid(record, "reference_entity_id"),
        source_device_id=opt_str(record, "source_device_id"),
        created_at=req_datetime(record, "created_at"),
    )


def _map_quest(record: asyncpg.Record) -> QuestRow:
    return QuestRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        action_type=req_str(record, "action_type"),
        target_amount=req_int(record, "target_amount"),
        current_amount=req_int(record, "current_amount"),
        reward_gems=req_int(record, "reward_gems"),
        is_completed=req_bool(record, "is_completed"),
        reward_claimed=req_bool(record, "reward_claimed"),
        expires_at=req_datetime(record, "expires_at"),
    )


def _map_check_violation(exc: asyncpg.CheckViolationError) -> CatalogException:
    constraint = (exc.constraint_name or "").lower()
    message = str(exc).lower()
    combined = f"{constraint} {message}"
    if "gems" in combined:
        return CatalogException("INSUFFICIENT_GEMS")
    if "streak_freezes" in combined:
        return CatalogException("STREAK_FREEZE_LIMIT_REACHED")
    return CatalogException("VALIDATION_ERROR")


async def append_ledger_entry(
    conn: DbConnection,
    *,
    user_id: UUID,
    idempotency_key: UUID,
    operation_type: str,
    gems_delta: int = 0,
    xp_delta: int = 0,
    streak_freezes_delta: int = 0,
    reference_entity_type: str | None = None,
    reference_entity_id: UUID | None = None,
    source_device_id: str | None = None,
    entry_id: UUID | None = None,
) -> LedgerEntryRow:
    target_id = entry_id if entry_id is not None else uuid7()
    try:
        row = await conn.fetchrow(
            _SQL_INSERT_LEDGER,
            target_id,
            user_id,
            idempotency_key,
            operation_type,
            gems_delta,
            xp_delta,
            streak_freezes_delta,
            reference_entity_type,
            reference_entity_id,
            source_device_id,
        )
    except asyncpg.CheckViolationError as exc:
        raise _map_check_violation(exc) from exc
    except asyncpg.UniqueViolationError as exc:
        raise CatalogException("IDEMPOTENCY_KEY_PAYLOAD_MISMATCH") from exc
    if row is None:
        raise RuntimeError("INSERT INTO economy_ledger returned no row")
    return _map_ledger(row)


async def has_ledger_entry(
    conn: DbConnection,
    *,
    user_id: UUID,
    idempotency_key: UUID,
) -> bool:
    exists: object = await conn.fetchval(
        "SELECT EXISTS ("
        "    SELECT 1 FROM economy_ledger "
        "    WHERE user_id = $1 AND idempotency_key = $2"
        ")",
        user_id,
        idempotency_key,
    )
    return bool(exists)


async def list_ledger_entries(
    conn: DbConnection,
    *,
    user_id: UUID,
    limit: int = 50,
    offset: int = 0,
) -> tuple[tuple[LedgerEntryRow, ...], int]:
    total_raw: object = await conn.fetchval(
        "SELECT COUNT(*) FROM economy_ledger WHERE user_id = $1",
        user_id,
    )
    if isinstance(total_raw, bool) or not isinstance(total_raw, int):
        raise TypeError("COUNT(*) must return int")
    rows = await conn.fetch(_SQL_LIST_LEDGER, user_id, limit, offset)
    return tuple(_map_ledger(row) for row in rows), total_raw


async def list_quests(
    conn: DbConnection,
    *,
    user_id: UUID,
    active_only: bool = True,
    now: datetime | None = None,
) -> tuple[QuestRow, ...]:
    if active_only:
        cutoff = now if now is not None else datetime.now(UTC)
        rows = await conn.fetch(_SQL_LIST_ACTIVE_QUESTS, user_id, cutoff)
    else:
        rows = await conn.fetch(_SQL_LIST_ALL_QUESTS, user_id)
    return tuple(_map_quest(row) for row in rows)


async def ensure_default_quests(
    conn: DbConnection,
    *,
    user_id: UUID,
    now: datetime | None = None,
    timezone: str = "UTC",
) -> tuple[QuestRow, ...]:
    current = now if now is not None else datetime.now(UTC)
    existing = await list_quests(conn, user_id=user_id, active_only=True, now=current)
    if existing:
        return existing
    await conn.fetch(
        "SELECT pg_advisory_xact_lock(hashtextextended($1, 0))",
        f"quests:{user_id}",
    )
    existing = await list_quests(conn, user_id=user_id, active_only=True, now=current)
    if existing:
        return existing
    next_midnight = next_local_midnight_utc(current, timezone)
    created: list[QuestRow] = []
    saw_conflict = False
    for action_type, target_amount, reward_gems in _DEFAULT_QUEST_SPECS:
        row = await conn.fetchrow(
            _SQL_INSERT_QUEST,
            uuid7(),
            user_id,
            action_type,
            target_amount,
            reward_gems,
            next_midnight,
        )
        if row is None:
            saw_conflict = True
        else:
            created.append(_map_quest(row))
    if saw_conflict:
        return await list_quests(conn, user_id=user_id, active_only=True, now=current)
    return tuple(created)


async def update_quest_progress(
    conn: DbConnection,
    *,
    user_id: UUID,
    quest_id: UUID,
    current_amount: int,
    is_completed: bool,
    reward_claimed: bool,
) -> QuestRow | None:
    row = await conn.fetchrow(
        _SQL_UPDATE_QUEST,
        user_id,
        quest_id,
        current_amount,
        is_completed,
        reward_claimed,
    )
    return _map_quest(row) if row is not None else None


async def get_quest_by_id(
    conn: DbConnection,
    *,
    user_id: UUID,
    quest_id: UUID,
    for_update: bool = False,
) -> QuestRow | None:
    query = _SQL_GET_QUEST_BY_ID_LOCK if for_update else _SQL_GET_QUEST_BY_ID
    row = await conn.fetchrow(query, user_id, quest_id)
    return _map_quest(row) if row is not None else None
