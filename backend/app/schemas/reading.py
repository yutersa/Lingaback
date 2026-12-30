from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.common import CefrLevel, PresetSessionMode


class SessionPresetItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: str
    title_ru: str
    title_en: str
    session_mode: PresetSessionMode
    min_cefr_level: CefrLevel
    recommended_for_levels: list[CefrLevel]
    interest_codes: list[str]
    target_duration_minutes: int = Field(ge=1)
    is_recommended: bool


class SessionPresetListResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    presets: list[SessionPresetItem]


class ReadingParagraphItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: str
    text: str


class ReadingPassageSummary(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: str
    title: str
    subtitle: str
    word_count: int = Field(ge=1)
    estimated_minutes: int = Field(ge=1)
    primary_interest: str
    interest_codes: list[str]
    cefr_level: CefrLevel
    difficulty_elo: int = Field(ge=100, le=3000)
    question_count: int = Field(ge=0)
    has_unavailable_media: bool


class ReadingPassageListResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    passages: list[ReadingPassageSummary]


class ReadingQuestionClientItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: str
    question_number: int = Field(ge=1)
    text: str
    options: list[str] | None = None
    cefr_level: CefrLevel
    difficulty_elo: int = Field(ge=100, le=3000)


class ReadingQuestionGroupClientItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: str
    sort_order: int = Field(ge=0)
    question_type: str
    selection_mode: Literal["single", "multiple"]
    instruction: str
    context_title: str | None = None
    context_text: str | None = None
    has_word_bank: bool
    options: list[str]
    questions: list[ReadingQuestionClientItem]


class ReadingPassageDetail(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: str
    title: str
    subtitle: str
    paragraphs: list[ReadingParagraphItem]
    word_count: int = Field(ge=1)
    estimated_minutes: int = Field(ge=1)
    primary_interest: str
    interest_codes: list[str]
    cefr_level: CefrLevel
    difficulty_elo: int = Field(ge=100, le=3000)
    groups: list[ReadingQuestionGroupClientItem]


class StartReadingSessionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    passage_id: str = Field(min_length=1, max_length=64)


class ReadingAnswerInput(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    question_id: str = Field(min_length=1, max_length=64)
    answer: str = Field(default="", max_length=500)
    answers: list[Annotated[str, Field(max_length=200)]] | None = Field(
        default=None,
        max_length=20,
    )


class SubmitReadingAnswersRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    duration_seconds: int = Field(default=0, ge=0, le=7200)
    answers: list[ReadingAnswerInput] = Field(max_length=100)


class ReadingAnswerEvaluationItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    question_id: str
    user_answers: list[str]
    correct_answer: str
    correct_answers: list[str]
    is_correct: bool
    explanation: str | None = None
    location_in_text: str | None = None


class ReadingSessionResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    user_id: UUID
    status: Literal["in_progress", "completed"]
    total_questions: int = Field(ge=1)
    correct_count: int = Field(ge=0)
    accuracy_ratio: float = Field(ge=0.0, le=1.0)
    xp_earned: int = Field(ge=0)
    gems_awarded: int = Field(ge=0)
    duration_seconds: int = Field(ge=0)
    passage: ReadingPassageDetail
    evaluations: list[ReadingAnswerEvaluationItem]
    started_at: datetime
    completed_at: datetime | None
