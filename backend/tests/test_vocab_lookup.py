import importlib
import json
import secrets
from datetime import UTC, datetime
from pathlib import Path
from typing import Any, cast
from uuid import uuid7

import httpx
import pytest
import yaml
from pydantic import SecretStr

from app.api.dependencies import get_connection, require_principal
from app.application import vocab_service
from app.application.context import Principal
from app.config import Settings
from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import vocab_lookup_repo
from app.infrastructure.db.repositories.vocab_lookup_repo import (
    CachedLookupSource,
    CachedLookupSuggestion,
    VocabLookupCacheRow,
)
from app.infrastructure.dictionary import (
    YANDEX_DICT_ATTRIBUTION,
    ExternalDictionaryLookupClient,
    ExternalLookupResult,
    ExternalLookupSuggestion,
)
from app.main import create_app

REPO_ROOT = Path(__file__).resolve().parents[2]
_IPA_EPHEMERAL = "/\u026a\u02c8fem\u0259r\u0259l/"
_IPA_RESILIENT = "/r\u026a\u02c8z\u026alj\u0259nt/"
_IPA_SAMPLE = "/\u02c8s\u0251\u02d0mpl/"


def _settings(**overrides: Any) -> Settings:
    base: dict[str, Any] = {
        "app_env": "test",
        "jwt_secret_key": SecretStr(secrets.token_hex(32)),
        "rate_limit_enabled": False,
        "yandex_dictionary_api_key": SecretStr(""),
    }
    base.update(overrides)
    return Settings(**base)


class _InMemoryCacheConn:
    def __init__(self, initial_rows: dict[str, dict[str, Any]] | None = None) -> None:
        self.rows: dict[str, dict[str, Any]] = dict(initial_rows or {})
        self.get_calls: list[str] = []
        self.upsert_calls: list[tuple[Any, ...]] = []

    async def fetchrow(self, query: str, *args: Any, **_: Any) -> dict[str, Any] | None:
        if "FROM vocab_lookup_cache" in query:
            key = str(args[0])
            self.get_calls.append(key)
            return self.rows.get(key)
        if "INSERT INTO vocab_lookup_cache" in query:
            self.upsert_calls.append(args)
            now = datetime.now(UTC)
            key = str(args[0])
            existing = self.rows.get(key)
            created_at = existing["created_at"] if existing is not None else now
            record: dict[str, Any] = {
                "normalized_query": key,
                "lemma": args[1],
                "transcription": args[2],
                "source": args[3],
                "suggestions": json.loads(str(args[4])),
                "created_at": created_at,
                "updated_at": now,
            }
            self.rows[key] = record
            return record
        raise AssertionError(f"Unexpected SQL query: {query}")


class _SpyLookupClient:
    def __init__(self, result: ExternalLookupResult | None = None) -> None:
        self._result = result
        self.calls: list[tuple[str, str | None]] = []

    async def lookup(
        self,
        query: str,
        *,
        context: str | None = None,
    ) -> ExternalLookupResult | None:
        self.calls.append((query, context))
        return self._result


def test_migration_0008_structure() -> None:
    migration_mod = importlib.import_module("app.migrations.versions.0008_vocab_lookup_cache")
    assert migration_mod.revision == "0008_vocab_lookup_cache"
    assert migration_mod.down_revision == "0007_phase_bc_features"
    ddl = str(migration_mod._IDEMPOTENT_DDL)
    assert "CREATE TABLE IF NOT EXISTS vocab_lookup_cache" in ddl
    assert "normalized_query VARCHAR(120) PRIMARY KEY" in ddl
    assert "source IN ('yandex_dict', 'wiktionary', 'mymemory')" in ddl
    assert "jsonb_typeof(suggestions) = 'array'" in ddl


