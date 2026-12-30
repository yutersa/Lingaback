from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.common import CefrLevel, ExerciseSummary, LessonState


class GrammarNodeItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    code: str
    title: str
    cefr_level: CefrLevel
    mastery: float = Field(ge=0.0, le=1.0)
    prerequisite_codes: list[str]
    weak_prerequisite_codes: list[str]


class GrammarEdgeItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    prerequisite_code: str
    target_code: str


class GrammarGraphResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    nodes: list[GrammarNodeItem]
    edges: list[GrammarEdgeItem]


class GenerateLessonRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    corridor_margin: int = Field(default=100, ge=20, le=500)
    preset_id: str | None = Field(default=None, max_length=64)
    focus_interest: str | None = Field(default=None, max_length=64)
    grammar_topic_code: str | None = Field(default=None, max_length=64)

    @field_validator("grammar_topic_code", mode="before")
    @classmethod
    def _normalize_grammar_topic_code(cls, value: object) -> object:
        if not isinstance(value, str):
            return value
        stripped = value.strip()
        return stripped if stripped else None


class LessonSessionResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    user_id: UUID
    state: LessonState
    current_index: int = Field(ge=0)
    remaining_hearts: int = Field(ge=0, le=5)
    combo_streak: int = Field(ge=0)
    correct_count: int = Field(ge=0)
    has_used_silence_forgiveness: bool
    freeze_expires_at: datetime | None
    accuracy_ratio: float = Field(ge=0.0, le=1.0)
    xp_earned: int = Field(ge=0)
    hearts_lost: int = Field(ge=0)
    exercises: list[ExerciseSummary]
    started_at: datetime
    completed_at: datetime | None


class LessonAnswerRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    user_answer: str = Field(max_length=500)
    response_time_seconds: float = Field(ge=0.0, le=600.0)


class LessonPronunciationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    accuracy_score: int = Field(ge=0, le=100)
    transcript: str | None = Field(default=None, max_length=500)
    mispronounced_phonemes: list[Annotated[str, Field(max_length=32)]] = Field(
        default_factory=list,
        max_length=64,
    )
    is_silent_or_noise: bool | None = None


class LessonSkipTypeRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    excluded_types: list[Literal["speaking", "listening"]] = Field(min_length=1, max_length=2)


class LessonEvaluationResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    is_correct: bool
    is_typo_accepted: bool
    feedback: str
    message_key: str
    expected_answer: str | None = None
    matched_answer: str | None = None
    explanation: str | None = None
    xp_awarded: int = Field(ge=0)
    elo_delta: int
    session: LessonSessionResponse
