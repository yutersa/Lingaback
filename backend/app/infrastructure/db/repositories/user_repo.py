from collections.abc import Sequence
from dataclasses import dataclass
from datetime import date, datetime
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.errors import CatalogException, ErrorDetailItem
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_date,
    opt_datetime,
    opt_str,
    req_datetime,
    req_int,
    req_str,
    req_uuid,
)

ALLOWED_INTEREST_CODES: Final[frozenset[str]] = frozenset(
    {"daily", "travel", "business", "culture", "science"}
)

_SQL_INSERT_USER: Final[str] = (
    "INSERT INTO users "
    "(id, email, password_hash, display_name, native_language, target_language, timezone, "
    "email_verified_at) "
    "VALUES ($1, $2, $3, $4, $5, $6, $7, $8) "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_GET_USER_BY_ID: Final[str] = (
    "SELECT id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today "
    "FROM users WHERE id = $1"
)

_SQL_GET_USER_BY_EMAIL: Final[str] = (
    "SELECT id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today "
    "FROM users WHERE email = $1"
)

_SQL_LOCK_USER: Final[str] = (
    "SELECT id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today "
    "FROM users WHERE id = $1 FOR NO KEY UPDATE"
)

_SQL_UPDATE_ELO: Final[str] = (
    "UPDATE users "
    "SET elo_rating = $2, current_level = $3::cefr_level, "
    "calibration_exercises_completed = $4, updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_UPDATE_HEARTS: Final[str] = (
    "UPDATE users "
    "SET hearts = $2, last_heart_regen_at = $3, updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_UPDATE_STREAK: Final[str] = (
    "UPDATE users "
    "SET daily_xp_earned = $2, current_streak = $3, longest_streak = $4, "
    "last_activity_date = $5, updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_UPDATE_VOCAB_PRACTICE: Final[str] = (
    "UPDATE users "
    "SET vocab_practice_date = $2, vocab_reviews_today = $3, "
    "vocab_hearts_earned_today = $4, hearts = $5, last_heart_regen_at = $6, "
    "updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_UPDATE_PROFILE: Final[str] = (
    "UPDATE users "
    "SET display_name = $2, daily_goal_xp = $3, "
    "preferred_session_mode = $4::user_session_mode, timezone = $5, "
    "timezone_updated_at = COALESCE($6::timestamptz, timezone_updated_at), updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_RESET_AUTH_AND_VERIFY_EMAIL: Final[str] = (
    "UPDATE users "
    "SET password_hash = NULL, "
    "email_verified_at = COALESCE(email_verified_at, $2), "
    "updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_MARK_EMAIL_VERIFIED: Final[str] = (
    "UPDATE users "
    "SET email_verified_at = COALESCE(email_verified_at, $2), "
    "updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)

_SQL_UPDATE_CREDENTIAL_AND_VERIFY_EMAIL: Final[str] = (
    "UPDATE users "
    "SET password_hash = $2, "
    "email_verified_at = COALESCE(email_verified_at, $3), "
    "updated_at = NOW() "
    "WHERE id = $1 "
    "RETURNING id, email, password_hash, display_name, native_language, target_language, "
    "current_level::text AS current_level, elo_rating, calibration_exercises_completed, "
    "hearts, last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, "
    "current_streak, longest_streak, last_activity_date, streak_freezes, "
    "subscription_tier::text AS subscription_tier, "
    "preferred_session_mode::text AS preferred_session_mode, timezone, created_at, updated_at, "
    "email_verified_at, timezone_updated_at, last_streak_push_date, last_srs_push_date, "
    "vocab_practice_date, vocab_reviews_today, vocab_hearts_earned_today"
)


@dataclass(frozen=True, slots=True)
class UserRow:
    id: UUID
    email: str
    password_hash: str | None
    display_name: str
    native_language: str
    target_language: str
    current_level: str
    elo_rating: int
    calibration_exercises_completed: int
    hearts: int
    last_heart_regen_at: datetime | None
    gems: int
    total_xp: int
    daily_xp_earned: int
    daily_goal_xp: int
    current_streak: int
    longest_streak: int
    last_activity_date: date | None
    streak_freezes: int
    subscription_tier: str
    preferred_session_mode: str
    timezone: str
    created_at: datetime
    updated_at: datetime
    email_verified_at: datetime | None = None
    timezone_updated_at: datetime | None = None
    last_streak_push_date: date | None = None
    last_srs_push_date: date | None = None
    vocab_practice_date: date | None = None
    vocab_reviews_today: int = 0
    vocab_hearts_earned_today: int = 0


def _opt_present_datetime(record: asyncpg.Record, field: str) -> datetime | None:
    if field not in record:
        return None
    return opt_datetime(record, field)


def _opt_present_date(record: asyncpg.Record, field: str) -> date | None:
    if field not in record:
        return None
    return opt_date(record, field)


def _opt_present_int(record: asyncpg.Record, field: str, default: int = 0) -> int:
    if field not in record:
        return default
    return req_int(record, field)


def _map_user(record: asyncpg.Record) -> UserRow:
    return UserRow(
        id=req_uuid(record, "id"),
        email=req_str(record, "email"),
        password_hash=opt_str(record, "password_hash"),
        display_name=req_str(record, "display_name"),
        native_language=req_str(record, "native_language"),
        target_language=req_str(record, "target_language"),
        current_level=req_str(record, "current_level"),
        elo_rating=req_int(record, "elo_rating"),
        calibration_exercises_completed=req_int(record, "calibration_exercises_completed"),
        hearts=req_int(record, "hearts"),
        last_heart_regen_at=opt_datetime(record, "last_heart_regen_at"),
        gems=req_int(record, "gems"),
        total_xp=req_int(record, "total_xp"),
        daily_xp_earned=req_int(record, "daily_xp_earned"),
        daily_goal_xp=req_int(record, "daily_goal_xp"),
        current_streak=req_int(record, "current_streak"),
        longest_streak=req_int(record, "longest_streak"),
        last_activity_date=opt_date(record, "last_activity_date"),
        streak_freezes=req_int(record, "streak_freezes"),
        subscription_tier=req_str(record, "subscription_tier"),
        preferred_session_mode=req_str(record, "preferred_session_mode"),
        timezone=req_str(record, "timezone"),
        created_at=req_datetime(record, "created_at"),
        updated_at=req_datetime(record, "updated_at"),
        email_verified_at=_opt_present_datetime(record, "email_verified_at"),
        timezone_updated_at=_opt_present_datetime(record, "timezone_updated_at"),
        last_streak_push_date=_opt_present_date(record, "last_streak_push_date"),
        last_srs_push_date=_opt_present_date(record, "last_srs_push_date"),
        vocab_practice_date=_opt_present_date(record, "vocab_practice_date"),
        vocab_reviews_today=_opt_present_int(record, "vocab_reviews_today", 0),
        vocab_hearts_earned_today=_opt_present_int(record, "vocab_hearts_earned_today", 0),
    )


async def create_user(
    conn: DbConnection,
    *,
    email: str,
    password_hash: str | None,
    display_name: str,
    native_language: str = "ru",
    target_language: str = "en",
    timezone: str = "UTC",
    user_id: UUID | None = None,
    email_verified_at: datetime | None = None,
) -> UserRow:
    normalized_email = email.strip().lower()
    target_id = user_id if user_id is not None else uuid7()
    try:
        row = await conn.fetchrow(
            _SQL_INSERT_USER,
            target_id,
            normalized_email,
            password_hash,
            display_name,
            native_language,
            target_language,
            timezone,
            email_verified_at,
        )
    except asyncpg.UniqueViolationError as exc:
        raise CatalogException("AUTH_EMAIL_ALREADY_EXISTS") from exc
    if row is None:
        raise RuntimeError("INSERT INTO users returned no row")
    return _map_user(row)


async def find_user(
    conn: DbConnection,
    *,
    user_id: UUID | None = None,
    email: str | None = None,
    for_update: bool = False,
) -> UserRow | None:
    if user_id is not None:
        query = _SQL_LOCK_USER if for_update else _SQL_GET_USER_BY_ID
        row = await conn.fetchrow(query, user_id)
    elif email is not None:
        row = await conn.fetchrow(_SQL_GET_USER_BY_EMAIL, email.strip().lower())
    else:
        raise ValueError("find_user requires user_id or email")
    return _map_user(row) if row is not None else None


async def get_user_interests(conn: DbConnection, user_id: UUID) -> tuple[str, ...]:
    rows = await conn.fetch(
        "SELECT interest_code FROM user_interests WHERE user_id = $1 ORDER BY interest_code ASC",
        user_id,
    )
    return tuple(req_str(row, "interest_code") for row in rows)


async def replace_user_interests(
    conn: DbConnection,
    user_id: UUID,
    interests: Sequence[str],
) -> tuple[str, ...]:
    cleaned: list[str] = []
    seen: set[str] = set()
    for code in interests:
        normalized = code.strip().lower()
        if not normalized:
            continue
        if normalized not in ALLOWED_INTEREST_CODES:
            raise CatalogException(
                "VALIDATION_ERROR",
                details=(
                    ErrorDetailItem(field="interests", issue=f"unsupported interest: {code}"),
                ),
            )
        if normalized not in seen:
            seen.add(normalized)
            cleaned.append(normalized)
    await conn.execute("DELETE FROM user_interests WHERE user_id = $1", user_id)
    if cleaned:
        await conn.executemany(
            "INSERT INTO user_interests (user_id, interest_code) VALUES ($1, $2)",
            [(user_id, code) for code in cleaned],
        )
    return tuple(sorted(cleaned))


async def update_user_profile(
    conn: DbConnection,
    *,
    user_id: UUID,
    display_name: str,
    daily_goal_xp: int,
    preferred_session_mode: str,
    timezone: str,
    timezone_updated_at: datetime | None = None,
) -> UserRow:
    row = await conn.fetchrow(
        _SQL_UPDATE_PROFILE,
        user_id,
        display_name,
        daily_goal_xp,
        preferred_session_mode,
        timezone,
        timezone_updated_at,
    )
    if row is None:
        raise CatalogException("USER_NOT_FOUND")
    return _map_user(row)


async def clear_password_and_verify_email(
    conn: DbConnection,
    *,
    user_id: UUID,
    verified_at: datetime,
) -> UserRow | None:
    row = await conn.fetchrow(_SQL_RESET_AUTH_AND_VERIFY_EMAIL, user_id, verified_at)
    return _map_user(row) if row is not None else None


async def mark_user_email_verified(
    conn: DbConnection,
    *,
    user_id: UUID,
    verified_at: datetime,
) -> UserRow | None:
    row = await conn.fetchrow(_SQL_MARK_EMAIL_VERIFIED, user_id, verified_at)
    return _map_user(row) if row is not None else None


async def update_user_password_and_verify_email(
    conn: DbConnection,
    *,
    user_id: UUID,
    password_hash: str,
    verified_at: datetime,
) -> UserRow | None:
    row = await conn.fetchrow(
        _SQL_UPDATE_CREDENTIAL_AND_VERIFY_EMAIL,
        user_id,
        password_hash,
        verified_at,
    )
    return _map_user(row) if row is not None else None


async def update_user_elo_and_calibration(
    conn: DbConnection,
    *,
    user_id: UUID,
    elo_rating: int,
    current_level: str,
    calibration_exercises_completed: int,
) -> UserRow:
    row = await conn.fetchrow(
        _SQL_UPDATE_ELO,
        user_id,
        elo_rating,
        current_level,
        calibration_exercises_completed,
    )
    if row is None:
        raise CatalogException("USER_NOT_FOUND")
    return _map_user(row)


async def update_user_hearts(
    conn: DbConnection,
    *,
    user_id: UUID,
    hearts: int,
    last_heart_regen_at: datetime | None,
) -> UserRow:
    row = await conn.fetchrow(_SQL_UPDATE_HEARTS, user_id, hearts, last_heart_regen_at)
    if row is None:
        raise CatalogException("USER_NOT_FOUND")
    return _map_user(row)


async def update_user_streak_and_activity(
    conn: DbConnection,
    *,
    user_id: UUID,
    daily_xp_earned: int,
    current_streak: int,
    longest_streak: int,
    last_activity_date: date | None,
) -> UserRow:
    row = await conn.fetchrow(
        _SQL_UPDATE_STREAK,
        user_id,
        daily_xp_earned,
        current_streak,
        longest_streak,
        last_activity_date,
    )
    if row is None:
        raise CatalogException("USER_NOT_FOUND")
    return _map_user(row)


async def update_user_vocab_practice_and_hearts(
    conn: DbConnection,
    *,
    user_id: UUID,
    vocab_practice_date: date,
    vocab_reviews_today: int,
    vocab_hearts_earned_today: int,
    hearts: int,
    last_heart_regen_at: datetime | None,
) -> UserRow:
    row = await conn.fetchrow(
        _SQL_UPDATE_VOCAB_PRACTICE,
        user_id,
        vocab_practice_date,
        vocab_reviews_today,
        vocab_hearts_earned_today,
        hearts,
        last_heart_regen_at,
    )
    if row is None:
        raise CatalogException("USER_NOT_FOUND")
    return _map_user(row)


async def delete_user_with_ledger_cascade(conn: DbConnection, user_id: UUID) -> bool:
    await conn.execute("SET LOCAL yazykoved.allow_ledger_delete = 'true'")
    deleted: object = await conn.fetchval(
        "DELETE FROM users WHERE id = $1 RETURNING id",
        user_id,
    )
    if deleted is not None:
        await conn.execute(
            "DELETE FROM backend_internal.mutation_receipts WHERE user_id = $1 OR scope LIKE $2",
            user_id,
            f"user:{user_id}:%",
        )
    return deleted is not None
