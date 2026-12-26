from collections.abc import Iterable, Mapping, Sequence
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta
from enum import StrEnum

from app.domain.rounding import clamp_float, clamp_int, ensure_utc


class _Sentinel:
    pass


_UNSET = _Sentinel()


def _pick[T](val: T | _Sentinel, default: T) -> T:
    return default if isinstance(val, _Sentinel) else val


def _pick_tuple[T](val: Iterable[T] | _Sentinel, default: tuple[T, ...]) -> tuple[T, ...]:
    return default if isinstance(val, _Sentinel) else tuple(val)


def _pick_utc(val: datetime | _Sentinel | None, default: datetime | None) -> datetime | None:
    if isinstance(val, _Sentinel):
        return default
    return ensure_utc(val) if val is not None else None


class CefrLevel(StrEnum):
    a1 = "a1"
    a2 = "a2"
    b1 = "b1"
    b2 = "b2"
    c1 = "c1"
    c2 = "c2"

    @property
    def min_elo(self) -> int:
        return _CEFR_META[self][0]

    @property
    def max_elo_exclusive(self) -> int:
        return _CEFR_META[self][1]

    @property
    def base_prior_elo(self) -> int:
        return _CEFR_META[self][2]

    @property
    def difficulty_tier(self) -> int:
        return _CEFR_META[self][3]

    @property
    def label(self) -> str:
        return self.value.upper()

    @classmethod
    def from_elo(cls, elo: int) -> CefrLevel:
        clamped = clamp_int(elo, 100, 3000)
        for level in cls:
            if level.min_elo <= clamped < level.max_elo_exclusive:
                return level
        return cls.c2


_CEFR_META: dict[CefrLevel, tuple[int, int, int, int]] = {
    CefrLevel.a1: (100, 1100, 950, 0),
    CefrLevel.a2: (1100, 1300, 1200, 1),
    CefrLevel.b1: (1300, 1500, 1400, 2),
    CefrLevel.b2: (1500, 1700, 1600, 3),
    CefrLevel.c1: (1700, 2000, 1850, 4),
    CefrLevel.c2: (2000, 3001, 2150, 5),
}


class ExerciseType(StrEnum):
    matching_pairs = "matchingPairs"
    multiple_choice = "multipleChoice"
    word_order = "wordOrder"
    fill_blank = "fillBlank"
    listening = "listening"
    translation = "translation"
    speaking = "speaking"

    @property
    def cognitive_elo_offset(self) -> int:
        return _EXERCISE_META[self][0]

    @property
    def normative_seconds(self) -> float:
        return _EXERCISE_META[self][1]

    @property
    def guessing_probability(self) -> float:
        return _EXERCISE_META[self][2]


_EXERCISE_META: dict[ExerciseType, tuple[int, float, float]] = {
    ExerciseType.matching_pairs: (-60, 18.0, 0.15),
    ExerciseType.multiple_choice: (-40, 10.0, 0.25),
    ExerciseType.word_order: (-10, 15.0, 0.05),
    ExerciseType.fill_blank: (10, 12.0, 0.02),
    ExerciseType.listening: (30, 15.0, 0.05),
    ExerciseType.translation: (50, 22.0, 0.0),
    ExerciseType.speaking: (70, 14.0, 0.0),
}


class SubscriptionTier(StrEnum):
    free = "free"
    basic = "basic"
    premium = "premium"


class LeagueTier(StrEnum):
    bronze = "bronze"
    silver = "silver"
    gold = "gold"
    sapphire = "sapphire"
    ruby = "ruby"
    emerald = "emerald"
    amethyst = "amethyst"
    pearl = "pearl"
    obsidian = "obsidian"
    diamond = "diamond"

    @property
    def order_index(self) -> int:
        return _LEAGUE_META[self][0]

    @property
    def promotion_reward_gems(self) -> int:
        return _LEAGUE_META[self][1]

    @property
    def next_tier(self) -> LeagueTier | None:
        target_idx = self.order_index + 1
        for tier in LeagueTier:
            if tier.order_index == target_idx:
                return tier
        return None

    @property
    def previous_tier(self) -> LeagueTier | None:
        target_idx = self.order_index - 1
        for tier in LeagueTier:
            if tier.order_index == target_idx:
                return tier
        return None


