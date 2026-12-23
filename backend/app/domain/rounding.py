import math
from datetime import UTC, datetime


def round_half_away(x: float) -> int:
    if x >= 0.0:
        return math.floor(x + 0.5)
    return math.ceil(x - 0.5)


def clamp_int(val: int, lo: int, hi: int) -> int:
    if val < lo:
        return lo
    if val > hi:
        return hi
    return val


def clamp_float(val: float, lo: float, hi: float) -> float:
    if val < lo:
        return lo
    if val > hi:
        return hi
    return val


def ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=UTC)
    return dt.astimezone(UTC)


def delta_ms_trunc(a: datetime, b: datetime) -> int:
    delta = ensure_utc(a) - ensure_utc(b)
    total_us = delta.days * 86_400_000_000 + delta.seconds * 1_000_000 + delta.microseconds
    if total_us >= 0:
        return total_us // 1000
    return -((-total_us) // 1000)
