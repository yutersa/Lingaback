import json
from functools import lru_cache
from pathlib import Path
from typing import Annotated, Literal, cast
from urllib.parse import urlsplit

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, NoDecode, SettingsConfigDict

_DEV_JWT_MARKERS = ("dev-only", "replace-with", "change-me", "yazykoved_dev")
_DEV_DB_PASSWORDS = frozenset({"yazykoved_dev_password", "change-me-local-postgres-password"})


def _parse_string_tuple(value: object) -> object:
    if not isinstance(value, str):
        return value
    stripped = value.strip()
    if not stripped:
        return ()
    if stripped.startswith("["):
        parsed: object = json.loads(stripped)
        if not isinstance(parsed, list):
            raise ValueError("Expected JSON array of strings")
        items = cast("list[object]", parsed)
        return tuple(str(item).strip() for item in items if str(item).strip())
    return tuple(part.strip() for part in stripped.split(",") if part.strip())


class BrowserSettings(BaseSettings):
    cors_allowed_origins: Annotated[tuple[str, ...], NoDecode] = (
        "http://127.0.0.1:3000",
        "http://localhost:3000",
    )

    @field_validator("cors_allowed_origins", mode="before")
    @classmethod
    def _parse_cors_origins(cls, value: object) -> object:
        return _parse_string_tuple(value)

    cors_allow_credentials: bool = True
    cors_allow_methods: tuple[str, ...] = (
        "GET",
        "POST",
        "PUT",
        "PATCH",
        "DELETE",
        "OPTIONS",
    )
    cors_allow_headers: tuple[str, ...] = (
        "Authorization",
        "Content-Type",
        "Idempotency-Key",
        "X-Request-Id",
    )


class RuntimeSettings(BaseSettings):
    app_env: Literal["development", "staging", "production", "test"] = "development"
    app_name: str = "yazykoved-api"
    log_level: Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"] = "INFO"
    web_concurrency: int = Field(default=2, ge=1, le=32)
    database_url: str = "postgresql://yazykoved:yazykoved_dev_password@127.0.0.1:5432/yazykoved"
    migration_database_url: str | None = None
    db_pool_min_size: int = Field(default=2, ge=0, le=100)
    db_pool_max_size: int = Field(default=10, ge=1, le=200)
    db_acquire_timeout_seconds: float = Field(default=5.0, gt=0.0, le=60.0)
    db_connect_timeout_seconds: float = Field(default=15.0, gt=0.0, le=60.0)
    db_command_timeout_seconds: float = Field(default=30.0, gt=0.0, le=300.0)
    db_max_inactive_connection_lifetime_seconds: float = Field(default=60.0, gt=0.0, le=3600.0)
    db_statement_cache_size: int | None = Field(default=None, ge=0, le=10000)

    @field_validator(
        "migration_database_url",
        "db_statement_cache_size",
        "firebase_project_id",
        "vk_oauth_client_id",
        "email_from_address",
        mode="before",
    )
    @classmethod
    def _empty_string_to_none(cls, value: object) -> object:
        if isinstance(value, str) and not value.strip():
            return None
        return value

    firebase_project_id: str | None = None
    google_oauth_client_ids: Annotated[tuple[str, ...], NoDecode] = ()
    firebase_service_account_json: SecretStr = Field(default=SecretStr(""))
    internal_cron_secret: SecretStr = Field(default=SecretStr(""))
    yandex_dictionary_api_key: SecretStr = Field(default=SecretStr(""))
    push_scheduler_interval_seconds: int = Field(default=0, ge=0, le=86400)
    vk_oauth_client_id: str | None = None
    vk_oauth_client_secret: SecretStr = Field(default=SecretStr(""))
    vk_oauth_allowed_redirect_uris: Annotated[tuple[str, ...], NoDecode] = ()
    email_otp_enabled: bool = False
    brevo_api_key: SecretStr = Field(default=SecretStr(""))
    brevo_api_url: str = "https://api.brevo.com/v3/smtp/email"
    email_from_address: str | None = None
    email_from_name: str = "Языковед"
    email_otp_ttl_seconds: int = Field(default=600, ge=60, le=3600)
    email_otp_cooldown_seconds: int = Field(default=60, ge=5, le=600)
    email_otp_max_attempts: int = Field(default=5, ge=1, le=20)

    @field_validator(
        "google_oauth_client_ids",
        "vk_oauth_allowed_redirect_uris",
        mode="before",
    )
    @classmethod
    def _parse_oauth_tuples(cls, value: object) -> object:
        return _parse_string_tuple(value)

    jwt_secret_key: SecretStr = Field(default=SecretStr(""))
    jwt_issuer: str = "yazykoved-api"
    jwt_audience: str = "yazykoved-client"
    jwt_algorithm: str = "HS256"
    jwt_access_token_ttl_seconds: int = Field(default=900, ge=60, le=86400)
    jwt_refresh_token_ttl_days: int = Field(default=30, ge=1, le=365)
    idempotency_receipt_ttl_seconds: int = Field(default=86400, ge=60, le=604800)
    error_catalog_path: Path | None = None
    trusted_proxy_ips: Annotated[tuple[str, ...], NoDecode] = ("127.0.0.1", "::1")

    @field_validator("trusted_proxy_ips", mode="before")
    @classmethod
    def _parse_trusted_proxies(cls, value: object) -> object:
        return _parse_string_tuple(value)

    rate_limit_enabled: bool = True
    rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    rate_limit_login_max: int = Field(default=10, ge=1, le=1000)
    rate_limit_register_max: int = Field(default=30, ge=1, le=1000)
    rate_limit_refresh_max: int = Field(default=30, ge=1, le=1000)
    rate_limit_heavy_max: int = Field(default=60, ge=1, le=5000)
    rate_limit_max_keys: int = Field(default=10000, ge=100, le=500000)


