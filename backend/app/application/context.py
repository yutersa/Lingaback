from dataclasses import dataclass
from uuid import UUID

from app.config import Settings


@dataclass(frozen=True, slots=True)
class Principal:
    user_id: UUID
    session_id: UUID


@dataclass(frozen=True, slots=True)
class AccessSession:
    principal: Principal
    fingerprint: str


@dataclass(frozen=True, slots=True)
class ClientContext:
    ip_address: str | None
    user_agent: str | None


def signing_key(settings: Settings) -> str:
    settings.validate_api_secrets()
    return settings.jwt_secret_key.get_secret_value()
