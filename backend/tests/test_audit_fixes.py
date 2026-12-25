import json
import os
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Final, cast
from uuid import UUID, uuid7

import pytest
import yaml
from pydantic import SecretStr, ValidationError

from starlette.requests import Request

from app.api.dependencies import request_client_context
from app.api.errors import CatalogException, request_trace_id
from app.api.rate_limit import SlidingWindowRateLimiter
from app.schemas.lesson import LessonPronunciationRequest
from app.schemas.placement import StartPlacementRequest
from app.schemas.reading import ReadingAnswerInput
from app.schemas.sync import CrdtSyncRequest, CrdtVocabUpdateItem
from app.application import build_exercise_summary
from app.application.auth_service import (
    RegisteredUserReceipt,
    decode_registered_receipt,
    encode_registered_receipt,
    hash_password_async,
    verify_password_async,
)
from app.application.lesson_service import evaluate_exercise_answer, resolve_pronunciation_score
from app.application.reading_service import evaluate_reading_question
from app.application.sync_service import validate_vocab_timestamps
from app.config import Settings
from app.domain.crdt import CrdtStateMerger
from app.domain.gamification import LeagueLeaderboardCalculator, StreakEvaluator
from app.domain.lesson_optimizer import FlowChannelLessonBuilder
from app.domain.models import (
    CefrLevel,
    ExerciseDomainModel,
    ExerciseType,
    LeaderboardEntry,
    LeagueTier,
    LeagueZone,
    LocalDate,
    SessionModeAdvisor,
    UserDomainModel,
    UserSessionMode,
    VocabItemDomainModel,
)
from app.domain.srs import Sm2FsrsHybridEngine, SrsEngineMode
from app.domain.string_metrics import DamerauLevenshteinMatcher
from app.infrastructure.db.idempotency import validate_fresh_mutation_key
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow
from app.infrastructure.db.repositories.reading_repo import ReadingQuestionRow
from app.main import create_app

REPO_ROOT: Final[Path] = Path(__file__).resolve().parents[2]
HTTP_METHODS: Final[frozenset[str]] = frozenset({"get", "post", "put", "patch", "delete"})


def _extract_operation_ids(paths_obj: object) -> dict[tuple[str, str], str]:
    assert isinstance(paths_obj, dict)
    paths = cast(dict[object, object], paths_obj)
    ops: dict[tuple[str, str], str] = {}
    for path_str, path_item in paths.items():
        if not isinstance(path_item, dict):
            continue
        methods = cast(dict[object, object], path_item)
        for method, spec in methods.items():
            m = str(method).lower()
            if m in HTTP_METHODS and isinstance(spec, dict):
                spec_map = cast(dict[object, object], spec)
                ops[(str(path_str), m)] = str(spec_map["operationId"])
    return ops


def test_fastapi_openapi_operations_match_contract_in_process() -> None:
    secret = os.environ.get("TEST_JWT_SECRET", "dev-secret-change-in-production-min32")
    app = create_app(Settings(jwt_secret_key=SecretStr(secret)))
    contract_raw: object = yaml.safe_load(
        (REPO_ROOT / "contracts" / "openapi.yaml").read_text(encoding="utf-8")
    )
    assert isinstance(contract_raw, dict)
    contract = cast(dict[object, object], contract_raw)
    contract_ops = _extract_operation_ids(contract["paths"])

    live_schema = app.openapi()
    live_ops = _extract_operation_ids(live_schema["paths"])

    assert len(contract_ops) == 41
    assert set(live_ops.keys()) == set(contract_ops.keys())
    assert live_ops == contract_ops


def test_error_catalog_mirrors_assets_and_has_english_messages() -> None:
    backend_catalog = json.loads(
        (REPO_ROOT / "contracts" / "error_catalog.json").read_text(encoding="utf-8")
    )
    mobile_catalog = json.loads(
        (REPO_ROOT / "mobile" / "assets" / "errors" / "error_catalog.json").read_text(
            encoding="utf-8"
        )
    )
    assert backend_catalog == mobile_catalog
    assert len(backend_catalog["errors"]) >= 41
    for code, entry in backend_catalog["errors"].items():
        assert isinstance(entry.get("ui_message_ru"), str) and entry["ui_message_ru"].strip(), code
        assert isinstance(entry.get("ui_message_en"), str) and entry["ui_message_en"].strip(), code


