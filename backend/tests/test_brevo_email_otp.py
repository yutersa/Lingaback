import importlib
import json
from contextlib import asynccontextmanager
from dataclasses import dataclass, replace
from datetime import UTC, datetime, timedelta
from typing import Any
from uuid import UUID, uuid4

import httpx
import pytest
from pydantic import SecretStr

from app.application import email_otp_service
from app.application.context import Principal
from app.config import Settings
from app.errors import CatalogException
from app.infrastructure.db.repositories import auth_repo, email_otp_repo, user_repo
from app.infrastructure.email import BrevoEmailClient, EmailOtpPurpose
from app.main import create_app
from app.schemas.auth import (
    EmailVerificationConfirmRequest,
    PasswordResetConfirmRequest,
    PasswordResetRequest,
)


def _sample_secret(seed: str) -> str:
    return f"sample-{seed}-0123456789abcdef"


def _settings(
    *,
    enabled: bool = True,
    api_key: str | None = None,
    from_address: str | None = "noreply@yazykoved.example",
) -> Settings:
    resolved_key = _sample_secret("brevo") if api_key is None else api_key
    return Settings(
        app_env="test",
        jwt_secret_key=SecretStr(_sample_secret("jwt-key-32-bytes")),
        email_otp_enabled=enabled,
        brevo_api_key=SecretStr(resolved_key),
        email_from_address=from_address,
        email_from_name="Yazykoved",
        email_otp_ttl_seconds=600,
        email_otp_cooldown_seconds=60,
        email_otp_max_attempts=3,
    )


def _make_user(
    *,
    email: str = "learner@example.com",
    email_verified_at: datetime | None = None,
) -> user_repo.UserRow:
    now = datetime.now(UTC)
    initial_digest = _sample_secret("init-hash")
    return user_repo.UserRow(
        id=uuid4(),
        email=email,
        password_hash=initial_digest,
        display_name="Alice",
        native_language="ru",
        target_language="en",
        current_level="A1",
        elo_rating=1000,
        calibration_exercises_completed=0,
        hearts=5,
        last_heart_regen_at=None,
        gems=50,
        total_xp=0,
        daily_xp_earned=0,
        daily_goal_xp=50,
        current_streak=0,
        longest_streak=0,
        last_activity_date=None,
        streak_freezes=0,
        subscription_tier="free",
        preferred_session_mode="micro_lesson",
        timezone="UTC",
        created_at=now,
        updated_at=now,
        email_verified_at=email_verified_at,
    )


class _DummyConn:
    @asynccontextmanager
    async def transaction(self) -> Any:
        yield self


class _DummyPool:
    def __init__(self, conn: _DummyConn) -> None:
        self._conn = conn

    async def acquire(self, **_kwargs: Any) -> _DummyConn:
        return self._conn

    async def release(self, conn: Any) -> None:
        _ = conn


@dataclass
class _SentEmail:
    to_email: str
    to_name: str
    code: str
    purpose: EmailOtpPurpose
    locale: str
    ttl_minutes: int


class _FakeEmailSender:
    def __init__(self, *, fail_with: Exception | None = None) -> None:
        self.sent: list[_SentEmail] = []
        self._fail_with = fail_with

    async def send_otp_email(
        self,
        *,
        to_email: str,
        to_name: str,
        code: str,
        purpose: EmailOtpPurpose,
        locale: str,
        ttl_minutes: int,
    ) -> None:
        if self._fail_with is not None:
            raise self._fail_with
        self.sent.append(
            _SentEmail(
                to_email=to_email,
                to_name=to_name,
                code=code,
                purpose=purpose,
                locale=locale,
                ttl_minutes=ttl_minutes,
            )
        )

    async def aclose(self) -> None:
        return None


