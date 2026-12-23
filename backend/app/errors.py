from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from datetime import datetime
from functools import lru_cache
from pathlib import Path

from pydantic import BaseModel, ConfigDict


class ErrorDetailItem(BaseModel):
    model_config = ConfigDict(frozen=True)

    field: str
    issue: str


class ErrorResponse(BaseModel):
    model_config = ConfigDict(frozen=True)

    error_code: str
    message: str
    details: list[ErrorDetailItem]
    trace_id: str
    timestamp: datetime


class _CatalogEntrySchema(BaseModel):
    model_config = ConfigDict(frozen=True)

    code: str
    http_status: int
    domain: str
    retryable: bool
    client_action: str
    description_en: str
    ui_message_ru: str


class _ErrorCatalogSchema(BaseModel):
    model_config = ConfigDict(frozen=True)

    catalog_version: str
    allowed_client_actions: list[str]
    errors: dict[str, _CatalogEntrySchema]


@dataclass(frozen=True, slots=True)
class CatalogEntry:
    code: str
    http_status: int
    domain: str
    retryable: bool
    client_action: str
    description_en: str
    ui_message_ru: str


@dataclass(frozen=True, slots=True)
class ErrorCatalog:
    catalog_version: str
    allowed_client_actions: frozenset[str]
    entries: Mapping[str, CatalogEntry]

    def __contains__(self, code: str) -> bool:
        return code in self.entries

    def __getitem__(self, code: str) -> CatalogEntry:
        return self.entries[code]

    def get(self, code: str) -> CatalogEntry | None:
        return self.entries.get(code)


def _resolve_catalog_path(path: Path | None) -> Path:
    if path is not None:
        return path
    candidates = (
        Path("/app/contracts/error_catalog.json"),
        Path("/contracts/error_catalog.json"),
        Path(__file__).resolve().parents[2] / "contracts" / "error_catalog.json",
    )
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    raise FileNotFoundError("Unable to locate contracts/error_catalog.json")


@lru_cache(maxsize=4)
def load_catalog(path: Path | None = None) -> ErrorCatalog:
    catalog_path = _resolve_catalog_path(path)
    parsed = _ErrorCatalogSchema.model_validate_json(catalog_path.read_text(encoding="utf-8"))
    entries = {
        code: CatalogEntry(
            code=item.code,
            http_status=item.http_status,
            domain=item.domain,
            retryable=item.retryable,
            client_action=item.client_action,
            description_en=item.description_en,
            ui_message_ru=item.ui_message_ru,
        )
        for code, item in parsed.errors.items()
    }
    return ErrorCatalog(
        catalog_version=parsed.catalog_version,
        allowed_client_actions=frozenset(parsed.allowed_client_actions),
        entries=entries,
    )


class CatalogException(Exception):
    def __init__(
        self,
        code: str,
        *,
        details: Sequence[ErrorDetailItem] = (),
        message: str | None = None,
        headers: Mapping[str, str] | None = None,
    ) -> None:
        super().__init__(message or code)
        self.code = code
        self.details = tuple(details)
        self.message = message
        self.headers = dict(headers) if headers is not None else None
