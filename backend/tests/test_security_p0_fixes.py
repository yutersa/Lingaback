import asyncio
import secrets
from datetime import UTC, datetime, timedelta
from typing import Any, cast
from uuid import UUID, uuid7

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from pydantic import SecretStr
from starlette.requests import Request
from starlette.routing import Route

from app.api.dependencies import (
    enforce_auth_rate_limit,
    enforce_rate_limit_key,
    get_auth_rate_limiter,
    get_rate_limiter,
    limit_heavy_user_requests,
)
from app.api.v1 import auth_routes
from app.application import auth_service, economy_service
from app.application.context import ClientContext, Principal
from app.config import Settings
from app.errors import CatalogException
from app.infrastructure.db import idempotency
from app.infrastructure.db.pool import DbConnection, DbPool
from app.infrastructure.db.repositories import auth_repo, economy_repo, user_repo
from app.infrastructure.db.repositories.economy_repo import QuestRow
from app.infrastructure.db.repositories.user_repo import UserRow
from app.infrastructure.oauth import providers
from app.infrastructure.oauth.providers import (
    VerifiedOAuthIdentity,
    _decode_google_or_firebase_token,
    _extract_vk_identity,
    _validate_vk_request,
)
from app.main import create_app
from app.migrations.versions import __name__ as _migrations_pkg
from app.schemas.auth import (
    LoginRequest,
    OAuthLoginRequest,
    RegisterRequest,
    UpdateProfileRequest,
)
from app.schemas.common import AuthProvider


def _settings(**overrides: Any) -> Settings:
    secret = secrets.token_hex(32)
    base: dict[str, Any] = {
        "app_env": "test",
        "jwt_secret_key": SecretStr(secret),
        "rate_limit_max_keys": 100,
        "rate_limit_login_max": 2,
        "rate_limit_heavy_max": 2,
        "rate_limit_window_seconds": 60,
        "idempotency_receipt_ttl_seconds": 86400,
    }
    base.update(overrides)
    return Settings(**base)


def _uuidv7_at(ts: datetime, *, low_byte: int = 1) -> UUID:
    unix_ms = int(ts.timestamp() * 1000) & ((1 << 48) - 1)
    rand_bits = uuid7().int & ((1 << 80) - 1)
    rand_bits = (rand_bits & ~0x3F) | (low_byte & 0x3F)
    value = (unix_ms << 80) | (0x7 << 76) | (rand_bits & ~(0xF << 76))
    value = (value & ~(0x3 << 62)) | (0x2 << 62)
    return UUID(int=value)


def _make_user(
    *,
    user_id: UUID | None = None,
    email: str = "learner@example.com",
    password_hash: str | None = None,
    timezone: str = "UTC",
    email_verified_at: datetime | None = None,
    timezone_updated_at: datetime | None = None,
) -> UserRow:
    now = datetime.now(UTC)
    return UserRow(
        id=user_id if user_id is not None else uuid7(),
        email=email,
        password_hash=password_hash,
        display_name="Learner",
        native_language="ru",
        target_language="en",
        current_level="A1",
        elo_rating=1000,
        calibration_exercises_completed=0,
        hearts=5,
        last_heart_regen_at=None,
        gems=100,
        total_xp=200,
        daily_xp_earned=0,
        daily_goal_xp=50,
        current_streak=1,
        longest_streak=1,
        last_activity_date=None,
        streak_freezes=0,
        subscription_tier="free",
        preferred_session_mode="micro_lesson",
        timezone=timezone,
        created_at=now,
        updated_at=now,
        email_verified_at=email_verified_at,
        timezone_updated_at=timezone_updated_at,
    )


class _NoopTx:
    async def __aenter__(self) -> None:
        return None

    async def __aexit__(self, *_: object) -> bool:
        return False


