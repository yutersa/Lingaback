from collections.abc import Sequence
from dataclasses import dataclass
from datetime import datetime, timedelta

from app.domain.models import (
    CefrLevel,
    LeaderboardEntry,
    LeagueDomainModel,
    LeagueTier,
    LeagueZone,
    LocalDate,
    QuestActionType,
    QuestDomainModel,
    SubscriptionTier,
    UserDomainModel,
)
from app.domain.rounding import clamp_int, delta_ms_trunc, ensure_utc


class XpCalculator:
    k_base_xp = 10
    k_lesson_completion_bonus = 25
    k_speed_threshold_seconds = 10
    k_speed_bonus = 3
    k_hint_penalty = 5
    k_min_correct_with_hint_xp = 5

    def calculate_exercise_xp(
        self,
        *,
        is_correct: bool,
        level: CefrLevel,
        combo_streak: int = 0,
        response_seconds: float = 0.0,
        used_hint: bool = False,
    ) -> int:
        if not is_correct:
            return 0
        difficulty_bonus = 2 * level.difficulty_tier
        if combo_streak >= 7:
            streak_bonus = 5
        elif combo_streak >= 3:
            streak_bonus = 2
        else:
            streak_bonus = 0
        is_fast = 0.0 < response_seconds < self.k_speed_threshold_seconds
        speed_bonus = self.k_speed_bonus if is_fast else 0
        total = self.k_base_xp + difficulty_bonus + streak_bonus + speed_bonus
        if used_hint:
            total = max(self.k_min_correct_with_hint_xp, total - self.k_hint_penalty)
        return total

    def calculate_lesson_completion_xp(
        self,
        *,
        exercises_count: int,
        correct_count: int,
        accumulated_exercise_xp: int,
    ) -> int:
        if correct_count == 0:
            return 0
        return accumulated_exercise_xp + self.k_lesson_completion_bonus


class HeartRegenEngine:
    def __init__(
        self,
        *,
        max_hearts: int = 5,
        regen_interval: timedelta = timedelta(hours=4),
    ) -> None:
        self.max_hearts = max_hearts
        self.regen_interval = regen_interval

    def evaluate_heart_regeneration(
        self,
        user: UserDomainModel,
        trusted_now_utc: datetime,
    ) -> UserDomainModel:
        now_utc = ensure_utc(trusted_now_utc)
        if user.is_premium:
            return user.copy_with(hearts=self.max_hearts, clear_last_heart_regen_time_utc=True)
        if user.hearts >= self.max_hearts:
            if user.last_heart_regen_time_utc is not None:
                return user.copy_with(clear_last_heart_regen_time_utc=True)
            return user
        if user.last_heart_regen_time_utc is None:
            return user.copy_with(last_heart_regen_time_utc=now_utc)

        diff_ms = delta_ms_trunc(now_utc, user.last_heart_regen_time_utc)
        if diff_ms <= 0:
            return user
        interval_ms = int(self.regen_interval.total_seconds() * 1000)
        hearts_gained = diff_ms // interval_ms
        if hearts_gained <= 0:
            return user
        new_hearts = min(self.max_hearts, user.hearts + hearts_gained)
        if new_hearts >= self.max_hearts:
            return user.copy_with(hearts=self.max_hearts, clear_last_heart_regen_time_utc=True)
        elapsed_regen = timedelta(milliseconds=hearts_gained * interval_ms)
        new_last_regen = user.last_heart_regen_time_utc + elapsed_regen
        return user.copy_with(hearts=new_hearts, last_heart_regen_time_utc=new_last_regen)

    def consume_heart(self, user: UserDomainModel, trusted_now_utc: datetime) -> UserDomainModel:
        if user.is_premium or user.hearts <= 0:
            return user
        now_utc = ensure_utc(trusted_now_utc)
        new_hearts = user.hearts - 1
        new_last_regen = (
            now_utc
            if user.hearts == self.max_hearts
            else (user.last_heart_regen_time_utc or now_utc)
        )
        return user.copy_with(hearts=new_hearts, last_heart_regen_time_utc=new_last_regen)

    def award_practice_heart(self, user: UserDomainModel) -> UserDomainModel:
        if user.is_premium:
            return user
        new_hearts = min(self.max_hearts, user.hearts + 1)
        return user.copy_with(
            hearts=new_hearts,
            clear_last_heart_regen_time_utc=(new_hearts >= self.max_hearts),
        )


