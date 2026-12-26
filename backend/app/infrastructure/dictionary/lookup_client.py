import html
import re
from collections.abc import Sequence
from dataclasses import dataclass
from typing import Final, Protocol, cast

import httpx

from app.config import Settings
from app.infrastructure.db.repositories.vocab_lookup_repo import CachedLookupSource

YANDEX_DICT_ATTRIBUTION: Final[str] = "Реализовано \u0441 помощью сервиса «Яндекс.Словарь»"

_YANDEX_LOOKUP_URL: Final[str] = "https://dictionary.yandex.net/api/v1/dics.json/lookup"
_MYMEMORY_LOOKUP_URL: Final[str] = "https://api.mymemory.translated.net/get"
_HTTP_TIMEOUT_SECONDS: Final[float] = 5.0
_YANDEX_MAX_SUGGESTIONS: Final[int] = 6
_MYMEMORY_MAX_SUGGESTIONS: Final[int] = 5
_MYMEMORY_MIN_MATCH: Final[float] = 0.45
_MAX_TEXT_LENGTH: Final[int] = 120

_WHITESPACE_RE: Final[re.Pattern[str]] = re.compile(r"\s+")
_CYRILLIC_RE: Final[re.Pattern[str]] = re.compile(r"[\u0410-\u042f\u0430-\u044f\u0401\u0451]")
_URL_RE: Final[re.Pattern[str]] = re.compile(r"(?:https?://|www\.)", re.IGNORECASE)

_ERROR_MARKERS: Final[tuple[str, ...]] = (
    "mymemory warning",
    "query length limit",
    "please select two distinct",
    "invalid language",
    "you used all available",
)

_YANDEX_POS_MAP: Final[dict[str, str]] = {
    "noun": "n",
    "verb": "v",
    "adjective": "adj",
    "adverb": "adv",
    "preposition": "prep",
    "conjunction": "conj",
    "pronoun": "pron",
    "interjection": "int",
    "numeral": "num",
    "participle": "part",
}


@dataclass(frozen=True, slots=True)
class ExternalLookupSuggestion:
    translation: str
    part_of_speech: str | None = None


@dataclass(frozen=True, slots=True)
class ExternalLookupResult:
    lemma: str | None
    transcription: str | None
    source: CachedLookupSource
    attribution: str | None
    suggestions: tuple[ExternalLookupSuggestion, ...]


class VocabLookupClientProtocol(Protocol):
    async def lookup(
        self,
        query: str,
        *,
        context: str | None = None,
    ) -> ExternalLookupResult | None: ...


def _normalize_whitespace(value: str) -> str:
    return _WHITESPACE_RE.sub(" ", value.strip())


def _clean_russian_candidate(raw: object, *, normalized_query: str) -> str | None:
    if not isinstance(raw, str):
        return None
    unescaped = html.unescape(raw).replace("\u0301", "")
    cleaned = _normalize_whitespace(unescaped)
    if not cleaned or len(cleaned) > _MAX_TEXT_LENGTH:
        return None
    lowered = cleaned.lower()
    if lowered == normalized_query or _URL_RE.search(cleaned):
        return None
    if any(marker in lowered for marker in _ERROR_MARKERS):
        return None
    if not _CYRILLIC_RE.search(cleaned):
        return None
    return cleaned


def _format_transcription(raw: object) -> str | None:
    if not isinstance(raw, str):
        return None
    cleaned = _normalize_whitespace(raw)
    if not cleaned:
        return None
    if cleaned.startswith("/") and cleaned.endswith("/") and len(cleaned) >= 2:
        formatted = cleaned
    else:
        inner = cleaned.strip("/")
        if not inner:
            return None
        formatted = f"/{inner}/"
    return formatted if len(formatted) <= _MAX_TEXT_LENGTH else None


def _normalize_yandex_pos(raw: object) -> str | None:
    if not isinstance(raw, str):
        return None
    return _YANDEX_POS_MAP.get(raw.strip().lower())


def _extract_yandex_tr_entries(
    tr_raw: object,
    *,
    def_pos: str | None,
    normalized_query: str,
) -> tuple[list[ExternalLookupSuggestion], list[ExternalLookupSuggestion]]:
    primary: list[ExternalLookupSuggestion] = []
    synonyms: list[ExternalLookupSuggestion] = []
    if not isinstance(tr_raw, list):
        return primary, synonyms
    for item in cast("list[object]", tr_raw):
        if not isinstance(item, dict):
            continue
        tr_map = cast("dict[object, object]", item)
        tr_pos = _normalize_yandex_pos(tr_map.get("pos")) or def_pos
        text = _clean_russian_candidate(tr_map.get("text"), normalized_query=normalized_query)
        if text is not None:
            primary.append(ExternalLookupSuggestion(translation=text, part_of_speech=tr_pos))
        synonyms.extend(
            _extract_yandex_syn_entries(
                tr_map.get("syn"),
                fallback_pos=tr_pos,
                normalized_query=normalized_query,
            )
        )
    return primary, synonyms