class _RecordingConn:
    def __init__(self, *, execute_status: str = "DELETE 0") -> None:
        self.executed: list[tuple[str, tuple[Any, ...]]] = []
        self.fetched: list[tuple[str, tuple[Any, ...]]] = []
        self.fetchrow_calls: list[tuple[str, tuple[Any, ...]]] = []
        self.execute_status = execute_status
        self.fetchrow_responses: list[dict[str, Any] | None] = []
        self.fetch_responses: list[list[dict[str, Any]]] = []
        self.tx_entries = 0

    def transaction(self) -> _NoopTx:
        self.tx_entries += 1
        return _NoopTx()

    async def fetchval(self, query: str, *args: Any, **_: Any) -> Any:
        self.fetched.append((query, args))
        return True

    async def fetch(self, query: str, *args: Any, **_: Any) -> list[dict[str, Any]]:
        self.fetched.append((query, args))
        if self.fetch_responses:
            return self.fetch_responses.pop(0)
        return []

    async def fetchrow(self, query: str, *args: Any, **_: Any) -> dict[str, Any] | None:
        self.fetchrow_calls.append((query, args))
        if self.fetchrow_responses:
            return self.fetchrow_responses.pop(0)
        return None

    async def execute(self, query: str, *args: Any, **_: Any) -> str:
        self.executed.append((query, args))
        return self.execute_status


class _FakePool:
    def __init__(self, conn: _RecordingConn) -> None:
        self.conn = conn

    async def acquire(self, **_: Any) -> _RecordingConn:
        return self.conn

    async def release(self, conn: _RecordingConn) -> None:
        return None


def _make_request(
    app: Any,
    *,
    method: str = "POST",
    path: str = "/api/v1/lessons/123/answer",
    peer: str = "198.51.100.10",
    route_path: str | None = None,
) -> Request:
    scope: dict[str, Any] = {
        "type": "http",
        "method": method,
        "path": path,
        "headers": [],
        "client": (peer, 12345),
        "app": app,
    }
    if route_path is not None:
        scope["route"] = Route(route_path, endpoint=lambda req: req)
    return Request(scope)


