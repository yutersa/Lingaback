from datetime import datetime
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.economy import EconomyBalanceResponse


def _strip_str(value: object) -> object:
    return value.strip() if isinstance(value, str) else value


class CrdtVocabUpdateItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    word: str = Field(min_length=1, max_length=120)
    translation: str = Field(min_length=1, max_length=200)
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
