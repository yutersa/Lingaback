from dataclasses import dataclass
from datetime import UTC, date, datetime
import secrets
from typing import Any, cast
from uuid import UUID, uuid7

import pytest
from pydantic import ValidationError

from app.application import effective_daily_xp, build_economy_balance, build_user_profile
from app.application.auth_service import validate_timezone
from app.application.economy_service import record_daily_activity_and_streak
from app.domain.time_utils import (
    is_valid_iana_timezone,
    next_local_midnight_utc,
    normalize_timezone,
    resolve_user_local_date,
)
from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import economy_repo
from app.infrastructure.db.repositories.user_repo import UserRow
from app.schemas.auth import RegisterRequest, UpdateProfileRequest


def _make_user(
    *,
    timezone: str = "UTC",
    last_activity_date: date | None = None,
    daily_xp_earned: int = 40,
    current_streak: int = 3,
    longest_streak: int = 5,
    streak_freezes: int = 1,
) -> UserRow:
    now = datetime(2026, 5, 10, 12, 0, tzinfo=UTC)
    return UserRow(
        id=uuid7(),
        email="learner@example.com",
        password_hash=secrets.token_urlsafe(12),
        display_name="Learner",
        native_language="ru",
        target_language="en",
        current_level="B1",
        elo_rating=1400,
        calibration_exercises_completed=10,
        hearts=5,
        last_heart_regen_at=None,
        gems=100,
        total_xp=500,
        daily_xp_earned=daily_xp_earned,
        daily_goal_xp=50,
        current_streak=current_streak,
        longest_streak=longest_streak,
        last_activity_date=last_activity_date,
        streak_freezes=streak_freezes,
        subscription_tier="free",
        preferred_session_mode="micro_lesson",
        timezone=timezone,
        created_at=now,
        updated_at=now,
    )


@dataclass
class _CapturedCall:
    query: str
    args: tuple[Any, ...]


class _FakeConn:
    def __init__(self, *, user: UserRow) -> None:
        self.user = user
        self.calls: list[_CapturedCall] = []

    async def fetch(self, query: str, *args: Any, **_: Any) -> list[dict[str, Any]]:
        self.calls.append(_CapturedCall(query=query, args=args))
        return []

    async def fetchrow(self, query: str, *args: Any, **_: Any) -> dict[str, Any]:
        self.calls.append(_CapturedCall(query=query, args=args))
        if "INSERT INTO economy_ledger" in query:
            return {
                "id": args[0],
                "user_id": args[1],
                "idempotency_key": args[2],
                "operation_type": args[3],
                "gems_delta": args[4],
                "xp_delta": args[5],
                "streak_freezes_delta": args[6],
                "reference_entity_type": args[7],
                "reference_entity_id": args[8],
                "source_device_id": args[9],
                "created_at": datetime(2026, 5, 10, 22, 0, tzinfo=UTC),
            }
        if "INSERT INTO quests" in query:
            return {
                "id": args[0],
                "user_id": args[1],
                "action_type": args[2],
                "target_amount": args[3],
                "current_amount": 0,
                "reward_gems": args[4],
                "is_completed": False,
                "reward_claimed": False,
                "expires_at": args[5],
            }
        return {
            "id": self.user.id,
            "email": self.user.email,
            "password_hash": self.user.password_hash,
            "display_name": self.user.display_name,
            "native_language": self.user.native_language,
            "target_language": self.user.target_language,
            "current_level": self.user.current_level,
            "elo_rating": self.user.elo_rating,
            "calibration_exercises_completed": self.user.calibration_exercises_completed,
            "hearts": self.user.hearts,
            "last_heart_regen_at": self.user.last_heart_regen_at,
            "gems": self.user.gems,
            "total_xp": self.user.total_xp,
            "daily_xp_earned": args[1],
            "daily_goal_xp": self.user.daily_goal_xp,
            "current_streak": args[2],
            "longest_streak": args[3],
            "last_activity_date": args[4],
            "streak_freezes": self.user.streak_freezes,
            "subscription_tier": self.user.subscription_tier,
            "preferred_session_mode": self.user.preferred_session_mode,
            "timezone": self.user.timezone,
            "created_at": self.user.created_at,
            "updated_at": self.user.updated_at,
        }


