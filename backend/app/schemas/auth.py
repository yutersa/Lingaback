from datetime import date, datetime
from enum import StrEnum
from typing import Annotated
from uuid import UUID

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator

from app.domain.time_utils import MAX_TIMEZONE_LENGTH, normalize_timezone
from app.schemas.common import CefrLevel, SubscriptionTier, UserSessionMode


class TokenType(StrEnum):
    BEARER = "bearer"


def _strip_required(value: object) -> object:
    if isinstance(value, str):
        return value.strip()
    return value


class RegisterRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    email: EmailStr = Field(max_length=255)
    password: str = Field(min_length=8, max_length=128)
    display_name: str = Field(min_length=1, max_length=120)
    native_language: str = Field(default="ru", min_length=1, max_length=16)
    target_language: str = Field(default="en", min_length=1, max_length=16)
    timezone: str = Field(default="UTC", min_length=1, max_length=MAX_TIMEZONE_LENGTH)
    interests: list[Annotated[str, Field(max_length=64)]] = Field(
        default_factory=list, max_length=5
    )
    device_fingerprint: str = Field(min_length=4, max_length=128)

    @field_validator(
        "display_name",
        "native_language",
        "target_language",
        "device_fingerprint",
        mode="before",
    )
    @classmethod
    def _strip_text(cls, value: object) -> object:
        return _strip_required(value)

    @field_validator("timezone")
    @classmethod
    def _validate_timezone(cls, value: str) -> str:
        return normalize_timezone(value)


class LoginRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    email: EmailStr = Field(max_length=255)
    password: str = Field(min_length=8, max_length=128)
    device_fingerprint: str = Field(min_length=4, max_length=128)

    @field_validator("device_fingerprint", mode="before")
    @classmethod
    def _strip_fp(cls, value: object) -> object:
        return _strip_required(value)


class TokenRefreshRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    refresh_token: str = Field(min_length=16)
    device_fingerprint: str = Field(min_length=4, max_length=128)

    @field_validator("device_fingerprint", mode="before")
    @classmethod
    def _strip_fp(cls, value: object) -> object:
        return _strip_required(value)


class LogoutRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    refresh_token: str = Field(min_length=16)


class UpdateProfileRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    display_name: str | None = Field(default=None, min_length=1, max_length=120)
    interests: list[Annotated[str, Field(max_length=64)]] | None = Field(default=None, max_length=5)
    daily_goal_xp: int | None = Field(default=None, ge=10, le=500)
    preferred_session_mode: UserSessionMode | None = None
    timezone: str | None = Field(default=None, min_length=1, max_length=MAX_TIMEZONE_LENGTH)

    @field_validator("display_name", mode="before")
    @classmethod
    def _strip_optional_name(cls, value: object) -> object:
        if value is None:
            return None
        return _strip_required(value)

    @field_validator("timezone")
    @classmethod
    def _validate_optional_timezone(cls, value: str | None) -> str | None:
        if value is None:
            return None
        return normalize_timezone(value)


class UserProfileResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    email: EmailStr
    display_name: str
    native_language: str
    target_language: str
    current_level: CefrLevel
    elo_rating: int = Field(ge=100, le=3000)
    calibration_exercises_completed: int = Field(ge=0)
    hearts: int = Field(ge=0, le=5)
    last_heart_regen_at: datetime | None
    gems: int = Field(ge=0)
    total_xp: int = Field(ge=0)
    daily_xp_earned: int = Field(ge=0)
    daily_goal_xp: int = Field(ge=1)
    current_streak: int = Field(ge=0)
    longest_streak: int = Field(ge=0)
    last_activity_date: date | None
    streak_freezes: int = Field(ge=0, le=2)
    subscription_tier: SubscriptionTier
    preferred_session_mode: UserSessionMode
    timezone: str = Field(max_length=MAX_TIMEZONE_LENGTH)
    interests: list[str]
    created_at: datetime
    updated_at: datetime


class AuthSessionResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    access_token: str
    refresh_token: str
    token_type: TokenType = TokenType.BEARER
    expires_in_seconds: int = Field(ge=60)
    user: UserProfileResponse


class OAuthLoginRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id_token: str | None = Field(default=None, min_length=16, max_length=8192)
    authorization_code: str | None = Field(default=None, min_length=4, max_length=2048)
    code_verifier: str | None = Field(default=None, min_length=43, max_length=128)
    redirect_uri: str | None = Field(default=None, max_length=512)
    vk_device_id: str | None = Field(default=None, max_length=256)
    device_fingerprint: str = Field(min_length=4, max_length=128)
    native_language: str = Field(default="ru", min_length=1, max_length=16)
    target_language: str = Field(default="en", min_length=1, max_length=16)
    timezone: str = Field(default="UTC", min_length=1, max_length=MAX_TIMEZONE_LENGTH)
    interests: list[Annotated[str, Field(max_length=64)]] = Field(
        default_factory=list, max_length=5
    )

    @field_validator(
        "native_language",
        "target_language",
        "device_fingerprint",
        mode="before",
    )
    @classmethod
    def _strip_oauth_text(cls, value: object) -> object:
        return _strip_required(value)

    @field_validator("timezone")
    @classmethod
    def _validate_oauth_timezone(cls, value: str) -> str:
        return normalize_timezone(value)


class OAuthSessionResponse(AuthSessionResponse):
    is_new_user: bool = False


class EmailOtpRequestResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    sent: bool
    already_verified: bool = False
    expires_in_seconds: int = Field(ge=0)
    cooldown_seconds: int = Field(ge=0)


class EmailVerificationConfirmRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    code: str = Field(pattern=r"^\d{6}$")

    @field_validator("code", mode="before")
    @classmethod
    def _strip_code(cls, value: object) -> object:
        return _strip_required(value)


class EmailVerificationConfirmResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    verified: bool
    email_verified_at: datetime
    user: UserProfileResponse


class PasswordResetRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    email: EmailStr = Field(max_length=255)


class PasswordResetConfirmRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    email: EmailStr = Field(max_length=255)
    code: str = Field(pattern=r"^\d{6}$")
    new_password: str = Field(min_length=8, max_length=128)

    @field_validator("code", mode="before")
    @classmethod
    def _strip_reset_code(cls, value: object) -> object:
        return _strip_required(value)