def _extract_yandex_syn_entries(
    syn_raw: object,
    *,
    fallback_pos: str | None,
    normalized_query: str,
) -> list[ExternalLookupSuggestion]:
    if not isinstance(syn_raw, list):
        return []
    result: list[ExternalLookupSuggestion] = []
    for item in cast("list[object]", syn_raw):
        if not isinstance(item, dict):
            continue
        syn_map = cast("dict[object, object]", item)
        syn_pos = _normalize_yandex_pos(syn_map.get("pos")) or fallback_pos
        text = _clean_russian_candidate(syn_map.get("text"), normalized_query=normalized_query)
        if text is not None:
            result.append(ExternalLookupSuggestion(translation=text, part_of_speech=syn_pos))
    return result


def _round_robin_collect(
    groups: Sequence[Sequence[ExternalLookupSuggestion]],
    *,
    seen: set[str],
    limit: int,
) -> list[ExternalLookupSuggestion]:
    if limit <= 0 or not groups:
        return []
    collected: list[ExternalLookupSuggestion] = []
    max_len = max((len(group) for group in groups), default=0)
    for idx in range(max_len):
        for group in groups:
            if idx >= len(group):
                continue
            item = group[idx]
            key = item.translation.lower()
            if key in seen:
                continue
            seen.add(key)
            collected.append(item)
            if len(collected) >= limit:
                return collected
    return collected


def _extract_yandex_lemma(raw: object) -> str | None:
    if not isinstance(raw, str):
        return None
    cleaned = _normalize_whitespace(raw)
    if not cleaned or len(cleaned) > _MAX_TEXT_LENGTH:
        return None
    return cleaned


def _collect_yandex_def_groups(
    defs: Sequence[object],
    *,
    normalized_query: str,
) -> tuple[
    str | None,
    str | None,
    list[list[ExternalLookupSuggestion]],
    list[list[ExternalLookupSuggestion]],
]:
    lemma: str | None = None
    transcription: str | None = None
    primary_groups: list[list[ExternalLookupSuggestion]] = []
    syn_groups: list[list[ExternalLookupSuggestion]] = []
    for raw_def in defs:
        if not isinstance(raw_def, dict):
            continue
        def_map = cast("dict[object, object]", raw_def)
        if lemma is None:
            lemma = _extract_yandex_lemma(def_map.get("text"))
        if transcription is None:
            transcription = _format_transcription(def_map.get("ts"))
        def_pos = _normalize_yandex_pos(def_map.get("pos"))
        primary, synonyms = _extract_yandex_tr_entries(
            def_map.get("tr"),
            def_pos=def_pos,
            normalized_query=normalized_query,
        )
        primary_groups.append(primary)
        syn_groups.append(synonyms)
    return lemma, transcription, primary_groups, syn_groups


def _parse_yandex_payload(
    payload: object,
    *,
    normalized_query: str,
) -> ExternalLookupResult | None:
    if not isinstance(payload, dict):
        return None
    payload_map = cast("dict[object, object]", payload)
    defs_raw = payload_map.get("def")
    if not isinstance(defs_raw, list) or not defs_raw:
        return None

    lemma, transcription, primary_groups, syn_groups = _collect_yandex_def_groups(
        cast("list[object]", defs_raw),
        normalized_query=normalized_query,
    )

    seen: set[str] = set()
    suggestions = _round_robin_collect(
        primary_groups,
        seen=seen,
        limit=_YANDEX_MAX_SUGGESTIONS,
    )
    if len(suggestions) < _YANDEX_MAX_SUGGESTIONS:
        suggestions.extend(
            _round_robin_collect(
                syn_groups,
                seen=seen,
                limit=_YANDEX_MAX_SUGGESTIONS - len(suggestions),
            )
        )
    if not suggestions:
        return None
    return ExternalLookupResult(
        lemma=lemma,
        transcription=transcription,
        source="yandex_dict",
        attribution=YANDEX_DICT_ATTRIBUTION,
        suggestions=tuple(suggestions),
    )


def _parse_match_score(raw: object) -> float | None:
    if isinstance(raw, bool):
        return None
    if isinstance(raw, (int, float)):
        return float(raw)
    if isinstance(raw, str):
        try:
            return float(raw.strip())
        except ValueError:
            return None
    return None


def _is_segment_length_compatible(segment: str, normalized_query: str) -> bool:
    cleaned = _normalize_whitespace(segment)
    if not cleaned:
        return False
    query_words = normalized_query.split()
    seg_words = cleaned.split()
    if len(query_words) == 1:
        max_chars = max(len(normalized_query) * 2 + 6, 20)
        return len(seg_words) <= 2 and len(cleaned) <= max_chars
    max_words = len(query_words) + 3
    max_chars = int(len(normalized_query) * 1.8) + 12
    return len(seg_words) <= max_words and len(cleaned) <= max_chars


