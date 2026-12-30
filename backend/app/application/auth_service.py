import asyncio
import contextlib
import hashlib
import json
import secrets
from collections.abc import AsyncGenerator
from contextlib import asynccontextmanager
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from typing import Final, cast
from uuid import UUID, uuid7

import asyncpg
import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError, VerifyMismatchError

from app.application import build_user_profile, encode_model, model_decoder
from app.application.context import ClientContext, Principal, signing_key
from app.config import Settings
from app.domain.time_utils import normalize_timezone
from app.errors import CatalogException, ErrorDetailItem
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection, DbPool
from app.infrastructure.db.repositories import auth_repo, economy_repo, league_repo, user_repo
from app.infrastructure.oauth import (
    DefaultOAuthVerifier,
    OAuthVerifierProtocol,
    VerifiedOAuthIdentity,
)
from app.schemas.auth import (
    AuthSessionResponse,
    LoginRequest,
    LogoutRequest,
    OAuthLoginRequest,
    OAuthSessionResponse,
    RegisterRequest,
    TokenRefreshRequest,
    TokenType,
    UpdateProfileRequest,
    UserProfileResponse,
)
from app.schemas.common import AuthProvider

_PASSWORD_HASHER = PasswordHasher()
_DUMMY_ARGON2_PARTS: Final[tuple[str, ...]] = (
    "$argon2id$v=19$m=65536,t=3,p=4$",
    "p9YsWXjcFuf+0iEk86XnDw$",
    "6j9NypzAsgoF0OLhwuxuUeK6XiyNmNTy10T/WGzD0GQ",
)
_DUMMY_PASSWORD_HASH: Final[str] = "".join(_DUMMY_ARGON2_PARTS)
_PASSWORD_HASH_SEMAPHORE: Final[asyncio.Semaphore] = asyncio.Semaphore(2)


@dataclass(frozen=True, slots=True)
class RegisteredUserReceipt:
    user_id: UUID


def encode_registered_receipt(receipt: RegisteredUserReceipt) -> bytes:
    return json.dumps({"user_id": str(receipt.user_id)}).encode("utf-8")


def decode_registered_receipt(raw: bytes) -> RegisteredUserReceipt:
    parsed: object = json.loads(raw.decode("utf-8"))
    if not isinstance(parsed, dict):
        raise ValueError("Invalid register receipt")
    mapping = cast(dict[object, object], parsed)
    raw_uid = mapping.get("user_id")
    if not isinstance(raw_uid, str):
        raise ValueError("Invalid register receipt")
    return RegisteredUserReceipt(user_id=UUID(raw_uid))


async def hash_password_async(plain_password: str) -> str:
    async with _PASSWORD_HASH_SEMAPHORE:
        return await asyncio.to_thread(_PASSWORD_HASHER.hash, plain_password)


async def verify_password_async(password_hash: str, plain_password: str) -> None:
    async with _PASSWORD_HASH_SEMAPHORE:
        await asyncio.to_thread(_verify_password, password_hash, plain_password)


@asynccontextmanager
async def _pool_connection(pool: DbPool, settings: Settings) -> AsyncGenerator[DbConnection]:
    try:
        conn = await pool.acquire(timeout=settings.db_acquire_timeout_seconds)
    except (asyncpg.PostgresError, TimeoutError, OSError) as exc:
        raise CatalogException("DATABASE_UNAVAILABLE") from exc
    try:
        yield conn
    finally:
        await pool.release(conn)


@dataclass(frozen=True, slots=True)
class _IssuedTokenPair:
    access_token: str
    refresh_token: str
    refresh_token_hash: str
    expires_at: datetime


@dataclass(frozen=True, slots=True)
class _RefreshOutcome:
    session: AuthSessionResponse | None
    error_code: str | None


