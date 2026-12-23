from datetime import UTC, date, datetime, timedelta
from typing import Final
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError, available_timezones

from app.domain.rounding import ensure_utc

MAX_TIMEZONE_LENGTH: Final[int] = 64
_VALID_TIMEZONES: Final[frozenset[str]] = frozenset(available_timezones() | {"UTC"})


def is_valid_iana_timezone(value: str) -> bool:
    if not value or len(value) > MAX_TIMEZONE_LENGTH:
        return False
    if value != value.strip() or ".." in value or "\\" in value:
        return False
    if value not in _VALID_TIMEZONES:
        return False
    try:
        ZoneInfo(value)
    except ZoneInfoNotFoundError, ValueError:
        return False
    return True


def normalize_timezone(value: str | None) -> str:
    if value is None:
        return "UTC"
    if not is_valid_iana_timezone(value):
        raise ValueError(f"Invalid IANA timezone: {value!r}")
    return value


def _safe_zone(tz_name: str) -> ZoneInfo:
    if is_valid_iana_timezone(tz_name):
        return ZoneInfo(tz_name)
    return ZoneInfo("UTC")


def resolve_user_local_date(now_utc: datetime, tz_name: str) -> date:
    return ensure_utc(now_utc).astimezone(_safe_zone(tz_name)).date()


def next_local_midnight_utc(now_utc: datetime, tz_name: str) -> datetime:
    utc_now = ensure_utc(now_utc)
    tz = _safe_zone(tz_name)
    local_now = utc_now.astimezone(tz)
    next_day = local_now.date() + timedelta(days=1)
    naive_midnight = datetime(next_day.year, next_day.month, next_day.day, 0, 0, 0)
    candidate_utc = naive_midnight.replace(tzinfo=tz, fold=0).astimezone(UTC)
    if candidate_utc > utc_now and candidate_utc.astimezone(tz).date() >= next_day:
        return candidate_utc
    alt_utc = naive_midnight.replace(tzinfo=tz, fold=1).astimezone(UTC)
    if alt_utc > utc_now and alt_utc.astimezone(tz).date() >= next_day:
        return alt_utc
    cursor = max(utc_now, candidate_utc)
    step = timedelta(minutes=1)
    for _ in range(1440):
        cursor = cursor + step
        if cursor.astimezone(tz).date() >= next_day:
            return cursor.replace(second=0, microsecond=0)
    return (utc_now + timedelta(days=1)).replace(hour=0, minute=0, second=0, microsecond=0)