@pytest.mark.asyncio
async def test_sliding_window_rate_limiter_enforces_quota() -> None:
    limiter = SlidingWindowRateLimiter()
    assert await limiter.allow(key="login:127.0.0.1", max_requests=2, window_seconds=60) is True
    assert await limiter.allow(key="login:127.0.0.1", max_requests=2, window_seconds=60) is True
    assert await limiter.allow(key="login:127.0.0.1", max_requests=2, window_seconds=60) is False
    assert await limiter.allow(key="login:10.0.0.2", max_requests=2, window_seconds=60) is True


def test_multi_select_and_morpheme_matching() -> None:
    matcher = DamerauLevenshteinMatcher()
    res = matcher.match_multi_select(
        user_answers=["C", "a"],
        correct_answers=["A", "C"],
    )
    assert res.is_correct is True
    assert (
        matcher.match_multi_select(user_answers=["A"], correct_answers=["A", "C"]).is_correct
        is False
    )
    assert (
        matcher.match(
            user_answer="work",
            correct_answer="works",
            required_morpheme_suffix="s",
        ).is_correct
        is False
    )
    assert (
        matcher.match(
            user_answer="she works daily",
            correct_answer="she works daily",
            required_morpheme_suffix="s",
        ).is_correct
        is True
    )


def test_streak_freeze_preserved_on_break_and_league_tiers() -> None:
    user = UserDomainModel.create_new(
        id="u1",
        email="u1@example.com",
        display_name="User 1",
        native_language="ru",
        target_language="en",
    ).copy_with(
        current_streak=5,
        longest_streak=5,
        streak_freezes=2,
        last_played_date=LocalDate(2026, 5, 1),
    )
    res = StreakEvaluator().evaluate_on_lesson_complete(
        user=user,
        lesson_date=LocalDate(2026, 5, 10),
    )
    assert res.is_streak_broken is True
    assert res.new_streak == 1
    assert res.updated_user.streak_freezes == 2

    calc = LeagueLeaderboardCalculator()
    now = datetime(2026, 5, 10, tzinfo=UTC)
    ranked = calc.rank_participants(
        [
            LeaderboardEntry("a", "A", 400, 1200, 1, LeagueZone.safe, now),
            LeaderboardEntry("b", "B", 600, 1100, 2, LeagueZone.safe, now),
        ],
        promotion_xp_threshold=500,
    )
    assert ranked[0].user_id == "b" and ranked[0].zone == LeagueZone.promotion
    assert ranked[1].user_id == "a" and ranked[1].zone == LeagueZone.safe
    assert (
        calc.compute_next_tier_for_user(
            current_tier=LeagueTier.gold,
            zone=LeagueZone.promotion,
        )
        == LeagueTier.sapphire
    )


def test_crdt_updated_at_tiebreak_and_session_mode_advisor() -> None:
    t0 = datetime(2026, 5, 1, 10, 0, tzinfo=UTC)
    t1 = t0 + timedelta(minutes=5)
    local = VocabItemDomainModel.create_new(
        id="word",
        user_id="u1",
        word="Ephemeral",
        translation="мимолётный",
    ).copy_with(
        stability=4.0,
        next_review_date_utc=t1 + timedelta(days=3),
        last_reviewed_at_utc=t0,
        updated_at_utc=t1,
    )
    remote = VocabItemDomainModel.create_new(
        id="word",
        user_id="u1",
        word="ephemeral",
        translation="недолговечный",
    ).copy_with(
        stability=1.0,
        next_review_date_utc=t0 + timedelta(days=1),
        last_reviewed_at_utc=t0,
        updated_at_utc=t0,
    )
    merged = CrdtStateMerger().merge_vocab_items(local_items=[local], remote_items=[remote])
    assert len(merged) == 1
    assert merged[0].stability == 4.0

    assert (
        SessionModeAdvisor.should_recommend_long_reading(
            level=CefrLevel.b2,
            preferred_mode=UserSessionMode.auto,
        )
        is True
    )
    assert (
        SessionModeAdvisor.should_recommend_long_reading(
            level=CefrLevel.b2,
            preferred_mode=UserSessionMode.micro_lesson,
        )
        is False
    )
    assert (
        SessionModeAdvisor.should_recommend_long_reading(
            level=CefrLevel.a2,
            preferred_mode=UserSessionMode.long_reading,
        )
        is True
    )