def _hash_refresh_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def _issue_token_pair(
    settings: Settings,
    *,
    user_id: UUID,
    session_id: UUID,
    device_fingerprint: str,
    now: datetime,
) -> _IssuedTokenPair:
    now_ts = int(now.timestamp())
    claims: dict[str, object] = {
        "sub": str(user_id),
        "sid": str(session_id),
        "fp": device_fingerprint,
        "iss": settings.jwt_issuer,
        "aud": settings.jwt_audience,
        "iat": now_ts,
        "exp": now_ts + settings.jwt_access_token_ttl_seconds,
    }
    access_token = jwt.encode(claims, signing_key(settings), algorithm=settings.jwt_algorithm)
    refresh_token = secrets.token_urlsafe(48)
    refresh_hash = _hash_refresh_token(refresh_token)
    expires_at = now + timedelta(days=settings.jwt_refresh_token_ttl_days)
    return _IssuedTokenPair(
        access_token=access_token,
        refresh_token=refresh_token,
        refresh_token_hash=refresh_hash,
        expires_at=expires_at,
    )


def _verify_password(password_hash: str, plain_password: str) -> None:
    try:
        _PASSWORD_HASHER.verify(password_hash, plain_password)
    except (VerifyMismatchError, VerificationError, InvalidHashError) as exc:
        raise CatalogException("AUTH_INVALID_CREDENTIALS") from exc


async def _create_auth_session_response(
    conn: DbConnection,
    *,
    settings: Settings,
    user_id: UUID,
    device_fingerprint: str,
    client_context: ClientContext,
    now: datetime,
) -> AuthSessionResponse:
    user = await user_repo.find_user(conn, user_id=user_id)
    if user is None:
        raise CatalogException("USER_NOT_FOUND")
    interests = await user_repo.get_user_interests(conn, user.id)
    session_id = uuid7()
    family_id = uuid7()
    tokens = _issue_token_pair(
        settings,
        user_id=user.id,
        session_id=session_id,
        device_fingerprint=device_fingerprint,
        now=now,
    )
    await auth_repo.issue_refresh_session(
        conn,
        user_id=user.id,
        family_id=family_id,
        token_hash=tokens.refresh_token_hash,
        device_fingerprint=device_fingerprint,
        expires_at=tokens.expires_at,
        user_agent=client_context.user_agent,
        ip_address=client_context.ip_address,
        session_id=session_id,
    )
    return AuthSessionResponse(
        access_token=tokens.access_token,
        refresh_token=tokens.refresh_token,
        token_type=TokenType.BEARER,
        expires_in_seconds=settings.jwt_access_token_ttl_seconds,
        user=build_user_profile(user, interests),
    )


def validate_timezone(raw: str | None) -> str:
    try:
        return normalize_timezone(raw)
    except ValueError as exc:
        raise CatalogException(
            "VALIDATION_ERROR",
            details=(ErrorDetailItem(field="timezone", issue="invalid IANA timezone"),),
        ) from exc


async def register_account(
    pool: DbPool,
    *,
    settings: Settings,
    request_body: RegisterRequest,
    mutation_key: UUID,
    client_context: ClientContext,
) -> AuthSessionResponse:
    timezone = validate_timezone(request_body.timezone)
    password_hash = await hash_password_async(request_body.password)
    async with _pool_connection(pool, settings) as conn:
        async def _execute() -> RegisteredUserReceipt:
            now = datetime.now(UTC)
            user = await user_repo.create_user(
                conn,
                email=str(request_body.email),
                password_hash=password_hash,
                display_name=request_body.display_name.strip(),
                native_language=request_body.native_language.strip(),
                target_language=request_body.target_language.strip(),
                timezone=timezone,
            )
            if request_body.interests:
                await user_repo.replace_user_interests(conn, user.id, request_body.interests)
            await economy_repo.ensure_default_quests(
                conn,
                user_id=user.id,
                now=now,
                timezone=timezone,
            )
            await league_repo.join_active_league(conn, tier="bronze", user_id=user.id, now=now)
            return RegisteredUserReceipt(user_id=user.id)

        payload_without_secret: dict[str, object] = {
            "email": str(request_body.email).strip().lower(),
            "display_name": request_body.display_name.strip(),
            "native_language": request_body.native_language.strip(),
            "target_language": request_body.target_language.strip(),
            "timezone": timezone,
            "interests": list(request_body.interests),
            "device_fingerprint": request_body.device_fingerprint,
        }
        replay = await replay_mutation(
            conn,
            scope="auth:register",
            key=mutation_key,
            operation="registerAccount",
            payload=payload_without_secret,
            execute=_execute,
            encode=encode_registered_receipt,
            decode=decode_registered_receipt,
            resolve_user_id=lambda receipt: receipt.user_id,
            ttl_seconds=min(settings.idempotency_receipt_ttl_seconds, 300),
        )
        if replay.replayed:
            existing_user = await user_repo.find_user(conn, user_id=replay.value.user_id)
            if existing_user is None or existing_user.password_hash is None:
                with contextlib.suppress(CatalogException):
                    await verify_password_async(_DUMMY_PASSWORD_HASH, request_body.password)
                raise CatalogException("AUTH_INVALID_CREDENTIALS")
            await verify_password_async(existing_user.password_hash, request_body.password)
        async with conn.transaction():
            return await _create_auth_session_response(
                conn,
                settings=settings,
                user_id=replay.value.user_id,
                device_fingerprint=request_body.device_fingerprint,
                client_context=client_context,
                now=datetime.now(UTC),
            )


