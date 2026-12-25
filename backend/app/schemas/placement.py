from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.common import CefrLevel, ExerciseSummary


class StartPlacementRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    total_questions: int = Field(default=15, ge=5, le=30)


class PlacementAnswerRecord(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    exercise_id: UUID
    is_correct: bool
    response_time_seconds: float = Field(ge=0.0)
    estimated_elo_after: int = Field(ge=100, le=3000)


class PlacementAnswerRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    exercise_id: UUID
    user_answer: str = Field(max_length=500)
    response_time_seconds: float = Field(ge=0.0, le=600.0)


class PlacementSkipTypeRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    exercise_type: Literal["speaking", "listening"]


class PlacementSessionResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    user_id: UUID
    questions_completed: int = Field(ge=0, le=30)
    total_questions: int = Field(ge=1, le=30)
    current_estimated_elo: int = Field(ge=100, le=3000)
    current_target_difficulty: int = Field(ge=100, le=3000)
    estimated_cefr_level: CefrLevel
    is_finished: bool
    answers_history: list[PlacementAnswerRecord]
    next_exercise: ExerciseSummary | None
    started_at: datetime
    completed_at: datetime | None
