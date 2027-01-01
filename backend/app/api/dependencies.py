import asyncio
import contextlib
import hmac
import ipaddress
import time
from collections.abc import AsyncIterator
from functools import lru_cache
from typing import Annotated, Final, cast
from uuid import UUID

import jwt
from fastapi import Depends, Header, HTTPException, Request, status

from app.api.rate_limit import SlidingWindowRateLimiter
from app.application.context import AccessSession, ClientContext, Principal, signing_key
from app.application.runtime import (
    AppDbConnection,
    AppDbPool,
    acquire_database_connection,
    is_database_pool,
    is_session_active,
    open_database_pool,
    release_database_connection,
)
from app.config import Settings, load_settings
from app.errors import CatalogException, ErrorDetailItem
from app.infrastructure.email import BrevoEmailClient, EmailSenderProtocol
from app.infrastructure.push import FcmClient

_POOL_RECOVERY_COOLDOWN_SECONDS: Final[float] = 5.0


def get_settings(request: Request) -> Settings:
    state_settings: object = getattr(request.app.state, "settings", None)
    if isinstance(state_settings, Settings):
        return state_settings
    return load_settings()


type IpAddress = ipaddress.IPv4Address | ipaddress.IPv6Address
type IpNetwork = ipaddress.IPv4Network | ipaddress.IPv6Network


def _parse_ip(raw: str | None) -> IpAddress | None:
    if raw is None:
        return None
    cleaned = raw.strip()
    if not cleaned:
        return None
    try:
        return ipaddress.ip_address(cleaned)
    except ValueError:
        return None


@lru_cache(maxsize=16)
def parse_trusted_networks(items: tuple[str, ...]) -> tuple[IpNetwork, ...]:
    networks: list[IpNetwork] = []
    for item in items:
        cleaned = item.strip()
        if not cleaned:
            continue
        with contextlib.suppress(ValueError):
            networks.append(ipaddress.ip_network(cleaned, strict=False))
    return tuple(networks)


def _is_trusted_ip(address: IpAddress, networks: tuple[IpNetwork, ...]) -> bool:
    return any(address in net for net in networks)


def _get_pool_lock(request: Request) -> asyncio.Lock:
    lock: object = getattr(request.app.state, "db_pool_lock", None)
    if isinstance(lock, asyncio.Lock):
        return lock
    created = asyncio.Lock()
    request.app.state.db_pool_lock = created
    return created


async def get_database_pool(request: Request) -> AppDbPool:
    pool: object = getattr(request.app.state, "db_pool", None)
    if is_database_pool(pool):
        return cast("AppDbPool", pool)
    lock = _get_pool_lock(request)
    async with lock:
        pool = getattr(request.app.state, "db_pool", None)
        if is_database_pool(pool):
            return cast("AppDbPool", pool)
        last_attempt_raw: object = getattr(request.app.state, "db_pool_last_attempt", 0.0)
        last_attempt = (
            float(last_attempt_raw) if isinstance(last_attempt_raw, (int, float)) else 0.0
        )
        now = time.monotonic()
        if last_attempt > 0.0 and (now - last_attempt) < _POOL_RECOVERY_COOLDOWN_SECONDS:
            raise CatalogException("DATABASE_UNAVAILABLE")
        request.app.state.db_pool_last_attempt = now
        recovered = await open_database_pool(get_settings(request))
        request.app.state.db_pool = recovered
        return recovered