async def login_account(
    pool: DbPool,
    *,
    settings: Settings,
    request_body: LoginRequest,
    client_context: ClientContext,
) -> AuthSessionResponse:
    async with _pool_connection(pool, settings) as lookup_conn:
        user = await user_repo.find_user(lookup_conn, email=str(request_body.email))

    if user is None or user.password_hash is None:
        with contextlib.suppress(CatalogException):
            await verify_password_async(_DUMMY_PASSWORD_HASH, request_body.password)
        raise CatalogException("AUTH_INVALID_CREDENTIALS")
    await verify_password_async(user.password_hash, request_body.password)

    now = datetime.now(UTC)
    async with _pool_connection(pool, settings) as write_conn, write_conn.transaction():
        return await _create_auth_session_response(
            write_conn,
            settings=settings,
            user_id=user.id,
            device_fingerprint=request_body.device_fingerprint,
            client_context=client_context,
            now=now,
        )


def _resolve_oauth_email(identity: VerifiedOAuthIdentity) -> tuple[str, bool]:
    if identity.email is not None and identity.email_verified:
        return identity.email.strip().lower(), True
    if identity.provider == AuthProvider.VK:
        safe_sub = hashlib.sha256(identity.subject.encode("utf-8")).hexdigest()[:24]
        return f"vk-{safe_sub}@users.yazykoved.app", False
    raise CatalogException("AUTH_OAUTH_EMAIL_REQUIRED")


def _resolve_oauth_display_name(identity: VerifiedOAuthIdentity, email: str) -> str:
    if identity.display_name:
        cleaned = identity.display_name.strip()[:120]
        if cleaned:
            return cleaned
    local_part = email.split("@", 1)[0].strip()[:120]
    return local_part if local_part else "Learner"


async def _resolve_or_create_oauth_user(
    conn: DbConnection,
    *,
    identity: VerifiedOAuthIdentity,
    request_body: OAuthLoginRequest,
    timezone: str,
    now: datetime,
) -> tuple[UUID, bool]:
    existing_identity = await auth_repo.find_auth_identity(
        conn,
        provider=identity.provider.value,
        provider_subject=identity.subject,
    )
    if existing_identity is not None:
        return existing_identity.user_id, False

    resolved_email, can_link_by_email = _resolve_oauth_email(identity)
    if can_link_by_email:
        existing_user = await user_repo.find_user(conn, email=resolved_email)
        if existing_user is not None:
            locked_user = await user_repo.find_user(
                conn,
                user_id=existing_user.id,
                for_update=True,
            )
            if locked_user is None:
                raise CatalogException("USER_NOT_FOUND")
            if locked_user.email_verified_at is None:
                await user_repo.clear_password_and_verify_email(
                    conn,
                    user_id=locked_user.id,
                    verified_at=now,
                )
                await auth_repo.revoke_all_user_sessions(conn, locked_user.id)
            await auth_repo.upsert_auth_identity(
                conn,
                user_id=locked_user.id,
                provider=identity.provider.value,
                provider_subject=identity.subject,
                provider_email=identity.email,
            )
            return locked_user.id, False

    display_name = _resolve_oauth_display_name(identity, resolved_email)
    created_user = await user_repo.create_user(
        conn,
        email=resolved_email,
        password_hash=None,
        display_name=display_name,
        native_language=request_body.native_language.strip(),
        target_language=request_body.target_language.strip(),
        timezone=timezone,
        email_verified_at=now if can_link_by_email else None,
    )
    await auth_repo.upsert_auth_identity(
        conn,
        user_id=created_user.id,
        provider=identity.provider.value,
        provider_subject=identity.subject,
        provider_email=identity.email,
    )
    if request_body.interests:
        await user_repo.replace_user_interests(conn, created_user.id, request_body.interests)
    await economy_repo.ensure_default_quests(
        conn,
        user_id=created_user.id,
        now=now,
        timezone=timezone,
    )
    await league_repo.join_active_league(conn, tier="bronze", user_id=created_user.id, now=now)
    return created_user.id, True