def test_flow_channel_builder_filters_media_and_boosts_focus() -> None:
    user = UserDomainModel.create_new(
        id="u1",
        email="a@b.c",
        display_name="U",
        native_language="ru",
        target_language="en",
        elo_rating=1400,
    )
    ex_types = list(ExerciseType)
    pool: list[ExerciseDomainModel] = []
    for i in range(10):
        pool.append(
            ExerciseDomainModel(
                id=f"ex-{i}",
                type=ex_types[i % len(ex_types)],
                topic="business" if i % 2 == 0 else "daily",
                question=f"Q{i}",
                correct_answer=f"A{i}",
                acceptable_answers=(),
                difficulty=1400,
                level=CefrLevel.b1,
                interest_codes=("business",) if i % 2 == 0 else ("daily",),
                requires_media=(i == 0),
            )
        )
    chosen = FlowChannelLessonBuilder().build_lesson(
        user=user,
        candidate_pool=pool,
        focus_interest="business",
        seed=12345,
    )
    assert len(chosen) == 7
    assert all(not ex.requires_media for ex in chosen)


def test_evaluate_reading_question_single_and_multiple() -> None:
    single_q = ReadingQuestionRow(
        id="q1",
        group_id="g1",
        question_number=1,
        text="Q1",
        options=("TRUE", "FALSE", "NOT GIVEN"),
        correct_answer="TRUE",
        correct_answers=(),
        acceptable_answers=(),
        explanation="Matched paragraph A.",
        location_in_text="Paragraph A",
        cefr_level="B2",
        difficulty_elo=1500,
    )
    ans1, ok1 = evaluate_reading_question(
        question=single_q,
        selection_mode="single",
        submitted=ReadingAnswerInput(question_id="q1", answer="true"),
    )
    assert ans1 == ["true"] and ok1 is True

    multi_q = ReadingQuestionRow(
        id="q2",
        group_id="g2",
        question_number=2,
        text="Q2",
        options=("A", "B", "C", "D"),
        correct_answer="A, C",
        correct_answers=("A", "C"),
        acceptable_answers=(),
        explanation="Both A and C.",
        location_in_text="Paragraph B",
        cefr_level="C1",
        difficulty_elo=1700,
    )
    ans2, ok2 = evaluate_reading_question(
        question=multi_q,
        selection_mode="multiple",
        submitted=ReadingAnswerInput(question_id="q2", answers=["c", "a"]),
    )
    assert set(ans2) == {"c", "a"} and ok2 is True
    _, ok3 = evaluate_reading_question(
        question=multi_q,
        selection_mode="multiple",
        submitted=ReadingAnswerInput(question_id="q2", answers=["a"]),
    )
    assert ok3 is False


def _make_exercise_row(
    *,
    exercise_type: str,
    correct_answer: str,
    options: tuple[str, ...] = (),
    distractors: tuple[str, ...] = (),
    matching_pairs: tuple[dict[str, object], ...] | None = None,
    audio_text: str | None = None,
) -> ExerciseRow:
    return ExerciseRow(
        id=uuid7(),
        exercise_type=exercise_type,
        topic="daily",
        question="Prompt",
        correct_answer=correct_answer,
        acceptable_answers=(correct_answer,),
        distractors=distractors,
        options=options,
        matching_pairs=matching_pairs,
        audio_text=audio_text,
        explanation=None,
        selection_mode="single",
        interest_codes=("daily",),
        subtopics=(),
        requires_passage=False,
        requires_media=False,
        source_ref=None,
        required_morpheme_suffix=None,
        difficulty_elo=1100,
        cefr_level="A2",
    )


