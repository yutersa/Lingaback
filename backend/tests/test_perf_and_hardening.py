import asyncio
import importlib
import secrets
from collections.abc import AsyncGenerator, AsyncIterator
from contextlib import asynccontextmanager
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any, cast
from uuid import UUID, uuid7

import asyncpg
import httpx
import pytest
from argon2 import PasswordHasher
from pydantic import SecretStr, ValidationError

from app.api.dependencies import (
    get_connection,
    get_database_pool,
    parse_trusted_networks,
    require_principal,
)
from app.application import auth_service, economy_service, reading_service
from app.application.context import Principal
from app.config import Settings
from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import (
    auth_repo,
    league_repo,
    reading_repo,
    vocab_repo,
)
from app.infrastructure.db.repositories.league_repo import (
    ExpiredLeagueSummary,
    LeagueParticipantRow,
    LeagueRow,
)
from app.infrastructure.db.repositories.reading_repo import ReadingPassageSummaryRow
from app.main import MAX_REQUEST_BODY_BYTES, create_app
from app.schemas.common import CefrLevel
from app.schemas.lesson import LessonPronunciationRequest
from app.schemas.reading import ReadingAnswerInput
from app.schemas.vocab import UpdateVocabItemRequest

REPO_ROOT = Path(__file__).resolve().parents[2]


def _make_settings(*, app_env: str = "test") -> Settings:
    secret = secrets.token_hex(32)
    kwargs: dict[str, Any] = {
        "app_env": app_env,
        "jwt_secret_key": SecretStr(secret),
        "rate_limit_enabled": False,
    }
    if app_env == "production":
        kwargs["database_url"] = (
            "postgresql://app:prodpass123456@ep-cool-pooler.eu-central-1.aws.neon.tech/neondb"
            "?sslmode=require"
        )
        kwargs["cors_allowed_origins"] = ()
    return Settings(**kwargs)


def test_migration_0009_schema_and_dockerfile_hardening() -> None:
    migration_mod = importlib.import_module(
        "app.migrations.versions.0009_perf_indexes_c1_c2"
    )
    assert migration_mod.revision == "0009_perf_indexes_c1_c2"
    assert len(migration_mod.revision) <= 32
    assert migration_mod.down_revision == "0008_vocab_lookup_cache"

    ddl = str(vars(migration_mod)["_IDEMPOTENT_DDL"])
    schema_sql = (REPO_ROOT / "contracts" / "schema_yazykoved.sql").read_text(encoding="utf-8")

    expected_tokens = (
        "idx_quests_user_expires",
        "idx_reading_sessions_user_passage",
        "idx_lesson_sessions_user_active",
        "idx_auth_refresh_sessions_expires",
        "mixed_conditionals",
        "participle_clauses",
        "inversion_emphasis",
        "cleft_sentences",
        "01900000-0000-7000-8000-000000000011",
        "01900000-0000-7000-8000-000000000012",
        "01900000-0000-7000-8000-000000000013",
        "01900000-0000-7000-8000-000000000014",
    )
    for token in expected_tokens:
        assert token in ddl
        assert token in schema_sql

    dockerfile = (REPO_ROOT / "backend" / "Dockerfile").read_text(encoding="utf-8")
    assert "UV_COMPILE_BYTECODE=1" in dockerfile
    assert "__pycache__" not in dockerfile


@pytest.mark.asyncio
async def test_request_body_limit_rejects_oversized_content_length_and_stream() -> None:
    app = create_app(_make_settings(app_env="test"))
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as client:
        oversized = b"x" * (MAX_REQUEST_BODY_BYTES + 1)
        resp = await client.post(
            "/api/v1/auth/login",
            content=oversized,
            headers={"Content-Type": "application/json"},
        )
        assert resp.status_code == 413
        payload = resp.json()
        assert payload["error_code"] == "PAYLOAD_TOO_LARGE"
        assert resp.headers["X-Content-Type-Options"] == "nosniff"
        assert resp.headers["Referrer-Policy"] == "no-referrer"
        assert resp.headers["Cache-Control"] == "no-store"
        assert "X-Request-Id" in resp.headers

        async def _chunked_stream() -> AsyncIterator[bytes]:
            chunk = b"a" * 65_536
            for _ in range(9):
                yield chunk

        stream_resp = await client.post(
            "/api/v1/auth/login",
            content=_chunked_stream(),
            headers={"Content-Type": "application/json"},
        )
        assert stream_resp.status_code == 413
        assert stream_resp.json()["error_code"] == "PAYLOAD_TOO_LARGE"

        async def _override_pool() -> object:
            return object()

        app.dependency_overrides[get_database_pool] = _override_pool
        try:
            small_resp = await client.post(
                "/api/v1/auth/login",
                content=b"{}",
                headers={"Content-Type": "application/json"},
            )
            assert small_resp.status_code == 422
        finally:
            app.dependency_overrides.clear()