class ShopEconomyEngine:
    k_heart_refill_cost_gems = 100
    k_streak_freeze_cost_gems = 200
    k_max_streak_freezes = 2

    def can_purchase_heart_refill(self, user: UserDomainModel) -> bool:
        return (
            (not user.is_premium)
            and (user.hearts < 5)
            and (user.gems >= self.k_heart_refill_cost_gems)
        )

    def purchase_heart_refill(
        self,
        user: UserDomainModel,
        trusted_now_utc: datetime,
    ) -> UserDomainModel | None:
        if not self.can_purchase_heart_refill(user):
            return None
        return user.copy_with(
            gems=user.gems - self.k_heart_refill_cost_gems,
            hearts=5,
            clear_last_heart_regen_time_utc=True,
        )

    def can_purchase_streak_freeze(self, user: UserDomainModel) -> bool:
        return (user.streak_freezes < self.k_max_streak_freezes) and (
            user.gems >= self.k_streak_freeze_cost_gems
        )

    def purchase_streak_freeze(self, user: UserDomainModel) -> UserDomainModel | None:
        if not self.can_purchase_streak_freeze(user):
            return None
        return user.copy_with(
            gems=user.gems - self.k_streak_freeze_cost_gems,
            streak_freezes=user.streak_freezes + 1,
        )

    def grant_monthly_pro_freeze_if_eligible(
        self,
        user: UserDomainModel,
        today: LocalDate,
    ) -> UserDomainModel:
        if user.subscription_tier != SubscriptionTier.premium:
            return user
        if user.streak_freezes >= self.k_max_streak_freezes:
            return user
        month_key = f"{today.year}-{today.month:02d}"
        if user.last_pro_freeze_granted_month == month_key:
            return user
        return user.copy_with(
            streak_freezes=user.streak_freezes + 1,
            last_pro_freeze_granted_month=month_key,
        )


@dataclass(frozen=True)
class StreakEvaluationResult:
    updated_user: UserDomainModel
    is_streak_preserved_by_freeze: bool
    freezes_used: int
    is_streak_broken: bool
    previous_streak: int
    new_streak: int


class StreakEvaluator:
    def evaluate_on_lesson_complete(
        self,
        *,
        user: UserDomainModel,
        lesson_date: LocalDate,
    ) -> StreakEvaluationResult:
        if user.last_played_date is None:
            updated = user.copy_with(
                current_streak=1,
                longest_streak=max(user.longest_streak, 1),
                last_played_date=lesson_date,
            )
            return StreakEvaluationResult(
                updated_user=updated,
                is_streak_preserved_by_freeze=False,
                freezes_used=0,
                is_streak_broken=False,
                previous_streak=0,
                new_streak=1,
            )

        days_diff = lesson_date.difference_in_days(user.last_played_date)
        if days_diff <= 0:
            return StreakEvaluationResult(
                updated_user=user,
                is_streak_preserved_by_freeze=False,
                freezes_used=0,
                is_streak_broken=False,
                previous_streak=user.current_streak,
                new_streak=user.current_streak,
            )

        if days_diff == 1:
            next_streak = user.current_streak + 1
            updated = user.copy_with(
                current_streak=next_streak,
                longest_streak=max(user.longest_streak, next_streak),
                last_played_date=lesson_date,
            )
            return StreakEvaluationResult(
                updated_user=updated,
                is_streak_preserved_by_freeze=False,
                freezes_used=0,
                is_streak_broken=False,
                previous_streak=user.current_streak,
                new_streak=next_streak,
            )

        missed_days = days_diff - 1
        if user.streak_freezes >= missed_days:
            next_streak = user.current_streak + 1
            remaining_freezes = user.streak_freezes - missed_days
            updated = user.copy_with(
                current_streak=next_streak,
                longest_streak=max(user.longest_streak, next_streak),
                streak_freezes=remaining_freezes,
                last_played_date=lesson_date,
            )
            return StreakEvaluationResult(
                updated_user=updated,
                is_streak_preserved_by_freeze=True,
                freezes_used=missed_days,
                is_streak_broken=False,
                previous_streak=user.current_streak,
                new_streak=next_streak,
            )

        updated = user.copy_with(
            current_streak=1,
            longest_streak=max(user.longest_streak, 1),
            last_played_date=lesson_date,
        )
        return StreakEvaluationResult(
            updated_user=updated,
            is_streak_preserved_by_freeze=False,
            freezes_used=0,
            is_streak_broken=True,
            previous_streak=user.current_streak,
            new_streak=1,
        )


