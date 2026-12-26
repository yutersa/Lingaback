from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.common import CefrLevel, ExerciseType, MatchingPayload
from app.schemas.economy import EconomyBalanceResponse
from app.schemas.reading import ReadingAnswerInput, ReadingPassageDetail


def _strip_str(value: object) -> object:
    return value.strip() if isinstance(value, str) else value


def _strip_optional_str(value: object) -> object:
    if not isinstance(value, str):
        return value
    cleaned = value.strip()
    return cleaned if cleaned else None


class CrdtVocabUpdateItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    word: str = Field(min_length=1, max_length=120)
    translation: str = Field(min_length=1, max_length=200)
    context_sentence: str | None = Field(default=None, max_length=500)
    stability: float = Field(gt=0.0, le=36500.0)
    difficulty_fsrs: float = Field(ge=1.0, le=10.0)
    easiness_factor: float = Field(ge=1.3, le=10.0)
    interval_days: int = Field(ge=0, le=36500)
    repetition: int = Field(ge=0, le=1_000_000)
    lapse_count: int = Field(ge=0, le=1_000_000)
    consecutive_failures: int = Field(ge=0, le=1_000_000)
    is_leech: bool
    last_reviewed_at: datetime | None = None
    next_review_at: datetime
    updated_at: datetime

    @field_validator("word", "translation", mode="before")
    @classmethod
    def _strip_vocab(cls, value: object) -> object:
        return _strip_str(value)

    @field_validator("context_sentence", mode="before")
    @classmethod
    def _strip_context_sentence(cls, value: object) -> object:
        return _strip_optional_str(value)


class OfflineExercisePackItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    exercise_type: ExerciseType
    topic: str
    question: str
    distractors: list[str] = Field(default_factory=list)
    options: list[str] = Field(default_factory=list)
    matching: MatchingPayload | None = None
    audio_text: str | None = None
    expected_text: str | None = None
    explanation_available: bool = False
    explanation: str | None = None
    selection_mode: Literal["single", "multiple"] = "single"
    required_morpheme_suffix: str | None = None
    difficulty_elo: int = Field(ge=100, le=3000)
    cefr_level: CefrLevel
    correct_answer: str
    acceptable_answers: list[str] = Field(default_factory=list)


class OfflineReadingPackItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    passage: ReadingPassageDetail
    answer_keys: dict[str, list[str]]
    explanations: dict[str, str | None]


class OfflineSyncPackResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    exercises: list[OfflineExercisePackItem]
    reading_passages: list[OfflineReadingPackItem]
    generated_at: datetime


class OfflineLessonAnswerItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    exercise_id: UUID
    user_answer: str = Field(max_length=500)
    response_time_seconds: float = Field(ge=0.0, le=600.0)
    is_pronunciation: bool = False
    accuracy_score: int | None = Field(default=None, ge=0, le=100)


class OfflineLessonSubmission(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    lesson_id: UUID
    started_at: datetime
    completed_at: datetime
    answers: list[OfflineLessonAnswerItem] = Field(min_length=1, max_length=7)


class OfflineReadingSubmission(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    session_id: UUID
    passage_id: str = Field(min_length=1, max_length=64)
    duration_seconds: int = Field(ge=0, le=7200)
    answers: list[ReadingAnswerInput] = Field(max_length=40)

    @field_validator("passage_id", mode="before")
    @classmethod
    def _strip_passage_id(cls, value: object) -> object:
        return _strip_str(value)


class CrdtSyncRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    device_id: str = Field(min_length=4, max_length=128)
    xp_g_counter: dict[str, Annotated[int, Field(ge=0, le=2_147_483_647)]] = Field(
        default_factory=dict,
    )
    gems_g_counter: dict[str, Annotated[int, Field(ge=0, le=2_147_483_647)]] = Field(
        default_factory=dict,
    )
    vocab_updates: list[CrdtVocabUpdateItem] = Field(max_length=500)
    offline_lesson_submissions: list[OfflineLessonSubmission] = Field(
        default_factory=list,
        max_length=20,
    )
    offline_reading_submissions: list[OfflineReadingSubmission] = Field(
        default_factory=list,
        max_length=10,
    )

    @field_validator("device_id", mode="before")
    @classmethod
    def _strip_device(cls, value: object) -> object:
        return _strip_str(value)

    @field_validator("xp_g_counter", "gems_g_counter")
    @classmethod
    def _validate_counter_keys(cls, value: dict[str, int]) -> dict[str, int]:
        if len(value) > 16:
            raise ValueError("counter map must contain at most 16 entries")
        for key in value:
            cleaned = key.strip()
            if not cleaned or len(cleaned) > 128 or cleaned != key:
                raise ValueError("counter keys must be trimmed strings of length 1..128")
        return value


class CrdtSyncResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    merged_xp_delta: int = Field(ge=0)
    merged_gems_delta: int = Field(ge=0)
    merged_vocab_count: int = Field(ge=0)
    balance: EconomyBalanceResponse
