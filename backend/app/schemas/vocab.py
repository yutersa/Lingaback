from datetime import datetime
from typing import Literal, Self
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.schemas.common import SrsAlgorithmMode


class CreateVocabItemRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    word: str = Field(min_length=1, max_length=120)
    translation: str = Field(min_length=1, max_length=200)
    context_sentence: str | None = Field(default=None, max_length=500)

    @field_validator("word", "translation", mode="before")
    @classmethod
    def _strip_fields(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @field_validator("context_sentence", mode="before")
    @classmethod
    def _normalize_context_sentence(cls, value: object) -> object:
        if not isinstance(value, str):
            return value
        stripped = value.strip()
        return stripped if stripped else None


class UpdateVocabItemRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    word: str | None = Field(default=None, min_length=1, max_length=120)
    translation: str | None = Field(default=None, min_length=1, max_length=200)
    context_sentence: str | None = Field(default=None, max_length=500)
    clear_context_sentence: bool = False

    @field_validator("word", "translation", mode="before")
    @classmethod
    def _strip_fields(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @field_validator("context_sentence", mode="before")
    @classmethod
    def _normalize_context_sentence(cls, value: object) -> object:
        if not isinstance(value, str):
            return value
        stripped = value.strip()
        return stripped if stripped else None

    @model_validator(mode="after")
    def _validate_has_changes(self) -> Self:
        if self.clear_context_sentence and self.context_sentence is not None:
            raise ValueError("context_sentence cannot be set when clear_context_sentence is true")
        if (
            self.word is None
            and self.translation is None
            and self.context_sentence is None
            and not self.clear_context_sentence
        ):
            raise ValueError("at least one update field must be provided")
        return self


class VocabItemResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    user_id: UUID
    word: str
    translation: str
    context_sentence: str | None = None
    stability: float
    difficulty_fsrs: float
    easiness_factor: float
    interval_days: int = Field(ge=0)
    repetition: int = Field(ge=0)
    lapse_count: int = Field(ge=0)
    consecutive_failures: int = Field(ge=0)
    is_leech: bool
    last_reviewed_at: datetime | None
    next_review_at: datetime
    updated_at: datetime


class VocabListResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    items: list[VocabItemResponse]
    total: int = Field(ge=0)


class VocabReviewRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    rating: int = Field(ge=1, le=4)
    algorithm: SrsAlgorithmMode = SrsAlgorithmMode.FSRS6
    desired_retention: float = Field(default=0.9, ge=0.7, le=0.99)


class VocabReviewResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    item: VocabItemResponse
    algorithm: SrsAlgorithmMode
    retrievability: float = Field(ge=0.0, le=1.0)
    scheduled_interval_days: int = Field(ge=0)
    xp_awarded: int = Field(default=0, ge=0)
    heart_restored: bool = False
    hearts: int | None = Field(default=None, ge=0, le=5)
    practice_reviews_today: int = Field(default=0, ge=0)
    practice_heart_target: int = Field(default=3, ge=1)


class VocabLookupSuggestion(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    translation: str = Field(min_length=1, max_length=120)
    part_of_speech: str | None = Field(default=None, max_length=16)


class VocabLookupResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    query: str = Field(min_length=1, max_length=120)
    lemma: str | None = Field(default=None, max_length=120)
    transcription: str | None = Field(default=None, max_length=120)
    source: Literal["yandex_dict", "wiktionary", "mymemory", "none"]
    attribution: str | None = Field(default=None, max_length=160)
    suggestions: list[VocabLookupSuggestion] = Field(default_factory=list, max_length=8)