def test_exercise_summary_strips_answer_leaks_and_uses_keyed_shuffle() -> None:
    key_a = uuid7().hex
    key_b = uuid7().hex
    mc_row = _make_exercise_row(
        exercise_type="multiple_choice",
        correct_answer="went",
        options=("go", "went", "gone", "going"),
        distractors=("go", "gone", "going"),
    )
    mc_summary = build_exercise_summary(mc_row, shuffle_secret=key_a, session_id=uuid7())
    assert mc_summary.distractors == []
    assert set(mc_summary.options) == {"go", "went", "gone", "going"}

    fb_row = _make_exercise_row(
        exercise_type="fill_blank",
        correct_answer="sent",
        options=("send", "sent", "sends", "sending"),
        distractors=("send", "sends", "sending"),
    )
    fb_summary = build_exercise_summary(fb_row, shuffle_secret=key_a, session_id=uuid7())
    assert fb_summary.distractors == []
    assert set(fb_summary.options) == {"send", "sent", "sends", "sending"}

    listening_row = _make_exercise_row(
        exercise_type="listening",
        correct_answer="Two fresh croissants please",
        distractors=("Too fresh croissants please",),
        audio_text="Two fresh croissants please",
    )
    listening_summary = build_exercise_summary(listening_row, shuffle_secret=key_a)
    assert listening_summary.distractors == []
    assert listening_summary.audio_text == "Two fresh croissants please"
    assert listening_summary.expected_text is None

    speaking_row = _make_exercise_row(
        exercise_type="speaking",
        correct_answer="Read this sentence aloud",
        audio_text="Read this sentence aloud",
    )
    speaking_summary = build_exercise_summary(speaking_row, shuffle_secret=key_a)
    assert speaking_summary.expected_text == "Read this sentence aloud"

    pairs: tuple[dict[str, object], ...] = tuple(
        {"left": f"L{i}", "right": f"R{i}"} for i in range(6)
    )
    mp_row = _make_exercise_row(
        exercise_type="matching_pairs",
        correct_answer="L0:R0,L1:R1,L2:R2,L3:R3,L4:R4,L5:R5",
        matching_pairs=pairs,
    )
    s1 = build_exercise_summary(mp_row, shuffle_secret=key_a, session_id=uuid7())
    s2 = build_exercise_summary(mp_row, shuffle_secret=key_b, session_id=uuid7())
    assert s1.matching is not None and s2.matching is not None
    assert s1.matching.right != s2.matching.right


def test_crdt_request_validation_and_future_timestamp_guard() -> None:
    with pytest.raises(ValidationError):
        CrdtSyncRequest(
            device_id="dev-1234",
            xp_g_counter={"dev": 2_147_483_648},
            gems_g_counter={},
            vocab_updates=[],
        )
    with pytest.raises(ValidationError):
        CrdtSyncRequest(
            device_id="dev-1234",
            xp_g_counter={"  ": 1},
            gems_g_counter={},
            vocab_updates=[],
        )
    with pytest.raises(ValidationError):
        CrdtSyncRequest(
            device_id="dev-1234",
            xp_g_counter={f"d{i}": i for i in range(17)},
            gems_g_counter={},
            vocab_updates=[],
        )

    now = datetime.now(UTC)
    future_item = CrdtVocabUpdateItem(
        word="future",
        translation="будущее",
        stability=2.0,
        difficulty_fsrs=5.0,
        easiness_factor=2.5,
        interval_days=3,
        repetition=1,
        lapse_count=0,
        consecutive_failures=0,
        is_leech=False,
        last_reviewed_at=now + timedelta(minutes=10),
        next_review_at=now + timedelta(days=3),
        updated_at=now + timedelta(minutes=10),
    )
    with pytest.raises(CatalogException) as exc_info:
        validate_vocab_timestamps([future_item], now=now)
    assert exc_info.value.code == "CLOCK_TAMPERING_DETECTED"