_LEAGUE_META: dict[LeagueTier, tuple[int, int]] = {
    LeagueTier.bronze: (0, 25),
    LeagueTier.silver: (1, 40),
    LeagueTier.gold: (2, 60),
    LeagueTier.sapphire: (3, 80),
    LeagueTier.ruby: (4, 100),
    LeagueTier.emerald: (5, 110),
    LeagueTier.amethyst: (6, 120),
    LeagueTier.pearl: (7, 130),
    LeagueTier.obsidian: (8, 140),
    LeagueTier.diamond: (9, 150),
}


class UserSessionMode(StrEnum):
    micro_lesson = "micro_lesson"
    auto = "auto"
    long_reading = "long_reading"


class PresetSessionMode(StrEnum):
    micro_lesson = "micro_lesson"
    interest_preset = "interest_preset"
    long_reading = "long_reading"


class SessionModeAdvisor:
    @staticmethod
    def should_recommend_long_reading(
        *,
        level: CefrLevel,
        preferred_mode: UserSessionMode,
    ) -> bool:
        if preferred_mode == UserSessionMode.long_reading:
            return True
        if preferred_mode == UserSessionMode.micro_lesson:
            return False
        return level.difficulty_tier >= CefrLevel.b2.difficulty_tier


class LeagueZone(StrEnum):
    promotion = "promotion"
    safe = "safe"
    relegation = "relegation"


class QuestActionType(StrEnum):
    earn_xp = "earnXp"
    complete_lessons = "completeLessons"
    perfect_answers = "perfectAnswers"
    speak_words = "speakWords"


@dataclass(frozen=True, order=True)
class LocalDate:
    year: int
    month: int
    day: int

    @classmethod
    def from_datetime(cls, dt: datetime) -> LocalDate:
        return cls(dt.year, dt.month, dt.day)

    @classmethod
    def parse(cls, formatted_string: str) -> LocalDate:
        parts = formatted_string.split("-")
        if len(parts) != 3:
            raise ValueError(f"Invalid date format: {formatted_string}")
        return cls(int(parts[0]), int(parts[1]), int(parts[2]))

    def difference_in_days(self, other: LocalDate) -> int:
        d1 = date(self.year, self.month, self.day)
        d2 = date(other.year, other.month, other.day)
        return (d1 - d2).days

    def add_days(self, days: int) -> LocalDate:
        d = date(self.year, self.month, self.day) + timedelta(days=days)
        return LocalDate(d.year, d.month, d.day)

    def is_before(self, other: LocalDate) -> bool:
        return self.difference_in_days(other) < 0

    def is_after(self, other: LocalDate) -> bool:
        return self.difference_in_days(other) > 0

    def __str__(self) -> str:
        return f"{self.year:04d}-{self.month:02d}-{self.day:02d}"


@dataclass(frozen=True)
class PronunciationEvaluationResult:
    accuracy_score: int
    is_correct: bool
    mispronounced_phonemes: tuple[str, ...]
    feedback: str
    is_silent_or_noise: bool

    @classmethod
    def evaluate(
        cls,
        *,
        accuracy_score: int,
        mispronounced_phonemes: Sequence[str] = (),
        feedback: str = "",
        is_silent_or_noise: bool | None = None,
    ) -> PronunciationEvaluationResult:
        clamped = clamp_int(accuracy_score, 0, 100)
        silent = (clamped == 0) if is_silent_or_noise is None else is_silent_or_noise
        return cls(
            accuracy_score=clamped,
            is_correct=clamped >= 70,
            mispronounced_phonemes=tuple(mispronounced_phonemes),
            feedback=feedback,
            is_silent_or_noise=silent,
        )