@pytest.mark.asyncio
async def test_security_headers_differ_between_dev_and_production() -> None:
    dev_app = create_app(_make_settings(app_env="test"))
    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=dev_app),
        base_url="http://testserver",
    ) as client:
        dev_resp = await client.get("/healthz")
        assert dev_resp.status_code == 200
        assert dev_resp.headers["X-Content-Type-Options"] == "nosniff"
        assert dev_resp.headers["Referrer-Policy"] == "no-referrer"
        assert "Strict-Transport-Security" not in dev_resp.headers

    prod_app = create_app(_make_settings(app_env="production"))
    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=prod_app),
        base_url="http://testserver",
    ) as client:
        prod_resp = await client.get("/healthz")
        assert prod_resp.status_code == 200
        assert prod_resp.headers["X-Content-Type-Options"] == "nosniff"
        assert prod_resp.headers["Referrer-Policy"] == "no-referrer"
        assert (
            prod_resp.headers["Strict-Transport-Security"]
            == "max-age=31536000; includeSubDomains"
        )


def test_trusted_proxy_cidr_parsing_is_lru_cached() -> None:
    parse_trusted_networks.cache_clear()
    cidrs = ("127.0.0.1", "10.0.0.0/8", "::1")
    first = parse_trusted_networks(cidrs)
    second = parse_trusted_networks(cidrs)
    assert first is second
    info = parse_trusted_networks.cache_info()
    assert info.misses == 1
    assert info.hits == 1


@pytest.mark.asyncio
async def test_static_argon2_dummy_hash_and_semaphore_limit_of_two() -> None:
    auth_ns = vars(auth_service)
    dummy_hash = cast(str, auth_ns["_DUMMY_PASSWORD_HASH"])
    hasher = cast(PasswordHasher, auth_ns["_PASSWORD_HASHER"])
    assert dummy_hash.startswith("$argon2id$")
    assert hasher.check_needs_rehash(dummy_hash) is False

    with pytest.raises(CatalogException) as exc_info:
        await auth_service.verify_password_async(dummy_hash, "definitely-wrong-password")
    assert exc_info.value.code == "AUTH_INVALID_CREDENTIALS"

    sem = cast(asyncio.Semaphore, auth_ns["_PASSWORD_HASH_SEMAPHORE"])
    await sem.acquire()
    await sem.acquire()
    try:
        assert sem.locked() is True
        with pytest.raises(TimeoutError):
            await asyncio.wait_for(sem.acquire(), timeout=0.02)
    finally:
        sem.release()
        sem.release()


def test_schema_item_bounds_and_vocab_update_validation() -> None:
    valid_reading = ReadingAnswerInput(
        question_id="q-1",
        answers=["a" * 200 for _ in range(20)],
    )
    assert valid_reading.answers is not None and len(valid_reading.answers) == 20

    with pytest.raises(ValidationError):
        ReadingAnswerInput(question_id="q-1", answers=["x"] * 21)

    with pytest.raises(ValidationError):
        ReadingAnswerInput(question_id="q-1", answers=["x" * 201])

    valid_pron = LessonPronunciationRequest(
        accuracy_score=90,
        mispronounced_phonemes=["p" * 32],
    )
    assert valid_pron.mispronounced_phonemes == ["p" * 32]

    with pytest.raises(ValidationError):
        LessonPronunciationRequest(
            accuracy_score=90,
            mispronounced_phonemes=["p" * 33],
        )

    with pytest.raises(ValidationError):
        UpdateVocabItemRequest()

    with pytest.raises(ValidationError):
        UpdateVocabItemRequest(word="   ")

    with pytest.raises(ValidationError):
        UpdateVocabItemRequest(
            context_sentence="Keep me",
            clear_context_sentence=True,
        )

    cleaned = UpdateVocabItemRequest(
        word="  resilient  ",
        translation="  устойчивый  ",
        context_sentence="  Stay resilient. ",
    )
    assert cleaned.word == "resilient"
    assert cleaned.translation == "устойчивый"
    assert cleaned.context_sentence == "Stay resilient."

    cleared = UpdateVocabItemRequest(clear_context_sentence=True)
    assert cleared.clear_context_sentence is True
    assert cleared.context_sentence is None