async def test_vocab_lookup_repo_get_and_upsert() -> None:
    conn = _InMemoryCacheConn()
    missing = await vocab_lookup_repo.get_cached_lookup(
        cast(DbConnection, conn),
        normalized_query="ephemeral",
    )
    assert missing is None

    saved = await vocab_lookup_repo.upsert_cached_lookup(
        cast(DbConnection, conn),
        normalized_query="ephemeral",
        lemma="ephemeral",
        transcription=_IPA_EPHEMERAL,
        source="yandex_dict",
        suggestions=[
            CachedLookupSuggestion(translation="мимолётный", part_of_speech="adj"),
            {"translation": "недолговечный", "part_of_speech": "adj"},
        ],
    )
    assert isinstance(saved, VocabLookupCacheRow)
    assert saved.normalized_query == "ephemeral"
    assert saved.source == "yandex_dict"
    assert saved.transcription == _IPA_EPHEMERAL
    assert saved.suggestions == (
        CachedLookupSuggestion(translation="мимолётный", part_of_speech="adj"),
        CachedLookupSuggestion(translation="недолговечный", part_of_speech="adj"),
    )

    loaded = await vocab_lookup_repo.get_cached_lookup(
        cast(DbConnection, conn),
        normalized_query="ephemeral",
    )
    assert loaded is not None
    assert loaded.suggestions == saved.suggestions


async def test_cache_hit_skips_external_http_for_yandex_and_mymemory() -> None:
    now = datetime.now(UTC)
    conn = _InMemoryCacheConn(
        {
            "resilient": {
                "normalized_query": "resilient",
                "lemma": "resilient",
                "transcription": _IPA_RESILIENT,
                "source": "yandex_dict",
                "suggestions": [
                    {"translation": "устойчивый", "part_of_speech": "adj"},
                    {"translation": "стойкий", "part_of_speech": "adj"},
                ],
                "created_at": now,
                "updated_at": now,
            },
            "break a leg": {
                "normalized_query": "break a leg",
                "lemma": None,
                "transcription": None,
                "source": "mymemory",
                "suggestions": [
                    {"translation": "ни пуха ни пера", "part_of_speech": None},
                ],
                "created_at": now,
                "updated_at": now,
            },
        }
    )
    spy = _SpyLookupClient()

    yandex_resp = await vocab_service.lookup_vocab_translations(
        cast(DbConnection, conn),
        settings=_settings(),
        query="  Resilient  ",
        client=spy,
    )
    assert yandex_resp.query == "resilient"
    assert yandex_resp.lemma == "resilient"
    assert yandex_resp.transcription == _IPA_RESILIENT
    assert yandex_resp.source == "yandex_dict"
    assert yandex_resp.attribution == YANDEX_DICT_ATTRIBUTION
    assert [(s.translation, s.part_of_speech) for s in yandex_resp.suggestions] == [
        ("устойчивый", "adj"),
        ("стойкий", "adj"),
    ]

    mymemory_resp = await vocab_service.lookup_vocab_translations(
        cast(DbConnection, conn),
        settings=_settings(),
        query="Break   a   leg",
        client=spy,
    )
    assert mymemory_resp.query == "break a leg"
    assert mymemory_resp.source == "mymemory"
    assert mymemory_resp.attribution is None
    assert [(s.translation, s.part_of_speech) for s in mymemory_resp.suggestions] == [
        ("ни пуха ни пера", None),
    ]
    assert spy.calls == []
    assert conn.upsert_calls == []


