from enum import StrEnum
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class CefrLevel(StrEnum):
    A1 = "A1"
    A2 = "A2"
    B1 = "B1"
    B2 = "B2"
    C1 = "C1"
    C2 = "C2"


class SubscriptionTier(StrEnum):
    FREE = "free"
    BASIC = "basic"
    PREMIUM = "premium"


class ExerciseType(StrEnum):
    MATCHING_PAIRS = "matching_pairs"
    MULTIPLE_CHOICE = "multiple_choice"
    WORD_ORDER = "word_order"
    FILL_BLANK = "fill_blank"
    LISTENING = "listening"
    TRANSLATION = "translation"
    SPEAKING = "speaking"


class LessonState(StrEnum):
    LOADING = "loading"
    IN_PROGRESS = "in_progress"
    FEEDBACK_GOOD = "feedback_good"
    FEEDBACK_BAD = "feedback_bad"
    GAME_OVER = "game_over"
    COMPLETED = "completed"


class QuestActionType(StrEnum):
    EARN_XP = "earn_xp"
    COMPLETE_LESSONS = "complete_lessons"
    PERFECT_ANSWERS = "perfect_answers"
    SPEAK_WORDS = "speak_words"


class LeagueTier(StrEnum):
    BRONZE = "bronze"
    SILVER = "silver"
    GOLD = "gold"
    SAPPHIRE = "sapphire"
    RUBY = "ruby"
    EMERALD = "emerald"
    AMETHYST = "amethyst"
    PEARL = "pearl"
    OBSIDIAN = "obsidian"
    DIAMOND = "diamond"


class LeagueZone(StrEnum):
    PROMOTION = "promotion"
    SAFE = "safe"
    RELEGATION = "relegation"


class EconomyOperationType(StrEnum):
    LESSON_REWARD = "lesson_reward"
    QUEST_REWARD = "quest_reward"
    SHOP_HEART_REFILL = "shop_heart_refill"
    SHOP_STREAK_FREEZE = "shop_streak_freeze"
    STREAK_FREEZE_CONSUMED = "streak_freeze_consumed"
    CRDT_OFFLINE_SYNC = "crdt_offline_sync"
    ADMIN_ADJUSTMENT = "admin_adjustment"


class SrsAlgorithmMode(StrEnum):
    FSRS6 = "fsrs6"
    SM2 = "sm2"


class UserSessionMode(StrEnum):
    MICRO_LESSON = "micro_lesson"
    AUTO = "auto"
    LONG_READING = "long_reading"


class PresetSessionMode(StrEnum):
    MICRO_LESSON = "micro_lesson"
    INTEREST_PRESET = "interest_preset"
    LONG_READING = "long_reading"


class AuthProvider(StrEnum):
    GOOGLE = "google"
    VK = "vk"


class PushPlatform(StrEnum):
    ANDROID = "android"
    IOS = "ios"


class MatchingPayload(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    left: list[str]
    right: list[str]


class ExerciseSummary(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    exercise_type: ExerciseType
    topic: str
    question: str
    distractors: list[str]
    options: list[str] = Field(default_factory=list)
    matching: MatchingPayload | None = None
    audio_text: str | None = None
    expected_text: str | None = None
    explanation_available: bool = False
    selection_mode: str = "single"
    difficulty_elo: int = Field(ge=100, le=3000)
    cefr_level: CefrLevel