@pytest.mark.parametrize(
    "tz_name",
    ["UTC", "Europe/Moscow", "Asia/Vladivostok", "America/New_York", "America/Havana"],
)
def test_valid_iana_timezones_accepted(tz_name: str) -> None:
    assert is_valid_iana_timezone(tz_name) is True
    assert normalize_timezone(tz_name) == tz_name


@pytest.mark.parametrize(
    "bad_tz",
    ["", "   ", "Mars/Olympus", "../UTC", "UTC\\..\\Etc", "A" * 65, "Europe/Moscow\n"],
)
def test_invalid_iana_timezones_rejected(bad_tz: str) -> None:
    assert is_valid_iana_timezone(bad_tz) is False
    with pytest.raises(ValueError):
        normalize_timezone(bad_tz)


def test_normalize_timezone_defaults_none_to_utc() -> None:
    assert normalize_timezone(None) == "UTC"


def test_local_date_and_midnight_across_offsets_and_dst() -> None:
    utc_late = datetime(2026, 5, 10, 21, 30, tzinfo=UTC)
    assert resolve_user_local_date(utc_late, "UTC") == date(2026, 5, 10)
    assert resolve_user_local_date(utc_late, "Europe/Moscow") == date(2026, 5, 11)
    assert resolve_user_local_date(utc_late, "Asia/Vladivostok") == date(2026, 5, 11)
    assert next_local_midnight_utc(utc_late, "Europe/Moscow") == datetime(
        2026,
        5,
        11,
        21,
        0,
        tzinfo=UTC,
    )
    assert next_local_midnight_utc(utc_late, "Asia/Vladivostok") == datetime(
        2026,
        5,
        11,
        14,
        0,
        tzinfo=UTC,
    )

    ny_before_spring = datetime(2026, 3, 8, 2, 0, tzinfo=UTC)
    assert resolve_user_local_date(ny_before_spring, "America/New_York") == date(2026, 3, 7)
    assert next_local_midnight_utc(ny_before_spring, "America/New_York") == datetime(
        2026,
        3,
        8,
        5,
        0,
        tzinfo=UTC,
    )
    ny_after_spring = datetime(2026, 3, 8, 12, 0, tzinfo=UTC)
    assert next_local_midnight_utc(ny_after_spring, "America/New_York") == datetime(
        2026,
        3,
        9,
        4,
        0,
        tzinfo=UTC,
    )
    ny_fall_day = datetime(2026, 11, 1, 12, 0, tzinfo=UTC)
    assert next_local_midnight_utc(ny_fall_day, "America/New_York") == datetime(
        2026,
        11,
        2,
        5,
        0,
        tzinfo=UTC,
    )

    havana_spring_eve = datetime(2026, 3, 7, 20, 0, tzinfo=UTC)
    havana_midnight = next_local_midnight_utc(havana_spring_eve, "America/Havana")
    assert havana_midnight == datetime(2026, 3, 8, 5, 0, tzinfo=UTC)
    assert resolve_user_local_date(havana_midnight, "America/Havana") == date(2026, 3, 8)

    havana_fall_eve = datetime(2026, 10, 31, 20, 0, tzinfo=UTC)
    assert next_local_midnight_utc(havana_fall_eve, "America/Havana") == datetime(
        2026,
        11,
        1,
        4,
        0,
        tzinfo=UTC,
    )


def test_resolve_user_local_date_falls_back_to_utc_on_corrupted_tz() -> None:
    now = datetime(2026, 5, 10, 22, 0, tzinfo=UTC)
    assert resolve_user_local_date(now, "Invalid/Zone") == date(2026, 5, 10)
    assert next_local_midnight_utc(now, "Invalid/Zone") == datetime(2026, 5, 11, 0, 0, tzinfo=UTC)