async def test_yandex_dictionary_parsing_pos_round_robin_and_cache_write() -> None:
    seen_requests: list[httpx.Request] = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen_requests.append(request)
        if request.url.host == "dictionary.yandex.net":
            payload: dict[str, object] = {
                "head": {},
                "def": [
                    {
                        "text": "run",
                        "pos": "verb",
                        "ts": "rʌn",
                        "tr": [
                            {
                                "text": "бежа\u0301ть",
                                "pos": "verb",
                                "syn": [
                                    {"text": "мчаться", "pos": "verb"},
                                    {"text": "бежать", "pos": "verb"},
                                ],
                            },
                            {"text": "управлять", "pos": "verb"},
                            {"text": "non cyrillic only", "pos": "verb"},
                            {"text": "работать", "pos": "verb"},
                        ],
                    },
                    {
                        "text": "run",
                        "pos": "noun",
                        "ts": "/rʌn/",
                        "tr": [
                            {
                                "text": "пробежка",
                                "pos": "noun",
                                "syn": [{"text": "забег", "pos": "noun"}],
                            },
                            {"text": "серия", "pos": "noun"},
                        ],
                    },
                ],
            }
            return httpx.Response(200, json=payload)
        raise AssertionError(f"Unexpected fallback request to {request.url}")

    api_key = "ydict-test-key"
    settings = _settings(yandex_dictionary_api_key=SecretStr(api_key))
    client = ExternalDictionaryLookupClient(
        settings,
        transport=httpx.MockTransport(handler),
    )
    conn = _InMemoryCacheConn()

    resp = await vocab_service.lookup_vocab_translations(
        cast(DbConnection, conn),
        settings=settings,
        query="  Run ",
        client=client,
    )
    assert len(seen_requests) == 1
    req = seen_requests[0]
    assert req.url.path == "/api/v1/dics.json/lookup"
    assert req.url.params["lang"] == "en-ru"
    assert req.url.params["text"] == "run"
    assert req.url.params["flags"] == "4"
    assert req.url.params["key"] == api_key

    assert resp.query == "run"
    assert resp.lemma == "run"
    assert resp.transcription == "/rʌn/"
    assert resp.source == "yandex_dict"
    assert resp.attribution == YANDEX_DICT_ATTRIBUTION
    assert len(resp.suggestions) == 6
    assert [(s.translation, s.part_of_speech) for s in resp.suggestions] == [
        ("бежать", "v"),
        ("пробежка", "n"),
        ("управлять", "v"),
        ("серия", "n"),
        ("работать", "v"),
        ("мчаться", "v"),
    ]
    assert len(conn.upsert_calls) == 1
    assert "run" in conn.rows


async def test_yandex_all_pos_mappings_and_existing_slashes_transcription() -> None:
    pos_cases = [
        ("noun", "n", "слово"),
        ("verb", "v", "делать"),
        ("adjective", "adj", "быстрый"),
        ("adverb", "adv", "быстро"),
        ("preposition", "prep", "через"),
        ("conjunction", "conj", "потому"),
        ("pronoun", "pron", "они"),
        ("interjection", "int", "браво"),
        ("numeral", "num", "пять"),
        ("participle", "part", "сделанный"),
    ]
    for raw_pos, expected_pos, ru_word in pos_cases:
        def make_handler(pos_name: str, word: str) -> Any:
            def _handle(_request: httpx.Request) -> httpx.Response:
                return httpx.Response(
                    200,
                    json={
                        "def": [
                            {
                                "text": "sample",
                                "pos": pos_name,
                                "ts": _IPA_SAMPLE,
                                "tr": [{"text": word}],
                            }
                        ]
                    },
                )

            return _handle

        settings = _settings(yandex_dictionary_api_key=SecretStr("ydict-pos-key"))
        client = ExternalDictionaryLookupClient(
            settings,
            transport=httpx.MockTransport(make_handler(raw_pos, ru_word)),
        )
        result = await client.lookup("sample")
        assert result is not None
        assert result.transcription == _IPA_SAMPLE
        assert result.suggestions == (
            ExternalLookupSuggestion(translation=ru_word, part_of_speech=expected_pos),
        )


