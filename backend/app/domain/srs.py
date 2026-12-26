import math
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import datetime, timedelta
from enum import StrEnum

from app.domain.models import VocabItemDomainModel
from app.domain.rounding import (
    clamp_float,
    clamp_int,
    delta_ms_trunc,
    ensure_utc,
    round_half_away,
)

K_FSRS6_DEFAULT_WEIGHTS: tuple[float, ...] = (
    0.212,
    1.2931,
    2.3065,
    8.2956,
    6.4133,
    0.8334,
    3.0194,
    0.001,
    1.8722,
    0.1666,
    0.796,
    1.4835,
    0.0614,
    0.2629,
    1.6483,
    0.6014,
    1.8729,
    0.5425,
    0.0912,
    0.0658,
    0.1542,
)


class LeechDetector:
    k_leech_threshold = 5

    @staticmethod
    def is_leech(consecutive_failures: int) -> bool:
        return consecutive_failures >= LeechDetector.k_leech_threshold

    @staticmethod
    def should_trigger_mnemonic_micro_exercise(item: VocabItemDomainModel) -> bool:
        return item.is_leech or item.consecutive_failures >= LeechDetector.k_leech_threshold

    def check_is_leech(self, consecutive_failures: int) -> bool:
        return self.is_leech(consecutive_failures)

    def check_needs_mnemonic(self, item: VocabItemDomainModel) -> bool:
        return self.should_trigger_mnemonic_micro_exercise(item)


@dataclass(frozen=True)
class GradedRecallResult:
    q: int
    grade: int
    description: str


class ObjectiveQualityGrader:
    def grade_recall(
        self,
        *,
        is_correct: bool,
        normative_seconds: float,
        actual_response_seconds: float,
        used_hint: bool = False,
        has_minor_typos: bool = False,
        is_silent_or_noise: bool = False,
    ) -> GradedRecallResult:
        if not is_correct:
            if is_silent_or_noise:
                return GradedRecallResult(
                    q=0,
                    grade=1,
                    description="Полный провал или тишина",
                )
            if used_hint:
                return GradedRecallResult(
                    q=2,
                    grade=1,
                    description="Неверный ответ даже \u0441 подсказкой",
                )
            return GradedRecallResult(
                q=1,
                grade=1,
                description="Неверный ответ; узнавание после показа эталона",
            )

        if used_hint or has_minor_typos:
            return GradedRecallResult(
                q=3,
                grade=2,
                description="Верный ответ \u0441 подсказкой или мелкой опечаткой",
            )
        if actual_response_seconds <= normative_seconds:
            return GradedRecallResult(
                q=5,
                grade=4,
                description="Безупречное быстрое воспроизведение",
            )
        return GradedRecallResult(
            q=4,
            grade=3,
            description="Верный ответ после задержки",
        )


class SrsEngineMode(StrEnum):
    sm2 = "sm2"
    fsrs6 = "fsrs6"


