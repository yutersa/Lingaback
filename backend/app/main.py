import asyncio
import contextlib
import logging
from collections.abc import AsyncGenerator, Callable
from contextlib import asynccontextmanager
from datetime import UTC, datetime
from typing import Final, Literal, cast

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict
from starlette.datastructures import Headers, MutableHeaders
from starlette.exceptions import HTTPException as StarletteHTTPException
from starlette.types import ASGIApp, Message, Receive, Scope, Send

from app.api.dependencies import AppSettings, get_database_pool
from app.api.errors import (
    REQUEST_ID_HEADER,
    catalog_exception_handler,
    error_response,
    request_trace_id,
)
from app.api.rate_limit import SlidingWindowRateLimiter
from app.api.v1.router import register_v1_routes
from app.application import notification_service
from app.application.runtime import (
    AppDbPool,
    acquire_database_connection,
    close_database_pool,
    is_database_pool,
    open_database_pool,
    ping_database,
    release_database_connection,
)
from app.config import Settings, load_settings
from app.errors import CatalogException, ErrorDetailItem, ErrorResponse, load_catalog
from app.infrastructure.email import BrevoEmailClient
from app.infrastructure.push import FcmClient

_LOGGER = logging.getLogger("yazykoved.api")
_READINESS_TIMEOUT_SECONDS: Final[float] = 5.0
MAX_REQUEST_BODY_BYTES: Final[int] = 524_288


class _RequestBodyTooLargeError(Exception):
    pass


def _payload_too_large_response(request: Request) -> JSONResponse:
    trace_id = request_trace_id(request)
    body = ErrorResponse(
        error_code="PAYLOAD_TOO_LARGE",
        message="Request body exceeds maximum allowed size",
        details=[],
        trace_id=trace_id,
        timestamp=datetime.now(UTC),
    )
    return JSONResponse(
        status_code=413,
        content=body.model_dump(mode="json"),
        headers={REQUEST_ID_HEADER: trace_id},
    )


async def _payload_too_large_exception_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    del exc
    return _payload_too_large_response(request)


def _content_length_exceeds(scope: Scope, max_body_bytes: int) -> bool:
    for raw_val in Headers(scope=scope).getlist("content-length"):
        try:
            if int(raw_val.strip()) > max_body_bytes:
                return True
        except ValueError:
            continue
    return False


def _request_chunk_length(message: Message) -> int:
    if message["type"] != "http.request":
        return 0
    chunk: object = message.get("body", b"")
    return len(chunk) if isinstance(chunk, (bytes, bytearray)) else 0


class _RequestBodyLimitMiddleware:
    def __init__(
        self,
        app: ASGIApp,
        *,
        max_body_bytes: int = MAX_REQUEST_BODY_BYTES,
    ) -> None:
        self._app = app
        self._max_body_bytes = max_body_bytes

    def _wrap_receive(self, receive: Receive) -> Receive:
        received_bytes = 0
        limit = self._max_body_bytes

        async def _limited_receive() -> Message:
            nonlocal received_bytes
            message = await receive()
            received_bytes += _request_chunk_length(message)
            if received_bytes > limit:
                raise _RequestBodyTooLargeError()
            return message

        return _limited_receive

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self._app(scope, receive, send)
            return
        if _content_length_exceeds(scope, self._max_body_bytes):
            response = _payload_too_large_response(Request(scope))
            await response(scope, receive, send)
            return

        response_started = False

        async def _tracked_send(message: Message) -> None:
            nonlocal response_started
            if message["type"] == "http.response.start":
                response_started = True
            await send(message)

        try:
            await self._app(scope, self._wrap_receive(receive), _tracked_send)
        except _RequestBodyTooLargeError:
            if response_started:
                raise
            response = _payload_too_large_response(Request(scope))
            await response(scope, receive, send)


class _SecurityHeadersMiddleware:
    def __init__(self, app: ASGIApp, *, enable_hsts: bool) -> None:
        self._app = app
        self._enable_hsts = enable_hsts

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self._app(scope, receive, send)
            return
        request = Request(scope)
        trace_id = request_trace_id(request)
        path = str(scope.get("path", ""))

        async def _send_with_headers(message: Message) -> None:
            if message["type"] == "http.response.start":
                headers = MutableHeaders(scope=message)
                headers[REQUEST_ID_HEADER] = trace_id
                headers["X-Content-Type-Options"] = "nosniff"
                headers["Referrer-Policy"] = "no-referrer"
                if self._enable_hsts:
                    headers["Strict-Transport-Security"] = (
                        "max-age=31536000; includeSubDomains"
                    )
                if path.startswith("/api/v1/auth/"):
                    headers["Cache-Control"] = "no-store"
            await send(message)

        await self._app(scope, receive, _send_with_headers)


class HealthStatusResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    status: Literal["ok"]
    service: str
    timestamp: datetime


class ReadinessStatusResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    status: Literal["ready"]
    database: Literal["ok"]
    timestamp: datetime


async def _validation_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    if not isinstance(exc, RequestValidationError):
        return error_response(request, "INTERNAL_SERVER_ERROR")
    details: list[ErrorDetailItem] = []
    has_idempotency_error = False
    for raw_err in exc.errors():
        loc = raw_err.get("loc", ())
        parts = [str(part) for part in loc]
        if any(part.lower() == "idempotency-key" for part in parts):
            has_idempotency_error = True
        field_name = ".".join(parts) if parts else "request"
        issue_msg = str(raw_err.get("msg", "invalid value"))
        details.append(ErrorDetailItem(field=field_name, issue=issue_msg))
    code = "INVALID_IDEMPOTENCY_KEY" if has_idempotency_error else "VALIDATION_ERROR"
    return error_response(request, code, details=details)


async def _http_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    if isinstance(exc.__cause__, _RequestBodyTooLargeError):
        return _payload_too_large_response(request)
    if isinstance(exc, StarletteHTTPException):
        if exc.status_code == 403:
            trace_id = request_trace_id(request)
            body = ErrorResponse(
                error_code="FORBIDDEN",
                message="Forbidden",
                details=[],
                trace_id=trace_id,
                timestamp=datetime.now(UTC),
            )
            return JSONResponse(
                status_code=403,
                content=body.model_dump(mode="json"),
                headers={REQUEST_ID_HEADER: trace_id},
            )
        if exc.status_code == 404:
            return error_response(request, "ROUTE_NOT_FOUND")
        if exc.status_code == 405:
            return error_response(request, "METHOD_NOT_ALLOWED")
    return error_response(request, "INTERNAL_SERVER_ERROR")


async def _unhandled_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    _LOGGER.exception("Unhandled server exception", exc_info=exc)
    return error_response(request, "INTERNAL_SERVER_ERROR")


async def _push_scheduler_loop(app: FastAPI, *, interval_seconds: int) -> None:
    while True:
        await asyncio.sleep(interval_seconds)
        pool_obj: object = getattr(app.state, "db_pool", None)
        if not is_database_pool(pool_obj):
            continue
        pool = cast("AppDbPool", pool_obj)
        settings = cast("Settings", app.state.settings)
        fcm_client = cast("FcmClient", app.state.fcm_client)
        try:
            conn = await acquire_database_connection(
                pool,
                timeout_seconds=settings.db_acquire_timeout_seconds,
            )
            try:
                await notification_service.dispatch_scheduled_notifications(
                    conn,
                    settings=settings,
                    client=fcm_client,
                )
            finally:
                await release_database_connection(pool, conn)
        except asyncio.CancelledError:
            raise
        except Exception:
            _LOGGER.exception("Scheduled push notification dispatch failed")