async def database_connection(
    pool: Annotated[AppDbPool, Depends(get_database_pool)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> AsyncIterator[AppDbConnection]:
    conn = await acquire_database_connection(
        pool,
        timeout_seconds=settings.db_acquire_timeout_seconds,
    )
    try:
        yield conn
    finally:
        await release_database_connection(pool, conn)


get_connection = database_connection

Db = Annotated[AppDbConnection, Depends(database_connection)]
DbPoolDep = Annotated[AppDbPool, Depends(get_database_pool)]
AppSettings = Annotated[Settings, Depends(get_settings)]


def parse_mutation_key(
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> UUID:
    if idempotency_key is None or not idempotency_key.strip():
        raise CatalogException(
            "INVALID_IDEMPOTENCY_KEY",
            details=(ErrorDetailItem(field="Idempotency-Key", issue="missing header"),),
        )
    try:
        parsed = UUID(idempotency_key.strip())
    except ValueError as exc:
        raise CatalogException(
            "INVALID_IDEMPOTENCY_KEY",
            details=(ErrorDetailItem(field="Idempotency-Key", issue="invalid UUID format"),),
        ) from exc
    if parsed.version != 7:
        raise CatalogException(
            "INVALID_IDEMPOTENCY_KEY",
            details=(ErrorDetailItem(field="Idempotency-Key", issue="must be UUIDv7"),),
        )
    return parsed


MutationKey = Annotated[UUID, Depends(parse_mutation_key)]


def request_client_context(request: Request) -> ClientContext:
    settings = get_settings(request)
    raw_peer = request.client.host if request.client is not None and request.client.host else None
    peer_ip = _parse_ip(raw_peer)
    trusted = parse_trusted_networks(settings.trusted_proxy_ips)
    ip_address = str(peer_ip) if peer_ip is not None else None
    if peer_ip is not None and _is_trusted_ip(peer_ip, trusted):
        forwarded = request.headers.get("X-Forwarded-For")
        if forwarded is not None and forwarded.strip():
            for part in reversed(forwarded.split(",")):
                candidate = _parse_ip(part)
                if candidate is None:
                    break
                if not _is_trusted_ip(candidate, trusted):
                    ip_address = str(candidate)
                    break
    return ClientContext(ip_address=ip_address, user_agent=request.headers.get("User-Agent"))


def get_rate_limiter(request: Request) -> SlidingWindowRateLimiter:
    limiter: object = getattr(request.app.state, "rate_limiter", None)
    if isinstance(limiter, SlidingWindowRateLimiter):
        return limiter
    settings = get_settings(request)
    created = SlidingWindowRateLimiter(max_keys=settings.rate_limit_max_keys)
    request.app.state.rate_limiter = created
    return created


def get_auth_rate_limiter(request: Request) -> SlidingWindowRateLimiter:
    limiter: object = getattr(request.app.state, "auth_rate_limiter", None)
    if isinstance(limiter, SlidingWindowRateLimiter):
        return limiter
    settings = get_settings(request)
    created = SlidingWindowRateLimiter(max_keys=settings.rate_limit_max_keys)
    request.app.state.auth_rate_limiter = created
    return created


async def enforce_rate_limit_key(
    request: Request,
    *,
    key: str,
    max_requests: int,
    use_auth_limiter: bool = False,
) -> None:
    settings = get_settings(request)
    if not settings.rate_limit_enabled:
        return
    limiter = get_auth_rate_limiter(request) if use_auth_limiter else get_rate_limiter(request)
    allowed = await limiter.allow(
        key=key,
        max_requests=max_requests,
        window_seconds=settings.rate_limit_window_seconds,
    )
    if not allowed:
        raise CatalogException("RATE_LIMIT_EXCEEDED")


async def enforce_auth_rate_limit(
    request: Request,
    *,
    action: str,
    max_requests: int,
) -> None:
    ctx = request_client_context(request)
    client_key = ctx.ip_address or "unknown"
    await enforce_rate_limit_key(
        request,
        key=f"{action}:{client_key}",
        max_requests=max_requests,
        use_auth_limiter=True,
    )


async def limit_login_requests(request: Request, settings: AppSettings) -> None:
    await enforce_auth_rate_limit(
        request,
        action="auth_login",
        max_requests=settings.rate_limit_login_max,
    )


async def limit_register_requests(request: Request, settings: AppSettings) -> None:
    await enforce_auth_rate_limit(
        request,
        action="auth_register",
        max_requests=settings.rate_limit_register_max,
    )


async def limit_refresh_requests(request: Request, settings: AppSettings) -> None:
    await enforce_auth_rate_limit(
        request,
        action="auth_refresh",
        max_requests=settings.rate_limit_refresh_max,
    )


def _extract_bearer_token(authorization: str | None) -> str:
    if authorization is None or not authorization.strip():
        raise CatalogException("AUTH_TOKEN_MISSING")
    parts = authorization.strip().split(" ", maxsplit=1)
    if len(parts) != 2 or parts[0].lower() != "bearer" or not parts[1].strip():
        raise CatalogException("AUTH_TOKEN_INVALID")
    return parts[1].strip()


def _parse_access_claims(claims: dict[str, object]) -> AccessSession:
    raw_sub = claims.get("sub")
    raw_sid = claims.get("sid")
    raw_fp = claims.get("fp")
    if not isinstance(raw_sub, str) or not isinstance(raw_sid, str):
        raise CatalogException("AUTH_TOKEN_INVALID")
    if not isinstance(raw_fp, str) or not raw_fp.strip():
        raise CatalogException("AUTH_TOKEN_INVALID")
    try:
        user_id = UUID(raw_sub)
        session_id = UUID(raw_sid)
    except ValueError as exc:
        raise CatalogException("AUTH_TOKEN_INVALID") from exc
    return AccessSession(
        principal=Principal(user_id=user_id, session_id=session_id),
        fingerprint=raw_fp,
    )


def verify_access_token(
    settings: AppSettings,
    authorization: Annotated[str | None, Header(alias="Authorization")] = None,
) -> AccessSession:
    token = _extract_bearer_token(authorization)
    try:
        decoded: dict[str, object] = jwt.decode(
            token,
            signing_key(settings),
            algorithms=[settings.jwt_algorithm],
            audience=settings.jwt_audience,
            issuer=settings.jwt_issuer,
            options={"require": ["sub", "sid", "fp", "exp", "iat", "iss", "aud"]},
        )
    except jwt.ExpiredSignatureError as exc:
        raise CatalogException("AUTH_TOKEN_EXPIRED") from exc
    except jwt.InvalidTokenError as exc:
        raise CatalogException("AUTH_TOKEN_INVALID") from exc
    return _parse_access_claims(decoded)


SignedAccess = Annotated[AccessSession, Depends(verify_access_token)]


async def require_principal(access: SignedAccess, conn: Db) -> Principal:
    active = await is_session_active(
        conn,
        session_id=access.principal.session_id,
        user_id=access.principal.user_id,
    )
    if not active:
        raise CatalogException("AUTH_TOKEN_INVALID")
    return access.principal


AuthUser = Annotated[Principal, Depends(require_principal)]


async def limit_heavy_user_requests(
    request: Request,
    principal: AuthUser,
    settings: AppSettings,
) -> None:
    route: object = request.scope.get("route")
    raw_route_path: object = getattr(route, "path", None)
    route_path = (
        raw_route_path if isinstance(raw_route_path, str) and raw_route_path else request.url.path
    )
    route_key = f"{request.method}:{route_path}"
    await enforce_rate_limit_key(
        request,
        key=f"heavy:{principal.user_id}:{route_key}",
        max_requests=settings.rate_limit_heavy_max,
    )


def get_fcm_client(request: Request) -> FcmClient:
    client: object = getattr(request.app.state, "fcm_client", None)
    if isinstance(client, FcmClient):
        return client
    created = FcmClient(get_settings(request))
    request.app.state.fcm_client = created
    return created


def get_email_sender(request: Request) -> EmailSenderProtocol:
    sender: object = getattr(request.app.state, "email_sender", None)
    if sender is not None and hasattr(sender, "send_otp_email"):
        return cast("EmailSenderProtocol", sender)
    created = BrevoEmailClient(get_settings(request))
    request.app.state.email_sender = created
    return created


def require_email_otp_enabled(settings: AppSettings) -> None:
    if not settings.is_email_otp_ready:
        raise CatalogException("AUTH_EMAIL_OTP_DISABLED")


EmailSenderDep = Annotated[EmailSenderProtocol, Depends(get_email_sender)]


FcmClientDep = Annotated[FcmClient, Depends(get_fcm_client)]


def require_internal_cron_secret(
    settings: AppSettings,
    cron_secret: Annotated[str | None, Header(alias="X-Internal-Cron-Secret")] = None,
) -> None:
    configured = settings.internal_cron_secret.get_secret_value().strip()
    provided = cron_secret.strip() if cron_secret is not None else ""
    if (
        not configured
        or not provided
        or not hmac.compare_digest(configured.encode("utf-8"), provided.encode("utf-8"))
    ):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Forbidden",
        )