@pytest.mark.asyncio
async def test_reading_summary_query_omits_text_and_paragraphs_with_sql_filters() -> None:
    recorded_queries: list[tuple[str, tuple[Any, ...]]] = []

    class _FakeReadingConn:
        async def fetch(self, query: str, *args: Any) -> list[dict[str, Any]]:
            recorded_queries.append((query, args))
            if "FROM reading_passages" in query:
                return [
                    {
                        "id": "p-b2-sci",
                        "source_test_id": "src-1",
                        "passage_number": 1,
                        "title": "Orbital Optics",
                        "subtitle": "Telescopes",
                        "word_count": 620,
                        "estimated_minutes": 6,
                        "primary_interest": "science",
                        "interest_codes": ["science", "culture"],
                        "subtopics": ["astronomy"],
                        "cefr_level": "B2",
                        "difficulty_elo": 1600,
                    }
                ]
            if "FROM reading_question_groups" in query:
                return [
                    {
                        "passage_id": "p-b2-sci",
                        "media_status": "not_required",
                        "q_count": 5,
                    }
                ]
            raise AssertionError(f"Unexpected query: {query}")

    conn = cast(DbConnection, _FakeReadingConn())
    passages, meta = await reading_repo.list_passages_with_meta(
        conn,
        interest="Science",
        cefr_level="B2",
    )
    assert len(passages) == 1
    assert isinstance(passages[0], ReadingPassageSummaryRow)
    assert not hasattr(passages[0], "text")
    assert not hasattr(passages[0], "paragraphs")
    assert meta == (("p-b2-sci", "not_required", 5),)

    passage_sql, passage_args = recorded_queries[0]
    select_part = passage_sql.split("FROM reading_passages", maxsplit=1)[0]
    assert "paragraphs" not in select_part
    assert ", text," not in select_part
    assert "WHERE" in passage_sql
    assert passage_args == ("B2", "science")

    recorded_queries.clear()
    listing = await reading_service.list_reading_passages(
        conn,
        interest="Science",
        cefr_level=CefrLevel.B2,
    )
    assert len(listing.passages) == 1
    assert listing.passages[0].id == "p-b2-sci"
    assert listing.passages[0].question_count == 5
    assert recorded_queries[0][1] == ("B2", "science")


class _RecordingLeagueConn:
    def __init__(self) -> None:
        self.executed: list[tuple[str, tuple[Any, ...]]] = []

    @asynccontextmanager
    async def transaction(self) -> AsyncGenerator[None]:
        yield

    async def execute(self, query: str, *args: Any) -> str:
        self.executed.append((query, args))
        return "OK"

    async def executemany(self, query: str, args: Any) -> None:
        del args
        raise AssertionError(f"executemany must not be called: {query}")


@pytest.mark.asyncio
async def test_league_unnest_sorted_rank_update() -> None:
    rec = _RecordingLeagueConn()
    conn = cast(DbConnection, rec)
    league_id = uuid7()
    u_high = UUID("01900000-0000-7000-8000-0000000000ff")
    u_low = UUID("01900000-0000-7000-8000-000000000001")
    u_mid = UUID("01900000-0000-7000-8000-000000000080")

    await league_repo.update_participant_ranks(
        conn,
        league_id=league_id,
        rankings=[
            (u_high, 1, "promotion"),
            (u_low, 3, "relegation"),
            (u_mid, 2, "safe"),
        ],
    )
    assert len(rec.executed) == 1
    sql, args = rec.executed[0]
    assert "FROM unnest(" in sql
    assert args[0] == league_id
    assert args[1] == [u_low, u_mid, u_high]
    assert args[2] == [3, 2, 1]
    assert args[3] == ["relegation", "safe", "promotion"]


