import hashlib
import os
from collections.abc import AsyncIterator, Awaitable, Callable, Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import cast
from uuid import UUID, uuid7

import asyncpg
import httpx
import pytest
from fastapi import FastAPI

from app.config import clear_settings_cache
from app.infrastructure.db.pool import configure_connection

DEFAULT_TEST_DB_URL = "postgresql://yazykoved:yazykoved_dev_password@127.0.0.1:5432/yazykoved"
DEFAULT_TEST_SIGNING_MATERIAL = hashlib.sha256(b"yazykoved-integration-suite-key").hexdigest()
CONTRACTS_DIR = Path(__file__).resolve().parents[3] / "contracts"


@dataclass(frozen=True, slots=True)
class RegisteredUser:
    access_token: str
    refresh_token: str
    user_id: UUID
    email: str
    credential: str
    device_fingerprint: str
    headers: dict[str, str]


type RegisterUserFn = Callable[..., Awaitable[RegisteredUser]]


def auth_headers(access_token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {access_token}"}


def idem_headers(
    access_token: str | None = None,
    *,
    key: str | None = None,
) -> dict[str, str]:
    headers = {"Idempotency-Key": key if key is not None else str(uuid7())}
    if access_token is not None:
        headers["Authorization"] = f"Bearer {access_token}"
    return headers


def has_cyrillic(text: str) -> bool:
    return any("\u0400" <= ch <= "\u04ff" for ch in text)


def assert_error_envelope(
    response: httpx.Response,
    expected_status: int,
    expected_code: str,
) -> dict[str, object]:
    assert response.status_code == expected_status, response.text
    request_id = response.headers.get("X-Request-Id")
    assert request_id is not None and request_id.strip()
    body_raw: object = response.json()
    assert isinstance(body_raw, dict)
    body_map = cast(dict[object, object], body_raw)
    body = {str(k): v for k, v in body_map.items()}
    assert body["error_code"] == expected_code
    assert body["trace_id"] == request_id
    assert isinstance(body["message"], str) and has_cyrillic(body["message"])
    assert isinstance(body["details"], list)
    assert isinstance(body["timestamp"], str) and bool(body["timestamp"])
    return body


@pytest.fixture
def db_url() -> str:
    return (
        os.environ.get("TEST_DATABASE_URL") or os.environ.get("DATABASE_URL") or DEFAULT_TEST_DB_URL
    )


@pytest.fixture
def test_env(monkeypatch: pytest.MonkeyPatch, db_url: str) -> Iterator[str]:
    signing_value = os.environ.get("JWT_SECRET_KEY") or DEFAULT_TEST_SIGNING_MATERIAL
    monkeypatch.setenv("DATABASE_URL", db_url)
    monkeypatch.setenv("JWT_SECRET_KEY", signing_value)
    monkeypatch.setenv("APP_ENV", "test")
    monkeypatch.setenv("ERROR_CATALOG_PATH", str(CONTRACTS_DIR / "error_catalog.json"))
    clear_settings_cache()
    try:
        yield db_url
    finally:
        clear_settings_cache()


@pytest.fixture
async def db_conn(db_url: str) -> AsyncIterator[asyncpg.Connection]:
    conn = await asyncpg.connect(db_url)
    await configure_connection(conn)
    try:
        yield conn
    finally:
        await conn.close()


@pytest.fixture
async def live_app(test_env: str) -> AsyncIterator[FastAPI]:
    from app.main import app

    async with app.router.lifespan_context(app):
        yield app


@pytest.fixture
async def client(live_app: FastAPI) -> AsyncIterator[httpx.AsyncClient]:
    transport = httpx.ASGITransport(app=live_app)
    async with httpx.AsyncClient(
        transport=transport,
        base_url="http://testserver",
    ) as http_client:
        yield http_client


@pytest.fixture
async def register_user(
    client: httpx.AsyncClient,
    db_conn: asyncpg.Connection,
) -> AsyncIterator[RegisterUserFn]:
    created_user_ids: list[UUID] = []

    async def _register(
        *,
        email: str | None = None,
        display_name: str = "Integration Learner",
        interests: list[str] | None = None,
        device_fingerprint: str = "itest-device-01",
    ) -> RegisteredUser:
        resolved_email = email or f"itest-{uuid7().hex}@yazykoved.ru"
        credential = f"Yt-{uuid7().hex[:12]}!9"
        payload: dict[str, object] = {
            "email": resolved_email,
            "password": credential,
            "display_name": display_name,
            "native_language": "ru",
            "target_language": "en",
            "interests": interests if interests is not None else ["daily", "travel"],
            "device_fingerprint": device_fingerprint,
        }
        response = await client.post(
            "/api/v1/auth/register",
            json=payload,
            headers=idem_headers(),
        )
        assert response.status_code == 201, response.text
        data = response.json()
        user_id = UUID(data["user"]["id"])
        created_user_ids.append(user_id)
        access_token = str(data["access_token"])
        refresh_token = str(data["refresh_token"])
        return RegisteredUser(
            access_token=access_token,
            refresh_token=refresh_token,
            user_id=user_id,
            email=resolved_email,
            credential=credential,
            device_fingerprint=device_fingerprint,
            headers=auth_headers(access_token),
        )

    try:
        yield _register
    finally:
        if created_user_ids:
            async with db_conn.transaction():
                await db_conn.execute("SET LOCAL yazykoved.allow_ledger_delete = 'true'")
                for uid in created_user_ids:
                    await db_conn.execute("DELETE FROM users WHERE id = $1", uid)