class Settings(BrowserSettings, RuntimeSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        frozen=True,
    )

    @model_validator(mode="after")
    def _validate_pool_bounds(self) -> Settings:
        if self.db_pool_min_size > self.db_pool_max_size:
            raise ValueError("db_pool_min_size must be less than or equal to db_pool_max_size")
        return self

    @property
    def is_email_otp_ready(self) -> bool:
        return (
            self.email_otp_enabled
            and bool(self.brevo_api_key.get_secret_value().strip())
            and bool((self.email_from_address or "").strip())
        )

    @property
    def effective_migration_database_url(self) -> str:
        return self.migration_database_url or self.database_url

    @property
    def effective_statement_cache_size(self) -> int:
        if self.db_statement_cache_size is not None:
            return self.db_statement_cache_size
        host = (urlsplit(self.database_url).hostname or "").lower()
        return 0 if "-pooler" in host else 100

    def validate_api_secrets(self) -> None:
        secret_text = self.jwt_secret_key.get_secret_value()
        raw_secret = secret_text.encode("utf-8")
        if len(raw_secret) < 32:
            raise ValueError("JWT_SECRET_KEY must be at least 32 bytes long")
        if self.app_env != "production":
            return
        lowered_secret = secret_text.lower()
        if any(marker in lowered_secret for marker in _DEV_JWT_MARKERS):
            raise ValueError("JWT_SECRET_KEY must not use a development placeholder in production")
        db_password = urlsplit(self.database_url).password or ""
        if db_password in _DEV_DB_PASSWORDS:
            raise ValueError(
                "DATABASE_URL must not use a default development password in production"
            )
        if self.cors_allow_credentials and "*" in self.cors_allowed_origins:
            raise ValueError(
                "CORS_ALLOWED_ORIGINS must not contain '*' when credentials are enabled"
            )


@lru_cache(maxsize=1)
def load_settings() -> Settings:
    return Settings()


def clear_settings_cache() -> None:
    load_settings.cache_clear()
