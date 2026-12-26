from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.common import PushPlatform


class RegisterPushDeviceRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    device_fingerprint: str = Field(min_length=4, max_length=128)
    platform: PushPlatform
    fcm_token: str = Field(min_length=16, max_length=4096)
    locale: str = Field(default="ru", min_length=2, max_length=16)
    notifications_enabled: bool = True

    @field_validator("device_fingerprint", "fcm_token", "locale", mode="before")
    @classmethod
    def _strip_fields(cls, value: object) -> object:
        if isinstance(value, str):
            return value.strip()
        return value


class PushDeviceResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    device_fingerprint: str
    platform: PushPlatform
    locale: str
    notifications_enabled: bool
    updated_at: datetime


class PushDispatchResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    evaluated_users: int = Field(ge=0)
    streak_pushes_sent: int = Field(ge=0)
    srs_pushes_sent: int = Field(ge=0)
    invalid_tokens_removed: int = Field(ge=0)