class _FakeOtpState:
    def __init__(self, user: user_repo.UserRow) -> None:
        self.user = user
        self.otps: list[email_otp_repo.EmailOtpRow] = []
        self.revoked_users: list[UUID] = []

    def bind(self, monkeypatch: pytest.MonkeyPatch) -> None:
        monkeypatch.setattr(user_repo, "find_user", self.find_user)
        monkeypatch.setattr(user_repo, "get_user_interests", self.get_interests)
        monkeypatch.setattr(user_repo, "mark_user_email_verified", self.mark_verified)
        monkeypatch.setattr(user_repo, "update_user_password_and_verify_email", self.update_cred)
        monkeypatch.setattr(email_otp_repo, "get_latest_otp_for_user", self.get_latest)
        monkeypatch.setattr(email_otp_repo, "invalidate_active_otps", self.invalidate)
        monkeypatch.setattr(email_otp_repo, "create_otp_code", self.create_otp)
        monkeypatch.setattr(email_otp_repo, "increment_otp_attempts", self.inc_attempts)
        monkeypatch.setattr(email_otp_repo, "mark_otp_consumed", self.consume)
        monkeypatch.setattr(auth_repo, "revoke_all_user_sessions", self.revoke_all)

    async def find_user(
        self,
        conn: Any,
        *,
        user_id: UUID | None = None,
        email: str | None = None,
        for_update: bool = False,
    ) -> user_repo.UserRow | None:
        _ = conn, for_update
        if user_id is not None:
            return self.user if user_id == self.user.id else None
        if email is not None:
            return self.user if email.strip().lower() == self.user.email else None
        return None

    async def get_interests(self, conn: Any, user_id: UUID) -> tuple[str, ...]:
        _ = conn, user_id
        return ("daily",)

    async def mark_verified(
        self, conn: Any, *, user_id: UUID, verified_at: datetime
    ) -> user_repo.UserRow | None:
        _ = conn
        if user_id != self.user.id:
            return None
        self.user = replace(self.user, email_verified_at=verified_at)
        return self.user

    async def update_cred(
        self,
        conn: Any,
        *,
        user_id: UUID,
        password_hash: str,
        verified_at: datetime,
    ) -> user_repo.UserRow | None:
        _ = conn
        if user_id != self.user.id:
            return None
        self.user = replace(
            self.user,
            password_hash=password_hash,
            email_verified_at=verified_at,
        )
        return self.user

    async def get_latest(
        self, conn: Any, *, user_id: UUID, purpose: str, for_update: bool = False
    ) -> email_otp_repo.EmailOtpRow | None:
        _ = conn, for_update
        matching = [o for o in self.otps if o.user_id == user_id and o.purpose == purpose]
        return matching[-1] if matching else None

    async def invalidate(
        self, conn: Any, *, user_id: UUID, purpose: str, consumed_at: datetime
    ) -> None:
        _ = conn
        for i, row in enumerate(self.otps):
            if row.user_id == user_id and row.purpose == purpose and row.consumed_at is None:
                self.otps[i] = replace(row, consumed_at=consumed_at)

    async def create_otp(
        self,
        conn: Any,
        *,
        user_id: UUID,
        email: str,
        purpose: str,
        code_hash: bytes,
        max_attempts: int,
        created_at: datetime,
        expires_at: datetime,
    ) -> email_otp_repo.EmailOtpRow:
        _ = conn
        row = email_otp_repo.EmailOtpRow(
            id=uuid4(),
            user_id=user_id,
            email=email,
            purpose=purpose,
            code_hash=code_hash,
            attempt_count=0,
            max_attempts=max_attempts,
            created_at=created_at,
            expires_at=expires_at,
            consumed_at=None,
        )
        self.otps.append(row)
        return row

    async def inc_attempts(self, conn: Any, *, otp_id: UUID, now_utc: datetime) -> int:
        _ = conn
        for i, row in enumerate(self.otps):
            if row.id == otp_id:
                next_count = row.attempt_count + 1
                consumed = now_utc if next_count >= row.max_attempts else row.consumed_at
                self.otps[i] = replace(row, attempt_count=next_count, consumed_at=consumed)
                return next_count
        return 0

    async def consume(self, conn: Any, *, otp_id: UUID, consumed_at: datetime) -> None:
        _ = conn
        for i, row in enumerate(self.otps):
            if row.id == otp_id and row.consumed_at is None:
                self.otps[i] = replace(row, consumed_at=consumed_at)

    async def revoke_all(self, conn: Any, user_id: UUID) -> int:
        _ = conn
        self.revoked_users.append(user_id)
        return 2


