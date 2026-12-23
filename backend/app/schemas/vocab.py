from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.common import SrsAlgorithmMode


class CreateVocabItemRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    word: str = Field(min_length=1, max_length=120)
    translation: str = Field(min_length=1, max_length=200)

    @field_validator("word", "translation", mode="before")
    @classmethod
    def _strip_fields(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value


class VocabItemResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    user_id: UUID
    word: str
    translation: str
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
