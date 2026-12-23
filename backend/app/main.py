import asyncio
import contextlib
import logging
from collections.abc import AsyncGenerator, Awaitable, Callable
from contextlib import asynccontextmanager
from datetime import UTC, datetime
from typing import Final, Literal

from fastapi import FastAPI, Request, Response
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.api.dependencies import AppSettings, get_database_pool
from app.api.errors import (
    REQUEST_ID_HEADER,
    catalog_exception_handler,
    error_response,
    request_trace_id,
)
from app.api.rate_limit import SlidingWindowRateLimiter
from app.api.v1.router import register_v1_routes
from app.application.runtime import (
    close_database_pool,
    open_database_pool,
    ping_database,
    purge_expired_receipts,
)
from app.config import Settings, load_settings
from app.errors import CatalogException, ErrorDetailItem, load_catalog

_LOGGER = logging.getLogger("yazykoved.api")
_RECEIPT_PURGE_INTERVAL_SECONDS: Final[float] = 300.0
_READINESS_TIMEOUT_SECONDS: Final[float] = 5.0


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


async def _receipt_purge_worker(app: FastAPI) -> None:
    while True:
        await asyncio.sleep(_RECEIPT_PURGE_INTERVAL_SECONDS)
        pool: object = getattr(app.state, "db_pool", None)
        try:
            await purge_expired_receipts(pool, timeout_seconds=_READINESS_TIMEOUT_SECONDS)
        except Exception:
            _LOGGER.warning("Failed to purge expired mutation receipts")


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
    if isinstance(exc, StarletteHTTPException):
        if exc.status_code == 404:
            return error_response(request, "ROUTE_NOT_FOUND")
        if exc.status_code == 405:
            return error_response(request, "METHOD_NOT_ALLOWED")
    return error_response(request, "INTERNAL_SERVER_ERROR")


async def _unhandled_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    _LOGGER.exception("Unhandled server exception", exc_info=exc)
    return error_response(request, "INTERNAL_SERVER_ERROR")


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
        app.state.rate_limiter = SlidingWindowRateLimiter(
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

        purge_task = asyncio.create_task(_receipt_purge_worker(app))
        try:
            yield
        finally:
            purge_task.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await purge_task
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
    app.state.db_pool = None
    app.state.db_pool_lock = asyncio.Lock()
    app.state.db_pool_last_attempt = 0.0
    app.state.rate_limiter = SlidingWindowRateLimiter(max_keys=base_settings.rate_limit_max_keys)

    app.add_middleware(
        CORSMiddleware,
        allow_origins=list(base_settings.cors_allowed_origins),
        allow_credentials=base_settings.cors_allow_credentials,
        allow_methods=list(base_settings.cors_allow_methods),
        allow_headers=list(base_settings.cors_allow_headers),
        expose_headers=[REQUEST_ID_HEADER],
    )

    @app.middleware("http")
    async def _request_id_middleware(
        request: Request,
        call_next: Callable[[Request], Awaitable[Response]],
    ) -> Response:
        trace_id = request_trace_id(request)
        response = await call_next(request)
        response.headers[REQUEST_ID_HEADER] = trace_id
        if request.url.path.startswith("/api/v1/auth/"):
            response.headers["Cache-Control"] = "no-store"
        return response

    app.add_exception_handler(CatalogException, catalog_exception_handler)
    app.add_exception_handler(RequestValidationError, _validation_exception_handler)
    app.add_exception_handler(StarletteHTTPException, _http_exception_handler)
    app.add_exception_handler(Exception, _unhandled_exception_handler)

    _register_health_routes(app)
    register_v1_routes(app)
    return app


app = create_app()