@dataclass(frozen=True)
class ExerciseDomainModel:
    id: str
    type: ExerciseType
    question: str
    correct_answer: str
    acceptable_answers: tuple[str, ...]
    topic: str
    level: CefrLevel
    difficulty: int
    options: tuple[str, ...] | None = None
    pairs: tuple[tuple[str, str], ...] | None = None
    shuffled_words: tuple[str, ...] | None = None
    sentence: str | None = None
    expected_text: str | None = None
    target_phonemes: tuple[str, ...] | None = None
    audio_url: str | None = None
    audio_text: str | None = None
    explanation: str | None = None
    selection_mode: str = "single"
    interest_codes: tuple[str, ...] = ()
    requires_media: bool = False
    required_morpheme_suffix: str | None = None

    @classmethod
    def create(
        cls,
        *,
        id: str,
        type: ExerciseType,
        question: str,
        correct_answer: str,
        acceptable_answers: Sequence[str],
        topic: str,
        level: CefrLevel,
        difficulty: int,
        options: Sequence[str] | None = None,
        pairs: Mapping[str, str] | None = None,
        shuffled_words: Sequence[str] | None = None,
        sentence: str | None = None,
        expected_text: str | None = None,
        target_phonemes: Sequence[str] | None = None,
        audio_url: str | None = None,
        audio_text: str | None = None,
        explanation: str | None = None,
        selection_mode: str = "single",
        interest_codes: Sequence[str] = (),
        requires_media: bool = False,
        required_morpheme_suffix: str | None = None,
    ) -> ExerciseDomainModel:
        return cls(
            id=id,
            type=type,
            question=question,
            correct_answer=correct_answer,
            acceptable_answers=tuple(acceptable_answers),
            topic=topic,
            level=level,
            difficulty=difficulty,
            options=tuple(options) if options is not None else None,
            pairs=tuple(pairs.items()) if pairs is not None else None,
            shuffled_words=tuple(shuffled_words) if shuffled_words is not None else None,
            sentence=sentence,
            expected_text=expected_text,
            target_phonemes=tuple(target_phonemes) if target_phonemes is not None else None,
            audio_url=audio_url,
            audio_text=audio_text,
            explanation=explanation,
            selection_mode=selection_mode,
            interest_codes=tuple(interest_codes),
            requires_media=requires_media,
            required_morpheme_suffix=required_morpheme_suffix,
        )

    def copy_with(
        self,
        *,
        difficulty: int | _Sentinel = _UNSET,
        acceptable_answers: Sequence[str] | _Sentinel = _UNSET,
        question: str | _Sentinel = _UNSET,
        correct_answer: str | _Sentinel = _UNSET,
        topic: str | _Sentinel = _UNSET,
        level: CefrLevel | _Sentinel = _UNSET,
    ) -> ExerciseDomainModel:
        raw_diff = _pick(difficulty, self.difficulty)
        return ExerciseDomainModel(
            id=self.id,
            type=self.type,
            question=_pick(question, self.question),
            correct_answer=_pick(correct_answer, self.correct_answer),
            acceptable_answers=_pick_tuple(acceptable_answers, self.acceptable_answers),
            topic=_pick(topic, self.topic),
            level=_pick(level, self.level),
            difficulty=clamp_int(raw_diff, 100, 3000),
            options=self.options,
            pairs=self.pairs,
            shuffled_words=self.shuffled_words,
            sentence=self.sentence,
            expected_text=self.expected_text,
            target_phonemes=self.target_phonemes,
            audio_url=self.audio_url,
            audio_text=self.audio_text,
            explanation=self.explanation,
            selection_mode=self.selection_mode,
            interest_codes=self.interest_codes,
            requires_media=self.requires_media,
            required_morpheme_suffix=self.required_morpheme_suffix,
        )