@dataclass(frozen=True)
class QuestClaimResult:
    user: UserDomainModel
    quest: QuestDomainModel
    reward_gems: int
    was_claimed: bool


class QuestProgressTracker:
    def update_quest_progress(
        self,
        *,
        quest: QuestDomainModel,
        action: QuestActionType,
        amount: int,
    ) -> QuestDomainModel:
        if quest.action_type != action or amount <= 0:
            return quest
        new_amount = clamp_int(quest.current_amount + amount, 0, quest.target_amount)
        return quest.copy_with(current_amount=new_amount)

    def update_all_quests_progress(
        self,
        *,
        quests: Sequence[QuestDomainModel],
        action: QuestActionType,
        amount: int,
    ) -> list[QuestDomainModel]:
        return [self.update_quest_progress(quest=q, action=action, amount=amount) for q in quests]

    def claim_quest_reward(
        self,
        *,
        user: UserDomainModel,
        quest: QuestDomainModel,
    ) -> QuestClaimResult:
        if not quest.can_claim_reward:
            return QuestClaimResult(user=user, quest=quest, reward_gems=0, was_claimed=False)
        updated_user = user.copy_with(gems=user.gems + quest.reward_gems)
        updated_quest = quest.copy_with(is_claimed=True)
        return QuestClaimResult(
            user=updated_user,
            quest=updated_quest,
            reward_gems=quest.reward_gems,
            was_claimed=True,
        )


@dataclass(frozen=True)
class LeagueResolutionResult:
    ranked_entries: list[LeaderboardEntry]
    promoted_user_ids: list[str]
    relegated_user_ids: list[str]
    safe_user_ids: list[str]


class LeagueLeaderboardCalculator:
    k_promotion_cutoff = 7
    k_safe_cutoff = 25
    k_max_participants = 30

    def rank_participants(
        self,
        entries: Sequence[LeaderboardEntry],
        *,
        promotion_xp_threshold: int = 0,
    ) -> list[LeaderboardEntry]:
        sorted_entries = sorted(
            entries,
            key=lambda e: (-e.weekly_xp, -e.elo_rating, ensure_utc(e.last_activity_utc)),
        )
        ranked: list[LeaderboardEntry] = []
        for idx, entry in enumerate(sorted_entries):
            rank = idx + 1
            meets_promotion = promotion_xp_threshold <= 0 or (
                entry.weekly_xp >= promotion_xp_threshold and entry.weekly_xp > 0
            )
            if rank <= self.k_promotion_cutoff and meets_promotion:
                zone = LeagueZone.promotion
            elif rank <= self.k_safe_cutoff:
                zone = LeagueZone.safe
            else:
                zone = LeagueZone.relegation
            ranked.append(entry.copy_with(rank=rank, zone=zone))
        return ranked

    def resolve_weekly_league(
        self,
        *,
        league: LeagueDomainModel,
        promotion_xp_threshold: int = 0,
    ) -> LeagueResolutionResult:
        ranked = self.rank_participants(
            league.participants,
            promotion_xp_threshold=promotion_xp_threshold,
        )
        promoted: list[str] = []
        safe: list[str] = []
        relegated: list[str] = []
        for entry in ranked:
            if entry.zone == LeagueZone.promotion:
                promoted.append(entry.user_id)
            elif entry.zone == LeagueZone.safe:
                safe.append(entry.user_id)
            else:
                relegated.append(entry.user_id)
        return LeagueResolutionResult(
            ranked_entries=ranked,
            promoted_user_ids=promoted,
            relegated_user_ids=relegated,
            safe_user_ids=safe,
        )

    def compute_next_tier_for_user(
        self,
        *,
        current_tier: LeagueTier,
        zone: LeagueZone,
    ) -> LeagueTier:
        if zone == LeagueZone.promotion:
            return current_tier.next_tier or current_tier
        if zone == LeagueZone.relegation:
            return current_tier.previous_tier or current_tier
        return current_tier
