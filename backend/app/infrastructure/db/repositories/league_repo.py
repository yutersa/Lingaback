from collections.abc import Sequence
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_int,
    req_datetime,
    req_int,
    req_str,
    req_uuid,
)

_SQL_GET_ACTIVE_LEAGUE: Final[str] = (
    "SELECT l.id, l.tier::text AS tier, l.promotion_xp_threshold, "
    "l.relegation_xp_threshold, l.cycle_ends_at "
    "FROM leagues l "
    "WHERE l.tier = $1::league_tier AND l.cycle_ends_at > $2 "
    "AND (SELECT COUNT(*) FROM league_participants lp WHERE lp.league_id = l.id) < $3 "
    "ORDER BY l.cycle_ends_at DESC, l.id ASC LIMIT 1"
)

_SQL_INSERT_LEAGUE: Final[str] = (
    "INSERT INTO leagues "
    "(id, tier, promotion_xp_threshold, relegation_xp_threshold, cycle_ends_at) "
    "VALUES ($1, $2::league_tier, $3, $4, $5) "
    "RETURNING id, tier::text AS tier, promotion_xp_threshold, relegation_xp_threshold, "
    "cycle_ends_at"
)

_SQL_GET_USER_ACTIVE_LEAGUE: Final[str] = (
    "SELECT l.id, l.tier::text AS tier, l.promotion_xp_threshold, "
    "l.relegation_xp_threshold, l.cycle_ends_at "
    "FROM leagues l "
    "JOIN league_participants lp ON lp.league_id = l.id "
    "WHERE lp.user_id = $1 AND l.cycle_ends_at > $2 "
    "ORDER BY l.cycle_ends_at DESC LIMIT 1"
)

_SQL_GET_PARTICIPANT: Final[str] = (
    "SELECT lp.league_id, lp.user_id, u.display_name, u.elo_rating, lp.weekly_xp, lp.rank, "
    "lp.zone::text AS zone, lp.last_activity_at "
    "FROM league_participants lp "
    "JOIN users u ON u.id = lp.user_id "
    "WHERE lp.league_id = $1 AND lp.user_id = $2"
)

_SQL_LIST_PARTICIPANTS: Final[str] = (
    "SELECT lp.league_id, lp.user_id, u.display_name, u.elo_rating, lp.weekly_xp, lp.rank, "
    "lp.zone::text AS zone, lp.last_activity_at "
    "FROM league_participants lp "
    "JOIN users u ON u.id = lp.user_id "
    "WHERE lp.league_id = $1 "
    "ORDER BY lp.weekly_xp DESC, u.elo_rating DESC, lp.last_activity_at ASC, lp.user_id ASC"
)

_SQL_GET_USER_LATEST_EXPIRED_LEAGUE: Final[str] = (
    "SELECT l.id, l.tier::text AS tier, l.promotion_xp_threshold, "
    "l.relegation_xp_threshold, l.cycle_ends_at, lp.zone::text AS participant_zone, "
    "lp.weekly_xp, lp.rank "
    "FROM leagues l "
    "JOIN league_participants lp ON lp.league_id = l.id "
    "WHERE lp.user_id = $1 AND l.cycle_ends_at <= $2 "
    "ORDER BY l.cycle_ends_at DESC LIMIT 1"
)


@dataclass(frozen=True, slots=True)
class LeagueRow:
    id: UUID
    tier: str
    promotion_xp_threshold: int
    relegation_xp_threshold: int
    cycle_ends_at: datetime


@dataclass(frozen=True, slots=True)
class LeagueParticipantRow:
    league_id: UUID
    user_id: UUID
    display_name: str
    elo_rating: int
    weekly_xp: int
    rank: int | None
    zone: str
    last_activity_at: datetime


@dataclass(frozen=True, slots=True)
class ExpiredLeagueSummary:
    league: LeagueRow
    zone: str
    weekly_xp: int
    rank: int | None


def _map_league(record: asyncpg.Record) -> LeagueRow:
    return LeagueRow(
        id=req_uuid(record, "id"),
        tier=req_str(record, "tier"),
        promotion_xp_threshold=req_int(record, "promotion_xp_threshold"),
        relegation_xp_threshold=req_int(record, "relegation_xp_threshold"),
        cycle_ends_at=req_datetime(record, "cycle_ends_at"),
    )


def _map_participant(record: asyncpg.Record) -> LeagueParticipantRow:
    return LeagueParticipantRow(
        league_id=req_uuid(record, "league_id"),
        user_id=req_uuid(record, "user_id"),
        display_name=req_str(record, "display_name"),
        elo_rating=req_int(record, "elo_rating"),
        weekly_xp=req_int(record, "weekly_xp"),
        rank=opt_int(record, "rank"),
        zone=req_str(record, "zone"),
        last_activity_at=req_datetime(record, "last_activity_at"),
    )