def test_email_otp_disabled_by_default_and_fails_closed() -> None:
    default_settings = Settings(
        app_env="test",
        jwt_secret_key=SecretStr(_sample_secret("jwt-default")),
    )
    assert default_settings.email_otp_enabled is False
    assert default_settings.is_email_otp_ready is False

    missing_key = _settings(enabled=True, api_key="", from_address="a@b.com")
    assert missing_key.is_email_otp_ready is False

    missing_sender = _settings(enabled=True, from_address="")
    assert missing_sender.is_email_otp_ready is False

    ready = _settings(enabled=True)
    assert ready.is_email_otp_ready is True


@pytest.mark.asyncio
async def test_brevo_client_sends_expected_payload_and_handles_errors() -> None:
    captured: list[httpx.Request] = []

    def _handler(request: httpx.Request) -> httpx.Response:
        captured.append(request)
        return httpx.Response(201, json={"messageId": "<abc@brevo>"})

    settings = _settings(enabled=True)
    async with httpx.AsyncClient(transport=httpx.MockTransport(_handler)) as http_client:
        client = BrevoEmailClient(settings, http_client=http_client)
        await client.send_otp_email(
            to_email="user@example.com",
            to_name="Alice",
            code="123456",
            purpose=EmailOtpPurpose.VERIFY_EMAIL,
            locale="ru",
            ttl_minutes=10,
        )

    assert len(captured) == 1
    req = captured[0]
    assert str(req.url) == "https://api.brevo.com/v3/smtp/email"
    assert req.headers["api-key"] == settings.brevo_api_key.get_secret_value()
    body = json.loads(req.content.decode("utf-8"))
    assert body["sender"] == {"name": "Yazykoved", "email": "noreply@yazykoved.example"}
    assert body["to"] == [{"email": "user@example.com", "name": "Alice"}]
    assert "123456" in body["htmlContent"]
    assert "123456" in body["textContent"]

    def _fail_handler(request: httpx.Request) -> httpx.Response:
        _ = request
        return httpx.Response(500, text="upstream error")

    async with httpx.AsyncClient(transport=httpx.MockTransport(_fail_handler)) as http_client:
        client = BrevoEmailClient(settings, http_client=http_client)
        with pytest.raises(CatalogException) as exc_info:
            await client.send_otp_email(
                to_email="user@example.com",
                to_name="Alice",
                code="654321",
                purpose=EmailOtpPurpose.ACCOUNT_RECOVERY,
                locale="en",
                ttl_minutes=10,
            )
    assert exc_info.value.code == "AUTH_EMAIL_DELIVERY_FAILED"


@pytest.mark.asyncio
async def test_brevo_client_blocks_when_disabled() -> None:
    called = False

    def _handler(request: httpx.Request) -> httpx.Response:
        nonlocal called
        _ = request
        called = True
        return httpx.Response(201)

    async with httpx.AsyncClient(transport=httpx.MockTransport(_handler)) as http_client:
        client = BrevoEmailClient(_settings(enabled=False), http_client=http_client)
        with pytest.raises(CatalogException) as exc_info:
            await client.send_otp_email(
                to_email="user@example.com",
                to_name="Alice",
                code="111111",
                purpose=EmailOtpPurpose.VERIFY_EMAIL,
                locale="ru",
                ttl_minutes=10,
            )
    assert exc_info.value.code == "AUTH_EMAIL_OTP_DISABLED"
    assert called is False


