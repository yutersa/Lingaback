import json
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from datetime import datetime
from typing import Final, Literal, Protocol, cast

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_str,
    req_datetime,
    req_str,
)

type CachedLookupSource = Literal["yandex_dict", "wiktionary", "mymemory"]

_SQL_GET_CACHED_LOOKUP: Final[str] = (
    "SELECT normalized_query, lemma, transcription, source, suggestions, created_at, updated_at "
    "FROM vocab_lookup_cache "
    "WHERE normalized_query = $1"
)

_SQL_UPSERT_CACHED_LOOKUP: Final[str] = (
    "INSERT INTO vocab_lookup_cache "
    "(normalized_query, lemma, transcription, source, suggestions, created_at, updated_at) "
    "VALUES ($1, $2, $3, $4, ($5::text)::jsonb, NOW(), NOW()) "
    "ON CONFLICT (normalized_query) DO UPDATE SET "
    "lemma = EXCLUDED.lemma, "
    "transcription = EXCLUDED.transcription, "
    "source = EXCLUDED.source, "
    "suggestions = EXCLUDED.suggestions, "
    "updated_at = NOW() "
    "RETURNING normalized_query, lemma, transcription, source, suggestions, created_at, updated_at"
)


class SuggestionLike(Protocol):
    @property
    def translation(self) -> str: ...

    @property
    def part_of_speech(self) -> str | None: ...


@dataclass(frozen=True, slots=True)
class CachedLookupSuggestion:
    translation: str
    part_of_speech: str | None = None


@dataclass(frozen=True, slots=True)
class VocabLookupCacheRow:
    normalized_query: str
    lemma: str | None
    transcription: str | None
    source: CachedLookupSource
    suggestions: tuple[CachedLookupSuggestion, ...]
    created_at: datetime
    updated_at: datetime


def _parse_source(record: asyncpg.Record) -> CachedLookupSource:
    raw = req_str(record, "source")
    if raw == "yandex_dict":
        return "yandex_dict"
    if raw == "wiktionary":
        return "wiktionary"
    if raw == "mymemory":
        return "mymemory"
    raise TypeError(f"Unexpected vocab_lookup_cache.source value: {raw!r}")


def _decode_suggestion_entry(item: object) -> CachedLookupSuggestion | None:
    if not isinstance(item, dict):
        return None
    mapping = cast("dict[object, object]", item)
    raw_translation = mapping.get("translation")
    if not isinstance(raw_translation, str):
        return None
    translation = raw_translation.strip()
    if not translation or len(translation) > 120:
        return None
    raw_pos = mapping.get("part_of_speech")
    part_of_speech: str | None = None
    if isinstance(raw_pos, str):
        cleaned_pos = raw_pos.strip()
        if cleaned_pos and len(cleaned_pos) <= 16:
            part_of_speech = cleaned_pos
    return CachedLookupSuggestion(
        translation=translation,
        part_of_speech=part_of_speech,
    )


def _parse_suggestions(record: asyncpg.Record) -> tuple[CachedLookupSuggestion, ...]:
    raw_value: object = record["suggestions"]
    parsed_value: object = json.loads(raw_value) if isinstance(raw_value, str) else raw_value
    if not isinstance(parsed_value, list):
        raise TypeError("Expected JSON array for column 'suggestions'")
    raw_items = cast("list[object]", parsed_value)
    result: list[CachedLookupSuggestion] = []
    for item in raw_items:
        decoded = _decode_suggestion_entry(item)
        if decoded is not None:
            result.append(decoded)
    return tuple(result)


def _map_cache_row(record: asyncpg.Record) -> VocabLookupCacheRow:
    return VocabLookupCacheRow(
        normalized_query=req_str(record, "normalized_query"),
        lemma=opt_str(record, "lemma"),
        transcription=opt_str(record, "transcription"),
        source=_parse_source(record),
        suggestions=_parse_suggestions(record),
        created_at=req_datetime(record, "created_at"),
        updated_at=req_datetime(record, "updated_at"),
    )


def _serialize_suggestion_entry(
    entry: SuggestionLike | Mapping[str, object],
) -> dict[str, str | None]:
    if isinstance(entry, Mapping):
        raw_translation = entry.get("translation")
        raw_pos = entry.get("part_of_speech")
        if not isinstance(raw_translation, str) or not raw_translation.strip():
            raise ValueError("Suggestion mapping requires non-empty string 'translation'")
        pos = raw_pos.strip() if isinstance(raw_pos, str) and raw_pos.strip() else None
        return {
            "translation": raw_translation.strip(),
            "part_of_speech": pos,
        }
    return {
        "translation": entry.translation,
        "part_of_speech": entry.part_of_speech,
    }


async def get_cached_lookup(
    conn: DbConnection,
    *,
    normalized_query: str,
) -> VocabLookupCacheRow | None:
    row = await conn.fetchrow(_SQL_GET_CACHED_LOOKUP, normalized_query)
    return _map_cache_row(row) if row is not None else None


async def upsert_cached_lookup(
    conn: DbConnection,
    *,
    normalized_query: str,
    lemma: str | None,
    transcription: str | None,
    source: CachedLookupSource,
    suggestions: Sequence[SuggestionLike | Mapping[str, object]],
) -> VocabLookupCacheRow:
    serialized = json.dumps(
        [_serialize_suggestion_entry(entry) for entry in suggestions],
        ensure_ascii=False,
    )
    row = await conn.fetchrow(
        _SQL_UPSERT_CACHED_LOOKUP,
        normalized_query,
        lemma,
        transcription,
        source,
        serialized,
    )
    if row is None:
        raise RuntimeError("UPSERT INTO vocab_lookup_cache returned no row")
    return _map_cache_row(row)