def test_uuidv7_freshness_window_and_pronunciation_transcript_guard() -> None:
    now = datetime.now(UTC)
    validate_fresh_mutation_key(key=uuid7(), now=now, ttl_seconds=86400)

    old_ms = int((now - timedelta(hours=30)).timestamp() * 1000) & ((1 << 48) - 1)
    old_key = UUID(int=(old_ms << 80) | (uuid7().int & ((1 << 80) - 1)))
    with pytest.raises(CatalogException) as stale_exc:
        validate_fresh_mutation_key(key=old_key, now=now, ttl_seconds=86400)
    assert stale_exc.value.code == "INVALID_IDEMPOTENCY_KEY"

    speaking_row = _make_exercise_row(
        exercise_type="speaking",
        correct_answer="I usually walk to the library",
    )
    with pytest.raises(CatalogException) as missing_exc:
        resolve_pronunciation_score(
            LessonPronunciationRequest(accuracy_score=100, transcript=None),
            speaking_row,
        )
    assert missing_exc.value.code == "VALIDATION_ERROR"

    assert (
        resolve_pronunciation_score(
            LessonPronunciationRequest(
                accuracy_score=100,
                transcript=None,
                is_silent_or_noise=True,
            ),
            speaking_row,
        )
        == 0
    )
    assert (
        resolve_pronunciation_score(
            LessonPronunciationRequest(
                accuracy_score=100,
                transcript="banana zebra rocket",
                is_silent_or_noise=False,
            ),
            speaking_row,
        )
        <= 55
    )
    assert (
        resolve_pronunciation_score(
            LessonPronunciationRequest(
                accuracy_score=95,
                transcript="I usually walk to the library",
                is_silent_or_noise=False,
            ),
            speaking_row,
        )
        == 95
    )


@pytest.mark.asyncio
async def test_bounded_rate_limiter_evicts_oldest_keys() -> None:
    limiter = SlidingWindowRateLimiter(max_keys=3)
    for idx in range(10):
        assert await limiter.allow(key=f"ip:{idx}", max_requests=2, window_seconds=60) is True
    assert limiter.key_count <= 3


def test_request_client_context_parses_rightmost_untrusted_ip_and_rejects_garbage() -> None:
    secret = uuid7().hex + uuid7().hex
    app = create_app(
        Settings(
            jwt_secret_key=SecretStr(secret),
            trusted_proxy_ips=("127.0.0.1", "10.0.0.1"),
        )
    )

    def _build_request(peer: str, xff: str | None) -> Request:
        headers = [(b"x-forwarded-for", xff.encode("utf-8"))] if xff is not None else []
        scope: dict[str, object] = {
            "type": "http",
            "method": "POST",
            "path": "/api/v1/auth/login",
            "headers": headers,
            "client": (peer, 12345),
            "app": app,
        }
        return Request(scope)

    spoofed = request_client_context(_build_request("127.0.0.1", "1.2.3.4, 203.0.113.9, 10.0.0.1"))
    assert spoofed.ip_address == "203.0.113.9"

    garbage = request_client_context(_build_request("127.0.0.1", "not-an-ip, also-bad"))
    assert garbage.ip_address == "127.0.0.1"

    untrusted_peer = request_client_context(_build_request("198.51.100.7", "1.2.3.4"))
    assert untrusted_peer.ip_address == "198.51.100.7"


@pytest.mark.asyncio
async def test_async_argon2_register_receipt_and_placement_min_questions() -> None:
    hashed = await hash_password_async("StrongPass-2026!")
    await verify_password_async(hashed, "StrongPass-2026!")
    with pytest.raises(CatalogException) as bad_pw:
        await verify_password_async(hashed, "WrongPass-2026!")
    assert bad_pw.value.code == "AUTH_INVALID_CREDENTIALS"

    uid = uuid7()
    encoded = encode_registered_receipt(RegisteredUserReceipt(user_id=uid))
    assert b"access_token" not in encoded
    assert b"refresh_token" not in encoded
    assert decode_registered_receipt(encoded).user_id == uid

    with pytest.raises(ValidationError):
        StartPlacementRequest(total_questions=1)
    assert StartPlacementRequest(total_questions=5).total_questions == 5