def _is_mymemory_translation_length_ok(translation: str, normalized_query: str) -> bool:
    query_words = normalized_query.split()
    trans_words = translation.split()
    if len(query_words) == 1:
        return len(trans_words) <= 5 and len(translation) <= 80
    return len(trans_words) <= len(query_words) * 2 + 4 and len(translation) <= _MAX_TEXT_LENGTH


def _extract_mymemory_match_candidates(
    matches_raw: object,
    *,
    normalized_query: str,
) -> list[str]:
    if not isinstance(matches_raw, list):
        return []
    scored: list[tuple[float, str]] = []
    for item in cast("list[object]", matches_raw):
        if not isinstance(item, dict):
            continue
        match_map = cast("dict[object, object]", item)
        score = _parse_match_score(match_map.get("match"))
        if score is None or score < _MYMEMORY_MIN_MATCH:
            continue
        segment_raw = match_map.get("segment")
        if segment_raw is not None:
            if not isinstance(segment_raw, str):
                continue
            if not _is_segment_length_compatible(segment_raw, normalized_query):
                continue
        candidate = _clean_russian_candidate(
            match_map.get("translation"),
            normalized_query=normalized_query,
        )
        if candidate is None or not _is_mymemory_translation_length_ok(candidate, normalized_query):
            continue
        scored.append((score, candidate))
    scored.sort(key=lambda pair: pair[0], reverse=True)
    return [text for _, text in scored]


def _parse_mymemory_payload(
    payload: object,
    *,
    normalized_query: str,
) -> ExternalLookupResult | None:
    if not isinstance(payload, dict):
        return None
    payload_map = cast("dict[object, object]", payload)
    if payload_map.get("quotaFinished") is True:
        return None
    response_status = payload_map.get("responseStatus")
    if response_status is not None and str(response_status).strip() != "200":
        return None

    candidates: list[str] = []
    response_data = payload_map.get("responseData")
    if isinstance(response_data, dict):
        data_map = cast("dict[object, object]", response_data)
        primary = _clean_russian_candidate(
            data_map.get("translatedText"),
            normalized_query=normalized_query,
        )
        if primary is not None and _is_mymemory_translation_length_ok(primary, normalized_query):
            candidates.append(primary)

    candidates.extend(
        _extract_mymemory_match_candidates(
            payload_map.get("matches"),
            normalized_query=normalized_query,
        )
    )

    seen: set[str] = set()
    suggestions: list[ExternalLookupSuggestion] = []
    for text in candidates:
        key = text.lower()
        if key in seen:
            continue
        seen.add(key)
        suggestions.append(ExternalLookupSuggestion(translation=text, part_of_speech=None))
        if len(suggestions) >= _MYMEMORY_MAX_SUGGESTIONS:
            break

    if not suggestions:
        return None
    return ExternalLookupResult(
        lemma=None,
        transcription=None,
        source="mymemory",
        attribution=None,
        suggestions=tuple(suggestions),
    )


class ExternalDictionaryLookupClient:
    def __init__(
        self,
        settings: Settings,
        *,
        transport: httpx.AsyncBaseTransport | None = None,
    ) -> None:
        self._yandex_api_key = settings.yandex_dictionary_api_key.get_secret_value().strip()
        self._transport = transport

    async def lookup(
        self,
        query: str,
        *,
        context: str | None = None,
    ) -> ExternalLookupResult | None:
        del context
        normalized_query = _normalize_whitespace(query).lower()
        if not normalized_query:
            return None
        async with httpx.AsyncClient(
            timeout=_HTTP_TIMEOUT_SECONDS,
            transport=self._transport,
        ) as client:
            if self._yandex_api_key:
                yandex_result = await self._lookup_yandex(client, normalized_query)
                if yandex_result is not None and yandex_result.suggestions:
                    return yandex_result
            return await self._lookup_mymemory(client, normalized_query)

    async def _lookup_yandex(
        self,
        client: httpx.AsyncClient,
        normalized_query: str,
    ) -> ExternalLookupResult | None:
        try:
            response = await client.get(
                _YANDEX_LOOKUP_URL,
                params={
                    "key": self._yandex_api_key,
                    "lang": "en-ru",
                    "text": normalized_query,
                    "flags": "4",
                },
            )
            if response.status_code != 200:
                return None
            payload: object = response.json()
        except (httpx.HTTPError, ValueError, TypeError):
            return None
        return _parse_yandex_payload(payload, normalized_query=normalized_query)

    async def _lookup_mymemory(
        self,
        client: httpx.AsyncClient,
        normalized_query: str,
    ) -> ExternalLookupResult | None:
        try:
            response = await client.get(
                _MYMEMORY_LOOKUP_URL,
                params={
                    "q": normalized_query,
                    "langpair": "en|ru",
                },
            )
            if response.status_code != 200:
                return None
            payload: object = response.json()
        except (httpx.HTTPError, ValueError, TypeError):
            return None
        return _parse_mymemory_payload(payload, normalized_query=normalized_query)