async def test_oauth_autolink_wipes_password_and_revokes_sessions_when_unverified(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    events: list[tuple[str, Any]] = []
    unverified_user = _make_user(email="victim@example.com", email_verified_at=None)
    now = datetime.now(UTC)

    async def fake_find_identity(conn: Any, **_: Any) -> None:
        return None

    async def fake_find_user(
        conn: Any,
        *,
        user_id: UUID | None = None,
        email: str | None = None,
        for_update: bool = False,
    ) -> UserRow | None:
        events.append(("find_user", (user_id, email, for_update)))
        return unverified_user

    async def fake_clear(conn: Any, *, user_id: UUID, verified_at: datetime) -> UserRow:
        events.append(("clear_password", (user_id, verified_at)))
        return unverified_user

    async def fake_revoke_all(conn: Any, user_id: UUID) -> int:
        events.append(("revoke_all", user_id))
        return 2

    async def fake_upsert(conn: Any, **kwargs: Any) -> None:
        events.append(("upsert_identity", kwargs["user_id"]))

    monkeypatch.setattr(auth_service.auth_repo, "find_auth_identity", fake_find_identity)
    monkeypatch.setattr(auth_service.user_repo, "find_user", fake_find_user)
    monkeypatch.setattr(auth_service.user_repo, "clear_password_and_verify_email", fake_clear)
    monkeypatch.setattr(auth_service.auth_repo, "revoke_all_user_sessions", fake_revoke_all)
    monkeypatch.setattr(auth_service.auth_repo, "upsert_auth_identity", fake_upsert)

    identity = VerifiedOAuthIdentity(
        provider=AuthProvider.GOOGLE,
        subject="google-1",
        email="victim@example.com",
        email_verified=True,
        display_name="Victim",
    )
    sample_id_token = ".".join(("header", "payload", "signaturevalue123"))
    req = OAuthLoginRequest(id_token=sample_id_token, device_fingerprint="device-1234")
    uid, is_new = await auth_service._resolve_or_create_oauth_user(
        cast(DbConnection, _RecordingConn()),
        identity=identity,
        request_body=req,
        timezone="UTC",
        now=now,
    )
    assert uid == unverified_user.id
    assert is_new is False
    assert [name for name, _ in events] == [
        "find_user",
        "find_user",
        "clear_password",
        "revoke_all",
        "upsert_identity",
    ]
    assert events[1][1][2] is True
    assert events[2][1] == (unverified_user.id, now)
    assert events[3][1] == unverified_user.id


async def test_oauth_autolink_preserves_verified_user_and_sets_email_verified_on_create(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    verified_user = _make_user(email="ok@example.com", email_verified_at=now - timedelta(days=1))
    called: list[str] = []

    async def fake_find_identity(conn: Any, **_: Any) -> None:
        return None

    async def fake_find_user(conn: Any, **_: Any) -> UserRow | None:
        return verified_user

    async def fake_clear(conn: Any, **_: Any) -> None:
        called.append("clear")

    async def fake_revoke(conn: Any, user_id: UUID) -> int:
        called.append("revoke")
        return 0

    async def fake_upsert(conn: Any, **_: Any) -> None:
        called.append("upsert")

    monkeypatch.setattr(auth_service.auth_repo, "find_auth_identity", fake_find_identity)
    monkeypatch.setattr(auth_service.user_repo, "find_user", fake_find_user)
    monkeypatch.setattr(auth_service.user_repo, "clear_password_and_verify_email", fake_clear)
    monkeypatch.setattr(auth_service.auth_repo, "revoke_all_user_sessions", fake_revoke)
    monkeypatch.setattr(auth_service.auth_repo, "upsert_auth_identity", fake_upsert)

    sample_id_token = ".".join(("header", "payload", "signaturevalue123"))
    req = OAuthLoginRequest(id_token=sample_id_token, device_fingerprint="device-1234")
    await auth_service._resolve_or_create_oauth_user(
        cast(DbConnection, _RecordingConn()),
        identity=VerifiedOAuthIdentity(
            provider=AuthProvider.GOOGLE,
            subject="g-2",
            email="ok@example.com",
            email_verified=True,
            display_name="OK",
        ),
        request_body=req,
        timezone="UTC",
        now=now,
    )
    assert called == ["upsert"]

    created_verified_values: list[datetime | None] = []

    async def fake_no_user(conn: Any, **_: Any) -> None:
        return None

    async def fake_create_user(conn: Any, **kwargs: Any) -> UserRow:
        created_verified_values.append(kwargs.get("email_verified_at"))
        return _make_user(email=kwargs["email"], email_verified_at=kwargs.get("email_verified_at"))

    async def fake_noop(conn: Any, **_: Any) -> None:
        return None

    monkeypatch.setattr(auth_service.user_repo, "find_user", fake_no_user)
    monkeypatch.setattr(auth_service.user_repo, "create_user", fake_create_user)
    monkeypatch.setattr(auth_service.economy_repo, "ensure_default_quests", fake_noop)
    monkeypatch.setattr(auth_service.league_repo, "join_active_league", fake_noop)

    await auth_service._resolve_or_create_oauth_user(
        cast(DbConnection, _RecordingConn()),
        identity=VerifiedOAuthIdentity(
            provider=AuthProvider.GOOGLE,
            subject="g-3",
            email="new@example.com",
            email_verified=True,
            display_name="New",
        ),
        request_body=req,
        timezone="UTC",
        now=now,
    )
    await auth_service._resolve_or_create_oauth_user(
        cast(DbConnection, _RecordingConn()),
        identity=VerifiedOAuthIdentity(
            provider=AuthProvider.VK,
            subject="vk-1",
            email=None,
            email_verified=False,
            display_name="VK",
        ),
        request_body=req,
        timezone="UTC",
        now=now,
    )
    assert created_verified_values == [now, None]


async def test_register_account_replay_verifies_password_and_caps_ttl(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    good_password = secrets.token_urlsafe(12)
    wrong_password = secrets.token_urlsafe(12)
    hashed = await auth_service.hash_password_async(good_password)
    existing = _make_user(email="replay@example.com", password_hash=hashed)
    captured_ttls: list[int] = []
    minted: list[UUID] = []

    async def fake_replay(conn: Any, **kwargs: Any) -> idempotency.ReplayResult[Any]:
        captured_ttls.append(kwargs["ttl_seconds"])
        return idempotency.ReplayResult(
            value=auth_service.RegisteredUserReceipt(user_id=existing.id),
            replayed=True,
        )

    async def fake_find_user(conn: Any, **_: Any) -> UserRow:
        return existing

    async def fake_create_session(conn: Any, **kwargs: Any) -> str:
        minted.append(kwargs["user_id"])
        return "session"

    monkeypatch.setattr(auth_service, "replay_mutation", fake_replay)
    monkeypatch.setattr(auth_service.user_repo, "find_user", fake_find_user)
    monkeypatch.setattr(auth_service, "_create_auth_session_response", fake_create_session)

    pool = cast(DbPool, _FakePool(_RecordingConn()))
    settings = _settings(idempotency_receipt_ttl_seconds=86400)
    ctx = ClientContext(ip_address="198.51.100.1", user_agent="pytest")

    with pytest.raises(CatalogException) as exc_info:
        await auth_service.register_account(
            pool,
            settings=settings,
            request_body=RegisterRequest(
                email="replay@example.com",
                password=wrong_password,
                display_name="Replay",
                device_fingerprint="device-1234",
            ),
            mutation_key=uuid7(),
            client_context=ctx,
        )
    assert exc_info.value.code == "AUTH_INVALID_CREDENTIALS"
    assert captured_ttls == [300]
    assert minted == []

    res = await auth_service.register_account(
        pool,
        settings=settings,
        request_body=RegisterRequest(
            email="replay@example.com",
            password=good_password,
            display_name="Replay",
            device_fingerprint="device-1234",
        ),
        mutation_key=uuid7(),
        client_context=ctx,
    )
    assert cast(Any, res) == "session"
    assert minted == [existing.id]


def test_firebase_provider_check_and_vk_fail_closed(monkeypatch: pytest.MonkeyPatch) -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    public_key = private_key.public_key()
    project_id = "yazykoved-test"
    now = datetime.now(UTC)

    class _FakeSigningKey:
        key = public_key

    class _FakeJwkClient:
        def get_signing_key_from_jwt(self, token: str) -> _FakeSigningKey:
            return _FakeSigningKey()

    monkeypatch.setattr(providers, "_FIREBASE_JWK_CLIENT", _FakeJwkClient())

    def _mint(sign_in_provider: str | None) -> str:
        payload: dict[str, Any] = {
            "sub": "fb-uid-1",
            "iss": f"https://securetoken.google.com/{project_id}",
            "aud": project_id,
            "iat": int(now.timestamp()),
            "exp": int((now + timedelta(minutes=10)).timestamp()),
            "email": "user@example.com",
            "email_verified": True,
        }
        if sign_in_provider is not None:
            payload["firebase"] = {"sign_in_provider": sign_in_provider}
        return jwt.encode(payload, private_key, algorithm="RS256")

    with pytest.raises(CatalogException) as bad_provider:
        _decode_google_or_firebase_token(
            _mint("password"),
            google_audiences=(),
            firebase_project_id=project_id,
        )
    assert bad_provider.value.code == "AUTH_OAUTH_TOKEN_INVALID"

    with pytest.raises(CatalogException) as missing_firebase:
        _decode_google_or_firebase_token(
            _mint(None),
            google_audiences=(),
            firebase_project_id=project_id,
        )
    assert missing_firebase.value.code == "AUTH_OAUTH_TOKEN_INVALID"

    claims = _decode_google_or_firebase_token(
        _mint("google.com"),
        google_audiences=(),
        firebase_project_id=project_id,
    )
    assert claims["sub"] == "fb-uid-1"

    vk_req = OAuthLoginRequest(
        authorization_code="code-1234",
        code_verifier="a" * 48,
        redirect_uri="https://evil.example/cb",
        vk_device_id="vk-dev-1",
        device_fingerprint="device-1234",
    )
    with pytest.raises(CatalogException) as vk_empty:
        _validate_vk_request(
            vk_req,
            _settings(vk_oauth_client_id="vk-client", vk_oauth_allowed_redirect_uris=()),
        )
    assert vk_empty.value.code == "AUTH_OAUTH_TOKEN_INVALID"

    vk_identity = _extract_vk_identity(
        {
            "user": {
                "user_id": "42",
                "email": "victim@example.com",
                "verified": True,
                "first_name": "Ivan",
                "last_name": "Petrov",
            }
        }
    )
    assert vk_identity.email_verified is False
    assert vk_identity.email == "victim@example.com"


async def test_auth_rate_limiter_isolation_and_route_template_keying(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    app = create_app(_settings(rate_limit_max_keys=100, rate_limit_login_max=1))
    req = _make_request(app, path="/api/v1/auth/login", peer="198.51.100.5")
    assert get_auth_rate_limiter(req) is not get_rate_limiter(req)

    await enforce_auth_rate_limit(req, action="auth_login", max_requests=1)
    for idx in range(150):
        await enforce_rate_limit_key(req, key=f"flood:{idx}", max_requests=5)
    with pytest.raises(CatalogException) as still_limited:
        await enforce_auth_rate_limit(req, action="auth_login", max_requests=1)
    assert still_limited.value.code == "RATE_LIMIT_EXCEEDED"

    called_email_args: list[bool] = []

    async def fake_login(pool: Any, **_: Any) -> str:
        called_email_args.append(True)
        return "ok"

    monkeypatch.setattr(auth_routes.auth_service, "login_account", fake_login)
    login_req = _make_request(app, path="/api/v1/auth/login", peer="198.51.100.6")
    login_body = LoginRequest(
        email="rate@example.com",
        password=secrets.token_urlsafe(10),
        device_fingerprint="device-1234",
    )
    await auth_routes.login_account_route(
        login_req,
        login_body,
        cast(DbPool, _FakePool(_RecordingConn())),
        app.state.settings,
    )
    with pytest.raises(CatalogException) as email_limited:
        await auth_routes.login_account_route(
            login_req,
            login_body,
            cast(DbPool, _FakePool(_RecordingConn())),
            app.state.settings,
        )
    assert email_limited.value.code == "RATE_LIMIT_EXCEEDED"
    assert len(called_email_args) == 1

    heavy_app = create_app(_settings(rate_limit_heavy_max=2))
    principal = Principal(user_id=uuid7(), session_id=uuid7())
    r1 = _make_request(
        heavy_app,
        path="/api/v1/lessons/111/answer",
        route_path="/api/v1/lessons/{lesson_id}/answer",
    )
    r2 = _make_request(
        heavy_app,
        path="/api/v1/lessons/222/answer",
        route_path="/api/v1/lessons/{lesson_id}/answer",
    )
    r3 = _make_request(
        heavy_app,
        path="/api/v1/lessons/333/answer",
        route_path="/api/v1/lessons/{lesson_id}/answer",
    )
    await limit_heavy_user_requests(r1, principal, heavy_app.state.settings)
    await limit_heavy_user_requests(r2, principal, heavy_app.state.settings)
    with pytest.raises(CatalogException) as heavy_limited:
        await limit_heavy_user_requests(r3, principal, heavy_app.state.settings)
    assert heavy_limited.value.code == "RATE_LIMIT_EXCEEDED"


async def test_quest_race_guards_expired_claim_and_timezone_cooldown(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    user = _make_user(timezone="UTC")
    conn = _RecordingConn()
    now = datetime(2026, 5, 10, 12, 0, tzinfo=UTC)
    existing_row = {
        "id": uuid7(),
        "user_id": user.id,
        "action_type": "earn_xp",
        "target_amount": 50,
        "current_amount": 10,
        "reward_gems": 25,
        "is_completed": False,
        "reward_claimed": False,
        "expires_at": now + timedelta(hours=12),
    }
    conn.fetch_responses = [[], [], [], [existing_row]]
    conn.fetchrow_responses = [existing_row, None, None, None]
    quests = await economy_repo.ensure_default_quests(
        cast(DbConnection, conn),
        user_id=user.id,
        now=now,
        timezone="UTC",
    )
    assert len(quests) == 1
    assert any("pg_advisory_xact_lock" in q for q, _ in conn.fetched)
    assert all(
        "ON CONFLICT (user_id, action_type, expires_at) DO NOTHING" in q
        for q, _ in conn.fetchrow_calls
    )

    list_conn = _RecordingConn()
    lock_events: list[tuple[str, bool]] = []

    async def fake_list_quests(c: Any, **_: Any) -> tuple[QuestRow, ...]:
        return ()

    async def fake_find_user_lock(c: Any, *, user_id: UUID, for_update: bool = False) -> UserRow:
        lock_events.append(("find_user", for_update))
        return user

    async def fake_ensure_quests(c: Any, **_: Any) -> tuple[QuestRow, ...]:
        lock_events.append(("ensure", True))
        return ()

    monkeypatch.setattr(economy_service.economy_repo, "list_quests", fake_list_quests)
    monkeypatch.setattr(economy_service.user_repo, "find_user", fake_find_user_lock)
    monkeypatch.setattr(economy_service.economy_repo, "ensure_default_quests", fake_ensure_quests)

    await economy_service.list_quests(
        cast(DbConnection, list_conn),
        principal=Principal(user_id=user.id, session_id=uuid7()),
    )
    assert list_conn.tx_entries == 1
    assert lock_events == [("find_user", True), ("ensure", True)]

    expired_quest = QuestRow(
        id=uuid7(),
        user_id=user.id,
        action_type="earn_xp",
        target_amount=50,
        current_amount=50,
        reward_gems=25,
        is_completed=True,
        reward_claimed=False,
        expires_at=datetime.now(UTC) - timedelta(seconds=1),
    )

    async def fake_get_quest(c: Any, **_: Any) -> QuestRow:
        return expired_quest

    async def fake_replay_direct(c: Any, **kwargs: Any) -> idempotency.ReplayResult[Any]:
        return idempotency.ReplayResult(value=await kwargs["execute"](), replayed=False)

    monkeypatch.setattr(economy_service.economy_repo, "get_quest_by_id", fake_get_quest)
    monkeypatch.setattr(economy_service, "replay_mutation", fake_replay_direct)
    with pytest.raises(CatalogException) as expired_exc:
        await economy_service.claim_quest_reward(
            cast(DbConnection, _RecordingConn()),
            settings=_settings(),
            principal=Principal(user_id=user.id, session_id=uuid7()),
            quest_id=expired_quest.id,
            mutation_key=uuid7(),
        )
    assert expired_exc.value.code == "QUEST_NOT_FOUND"

    tz_updates: list[datetime | None] = []
    recent_user = _make_user(
        timezone="UTC",
        timezone_updated_at=datetime.now(UTC) - timedelta(hours=2),
    )
    active_user = recent_user

    async def fake_find_tz_user(c: Any, **_: Any) -> UserRow:
        return active_user

    async def fake_update_profile(c: Any, **kwargs: Any) -> UserRow:
        tz_updates.append(kwargs.get("timezone_updated_at"))
        effective_tz_updated_at = (
            kwargs.get("timezone_updated_at") or active_user.timezone_updated_at
        )
        return _make_user(
            user_id=active_user.id,
            timezone=kwargs["timezone"],
            timezone_updated_at=effective_tz_updated_at,
        )

    async def fake_interests(c: Any, uid: UUID) -> tuple[str, ...]:
        return ()

    monkeypatch.setattr(auth_service, "replay_mutation", fake_replay_direct)
    monkeypatch.setattr(auth_service.user_repo, "find_user", fake_find_tz_user)
    monkeypatch.setattr(auth_service.user_repo, "update_user_profile", fake_update_profile)
    monkeypatch.setattr(auth_service.user_repo, "get_user_interests", fake_interests)

    principal = Principal(user_id=recent_user.id, session_id=uuid7())
    with pytest.raises(CatalogException) as cooldown_exc:
        await auth_service.update_current_user(
            cast(DbConnection, _RecordingConn()),
            settings=_settings(),
            principal=principal,
            request_body=UpdateProfileRequest(timezone="Europe/Moscow"),
            mutation_key=uuid7(),
        )
    assert cooldown_exc.value.code == "RATE_LIMIT_EXCEEDED"
    assert cooldown_exc.value.details[0].field == "timezone"

    await auth_service.update_current_user(
        cast(DbConnection, _RecordingConn()),
        settings=_settings(),
        principal=principal,
        request_body=UpdateProfileRequest(timezone="UTC"),
        mutation_key=uuid7(),
    )
    assert tz_updates == [None]

    active_user = _make_user(
        user_id=recent_user.id,
        timezone="UTC",
        timezone_updated_at=datetime.now(UTC) - timedelta(hours=25),
    )
    await auth_service.update_current_user(
        cast(DbConnection, _RecordingConn()),
        settings=_settings(),
        principal=principal,
        request_body=UpdateProfileRequest(timezone="Europe/Moscow"),
        mutation_key=uuid7(),
    )
    assert tz_updates[1] is not None


async def test_uuidv7_offline_window_bounded_purge_and_no_lifespan_worker(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    uid = uuid7()
    conn = _RecordingConn(execute_status="DELETE 7")

    async def _exec() -> str:
        return "ok"

    old_3d_key = _uuidv7_at(now - timedelta(days=3), low_byte=1)
    res_auth = await idempotency.replay_mutation(
        cast(DbConnection, conn),
        scope=f"user:{uid}:test",
        key=old_3d_key,
        operation="op",
        payload={"a": 1},
        execute=_exec,
        encode=lambda v: v.encode("utf-8"),
        decode=lambda b: b.decode("utf-8"),
        user_id=uid,
        ttl_seconds=86400,
    )
    assert res_auth.value == "ok"
    insert_sql, insert_args = conn.executed[0]
    assert "INSERT INTO backend_internal.mutation_receipts" in insert_sql
    expires_at = cast(datetime, insert_args[6])
    assert abs((expires_at - (now + timedelta(seconds=86400))).total_seconds()) < 10
    assert len(conn.executed) == 1

    future_10m_key = _uuidv7_at(now + timedelta(minutes=10), low_byte=0)
    await idempotency.replay_mutation(
        cast(DbConnection, conn),
        scope=f"user:{uid}:test",
        key=future_10m_key,
        operation="op",
        payload={"a": 2},
        execute=_exec,
        encode=lambda v: v.encode("utf-8"),
        decode=lambda b: b.decode("utf-8"),
        user_id=uid,
        ttl_seconds=86400,
    )
    assert any("WITH doomed AS" in sql for sql, _ in conn.executed)

    with pytest.raises(CatalogException) as old_31d_exc:
        await idempotency.replay_mutation(
            cast(DbConnection, conn),
            scope=f"user:{uid}:test",
            key=_uuidv7_at(now - timedelta(days=31), low_byte=1),
            operation="op",
            payload={"a": 3},
            execute=_exec,
            encode=lambda v: v.encode("utf-8"),
            decode=lambda b: b.decode("utf-8"),
            user_id=uid,
            ttl_seconds=86400,
        )
    assert old_31d_exc.value.code == "INVALID_IDEMPOTENCY_KEY"

    with pytest.raises(CatalogException) as anon_old_exc:
        await idempotency.replay_mutation(
            cast(DbConnection, conn),
            scope="auth:register",
            key=_uuidv7_at(now - timedelta(hours=30), low_byte=1),
            operation="op",
            payload={"a": 4},
            execute=_exec,
            encode=lambda v: v.encode("utf-8"),
            decode=lambda b: b.decode("utf-8"),
            user_id=None,
            ttl_seconds=86400,
        )
    assert anon_old_exc.value.code == "INVALID_IDEMPOTENCY_KEY"

    with pytest.raises(CatalogException) as anon_future_exc:
        await idempotency.replay_mutation(
            cast(DbConnection, conn),
            scope="auth:register",
            key=_uuidv7_at(now + timedelta(minutes=10), low_byte=1),
            operation="op",
            payload={"a": 5},
            execute=_exec,
            encode=lambda v: v.encode("utf-8"),
            decode=lambda b: b.decode("utf-8"),
            user_id=None,
            ttl_seconds=86400,
        )
    assert anon_future_exc.value.code == "INVALID_IDEMPOTENCY_KEY"

    purge_conn = _RecordingConn(execute_status="DELETE 7")
    deleted = await idempotency.purge_expired_receipts(
        cast(DbConnection, purge_conn),
        now=now,
        limit=123,
    )
    assert deleted == 7
    purge_sql, purge_args = purge_conn.executed[0]
    assert "WITH doomed AS" in purge_sql
    assert "LIMIT $2" in purge_sql
    assert "RETURNING" not in purge_sql.upper()
    assert purge_args == (now, 123)

    bad_status_conn = _RecordingConn(execute_status="OK")
    assert await idempotency.purge_expired_receipts(cast(DbConnection, bad_status_conn)) == 0

    import app.main as main_module

    assert not hasattr(main_module, "_receipt_purge_worker")
    assert not hasattr(main_module, "_RECEIPT_PURGE_INTERVAL_SECONDS")
    created_tasks: list[Any] = []
    real_create_task = asyncio.create_task

    def _spy_create_task(coro: Any, *args: Any, **kwargs: Any) -> asyncio.Task[Any]:
        created_tasks.append(coro)
        return real_create_task(coro, *args, **kwargs)

    async def _fake_open(settings: Settings) -> object:
        return object()

    async def _fake_close(pool: object) -> None:
        return None

    monkeypatch.setattr(main_module, "open_database_pool", _fake_open)
    monkeypatch.setattr(main_module, "close_database_pool", _fake_close)
    monkeypatch.setattr(main_module.asyncio, "create_task", _spy_create_task)

    app = create_app(_settings())
    async with app.router.lifespan_context(app):
        assert created_tasks == []
        assert isinstance(app.state.auth_rate_limiter, type(app.state.rate_limiter))
        assert app.state.auth_rate_limiter is not app.state.rate_limiter

    migration_mod = __import__(
        f"{_migrations_pkg}.0006_security_and_quest_guards",
        fromlist=["revision", "down_revision", "_IDEMPOTENT_DDL"],
    )
    assert migration_mod.revision == "0006_security_and_quest_guards"
    assert migration_mod.down_revision == "0005_placement_excluded_types"
    ddl = migration_mod._IDEMPOTENT_DDL
    assert "email_verified_at" in ddl
    assert "timezone_updated_at" in ddl
    assert "ORDER BY reward_claimed DESC, is_completed DESC, current_amount DESC, id ASC" in ddl
    assert "uq_quests_user_action_expires" in ddl
    assert user_repo.UserRow.__dataclass_fields__["email_verified_at"].default is None
    assert user_repo.UserRow.__dataclass_fields__["timezone_updated_at"].default is None

    repo_conn = _RecordingConn()
    assert await auth_repo.revoke_all_user_sessions(cast(DbConnection, repo_conn), uid) == 0
    assert "revoked_at = NOW()" in repo_conn.fetched[0][0]
    assert "revoked_at IS NULL" in repo_conn.fetched[0][0]
    await user_repo.clear_password_and_verify_email(
        cast(DbConnection, repo_conn),
        user_id=uid,
        verified_at=now,
    )
    clear_sql = repo_conn.fetchrow_calls[0][0]
    assert "password_hash = NULL" in clear_sql
    assert "COALESCE(email_verified_at, $2)" in clear_sql