async def oauth_login(
    pool: DbPool,
    *,
    settings: Settings,
    provider: AuthProvider,
    request_body: OAuthLoginRequest,
    client_context: ClientContext,
    verifier: OAuthVerifierProtocol | None = None,
) -> OAuthSessionResponse:
    timezone = validate_timezone(request_body.timezone)
    active_verifier = verifier if verifier is not None else DefaultOAuthVerifier()
    identity = await active_verifier.verify(
        provider=provider,
        request_body=request_body,
        settings=settings,
    )
    now = datetime.now(UTC)
    async with _pool_connection(pool, settings) as conn, conn.transaction():
        user_id, is_new_user = await _resolve_or_create_oauth_user(
            conn,
            identity=identity,
            request_body=request_body,
            timezone=timezone,
            now=now,
        )
        session = await _create_auth_session_response(
            conn,
            settings=settings,
            user_id=user_id,
            device_fingerprint=request_body.device_fingerprint,
            client_context=client_context,
            now=now,
        )
        return OAuthSessionResponse(
            access_token=session.access_token,
            refresh_token=session.refresh_token,
            token_type=session.token_type,
            expires_in_seconds=session.expires_in_seconds,
            user=session.user,
            is_new_user=is_new_user,
        )


async def _evaluate_refresh_in_tx(
    conn: DbConnection,
    *,
    settings: Settings,
    request_body: TokenRefreshRequest,
    client_context: ClientContext,
) -> _RefreshOutcome:
    now = datetime.now(UTC)
    token_hash = _hash_refresh_token(request_body.refresh_token)
    session = await auth_repo.get_refresh_session_by_token_hash(conn, token_hash, for_update=True)
    if session is None:
        return _RefreshOutcome(session=None, error_code="AUTH_REFRESH_INVALID")
    if session.replaced_by is not None:
        await auth_repo.revoke_sessions(conn, family_id=session.family_id)
        return _RefreshOutcome(session=None, error_code="AUTH_REFRESH_REUSE_DETECTED")
    if session.revoked_at is not None:
        return _RefreshOutcome(session=None, error_code="AUTH_REFRESH_INVALID")
    if session.expires_at <= now or session.device_fingerprint != request_body.device_fingerprint:
        await auth_repo.revoke_sessions(conn, session_id=session.id)
        return _RefreshOutcome(session=None, error_code="AUTH_REFRESH_INVALID")

    user = await user_repo.find_user(conn, user_id=session.user_id)
    if user is None:
        await auth_repo.revoke_sessions(conn, session_id=session.id)
        return _RefreshOutcome(session=None, error_code="AUTH_REFRESH_INVALID")

    new_session_id = uuid7()
    tokens = _issue_token_pair(
        settings,
        user_id=user.id,
        session_id=new_session_id,
        device_fingerprint=request_body.device_fingerprint,
        now=now,
    )
    await auth_repo.issue_refresh_session(
        conn,
        user_id=user.id,
        family_id=session.family_id,
        token_hash=tokens.refresh_token_hash,
        device_fingerprint=request_body.device_fingerprint,
        expires_at=tokens.expires_at,
        user_agent=client_context.user_agent,
        ip_address=client_context.ip_address,
        session_id=new_session_id,
        replace_session_id=session.id,
    )
    interests = await user_repo.get_user_interests(conn, user.id)
    response = AuthSessionResponse(
        access_token=tokens.access_token,
        refresh_token=tokens.refresh_token,
        token_type=TokenType.BEARER,
        expires_in_seconds=settings.jwt_access_token_ttl_seconds,
        user=build_user_profile(user, interests),
    )
    return _RefreshOutcome(session=response, error_code=None)