@pytest.mark.asyncio
async def test_league_advisory_lock_and_skip_rank_write_on_xp(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    rec = _RecordingLeagueConn()
    conn = cast(DbConnection, rec)
    events: list[str] = []
    user_id = uuid7()
    now = datetime.now(UTC)
    expired_league = LeagueRow(
        id=uuid7(),
        tier="bronze",
        promotion_xp_threshold=500,
        relegation_xp_threshold=100,
        cycle_ends_at=now - timedelta(hours=1),
    )
    new_league = LeagueRow(
        id=uuid7(),
        tier="bronze",
        promotion_xp_threshold=500,
        relegation_xp_threshold=100,
        cycle_ends_at=now + timedelta(days=7),
    )
    orig_lock = league_repo.lock_user_league_rotation
    active_calls = 0

    async def _spy_lock(c: DbConnection, *, user_id: UUID) -> None:
        events.append(f"lock:league_user:{user_id}")
        await orig_lock(c, user_id=user_id)

    async def _fake_get_active(
        _c: DbConnection,
        *,
        user_id: UUID,
        now: datetime | None = None,
    ) -> LeagueRow | None:
        nonlocal active_calls
        del user_id, now
        active_calls += 1
        events.append("get_active")
        return None if active_calls <= 2 else new_league

    async def _fake_get_expired(
        _c: DbConnection,
        *,
        user_id: UUID,
        now: datetime | None = None,
    ) -> ExpiredLeagueSummary:
        del user_id, now
        events.append("get_expired")
        return ExpiredLeagueSummary(league=expired_league, zone="safe", weekly_xp=200, rank=10)

    async def _fake_list_participants(
        _c: DbConnection,
        *,
        league_id: UUID,
    ) -> tuple[LeagueParticipantRow, ...]:
        return (
            LeagueParticipantRow(
                league_id=league_id,
                user_id=user_id,
                display_name="Learner",
                elo_rating=1200,
                weekly_xp=200,
                rank=None,
                zone="safe",
                last_activity_at=now,
            ),
        )

    async def _fake_join(
        _c: DbConnection,
        *,
        tier: str,
        user_id: UUID,
        max_participants: int = 30,
        now: datetime | None = None,
    ) -> LeagueRow:
        del user_id, max_participants, now
        events.append(f"join:{tier}")
        return new_league

    async def _fake_add_xp(
        _c: DbConnection,
        *,
        league_id: UUID,
        user_id: UUID,
        xp_delta: int,
        activity_at: datetime | None = None,
    ) -> LeagueParticipantRow:
        del activity_at
        events.append(f"add_xp:{xp_delta}")
        return LeagueParticipantRow(
            league_id=league_id,
            user_id=user_id,
            display_name="Learner",
            elo_rating=1200,
            weekly_xp=xp_delta,
            rank=None,
            zone="safe",
            last_activity_at=now,
        )

    async def _forbid_rank_update(*_a: Any, **_kw: Any) -> None:
        raise AssertionError("update_participant_ranks must not be called on XP awards")

    monkeypatch.setattr(economy_service.league_repo, "lock_user_league_rotation", _spy_lock)
    monkeypatch.setattr(economy_service.league_repo, "get_user_active_league", _fake_get_active)
    monkeypatch.setattr(
        economy_service.league_repo,
        "get_user_latest_expired_league",
        _fake_get_expired,
    )
    monkeypatch.setattr(
        economy_service.league_repo,
        "list_league_participants",
        _fake_list_participants,
    )
    monkeypatch.setattr(economy_service.league_repo, "join_active_league", _fake_join)
    monkeypatch.setattr(economy_service.league_repo, "add_weekly_xp", _fake_add_xp)
    monkeypatch.setattr(
        economy_service.league_repo,
        "update_participant_ranks",
        _forbid_rank_update,
    )

    board = await economy_service.get_league_leaderboard(
        conn,
        principal=Principal(user_id=user_id, session_id=uuid7()),
    )
    assert board.league_id == new_league.id
    assert events.index(f"lock:league_user:{user_id}") < events.index("get_expired")
    assert events.index("get_expired") < events.index("join:bronze")
    assert any(
        "pg_advisory_xact_lock(hashtext($1))" in q and a == (f"league_user:{user_id}",)
        for q, a in rec.executed
    )

    events.clear()
    await economy_service.add_xp_to_user_league(
        conn,
        user_id=user_id,
        xp_earned=25,
        now=now,
    )
    assert events == [f"lock:league_user:{user_id}", "get_active", "add_xp:25"]


class _FakeAuthAndVocabConn:
    def __init__(
        self,
        *,
        user_id: UUID,
        identity_id: UUID,
        now: datetime,
        existing_row: bool = False,
        insert_race: bool = False,
    ) -> None:
        self.user_id = user_id
        self.identity_id = identity_id
        self.now = now
        self.existing_row = existing_row
        self.insert_race = insert_race
        self.queries: list[tuple[str, tuple[Any, ...]]] = []

    @asynccontextmanager
    async def transaction(self) -> AsyncGenerator[None]:
        yield

    async def fetchrow(self, query: str, *args: Any) -> dict[str, Any] | None:
        self.queries.append((query, args))
        if "SELECT id, user_id" in query and "FROM user_auth_identities" in query:
            if not self.existing_row:
                return None
            return {
                "id": self.identity_id,
                "user_id": self.user_id,
                "provider": "google",
                "provider_subject": "old-sub",
                "provider_email": "u@example.com",
                "created_at": self.now,
            }
        if "INSERT INTO user_auth_identities" in query:
            if self.insert_race:
                raise asyncpg.UniqueViolationError("duplicate key (user_id, provider)")
            return {
                "id": args[0],
                "user_id": args[1],
                "provider": args[2],
                "provider_subject": args[3],
                "provider_email": args[4],
                "created_at": self.now,
            }
        if "UPDATE user_auth_identities" in query:
            return {
                "id": self.identity_id,
                "user_id": args[0],
                "provider": args[1],
                "provider_subject": args[2],
                "provider_email": args[3] or "u@example.com",
                "created_at": self.now,
            }
        if "INSERT INTO auth_refresh_sessions" in query:
            return {
                "id": args[0],
                "user_id": args[1],
                "family_id": args[2],
                "token_hash": args[3],
                "device_fingerprint": args[4],
                "user_agent": args[5],
                "ip_address": args[6],
                "expires_at": args[7],
                "revoked_at": None,
                "replaced_by": None,
                "created_at": self.now,
            }
        raise AssertionError(f"Unexpected fetchrow: {query}")

    async def fetch(self, query: str, *args: Any) -> list[dict[str, Any]]:
        self.queries.append((query, args))
        if "DELETE FROM auth_refresh_sessions" in query:
            return [{"id": uuid7()}, {"id": uuid7()}]
        if "FROM vocab_items" in query:
            return []
        raise AssertionError(f"Unexpected fetch: {query}")


@pytest.mark.asyncio
async def test_auth_identity_conflict_and_refresh_purge() -> None:
    now = datetime.now(UTC)
    user_id = uuid7()
    identity_id = uuid7()

    existing_conn = _FakeAuthAndVocabConn(
        user_id=user_id,
        identity_id=identity_id,
        now=now,
        existing_row=True,
    )
    updated_identity = await auth_repo.upsert_auth_identity(
        cast(DbConnection, existing_conn),
        user_id=user_id,
        provider="google",
        provider_subject="new-sub",
        provider_email="u@example.com",
    )
    assert updated_identity.provider_subject == "new-sub"
    assert not any("INSERT INTO user_auth_identities" in q for q, _ in existing_conn.queries)

    race_conn = _FakeAuthAndVocabConn(
        user_id=user_id,
        identity_id=identity_id,
        now=now,
        insert_race=True,
    )
    recovered_identity = await auth_repo.upsert_auth_identity(
        cast(DbConnection, race_conn),
        user_id=user_id,
        provider="google",
        provider_subject="race-sub",
        provider_email=None,
    )
    assert recovered_identity.provider_subject == "race-sub"
    assert any("UPDATE user_auth_identities" in q for q, _ in race_conn.queries)

    purge_trigger_id = UUID(int=(uuid7().int & ~0x3F))
    purge_skip_id = UUID(int=(uuid7().int | 0x01))

    trigger_conn = _FakeAuthAndVocabConn(user_id=user_id, identity_id=identity_id, now=now)
    await auth_repo.issue_refresh_session(
        cast(DbConnection, trigger_conn),
        user_id=user_id,
        family_id=uuid7(),
        token_hash="a" * 64,
        device_fingerprint="dev-1234",
        expires_at=now + timedelta(days=30),
        session_id=purge_trigger_id,
        now=now,
    )
    delete_calls = [
        (q, a) for q, a in trigger_conn.queries if "DELETE FROM auth_refresh_sessions" in q
    ]
    assert len(delete_calls) == 1
    assert "LIMIT $2" in delete_calls[0][0]
    assert delete_calls[0][1] == (now, 500)

    skip_conn = _FakeAuthAndVocabConn(user_id=user_id, identity_id=identity_id, now=now)
    await auth_repo.issue_refresh_session(
        cast(DbConnection, skip_conn),
        user_id=user_id,
        family_id=uuid7(),
        token_hash="b" * 64,
        device_fingerprint="dev-1234",
        expires_at=now + timedelta(days=30),
        session_id=purge_skip_id,
        now=now,
    )
    assert not any("DELETE FROM auth_refresh_sessions" in q for q, _ in skip_conn.queries)


@pytest.mark.asyncio
async def test_vocab_crdt_for_update_lock() -> None:
    now = datetime.now(UTC)
    user_id = uuid7()
    vocab_conn = _FakeAuthAndVocabConn(user_id=user_id, identity_id=uuid7(), now=now)

    await vocab_repo.get_vocab_items_by_lower_words(
        cast(DbConnection, vocab_conn),
        user_id=user_id,
        lower_words=["apple"],
    )
    await vocab_repo.get_vocab_items_by_lower_words(
        cast(DbConnection, vocab_conn),
        user_id=user_id,
        lower_words=["apple"],
        for_update=False,
    )
    assert vocab_conn.queries[0][0].endswith("ORDER BY id ASC FOR UPDATE")
    assert vocab_conn.queries[1][0].endswith("ORDER BY id ASC")
    assert "FOR UPDATE" not in vocab_conn.queries[1][0]


class _InMemoryVocabConn:
    def __init__(self, initial_items: list[dict[str, Any]]) -> None:
        self.items: dict[tuple[UUID, UUID], dict[str, Any]] = {
            (row["user_id"], row["id"]): dict(row) for row in initial_items
        }
        self.receipts: dict[tuple[str, UUID], dict[str, Any]] = {}
        self.update_count = 0
        self.delete_count = 0
        self.locked_queries: list[str] = []

    @asynccontextmanager
    async def transaction(self) -> AsyncGenerator[None]:
        yield

    async def execute(self, query: str, *args: Any) -> str:
        if "INSERT INTO backend_internal.mutation_receipts" in query:
            scope, key, operation, payload_hash, response, user_id, expires_at = args
            self.receipts[(scope, key)] = {
                "operation": operation,
                "payload_hash": payload_hash,
                "response": response,
                "user_id": user_id,
                "expires_at": expires_at,
            }
            return "INSERT 0 1"
        if (
            "pg_advisory_xact_lock" in query
            or "DELETE FROM backend_internal.mutation_receipts" in query
        ):
            return "OK"
        raise AssertionError(f"Unexpected execute: {query}")

    async def fetchrow(self, query: str, *args: Any) -> dict[str, Any] | None:
        if "FROM backend_internal.mutation_receipts" in query:
            return self.receipts.get((args[0], args[1]))
        if "SELECT id, user_id, word" in query and "FROM vocab_items" in query:
            if "FOR UPDATE" in query:
                self.locked_queries.append(query)
            return self.items.get((args[0], args[1]))
        if "UPDATE vocab_items" in query:
            user_id, vocab_id, word, translation, context_sentence, updated_at = args
            key = (user_id, vocab_id)
            existing = self.items.get(key)
            if existing is None:
                return None
            for (other_uid, other_vid), other_row in self.items.items():
                if (
                    other_uid == user_id
                    and other_vid != vocab_id
                    and str(other_row["word"]).lower() == str(word).lower()
                ):
                    raise asyncpg.UniqueViolationError("duplicate word")
            self.update_count += 1
            updated = dict(existing)
            updated["word"] = word
            updated["translation"] = translation
            updated["context_sentence"] = context_sentence
            updated["updated_at"] = updated_at
            self.items[key] = updated
            return updated
        raise AssertionError(f"Unexpected fetchrow: {query}")

    async def fetchval(self, query: str, *args: Any) -> object:
        if "pg_try_advisory_xact_lock" in query:
            return True
        if "DELETE FROM vocab_items" in query:
            key = (args[0], args[1])
            if key not in self.items:
                return None
            self.delete_count += 1
            del self.items[key]
            return args[1]
        raise AssertionError(f"Unexpected fetchval: {query}")


@pytest.mark.asyncio
async def test_vocab_patch_and_delete_endpoints_end_to_end() -> None:
    now = datetime.now(UTC)
    user_id = uuid7()
    item1_id = uuid7()
    item2_id = uuid7()
    missing_id = uuid7()

    def _row(vid: UUID, word: str, translation: str, ctx: str | None) -> dict[str, Any]:
        return {
            "id": vid,
            "user_id": user_id,
            "word": word,
            "translation": translation,
            "context_sentence": ctx,
            "stability": 0.4,
            "difficulty_fsrs": 5.0,
            "easiness_factor": 2.5,
            "interval_days": 0,
            "repetition": 0,
            "lapse_count": 0,
            "consecutive_failures": 0,
            "is_leech": False,
            "last_reviewed_at": None,
            "next_review_at": now,
            "updated_at": now,
        }

    fake_conn = _InMemoryVocabConn(
        [
            _row(item1_id, "resilient", "устойчивый", "Old context."),
            _row(item2_id, "ephemeral", "мимолётный", None),
        ]
    )

    app = create_app(_make_settings(app_env="test"))
    principal = Principal(user_id=user_id, session_id=uuid7())

    async def _override_conn() -> AsyncIterator[DbConnection]:
        yield cast(DbConnection, fake_conn)

    async def _override_principal() -> Principal:
        return principal

    app.dependency_overrides[get_connection] = _override_conn
    app.dependency_overrides[require_principal] = _override_principal

    try:
        async with httpx.AsyncClient(
            transport=httpx.ASGITransport(app=app),
            base_url="http://testserver",
        ) as client:
            patch_key = str(uuid7())
            patch_resp = await client.patch(
                f"/api/v1/vocab/{item1_id}",
                headers={"Idempotency-Key": patch_key},
                json={
                    "word": "  tenacious ",
                    "translation": "  упорный ",
                    "context_sentence": "  She remained tenacious. ",
                },
            )
            assert patch_resp.status_code == 200
            body = patch_resp.json()
            assert body["word"] == "tenacious"
            assert body["translation"] == "упорный"
            assert body["context_sentence"] == "She remained tenacious."
            assert len(fake_conn.locked_queries) == 1
            assert fake_conn.update_count == 1

            replay_resp = await client.patch(
                f"/api/v1/vocab/{item1_id}",
                headers={"Idempotency-Key": patch_key},
                json={
                    "word": "  tenacious ",
                    "translation": "  упорный ",
                    "context_sentence": "  She remained tenacious. ",
                },
            )
            assert replay_resp.status_code == 200
            assert replay_resp.json() == body
            assert fake_conn.update_count == 1

            clear_resp = await client.patch(
                f"/api/v1/vocab/{item1_id}",
                headers={"Idempotency-Key": str(uuid7())},
                json={"clear_context_sentence": True},
            )
            assert clear_resp.status_code == 200
            assert clear_resp.json()["context_sentence"] is None

            dup_resp = await client.patch(
                f"/api/v1/vocab/{item1_id}",
                headers={"Idempotency-Key": str(uuid7())},
                json={"word": "EPHEMERAL"},
            )
            assert dup_resp.status_code == 409
            assert dup_resp.json()["error_code"] == "VOCAB_ALREADY_EXISTS"

            missing_patch = await client.patch(
                f"/api/v1/vocab/{missing_id}",
                headers={"Idempotency-Key": str(uuid7())},
                json={"translation": "новый"},
            )
            assert missing_patch.status_code == 404
            assert missing_patch.json()["error_code"] == "VOCAB_NOT_FOUND"

            empty_patch = await client.patch(
                f"/api/v1/vocab/{item1_id}",
                headers={"Idempotency-Key": str(uuid7())},
                json={},
            )
            assert empty_patch.status_code == 422

            del_key = str(uuid7())
            del_resp = await client.delete(
                f"/api/v1/vocab/{item1_id}",
                headers={"Idempotency-Key": del_key},
            )
            assert del_resp.status_code == 204
            assert del_resp.content == b""
            assert fake_conn.delete_count == 1

            del_replay = await client.delete(
                f"/api/v1/vocab/{item1_id}",
                headers={"Idempotency-Key": del_key},
            )
            assert del_replay.status_code == 204
            assert fake_conn.delete_count == 1

            missing_del = await client.delete(
                f"/api/v1/vocab/{missing_id}",
                headers={"Idempotency-Key": str(uuid7())},
            )
            assert missing_del.status_code == 404
            assert missing_del.json()["error_code"] == "VOCAB_NOT_FOUND"
    finally:
        app.dependency_overrides.clear()
