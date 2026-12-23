from dataclasses import dataclass
from datetime import datetime, timedelta

from app.domain.rounding import delta_ms_trunc, ensure_utc


class ControllableVirtualClock:
    def __init__(self, initial_utc: datetime, initial_monotonic_ms: int = 0) -> None:
        self._utc = ensure_utc(initial_utc)
        self._monotonic_ms = initial_monotonic_ms

    def now_utc(self) -> datetime:
        return self._utc

    def monotonic_milliseconds(self) -> int:
        return self._monotonic_ms

    def advance(self, duration: timedelta) -> None:
        self._utc = self._utc + duration
        total_us = (
            duration.days * 86_400_000_000 + duration.seconds * 1_000_000 + duration.microseconds
        )
        ms = total_us // 1000 if total_us >= 0 else -((-total_us) // 1000)
        self._monotonic_ms += ms

    def advance_by_milliseconds(self, ms: int) -> None:
        self._utc = self._utc + timedelta(milliseconds=ms)
        self._monotonic_ms += ms

    def reset_to(self, *, utc: datetime | None = None, monotonic_ms: int | None = None) -> None:
        if utc is not None:
            self._utc = ensure_utc(utc)
        if monotonic_ms is not None:
            self._monotonic_ms = monotonic_ms


@dataclass(frozen=True)
class TrustedTimeSnapshot:
    trusted_utc: datetime
    is_clock_tampered: bool
    detected_drift_ms: int

    @property
    def detected_drift_seconds(self) -> float:
        return self.detected_drift_ms / 1000.0


class AntiCheatTimeValidator:
    def __init__(
        self,
        *,
        initial_server_utc: datetime | None = None,
        initial_monotonic_ms: int | None = None,
        drift_tolerance_seconds: int = 120,
    ) -> None:
        self._server_sync_utc = (
            ensure_utc(initial_server_utc) if initial_server_utc is not None else None
        )
        self._sync_monotonic_ms = initial_monotonic_ms
        self.drift_tolerance_ms = drift_tolerance_seconds * 1000

    @property
    def is_synchronized(self) -> bool:
        return self._server_sync_utc is not None and self._sync_monotonic_ms is not None

    def sync_with_server(self, server_utc: datetime, current_monotonic_ms: int) -> None:
        self._server_sync_utc = ensure_utc(server_utc)
        self._sync_monotonic_ms = current_monotonic_ms

    def evaluate_time(
        self,
        sys_time_utc: datetime,
        current_monotonic_ms: int,
    ) -> TrustedTimeSnapshot:
        sys_utc = ensure_utc(sys_time_utc)
        if (
            self._server_sync_utc is None
            or self._sync_monotonic_ms is None
            or current_monotonic_ms < self._sync_monotonic_ms
        ):
            return TrustedTimeSnapshot(
                trusted_utc=sys_utc,
                is_clock_tampered=False,
                detected_drift_ms=0,
            )

        elapsed_mono_ms = current_monotonic_ms - self._sync_monotonic_ms
        monotonic_time = self._server_sync_utc + timedelta(milliseconds=elapsed_mono_ms)
        drift_ms = delta_ms_trunc(sys_utc, monotonic_time)
        is_tampered = drift_ms > self.drift_tolerance_ms
        trusted_utc = sys_utc if sys_utc < monotonic_time else monotonic_time
        return TrustedTimeSnapshot(
            trusted_utc=trusted_utc,
            is_clock_tampered=is_tampered,
            detected_drift_ms=drift_ms,
        )

    def get_trusted_time(self, clock: ControllableVirtualClock) -> TrustedTimeSnapshot:
        return self.evaluate_time(clock.now_utc(), clock.monotonic_milliseconds())