async def refresh_access_token(
    conn: DbConnection,
    *,
    settings: Settings,
    request_body: TokenRefreshRequest,
    client_context: ClientContext,
) -> AuthSessionResponse:
    async with conn.transaction():
        outcome = await _evaluate_refresh_in_tx(
            conn,
            settings=settings,
            request_body=request_body,
            client_context=client_context,
        )
    if outcome.error_code is not None or outcome.session is None:
        raise CatalogException(outcome.error_code or "AUTH_REFRESH_INVALID")
    return outcome.session


async def logout_session(
    conn: DbConnection,
    *,
    principal: Principal,
    request_body: LogoutRequest,
) -> None:
    token_hash = _hash_refresh_token(request_body.refresh_token)
    async with conn.transaction():
        session = await auth_repo.get_refresh_session_by_token_hash(
            conn,
            token_hash,
            for_update=True,
        )
        if session is not None and session.user_id == principal.user_id:
            await auth_repo.revoke_sessions(conn, session_id=session.id)
        await auth_repo.revoke_sessions(conn, session_id=principal.session_id)


async def get_current_user(
    conn: DbConnection,
    *,
    principal: Principal,
) -> UserProfileResponse:
    user = await user_repo.find_user(conn, user_id=principal.user_id)
    if user is None:
        raise CatalogException("USER_NOT_FOUND")
    interests = await user_repo.get_user_interests(conn, user.id)
    return build_user_profile(user, interests)


async def update_current_user(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: UpdateProfileRequest,
    mutation_key: UUID,
) -> UserProfileResponse:
    async def _execute() -> UserProfileResponse:
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        display_name = (
            request_body.display_name
            if request_body.display_name is not None
            else user.display_name
        )
        daily_goal_xp = (
            request_body.daily_goal_xp
            if request_body.daily_goal_xp is not None
            else user.daily_goal_xp
        )
        preferred_session_mode = (
            request_body.preferred_session_mode.value
            if request_body.preferred_session_mode is not None
            else user.preferred_session_mode
        )
        now = datetime.now(UTC)
        timezone_updated_at: datetime | None = None
        if request_body.timezone is not None:
            validated_tz = validate_timezone(request_body.timezone)
            if validated_tz != user.timezone:
                if user.timezone_updated_at is not None and (
                    now - user.timezone_updated_at
                ) < timedelta(hours=24):
                    raise CatalogException(
                        "RATE_LIMIT_EXCEEDED",
                        details=(
                            ErrorDetailItem(
                                field="timezone",
                                issue="timezone change cooldown active",
                            ),
                        ),
                    )
                timezone_updated_at = now
            timezone = validated_tz
        else:
            timezone = user.timezone
        updated_user = await user_repo.update_user_profile(
            conn,
            user_id=user.id,
            display_name=display_name,
            daily_goal_xp=daily_goal_xp,
            preferred_session_mode=preferred_session_mode,
            timezone=timezone,
            timezone_updated_at=timezone_updated_at,
        )
        if request_body.interests is not None:
            interests = await user_repo.replace_user_interests(
                conn,
                user.id,
                request_body.interests,
            )
        else:
            interests = await user_repo.get_user_interests(conn, user.id)
        return build_user_profile(updated_user, interests)

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:profile:update",
        key=mutation_key,
        operation="updateCurrentUser",
        payload=request_body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(UserProfileResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def delete_current_user(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    mutation_key: UUID,
) -> None:
    async def _execute() -> None:
        active = await auth_repo.is_session_active(
            conn,
            session_id=principal.session_id,
            user_id=principal.user_id,
        )
        if not active:
            raise CatalogException("AUTH_TOKEN_INVALID")
        deleted = await user_repo.delete_user_with_ledger_cascade(conn, principal.user_id)
        if not deleted:
            raise CatalogException("USER_NOT_FOUND")

    user_digest = hashlib.sha256(str(principal.user_id).encode("utf-8")).hexdigest()
    await replay_mutation(
        conn,
        scope=f"deleted:{user_digest}:delete",
        key=mutation_key,
        operation="deleteCurrentUser",
        payload={"user_digest": user_digest},
        execute=_execute,
        encode=lambda _: b"",
        decode=lambda _: None,
        user_id=None,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