@dataclass(frozen=True)
class UserDomainModel:
    id: str
    email: str
    display_name: str
    native_language: str
    target_language: str
    current_level: CefrLevel
    elo_rating: int
    hearts: int
    current_streak: int
    longest_streak: int
    streak_freezes: int
    gems: int
    total_xp: int
    daily_xp_earned: int
    is_premium: bool
    subscription_tier: SubscriptionTier
    interests: tuple[str, ...]
    daily_goal_xp: int
    calibration_exercises_completed: int
    timezone: str = "UTC"
    avatar_url: str | None = None
    last_heart_regen_time_utc: datetime | None = None
    last_played_date: LocalDate | None = None
    last_pro_freeze_granted_month: str | None = None
    subscription_expires_at_utc: datetime | None = None

    @classmethod
    def create_new(
        cls,
        *,
        id: str,
        email: str,
        display_name: str,
        native_language: str,
        target_language: str,
        elo_rating: int = 1000,
        interests: Iterable[str] = (),
        daily_goal_xp: int = 50,
        avatar_url: str | None = None,
        timezone: str = "UTC",
    ) -> UserDomainModel:
        clamped_elo = clamp_int(elo_rating, 100, 3000)
        return cls(
            id=id,
            email=email,
            display_name=display_name,
            avatar_url=avatar_url,
            native_language=native_language,
            target_language=target_language,
            current_level=CefrLevel.from_elo(clamped_elo),
            elo_rating=clamped_elo,
            hearts=5,
            last_heart_regen_time_utc=None,
            current_streak=0,
            longest_streak=0,
            last_played_date=None,
            streak_freezes=0,
            last_pro_freeze_granted_month=None,
            gems=0,
            total_xp=0,
            daily_xp_earned=0,
            is_premium=False,
            subscription_tier=SubscriptionTier.free,
            subscription_expires_at_utc=None,
            interests=tuple(interests),
            daily_goal_xp=daily_goal_xp,
            calibration_exercises_completed=0,
            timezone=timezone,
        )

    def latest_played_date(self, other: UserDomainModel) -> LocalDate | None:
        if self.last_played_date is not None and other.last_played_date is not None:
            return (
                self.last_played_date
                if self.last_played_date.is_after(other.last_played_date)
                else other.last_played_date
            )
        return self.last_played_date or other.last_played_date

    def copy_with(
        self,
        *,
        id: str | _Sentinel = _UNSET,
        email: str | _Sentinel = _UNSET,
        display_name: str | _Sentinel = _UNSET,
        avatar_url: str | _Sentinel | None = _UNSET,
        native_language: str | _Sentinel = _UNSET,
        target_language: str | _Sentinel = _UNSET,
        current_level: CefrLevel | _Sentinel = _UNSET,
        elo_rating: int | _Sentinel = _UNSET,
        hearts: int | _Sentinel = _UNSET,
        last_heart_regen_time_utc: datetime | _Sentinel | None = _UNSET,
        clear_last_heart_regen_time_utc: bool = False,
        current_streak: int | _Sentinel = _UNSET,
        longest_streak: int | _Sentinel = _UNSET,
        last_played_date: LocalDate | _Sentinel | None = _UNSET,
        streak_freezes: int | _Sentinel = _UNSET,
        last_pro_freeze_granted_month: str | _Sentinel | None = _UNSET,
        gems: int | _Sentinel = _UNSET,
        total_xp: int | _Sentinel = _UNSET,
        daily_xp_earned: int | _Sentinel = _UNSET,
        is_premium: bool | _Sentinel = _UNSET,
        subscription_tier: SubscriptionTier | _Sentinel = _UNSET,
        subscription_expires_at_utc: datetime | _Sentinel | None = _UNSET,
        interests: Iterable[str] | _Sentinel = _UNSET,
        daily_goal_xp: int | _Sentinel = _UNSET,
        calibration_exercises_completed: int | _Sentinel = _UNSET,
        timezone: str | _Sentinel = _UNSET,
    ) -> UserDomainModel:
        new_elo = (
            self.elo_rating
            if isinstance(elo_rating, _Sentinel)
            else clamp_int(elo_rating, 100, 3000)
        )
        new_level = (
            CefrLevel.from_elo(new_elo) if isinstance(current_level, _Sentinel) else current_level
        )
        next_regen_time = (
            None
            if clear_last_heart_regen_time_utc
            else _pick_utc(last_heart_regen_time_utc, self.last_heart_regen_time_utc)
        )
        next_sub_exp = _pick_utc(
            subscription_expires_at_utc,
            self.subscription_expires_at_utc,
        )
        return UserDomainModel(
            id=_pick(id, self.id),
            email=_pick(email, self.email),
            display_name=_pick(display_name, self.display_name),
            avatar_url=_pick(avatar_url, self.avatar_url),
            native_language=_pick(native_language, self.native_language),
            target_language=_pick(target_language, self.target_language),
            current_level=new_level,
            elo_rating=new_elo,
            hearts=clamp_int(_pick(hearts, self.hearts), 0, 5),
            last_heart_regen_time_utc=next_regen_time,
            current_streak=_pick(current_streak, self.current_streak),
            longest_streak=_pick(longest_streak, self.longest_streak),
            last_played_date=_pick(last_played_date, self.last_played_date),
            streak_freezes=clamp_int(_pick(streak_freezes, self.streak_freezes), 0, 2),
            last_pro_freeze_granted_month=_pick(
                last_pro_freeze_granted_month,
                self.last_pro_freeze_granted_month,
            ),
            gems=clamp_int(_pick(gems, self.gems), 0, 1_000_000_000),
            total_xp=clamp_int(_pick(total_xp, self.total_xp), 0, 1_000_000_000),
            daily_xp_earned=clamp_int(_pick(daily_xp_earned, self.daily_xp_earned), 0, 1_000_000),
            is_premium=_pick(is_premium, self.is_premium),
            subscription_tier=_pick(subscription_tier, self.subscription_tier),
            subscription_expires_at_utc=next_sub_exp,
            interests=_pick_tuple(interests, self.interests),
            daily_goal_xp=_pick(daily_goal_xp, self.daily_goal_xp),
            calibration_exercises_completed=_pick(
                calibration_exercises_completed,
                self.calibration_exercises_completed,
            ),
            timezone=_pick(timezone, self.timezone),
        )