def test_step5_closed_set_exact_matching_srs_scale_and_prod_headers() -> None:
    matcher = DamerauLevenshteinMatcher()
    assert (
        matcher.match(
            user_answer="workd",
            correct_answer="works",
            allow_typos=False,
        ).is_correct
        is False
    )
    assert (
        matcher.match(
            user_answer="workd",
            correct_answer="works",
            allow_typos=True,
        ).is_correct
        is True
    )

    now = datetime.now(UTC)
    item = VocabItemDomainModel(
        id="w-1",
        user_id="u-1",
        word="clarity",
        translation="ясность",
        repetition=0,
        interval=0,
        easiness_factor=2.5,
        next_review_date_utc=now,
        lapse_count=0,
        stability=0.4,
        difficulty_fsrs=5.0,
        consecutive_failures=0,
        is_leech=False,
    )
    engine = Sm2FsrsHybridEngine(mode=SrsEngineMode.fsrs6)
    via_facade = engine.schedule_review(item=item, rating=4, review_time_utc=now)
    via_direct = engine.schedule_fsrs6(item=item, grade=4, review_time_utc=now)
    assert via_facade.stability == pytest.approx(via_direct.stability)
    assert via_facade.interval == via_direct.interval

    closed_fill = _make_exercise_row(
        exercise_type="fill_blank",
        correct_answer="works",
        options=("work", "works", "worked", "working"),
        distractors=("work", "worked", "working"),
    )
    closed_res, _ = evaluate_exercise_answer(closed_fill, "workd")
    assert closed_res.is_correct is False

    open_fill = _make_exercise_row(
        exercise_type="fill_blank",
        correct_answer="works",
    )
    open_res, _ = evaluate_exercise_answer(open_fill, "workd")
    assert open_res.is_correct is True

    secret = uuid7().hex + uuid7().hex
    prod_app = create_app(Settings(app_env="production", jwt_secret_key=SecretStr(secret)))
    assert prod_app.docs_url is None
    assert prod_app.redoc_url is None
    assert prod_app.openapi_url is None

    bad_req = Request(
        {
            "type": "http",
            "method": "GET",
            "path": "/healthz",
            "headers": [(b"x-request-id", b"bad\r\ninjected header")],
            "app": prod_app,
        }
    )
    safe_trace = request_trace_id(bad_req)
    assert "\r" not in safe_trace and "\n" not in safe_trace and " " not in safe_trace


def test_render_proxy_cidr_and_production_env_guards(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("TRUSTED_PROXY_IPS", "127.0.0.1, ::1, 10.0.0.0/8")
    monkeypatch.setenv("CORS_ALLOWED_ORIGINS", "")
    strong_secret = uuid7().hex + uuid7().hex
    neon_url = (
        "postgresql://app:s3cr3t@ep-cool-pooler.eu-central-1.aws.neon.tech/neondb"
        "?sslmode=require&channel_binding=require"
    )
    prod_settings = Settings(
        app_env="production",
        jwt_secret_key=SecretStr(strong_secret),
        database_url=neon_url,
    )
    assert prod_settings.trusted_proxy_ips == ("127.0.0.1", "::1", "10.0.0.0/8")
    assert prod_settings.cors_allowed_origins == ()
    assert prod_settings.effective_statement_cache_size == 0
    prod_settings.validate_api_secrets()

    prod_app = create_app(prod_settings)
    render_req = Request(
        {
            "type": "http",
            "method": "POST",
            "path": "/api/v1/auth/login",
            "headers": [(b"x-forwarded-for", b"9.9.9.9, 198.51.100.42, 10.214.0.1")],
            "client": ("10.214.0.12", 12345),
            "app": prod_app,
        }
    )
    assert request_client_context(render_req).ip_address == "198.51.100.42"

    with pytest.raises(ValueError, match="development placeholder"):
        Settings(
            app_env="production",
            jwt_secret_key=SecretStr("dev-only-replace-with-random-32-plus-byte-secret-key"),
            database_url=neon_url,
        ).validate_api_secrets()

    with pytest.raises(ValueError, match="development password"):
        Settings(
            app_env="production",
            jwt_secret_key=SecretStr(strong_secret),
        ).validate_api_secrets()

    with pytest.raises(ValueError, match="CORS_ALLOWED_ORIGINS"):
        Settings(
            app_env="production",
            jwt_secret_key=SecretStr(strong_secret),
            database_url=neon_url,
            cors_allowed_origins=("*",),
            cors_allow_credentials=True,
        ).validate_api_secrets()