async def test_mymemory_keyless_fallback_filtering_and_cache_write() -> None:
    seen_hosts: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen_hosts.append(request.url.host)
        assert request.url.host == "api.mymemory.translated.net"
        assert request.url.params["q"] == "resilient"
        assert request.url.params["langpair"] == "en|ru"
        payload = {
            "responseData": {"translatedText": "усто\u0301йчивый", "match": 1},
            "quotaFinished": False,
            "responseStatus": 200,
            "matches": [
                {
                    "segment": "resilient",
                    "translation": "Устойчивый",
                    "match": 1.0,
                },
                {
                    "segment": "resilient",
                    "translation": "сто\u0301йкий",
                    "match": 0.95,
                },
                {
                    "segment": "resilient",
                    "translation": "жизнестойкий",
                    "match": 0.85,
                },
                {
                    "segment": "resilient",
                    "translation": "resilient",
                    "match": 0.99,
                },
                {
                    "segment": "resilient",
                    "translation": "MYMEMORY WARNING: лимит исчерпан",
                    "match": 0.99,
                },
                {
                    "segment": "resilient",
                    "translation": "см. https://example.com устойчивый",
                    "match": 0.99,
                },
                {
                    "segment": "We need resilient architecture for distributed services",
                    "translation": "Нам нужна устойчивая архитектура",
                    "match": 0.80,
                },
                {
                    "segment": "resilient",
                    "translation": "слабый матч",
                    "match": 0.40,
                },
                {
                    "segment": "resilient",
                    "translation": "эластичный",
                    "match": 0.70,
                },
                {
                    "segment": "resilient",
                    "translation": "упругий",
                    "match": 0.65,
                },
                {
                    "segment": "resilient",
                    "translation": "гибкий",
                    "match": 0.50,
                },
                {
                    "segment": "resilient",
                    "translation": "лишний шестой вариант",
                    "match": 0.46,
                },
            ],
        }
        return httpx.Response(200, json=payload)

    settings = _settings(yandex_dictionary_api_key=SecretStr(""))
    client = ExternalDictionaryLookupClient(
        settings,
        transport=httpx.MockTransport(handler),
    )
    conn = _InMemoryCacheConn()

    resp = await vocab_service.lookup_vocab_translations(
        cast(DbConnection, conn),
        settings=settings,
        query="Resilient",
        client=client,
    )
    assert seen_hosts == ["api.mymemory.translated.net"]
    assert resp.query == "resilient"
    assert resp.lemma is None
    assert resp.transcription is None
    assert resp.source == "mymemory"
    assert resp.attribution is None
    assert [s.translation for s in resp.suggestions] == [
        "устойчивый",
        "стойкий",
        "жизнестойкий",
        "эластичный",
        "упругий",
    ]
    assert all(s.part_of_speech is None for s in resp.suggestions)
    assert len(conn.upsert_calls) == 1
    assert conn.rows["resilient"]["source"] == "mymemory"


async def test_yandex_failure_falls_back_to_mymemory() -> None:
    seen_hosts: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen_hosts.append(request.url.host)
        if request.url.host == "dictionary.yandex.net":
            return httpx.Response(503, text="Service Unavailable")
        return httpx.Response(
            200,
            json={
                "responseData": {"translatedText": "навык"},
                "responseStatus": 200,
                "matches": [{"segment": "skill", "translation": "умение", "match": 0.9}],
            },
        )

    settings = _settings(yandex_dictionary_api_key=SecretStr("ydict-key"))
    client = ExternalDictionaryLookupClient(
        settings,
        transport=httpx.MockTransport(handler),
    )
    conn = _InMemoryCacheConn()

    resp = await vocab_service.lookup_vocab_translations(
        cast(DbConnection, conn),
        settings=settings,
        query="skill",
        client=client,
    )
    assert seen_hosts == ["dictionary.yandex.net", "api.mymemory.translated.net"]
    assert resp.source == "mymemory"
    assert [s.translation for s in resp.suggestions] == ["навык", "умение"]
    assert len(conn.upsert_calls) == 1


@pytest.mark.parametrize(
    "failure_mode",
    ["timeout", "connect_error", "http_500", "invalid_json", "unexpected_shape", "quota_finished"],
)
async def test_external_failures_return_empty_none_without_caching(failure_mode: str) -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        if failure_mode == "timeout":
            raise httpx.ReadTimeout("timed out", request=request)
        if failure_mode == "connect_error":
            raise httpx.ConnectError("network down", request=request)
        if failure_mode == "http_500":
            return httpx.Response(500, text="boom")
        if failure_mode == "invalid_json":
            return httpx.Response(200, content=b"{not-json")
        if failure_mode == "unexpected_shape":
            return httpx.Response(200, json=["unexpected", "list"])
        return httpx.Response(
            200,
            json={
                "responseData": {"translatedText": "перевод"},
                "quotaFinished": True,
                "responseStatus": 200,
            },
        )

    settings = _settings(yandex_dictionary_api_key=SecretStr("ydict-key"))
    client = ExternalDictionaryLookupClient(
        settings,
        transport=httpx.MockTransport(handler),
    )
    conn = _InMemoryCacheConn()

    resp = await vocab_service.lookup_vocab_translations(
        cast(DbConnection, conn),
        settings=settings,
        query="serendipity",
        client=client,
    )
    assert resp.query == "serendipity"
    assert resp.lemma is None
    assert resp.transcription is None
    assert resp.source == "none"
    assert resp.attribution is None
    assert resp.suggestions == []
    assert conn.upsert_calls == []