@dataclass(frozen=True)
class VocabItemDomainModel:
    id: str
    user_id: str
    word: str
    translation: str
    repetition: int
    interval: int
    easiness_factor: float
    lapse_count: int
    stability: float
    difficulty_fsrs: float
    consecutive_failures: int
    is_leech: bool
    context_sentence: str | None = None
    next_review_date_utc: datetime | None = None
    last_reviewed_at_utc: datetime | None = None
    updated_at_utc: datetime | None = None

    @classmethod
    def create_new(
        cls,
        *,
        id: str,
        user_id: str,
        word: str,
        translation: str,
        context_sentence: str | None = None,
    ) -> VocabItemDomainModel:
        return cls(
            id=id,
            user_id=user_id,
            word=word,
            translation=translation,
            context_sentence=context_sentence,
            repetition=0,
            interval=0,
            easiness_factor=2.5,
            next_review_date_utc=None,
            lapse_count=0,
            stability=0.4,
            difficulty_fsrs=5.0,
            consecutive_failures=0,
            is_leech=False,
            last_reviewed_at_utc=None,
        )

    def copy_with(
        self,
        *,
        repetition: int | _Sentinel = _UNSET,
        interval: int | _Sentinel = _UNSET,
        easiness_factor: float | _Sentinel = _UNSET,
        next_review_date_utc: datetime | _Sentinel | None = _UNSET,
        lapse_count: int | _Sentinel = _UNSET,
        stability: float | _Sentinel = _UNSET,
        difficulty_fsrs: float | _Sentinel = _UNSET,
        consecutive_failures: int | _Sentinel = _UNSET,
        is_leech: bool | _Sentinel = _UNSET,
        last_reviewed_at_utc: datetime | _Sentinel | None = _UNSET,
        updated_at_utc: datetime | _Sentinel | None = _UNSET,
    ) -> VocabItemDomainModel:
        raw_ef = _pick(easiness_factor, self.easiness_factor)
        raw_d = _pick(difficulty_fsrs, self.difficulty_fsrs)
        return VocabItemDomainModel(
            id=self.id,
            user_id=self.user_id,
            word=self.word,
            translation=self.translation,
            context_sentence=self.context_sentence,
            repetition=_pick(repetition, self.repetition),
            interval=_pick(interval, self.interval),
            easiness_factor=clamp_float(raw_ef, 1.3, 10.0),
            next_review_date_utc=_pick_utc(next_review_date_utc, self.next_review_date_utc),
            lapse_count=_pick(lapse_count, self.lapse_count),
            stability=_pick(stability, self.stability),
            difficulty_fsrs=clamp_float(raw_d, 1.0, 10.0),
            consecutive_failures=_pick(consecutive_failures, self.consecutive_failures),
            is_leech=_pick(is_leech, self.is_leech),
            last_reviewed_at_utc=_pick_utc(last_reviewed_at_utc, self.last_reviewed_at_utc),
            updated_at_utc=_pick_utc(updated_at_utc, self.updated_at_utc),
        )


