import re
from collections.abc import Mapping, Sequence
from datetime import UTC, datetime
from typing import Final
from uuid import uuid7

from fastapi import Request
from fastapi.responses import JSONResponse

from app.errors import (
    CatalogEntry,
    CatalogException,
    ErrorCatalog,
    ErrorDetailItem,
    ErrorResponse,
    load_catalog,
)

REQUEST_ID_HEADER: Final[str] = "X-Request-Id"
_SAFE_TRACE_ID_RE: Final[re.Pattern[str]] = re.compile(r"^[A-Za-z0-9._-]{1,128}$")

__all__ = [
    "REQUEST_ID_HEADER",
    "CatalogEntry",
    "CatalogException",
    "ErrorCatalog",
    "ErrorDetailItem",
    "ErrorResponse",
    "catalog_exception_handler",
    "error_response",
    "load_catalog",
    "request_trace_id",
]


def request_trace_id(request: Request) -> str:
    state_trace: object = getattr(request.state, "trace_id", None)
    if isinstance(state_trace, str) and _SAFE_TRACE_ID_RE.match(state_trace.strip()):
        return state_trace.strip()
    header_trace = request.headers.get(REQUEST_ID_HEADER)
    if header_trace is not None:
        cleaned = header_trace.strip()
        if _SAFE_TRACE_ID_RE.match(cleaned):
            request.state.trace_id = cleaned
            return cleaned
    generated = str(uuid7())
    request.state.trace_id = generated
    return generated


def _resolve_request_catalog(request: Request, catalog: ErrorCatalog | None) -> ErrorCatalog:
    if catalog is not None:
        return catalog
    app_state_catalog: object = getattr(request.app.state, "error_catalog", None)
    if isinstance(app_state_catalog, ErrorCatalog):
        return app_state_catalog
    return load_catalog()


def error_response(
    request: Request,
    code: str,
    *,
    catalog: ErrorCatalog | None = None,
    details: Sequence[ErrorDetailItem] = (),
    message: str | None = None,
    headers: Mapping[str, str] | None = None,
) -> JSONResponse:
    resolved_catalog = _resolve_request_catalog(request, catalog)
    entry = resolved_catalog.get(code) or resolved_catalog["INTERNAL_SERVER_ERROR"]
    trace_id = request_trace_id(request)
    body = ErrorResponse(
        error_code=entry.code,
        message=message if message is not None else entry.ui_message_ru,
        details=list(details),
        trace_id=trace_id,
        timestamp=datetime.now(UTC),
    )
    response_headers = {REQUEST_ID_HEADER: trace_id}
    if headers is not None:
        response_headers.update(headers)
    return JSONResponse(
        status_code=entry.http_status,
        content=body.model_dump(mode="json"),
        headers=response_headers,
    )


async def catalog_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    if isinstance(exc, CatalogException):
        return error_response(
            request,
            exc.code,
            details=exc.details,
            message=exc.message,
            headers=exc.headers,
        )
    return error_response(request, "INTERNAL_SERVER_ERROR")