def testeffective_daily_xp_and_profile_respect_user_timezone() -> None:
    user = _make_user(
        timezone="Europe/Moscow",
        last_activity_date=date(2026, 5, 10),
        daily_xp_earned=45,
    )
    before_moscow_midnight = datetime(2026, 5, 10, 20, 59, tzinfo=UTC)
    after_moscow_midnight = datetime(2026, 5, 10, 21, 1, tzinfo=UTC)

    assert effective_daily_xp(user, before_moscow_midnight) == 45
    assert effective_daily_xp(user, after_moscow_midnight) == 0

    profile = build_user_profile(user, ["travel"], now_utc=after_moscow_midnight)
    assert profile.timezone == "Europe/Moscow"
    assert profile.daily_xp_earned == 0

    balance = build_economy_balance(user, now_utc=before_moscow_midnight)
    assert balance.daily_xp_earned == 45


@pytest.mark.asyncio
async def test_record_daily_activity_uses_user_local_date_and_freeze() -> None:
    user = _make_user(
        timezone="Europe/Moscow",
        last_activity_date=date(2026, 5, 10),
        daily_xp_earned=35,
        current_streak=4,
        longest_streak=4,
        streak_freezes=1,
    )
    conn = _FakeConn(user=user)
    mutation_key: UUID = uuid7()
    await record_daily_activity_and_streak(
        cast("DbConnection", conn),
        user=user,
        xp_earned=20,
        mutation_key=mutation_key,
        reference_entity_type="lesson_session",
        reference_entity_id=None,
        now=datetime(2026, 5, 10, 21, 5, tzinfo=UTC),
    )
    streak_call = conn.calls[-1]
    assert streak_call.args[1] == 20
    assert streak_call.args[2] == 5
    assert streak_call.args[3] == 5
    assert streak_call.args[4] == date(2026, 5, 11)

    gap_user = _make_user(
        timezone="Asia/Vladivostok",
        last_activity_date=date(2026, 5, 9),
        daily_xp_earned=30,
        current_streak=6,
        longest_streak=6,
        streak_freezes=1,
    )
    gap_conn = _FakeConn(user=gap_user)
    await record_daily_activity_and_streak(
        cast("DbConnection", gap_conn),
        user=gap_user,
        xp_earned=15,
        mutation_key=uuid7(),
        reference_entity_type="lesson_session",
        reference_entity_id=None,
        now=datetime(2026, 5, 10, 14, 1, tzinfo=UTC),
    )
    assert any("INSERT INTO economy_ledger" in call.query for call in gap_conn.calls)
    assert gap_conn.calls[-1].args[2] == 7
    assert gap_conn.calls[-1].args[4] == date(2026, 5, 11)


@pytest.mark.asyncio
async def test_ensure_default_quests_expires_at_user_local_midnight() -> None:
    user = _make_user(timezone="Asia/Vladivostok")
    conn = _FakeConn(user=user)
    now = datetime(2026, 5, 10, 13, 30, tzinfo=UTC)
    quests = await economy_repo.ensure_default_quests(
        cast("DbConnection", conn),
        user_id=user.id,
        now=now,
        timezone="Asia/Vladivostok",
    )
    assert len(quests) == 4
    expected_expiry = datetime(2026, 5, 10, 14, 0, tzinfo=UTC)
    assert all(q.expires_at == expected_expiry for q in quests)


def test_auth_schemas_and_servicevalidate_timezone() -> None:
    sample_secret = secrets.token_urlsafe(12)
    req = RegisterRequest(
        email="tz@example.com",
        password=sample_secret,
        display_name="Alice",
        device_fingerprint="device-1234",
        timezone="Europe/Moscow",
    )
    assert req.timezone == "Europe/Moscow"

    default_req = RegisterRequest(
        email="tz@example.com",
        password=sample_secret,
        display_name="Alice",
        device_fingerprint="device-1234",
    )
    assert default_req.timezone == "UTC"

    with pytest.raises(ValidationError):
        RegisterRequest(
            email="tz@example.com",
            password=sample_secret,
            display_name="Alice",
            device_fingerprint="device-1234",
            timezone="Mars/Olympus",
        )

    with pytest.raises(ValidationError):
        UpdateProfileRequest(timezone="Invalid/Zone")

    with pytest.raises(CatalogException) as exc_info:
        validate_timezone("Mars/Olympus")
    assert exc_info.value.code == "VALIDATION_ERROR"