def _build_lifespan(
    override_settings: Settings | None,
) -> Callable[[FastAPI], contextlib.AbstractAsyncContextManager[None]]:
    @asynccontextmanager
    async def _lifespan(app: FastAPI) -> AsyncGenerator[None]:
        active_settings = override_settings if override_settings is not None else load_settings()
        active_settings.validate_api_secrets()
        logging.basicConfig(level=getattr(logging, active_settings.log_level, logging.INFO))
        app.state.settings = active_settings
        app.state.error_catalog = load_catalog(active_settings.error_catalog_path)
        app.state.fcm_client = FcmClient(active_settings)
        app.state.email_sender = BrevoEmailClient(active_settings)
        app.state.rate_limiter = SlidingWindowRateLimiter(
            max_keys=active_settings.rate_limit_max_keys,
        )
        app.state.auth_rate_limiter = SlidingWindowRateLimiter(
            max_keys=active_settings.rate_limit_max_keys,
        )
        app.state.db_pool_lock = asyncio.Lock()
        app.state.db_pool_last_attempt = 0.0

        existing_pool: object = getattr(app.state, "db_pool", None)
        if existing_pool is None:
            try:
                app.state.db_pool = await open_database_pool(active_settings)
            except CatalogException:
                _LOGGER.warning("Database pool unavailable during startup; continuing degraded")
                app.state.db_pool = None

        scheduler_task: asyncio.Task[None] | None = None
        if active_settings.push_scheduler_interval_seconds > 0:
            scheduler_task = asyncio.create_task(
                _push_scheduler_loop(
                    app,
                    interval_seconds=active_settings.push_scheduler_interval_seconds,
                )
            )

        try:
            yield
        finally:
            if scheduler_task is not None:
                scheduler_task.cancel()
                with contextlib.suppress(asyncio.CancelledError):
                    await scheduler_task
            email_sender: object = getattr(app.state, "email_sender", None)
            if isinstance(email_sender, BrevoEmailClient):
                await email_sender.aclose()
            active_pool: object = getattr(app.state, "db_pool", None)
            await close_database_pool(active_pool)
            app.state.db_pool = None

    return _lifespan


def _register_health_routes(app: FastAPI) -> None:
    @app.get(
        "/healthz",
        tags=["Health"],
        operation_id="getLivenessProbe",
        response_model=HealthStatusResponse,
    )
    async def get_liveness_probe(settings: AppSettings) -> HealthStatusResponse:
        return HealthStatusResponse(
            status="ok",
            service=settings.app_name,
            timestamp=datetime.now(UTC),
        )

    @app.get(
        "/readyz",
        tags=["Health"],
        operation_id="getReadinessProbe",
        response_model=ReadinessStatusResponse,
    )
    async def get_readiness_probe(request: Request) -> ReadinessStatusResponse:
        pool = await get_database_pool(request)
        await ping_database(pool, timeout_seconds=_READINESS_TIMEOUT_SECONDS)
        return ReadinessStatusResponse(
            status="ready",
            database="ok",
            timestamp=datetime.now(UTC),
        )


def create_app(settings: Settings | None = None) -> FastAPI:
    base_settings = settings if settings is not None else load_settings()
    is_prod = base_settings.app_env == "production"
    app = FastAPI(
        title="Yazykoved (Lingaback) Backend API Contract",
        version="1.0.0",
        lifespan=_build_lifespan(settings),
        docs_url=None if is_prod else "/docs",
        redoc_url=None if is_prod else "/redoc",
        openapi_url=None if is_prod else "/openapi.json",
    )
    app.state.settings = base_settings
    app.state.fcm_client = FcmClient(base_settings)
    app.state.email_sender = BrevoEmailClient(base_settings)
    app.state.db_pool = None
    app.state.db_pool_lock = asyncio.Lock()
    app.state.db_pool_last_attempt = 0.0
    app.state.rate_limiter = SlidingWindowRateLimiter(max_keys=base_settings.rate_limit_max_keys)
    app.state.auth_rate_limiter = SlidingWindowRateLimiter(
        max_keys=base_settings.rate_limit_max_keys,
    )

    app.add_middleware(
        _RequestBodyLimitMiddleware,
        max_body_bytes=MAX_REQUEST_BODY_BYTES,
    )
    app.add_middleware(
        CORSMiddleware,
        allow_origins=list(base_settings.cors_allowed_origins),
        allow_credentials=base_settings.cors_allow_credentials,
        allow_methods=list(base_settings.cors_allow_methods),
        allow_headers=list(base_settings.cors_allow_headers),
        expose_headers=[REQUEST_ID_HEADER],
    )
    app.add_middleware(
        _SecurityHeadersMiddleware,
        enable_hsts=is_prod,
    )

    app.add_exception_handler(_RequestBodyTooLargeError, _payload_too_large_exception_handler)
    app.add_exception_handler(CatalogException, catalog_exception_handler)
    app.add_exception_handler(RequestValidationError, _validation_exception_handler)
    app.add_exception_handler(StarletteHTTPException, _http_exception_handler)
    app.add_exception_handler(Exception, _unhandled_exception_handler)

    _register_health_routes(app)
    register_v1_routes(app)
    return app


app = create_app()
