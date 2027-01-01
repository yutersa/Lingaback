from datetime import datetime
from enum import StrEnum
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator


class ContentReportKind(StrEnum):
    EXERCISE = "exercise"
    READING_PASSAGE = "reading_passage"
    READING_QUESTION = "reading_question"


class ContentReportReason(StrEnum):
    TYPO = "typo"
    WRONG_ANSWER = "wrong_answer"
    AUDIO_ISSUE = "audio_issue"
    UNCLEAR_PROMPT = "unclear_prompt"
    OTHER = "other"


class ContentErrorReportRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    content_kind: ContentReportKind
    content_id: str = Field(min_length=1, max_length=128)
    reason: ContentReportReason
    comment: str = Field(default="", max_length=500)

    @field_validator("content_id", "comment", mode="before")
    @classmethod
    def _strip_text(cls, value: object) -> object:
        if isinstance(value, str):
            return value.strip()
        return value


class ContentErrorReportResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    content_kind: ContentReportKind
    content_id: str
    reason: ContentReportReason
    created_at: datetime