@dataclass(frozen=True)
class QuestDomainModel:
    id: str
    title: str
    action_type: QuestActionType
    target_amount: int
    current_amount: int
    reward_gems: int
    is_claimed: bool
    assigned_date: LocalDate

    @property
    def is_completed(self) -> bool:
        return self.current_amount >= self.target_amount

    @property
    def can_claim_reward(self) -> bool:
        return self.is_completed and not self.is_claimed

    def copy_with(
        self,
        *,
        target_amount: int | _Sentinel = _UNSET,
        current_amount: int | _Sentinel = _UNSET,
        is_claimed: bool | _Sentinel = _UNSET,
    ) -> QuestDomainModel:
        eff_target = _pick(target_amount, self.target_amount)
        eff_current = _pick(current_amount, self.current_amount)
        return QuestDomainModel(
            id=self.id,
            title=self.title,
            action_type=self.action_type,
            target_amount=eff_target,
            current_amount=clamp_int(eff_current, 0, eff_target),
            reward_gems=self.reward_gems,
            is_claimed=_pick(is_claimed, self.is_claimed),
            assigned_date=self.assigned_date,
        )


@dataclass(frozen=True)
class LeaderboardEntry:
    user_id: str
    display_name: str
    weekly_xp: int
    elo_rating: int
    rank: int
    zone: LeagueZone
    last_activity_utc: datetime
    avatar_url: str | None = None

    def copy_with(
        self,
        *,
        rank: int | _Sentinel = _UNSET,
        zone: LeagueZone | _Sentinel = _UNSET,
        weekly_xp: int | _Sentinel = _UNSET,
    ) -> LeaderboardEntry:
        return LeaderboardEntry(
            user_id=self.user_id,
            display_name=self.display_name,
            weekly_xp=_pick(weekly_xp, self.weekly_xp),
            elo_rating=self.elo_rating,
            rank=_pick(rank, self.rank),
            zone=_pick(zone, self.zone),
            last_activity_utc=self.last_activity_utc,
            avatar_url=self.avatar_url,
        )


@dataclass(frozen=True)
class LeagueDomainModel:
    id: str
    tier: LeagueTier
    start_date_utc: datetime
    end_date_utc: datetime
    participants: tuple[LeaderboardEntry, ...] = field(default_factory=tuple)

    def copy_with(
        self,
        *,
        tier: LeagueTier | _Sentinel = _UNSET,
        participants: Sequence[LeaderboardEntry] | _Sentinel = _UNSET,
    ) -> LeagueDomainModel:
        return LeagueDomainModel(
            id=self.id,
            tier=_pick(tier, self.tier),
            start_date_utc=self.start_date_utc,
            end_date_utc=self.end_date_utc,
            participants=_pick_tuple(participants, self.participants),
        )