class Sm2FsrsHybridEngine:
    def __init__(
        self,
        *,
        mode: SrsEngineMode = SrsEngineMode.fsrs6,
        fsrs_weights: Sequence[float] = K_FSRS6_DEFAULT_WEIGHTS,
        target_retention: float = 0.90,
        enable_overdue_bonus: bool = False,
    ) -> None:
        self.mode = mode
        self.fsrs_weights = tuple(fsrs_weights)
        self.target_retention = target_retention
        self.enable_overdue_bonus = enable_overdue_bonus

    @property
    def w20(self) -> float:
        return self.fsrs_weights[20]

    @property
    def factor_w20(self) -> float:
        return (0.9 ** (-1.0 / self.w20)) - 1.0

    def calculate_retention(self, elapsed_days: float, stability: float) -> float:
        if stability <= 0.0:
            return 0.0
        if elapsed_days <= 0.0:
            return 1.0
        inner = 1.0 + self.factor_w20 * (elapsed_days / stability)
        return inner ** (-self.w20)

    def calculate_urgency(self, elapsed_days: float, stability: float) -> float:
        return clamp_float(1.0 - self.calculate_retention(elapsed_days, stability), 0.0, 1.0)

    def calculate_optimal_interval(
        self,
        stability: float,
        requested_retention: float | None = None,
    ) -> int:
        r_req = self.target_retention if requested_retention is None else requested_retention
        if stability <= 0.0:
            return 1
        power_term = (r_req ** (-1.0 / self.w20)) - 1.0
        raw = (stability / self.factor_w20) * power_term
        if math.isnan(raw) or raw <= 1.0:
            return 1
        if math.isinf(raw) or raw >= 36500.0:
            return 36500
        return clamp_int(round_half_away(raw), 1, 36500)

    @staticmethod
    def _elapsed_days(item: VocabItemDomainModel, rev_utc: datetime) -> float:
        if item.last_reviewed_at_utc is None:
            return 0.0
        diff_ms = delta_ms_trunc(rev_utc, item.last_reviewed_at_utc)
        return max(0.0, diff_ms / 86_400_000.0)

    def _next_fsrs6_difficulty(self, item: VocabItemDomainModel, g_clamped: int) -> float:
        w = self.fsrs_weights
        d0_of_4 = clamp_float(w[4] - math.exp(w[5] * 3.0) + 1.0, 1.0, 10.0)
        delta_d = -w[6] * (g_clamped - 3.0)
        d_temp = item.difficulty_fsrs + delta_d * ((10.0 - item.difficulty_fsrs) / 9.0)
        return clamp_float(w[7] * d0_of_4 + (1.0 - w[7]) * d_temp, 1.0, 10.0)

    def _next_fsrs6_stability(
        self,
        item: VocabItemDomainModel,
        g_clamped: int,
        elapsed_days: float,
    ) -> float:
        w = self.fsrs_weights
        if elapsed_days < 1.0:
            return (
                item.stability
                * math.exp(w[17] * (g_clamped - 3.0 + w[18]))
                * (item.stability ** (-w[19]))
            )
        r = self.calculate_retention(elapsed_days, item.stability)
        if g_clamped >= 2:
            hard_penalty = w[15] if g_clamped == 2 else 1.0
            easy_bonus = w[16] if g_clamped == 4 else 1.0
            s_power = item.stability ** (-w[9])
            exp_term = math.exp(w[10] * (1.0 - r)) - 1.0
            return item.stability * (
                1.0
                + math.exp(w[8])
                * (11.0 - item.difficulty_fsrs)
                * s_power
                * exp_term
                * hard_penalty
                * easy_bonus
            )
        d_power = item.difficulty_fsrs ** (-w[12])
        s_plus_one_power = ((item.stability + 1.0) ** w[13]) - 1.0
        exp_term = math.exp(w[14] * (1.0 - r))
        raw_sf = w[11] * d_power * s_plus_one_power * exp_term
        return min(item.stability, raw_sf)

    def schedule_fsrs6(
        self,
        *,
        item: VocabItemDomainModel,
        grade: int,
        review_time_utc: datetime,
    ) -> VocabItemDomainModel:
        rev_utc = ensure_utc(review_time_utc)
        g_clamped = clamp_int(grade, 1, 4)
        w = self.fsrs_weights
        is_first_review = item.last_reviewed_at_utc is None
        elapsed_days = self._elapsed_days(item, rev_utc)

        if is_first_review:
            new_stability = w[g_clamped - 1]
            new_difficulty = clamp_float(
                w[4] - math.exp(w[5] * (g_clamped - 1.0)) + 1.0,
                1.0,
                10.0,
            )
            new_consecutive_failures = 1 if g_clamped == 1 else 0
            new_lapse_count = 1 if g_clamped == 1 else 0
        else:
            new_difficulty = self._next_fsrs6_difficulty(item, g_clamped)
            new_stability = self._next_fsrs6_stability(item, g_clamped, elapsed_days)
            if g_clamped == 1:
                new_consecutive_failures = item.consecutive_failures + 1
                new_lapse_count = item.lapse_count + 1
            else:
                new_consecutive_failures = 0
                new_lapse_count = item.lapse_count

        new_stability = clamp_float(new_stability, 0.01, 36500.0)
        new_interval = self.calculate_optimal_interval(new_stability)
        becomes_leech = LeechDetector.is_leech(new_consecutive_failures)
        return item.copy_with(
            repetition=0 if g_clamped == 1 else item.repetition + 1,
            interval=new_interval,
            stability=new_stability,
            difficulty_fsrs=new_difficulty,
            consecutive_failures=new_consecutive_failures,
            lapse_count=new_lapse_count,
            is_leech=becomes_leech or item.is_leech,
            last_reviewed_at_utc=rev_utc,
            next_review_date_utc=rev_utc + timedelta(days=new_interval),
        )

    def schedule_sm2(
        self,
        *,
        item: VocabItemDomainModel,
        q: int,
        review_time_utc: datetime,
    ) -> VocabItemDomainModel:
        rev_utc = ensure_utc(review_time_utc)
        q_clamped = clamp_int(q, 0, 5)
        elapsed_days = self._elapsed_days(item, rev_utc)

        ef_delta = 0.1 - (5 - q_clamped) * (0.08 + (5 - q_clamped) * 0.02)
        new_ef = clamp_float(item.easiness_factor + ef_delta, 1.3, 10.0)
        new_is_leech = item.is_leech

        if q_clamped >= 3:
            if item.repetition == 0:
                new_repetition = 1
                new_interval = 1
            elif item.repetition == 1:
                new_repetition = 2
                new_interval = 6
            else:
                new_repetition = item.repetition + 1
                if not self.enable_overdue_bonus:
                    new_interval = round_half_away(item.interval * new_ef)
                else:
                    overdue_bonus = max(0.0, (elapsed_days - item.interval) / 2.0)
                    new_interval = round_half_away((item.interval + overdue_bonus) * new_ef)
            new_consecutive_failures = 0
            new_lapse_count = item.lapse_count
        else:
            new_repetition = 0
            new_interval = 0
            new_lapse_count = item.lapse_count + 1
            new_consecutive_failures = item.consecutive_failures + 1
            if new_consecutive_failures >= LeechDetector.k_leech_threshold:
                new_is_leech = True
                new_ef = 1.3

        new_interval = clamp_int(new_interval, 0, 36500)

        return item.copy_with(
            repetition=new_repetition,
            interval=new_interval,
            easiness_factor=new_ef,
            lapse_count=new_lapse_count,
            consecutive_failures=new_consecutive_failures,
            is_leech=new_is_leech,
            last_reviewed_at_utc=rev_utc,
            next_review_date_utc=rev_utc + timedelta(days=new_interval),
        )

    def schedule_review(
        self,
        *,
        item: VocabItemDomainModel,
        rating: int,
        review_time_utc: datetime,
    ) -> VocabItemDomainModel:
        if self.mode == SrsEngineMode.fsrs6:
            fsrs_grade = clamp_int(rating, 1, 4)
            return self.schedule_fsrs6(
                item=item,
                grade=fsrs_grade,
                review_time_utc=review_time_utc,
            )
        q = {4: 5, 3: 4, 2: 3, 1: 1}.get(rating, rating)
        return self.schedule_sm2(item=item, q=q, review_time_utc=review_time_utc)