async def test_blank_and_oversized_query_rejected_with_validation_error() -> None:
    conn = _InMemoryCacheConn()
    spy = _SpyLookupClient()
    for bad_query in ("", "   ", "\t\n", "a" * 121):
        with pytest.raises(CatalogException) as exc_info:
            await vocab_service.lookup_vocab_translations(
                cast(DbConnection, conn),
                settings=_settings(),
                query=bad_query,
                client=spy,
            )
        assert exc_info.value.code == "VALIDATION_ERROR"
    assert spy.calls == []


async def test_openapi_and_fastapi_lookup_route_end_to_end() -> None:
    contract_raw: object = yaml.safe_load(
        (REPO_ROOT / "contracts" / "openapi.yaml").read_text(encoding="utf-8")
    )
    assert isinstance(contract_raw, dict)
    contract = cast("dict[str, Any]", contract_raw)
    lookup_spec = contract["paths"]["/api/v1/vocab/lookup"]["get"]
    assert lookup_spec["operationId"] == "lookupVocabTranslations"

    settings = _settings(rate_limit_enabled=True, rate_limit_heavy_max=3)
    app = create_app(settings)
    live_paths = cast("dict[str, Any]", app.openapi()["paths"])
    assert live_paths["/api/v1/vocab/lookup"]["get"]["operationId"] == "lookupVocabTranslations"

    now = datetime.now(UTC)
    source: CachedLookupSource = "yandex_dict"
    fake_conn = _InMemoryCacheConn(
        {
            "resilient": {
                "normalized_query": "resilient",
                "lemma": "resilient",
                "transcription": _IPA_RESILIENT,
                "source": source,
                "suggestions": [{"translation": "устойчивый", "part_of_speech": "adj"}],
                "created_at": now,
                "updated_at": now,
            }
        }
    )

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as http_client:
        unauth_resp = await http_client.get("/api/v1/vocab/lookup", params={"q": "resilient"})
        assert unauth_resp.status_code == 401

        principal = Principal(user_id=uuid7(), session_id=uuid7())

        async def _override_conn() -> Any:
            yield cast(DbConnection, fake_conn)

        async def _override_principal() -> Principal:
            return principal

        app.dependency_overrides[get_connection] = _override_conn
        app.dependency_overrides[require_principal] = _override_principal
        try:
            empty_resp = await http_client.get("/api/v1/vocab/lookup", params={"q": ""})
            assert empty_resp.status_code == 422

            blank_resp = await http_client.get("/api/v1/vocab/lookup", params={"q": "   "})
            assert blank_resp.status_code == 422

            ok_resp = await http_client.get(
                "/api/v1/vocab/lookup",
                params={"q": "  Resilient ", "context": "She remained resilient."},
            )
            assert ok_resp.status_code == 200
            body = ok_resp.json()
            assert body == {
                "query": "resilient",
                "lemma": "resilient",
                "transcription": _IPA_RESILIENT,
                "source": "yandex_dict",
                "attribution": YANDEX_DICT_ATTRIBUTION,
                "suggestions": [{"translation": "устойчивый", "part_of_speech": "adj"}],
            }

            limited_resp = await http_client.get("/api/v1/vocab/lookup", params={"q": "resilient"})
            assert limited_resp.status_code == 429
            assert limited_resp.json()["error_code"] == "RATE_LIMIT_EXCEEDED"
        finally:
            app.dependency_overrides.clear()