@pytest.mark.asyncio
async def test_email_verification_request_and_confirm_flow(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    settings = _settings(enabled=True)
    state = _FakeOtpState(_make_user(email="verify@example.com", email_verified_at=None))
    state.bind(monkeypatch)
    principal = Principal(user_id=state.user.id, session_id=uuid4())
    sender = _FakeEmailSender()
    conn = _DummyConn()
    pool = _DummyPool(conn)

    res = await email_otp_service.request_email_verification(
        pool,
        settings=settings,
        principal=principal,
        email_sender=sender,
    )
    assert res.sent is True
    assert res.already_verified is False
    assert len(sender.sent) == 1
    issued_code = sender.sent[0].code
    assert len(issued_code) == 6
    assert issued_code.isdigit()

    with pytest.raises(CatalogException) as cooldown_exc:
        await email_otp_service.request_email_verification(
            pool,
            settings=settings,
            principal=principal,
            email_sender=sender,
        )
    assert cooldown_exc.value.code == "AUTH_EMAIL_OTP_COOLDOWN"

    wrong_code = "000000" if issued_code != "000000" else "999999"
    with pytest.raises(CatalogException) as invalid_exc:
        await email_otp_service.confirm_email_verification(
            conn,
            settings=settings,
            principal=principal,
            request_body=EmailVerificationConfirmRequest(code=wrong_code),
        )
    assert invalid_exc.value.code == "AUTH_EMAIL_OTP_INVALID"
    assert state.otps[-1].attempt_count == 1

    confirmed = await email_otp_service.confirm_email_verification(
        conn,
        settings=settings,
        principal=principal,
        request_body=EmailVerificationConfirmRequest(code=issued_code),
    )
    assert confirmed.verified is True
    assert state.user.email_verified_at is not None

    already = await email_otp_service.request_email_verification(
        pool,
        settings=settings,
        principal=principal,
        email_sender=sender,
    )
    assert already.sent is False
    assert already.already_verified is True
    assert len(sender.sent) == 1


@pytest.mark.asyncio
async def test_password_reset_anti_enumeration_and_session_revocation(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    settings = _settings(enabled=True)
    initial_user = _make_user(email="reset@example.com", email_verified_at=None)
    initial_digest = initial_user.password_hash
    state = _FakeOtpState(initial_user)
    state.bind(monkeypatch)
    sender = _FakeEmailSender()
    pool = _DummyPool(_DummyConn())

    unknown_res = await email_otp_service.request_password_reset(
        pool,
        settings=settings,
        request_body=PasswordResetRequest(email="nobody@example.com"),
        email_sender=sender,
    )
    assert unknown_res.sent is True
    assert len(sender.sent) == 0

    known_res = await email_otp_service.request_password_reset(
        pool,
        settings=settings,
        request_body=PasswordResetRequest(email="reset@example.com"),
        email_sender=sender,
    )
    assert known_res.sent is True
    assert len(sender.sent) == 1
    reset_code = sender.sent[0].code
    next_cred = _sample_secret("next-cred")

    await email_otp_service.confirm_password_reset(
        pool,
        settings=settings,
        request_body=PasswordResetConfirmRequest(
            email="reset@example.com",
            code=reset_code,
            new_password=next_cred,
        ),
    )
    assert state.user.password_hash is not None
    assert state.user.password_hash != initial_digest
    assert state.user.email_verified_at is not None
    assert state.revoked_users == [state.user.id]

    expired_at = datetime.now(UTC) - timedelta(seconds=1)
    state.otps[-1] = replace(state.otps[-1], consumed_at=None, expires_at=expired_at)
    with pytest.raises(CatalogException) as expired_exc:
        await email_otp_service.confirm_password_reset(
            pool,
            settings=settings,
            request_body=PasswordResetConfirmRequest(
                email="reset@example.com",
                code=reset_code,
                new_password=_sample_secret("expired-cred"),
            ),
        )
    assert expired_exc.value.code == "AUTH_EMAIL_OTP_INVALID"


@pytest.mark.asyncio
async def test_disabled_email_otp_routes_return_503() -> None:
    app = create_app(_settings(enabled=False))
    app.state.db_pool = _DummyPool(_DummyConn())
    candidate = _sample_secret("disabled-route")

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        req_resp = await client.post(
            "/api/v1/auth/password-reset/request",
            json={"email": "user@example.com"},
        )
        confirm_resp = await client.post(
            "/api/v1/auth/password-reset/confirm",
            json={
                "email": "user@example.com",
                "code": "123456",
                "new_password": candidate,
            },
        )
    assert req_resp.status_code == 503
    assert req_resp.json()["error_code"] == "AUTH_EMAIL_OTP_DISABLED"
    assert confirm_resp.status_code == 503
    assert confirm_resp.json()["error_code"] == "AUTH_EMAIL_OTP_DISABLED"


def test_migration_0010_revision_fits_alembic_varchar_32() -> None:
    mod = importlib.import_module("app.migrations.versions.0010_email_otp_codes")
    assert mod.revision == "0010_email_otp_codes"
    assert len(mod.revision) <= 32
    assert mod.down_revision == "0009_perf_indexes_c1_c2"