async def _get_or_create_active_league(
    conn: DbConnection,
    *,
    tier: str = "bronze",
    promotion_xp_threshold: int = 500,
    relegation_xp_threshold: int = 100,
    max_participants: int = 30,
    now: datetime | None = None,
) -> LeagueRow:
    current = now if now is not None else datetime.now(UTC)
    await conn.execute(
        "SELECT pg_advisory_xact_lock(hashtext($1))",
        f"league_tier:{tier}",
    )
    existing = await conn.fetchrow(_SQL_GET_ACTIVE_LEAGUE, tier, current, max_participants)
    if existing is not None:
        return _map_league(existing)
    cycle_ends_at = current + timedelta(days=7)
    created = await conn.fetchrow(
        _SQL_INSERT_LEAGUE,
        uuid7(),
        tier,
        promotion_xp_threshold,
        relegation_xp_threshold,
        cycle_ends_at,
    )
    if created is None:
        raise RuntimeError("INSERT INTO leagues returned no row")
    return _map_league(created)


async def _ensure_user_in_league(
    conn: DbConnection,
    *,
    league_id: UUID,
    user_id: UUID,
) -> LeagueParticipantRow:
    await conn.execute(
        "INSERT INTO league_participants (league_id, user_id) "
        "VALUES ($1, $2) ON CONFLICT (league_id, user_id) DO NOTHING",
        league_id,
        user_id,
    )
    row = await conn.fetchrow(_SQL_GET_PARTICIPANT, league_id, user_id)
    if row is None:
        raise RuntimeError("Joined league participant row not found")
    return _map_participant(row)


async def lock_user_league_rotation(
    conn: DbConnection,
    *,
    user_id: UUID,
) -> None:
    await conn.execute(
        "SELECT pg_advisory_xact_lock(hashtext($1))",
        f"league_user:{user_id}",
    )


async def join_active_league(
    conn: DbConnection,
    *,
    tier: str = "bronze",
    user_id: UUID,
    promotion_xp_threshold: int = 500,
    relegation_xp_threshold: int = 100,
    max_participants: int = 30,
    now: datetime | None = None,
) -> LeagueRow:
    league = await _get_or_create_active_league(
        conn,
        tier=tier,
        promotion_xp_threshold=promotion_xp_threshold,
        relegation_xp_threshold=relegation_xp_threshold,
        max_participants=max_participants,
        now=now,
    )
    await _ensure_user_in_league(conn, league_id=league.id, user_id=user_id)
    return league


async def get_user_latest_expired_league(
    conn: DbConnection,
    *,
    user_id: UUID,
    now: datetime | None = None,
) -> ExpiredLeagueSummary | None:
    current = now if now is not None else datetime.now(UTC)
    row = await conn.fetchrow(_SQL_GET_USER_LATEST_EXPIRED_LEAGUE, user_id, current)
    if row is None:
        return None
    return ExpiredLeagueSummary(
        league=_map_league(row),
        zone=req_str(row, "participant_zone"),
        weekly_xp=req_int(row, "weekly_xp"),
        rank=opt_int(row, "rank"),
    )


async def get_user_active_league(
    conn: DbConnection,
    *,
    user_id: UUID,
    now: datetime | None = None,
) -> LeagueRow | None:
    current = now if now is not None else datetime.now(UTC)
    row = await conn.fetchrow(_SQL_GET_USER_ACTIVE_LEAGUE, user_id, current)
    return _map_league(row) if row is not None else None


async def add_weekly_xp(
    conn: DbConnection,
    *,
    league_id: UUID,
    user_id: UUID,
    xp_delta: int,
    activity_at: datetime | None = None,
) -> LeagueParticipantRow:
    timestamp = activity_at if activity_at is not None else datetime.now(UTC)
    await conn.execute(
        "INSERT INTO league_participants (league_id, user_id, weekly_xp, last_activity_at) "
        "VALUES ($1, $2, $3, $4) "
        "ON CONFLICT (league_id, user_id) DO UPDATE "
        "SET weekly_xp = league_participants.weekly_xp + EXCLUDED.weekly_xp, "
        "last_activity_at = EXCLUDED.last_activity_at",
        league_id,
        user_id,
        xp_delta,
        timestamp,
    )
    row = await conn.fetchrow(_SQL_GET_PARTICIPANT, league_id, user_id)
    if row is None:
        raise RuntimeError("Updated league participant row not found")
    return _map_participant(row)


async def list_league_participants(
    conn: DbConnection,
    *,
    league_id: UUID,
) -> tuple[LeagueParticipantRow, ...]:
    rows = await conn.fetch(_SQL_LIST_PARTICIPANTS, league_id)
    return tuple(_map_participant(row) for row in rows)


async def update_participant_ranks(
    conn: DbConnection,
    *,
    league_id: UUID,
    rankings: Sequence[tuple[UUID, int, str]],
) -> None:
    if not rankings:
        return
    sorted_rankings = sorted(rankings, key=lambda item: item[0])
    user_ids = [user_id for user_id, _, _ in sorted_rankings]
    ranks = [rank for _, rank, _ in sorted_rankings]
    zones = [zone for _, _, zone in sorted_rankings]
    await conn.execute(
        "UPDATE league_participants AS lp "
        "SET rank = u.rank, zone = u.zone::league_zone "
        "FROM unnest($2::uuid[], $3::smallint[], $4::text[]) "
        "AS u(user_id, rank, zone) "
        "WHERE lp.league_id = $1 AND lp.user_id = u.user_id",
        league_id,
        user_ids,
        ranks,
        zones,
    )
