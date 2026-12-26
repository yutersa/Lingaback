import asyncio
import secrets
from collections.abc import Awaitable, Callable, Mapping, Sequence
from datetime import UTC, date, datetime, timedelta
from types import SimpleNamespace
from typing import Any, cast
from uuid import UUID, uuid7

import httpx
import pytest
from pydantic import SecretStr

from app.api.dependencies import get_connection, get_fcm_client
from app.application import (
    lesson_service,
    notification_service,
    placement_service,
    vocab_service,
)
from app.application.context import Principal
from app.config import Settings
from app.domain.models import CefrLevel as DomainCefrLevel
from app.domain.models import QuestActionType as DomainQuestActionType
from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import lesson_repo, push_repo, vocab_repo
from app.infrastructure.db.repositories.lesson_repo import (
    ExerciseRow,
    KnowledgeNodeRow,
    LessonSessionRow,
    PlacementRow,
)
from app.infrastructure.db.repositories.push_repo import (
    PushDispatchCandidateRow,
    PushRecipientDevice,
)
from app.infrastructure.db.repositories.user_repo import UserRow
from app.infrastructure.db.repositories.vocab_repo import VocabCrdtUpsertParams, VocabRow
from app.infrastructure.push import FcmClient, FcmSendResult, PushMessage
from app.main import create_app
from app.migrations.versions import __name__ as _migrations_pkg
from app.schemas.common import SrsAlgorithmMode
from app.schemas.lesson import GenerateLessonRequest
from app.schemas.placement import PlacementAnswerRequest
from app.schemas.vocab import CreateVocabItemRequest, VocabReviewRequest


def _settings(**overrides: Any) -> Settings:
    base: dict[str, Any] = {
        "app_env": "test",
        "jwt_secret_key": SecretStr(secrets.token_hex(32)),
        "rate_limit_enabled": False,
        "idempotency_receipt_ttl_seconds": 86400,
    }
    base.update(overrides)
    return Settings(**base)


def _make_user(
    *,
    user_id: UUID | None = None,
    hearts: int = 5,
    elo_rating: int = 1200,
    current_level: str = "A2",
    timezone: str = "UTC",
    last_activity_date: date | None = None,
    vocab_practice_date: date | None = None,
    vocab_reviews_today: int = 0,
    vocab_hearts_earned_today: int = 0,
    last_heart_regen_at: datetime | None = None,
) -> UserRow:
    now = datetime(2026, 5, 10, 12, 0, tzinfo=UTC)
    return UserRow(
        id=user_id if user_id is not None else uuid7(),
        email="learner@example.com",
        password_hash=None,
        display_name="Learner",
        native_language="ru",
        target_language="en",
        current_level=current_level,
        elo_rating=elo_rating,
        calibration_exercises_completed=5,
        hearts=hearts,
        last_heart_regen_at=last_heart_regen_at,
        gems=100,
        total_xp=200,
        daily_xp_earned=0,
        daily_goal_xp=50,
        current_streak=2,
        longest_streak=4,
        last_activity_date=last_activity_date,
        streak_freezes=0,
        subscription_tier="free",
        preferred_session_mode="micro_lesson",
        timezone=timezone,
        created_at=now,
        updated_at=now,
        vocab_practice_date=vocab_practice_date,
        vocab_reviews_today=vocab_reviews_today,
        vocab_hearts_earned_today=vocab_hearts_earned_today,
    )


def _make_exercise(
    *,
    exercise_id: UUID | None = None,
    exercise_type: str = "multiple_choice",
    difficulty_elo: int = 1200,
    cefr_level: str = "A2",
    topic: str = "daily",
) -> ExerciseRow:
    return ExerciseRow(
        id=exercise_id if exercise_id is not None else uuid7(),
        exercise_type=exercise_type,
        topic=topic,
        question="Choose the right form",
        correct_answer="works",
        acceptable_answers=("works",),
        distractors=("work", "worked"),
        options=("work", "works", "worked"),
        matching_pairs=None,
        audio_text=None,
        explanation=None,
        selection_mode="single",
        interest_codes=("daily",),
        subtopics=(),
        requires_passage=False,
        requires_media=False,
        source_ref=None,
        required_morpheme_suffix=None,
        difficulty_elo=difficulty_elo,
        cefr_level=cefr_level,
    )


def _make_vocab(
    *,
    user_id: UUID,
    vocab_id: UUID | None = None,
    word: str = "resilient",
    translation: str = "устойчивый",
    context_sentence: str | None = None,
) -> VocabRow:
    now = datetime(2026, 5, 10, 12, 0, tzinfo=UTC)
    return VocabRow(
        id=vocab_id if vocab_id is not None else uuid7(),
        user_id=user_id,
        word=word,
        translation=translation,
        context_sentence=context_sentence,
        stability=0.4,
        difficulty_fsrs=5.0,
        easiness_factor=2.5,
        interval_days=0,
        repetition=0,
        lapse_count=0,
        consecutive_failures=0,
        is_leech=False,
        last_reviewed_at=None,
        next_review_at=now,
        updated_at=now,
    )


class _RecordingConn:
    def __init__(self) -> None:
        self.executed: list[tuple[str, tuple[Any, ...]]] = []
        self.executemany_calls: list[tuple[str, list[tuple[Any, ...]]]] = []
        self.fetched: list[tuple[str, tuple[Any, ...]]] = []

    async def execute(self, query: str, *args: Any, **_: Any) -> str:
        self.executed.append((query, args))
        return "UPDATE 1"

    async def executemany(
        self,
        query: str,
        args: Sequence[tuple[Any, ...]],
        **_: Any,
    ) -> None:
        self.executemany_calls.append((query, list(args)))

    async def fetch(self, query: str, *args: Any, **_: Any) -> list[dict[str, Any]]:
        self.fetched.append((query, args))
        return []


class _FakeFcmClient(FcmClient):
    def __init__(self, *, invalid_tokens: Sequence[str] = ()) -> None:
        super().__init__(_settings())
        self._invalid_tokens = set(invalid_tokens)
        self.sent_messages: list[tuple[tuple[str, ...], PushMessage]] = []

    async def send_to_tokens(
        self,
        tokens: Sequence[str],
        message: PushMessage,
    ) -> FcmSendResult:
        token_tuple = tuple(tokens)
        self.sent_messages.append((token_tuple, message))
        bad = tuple(tok for tok in token_tuple if tok in self._invalid_tokens)
        sent = len(token_tuple) - len(bad)
        return FcmSendResult(sent=sent, failed=len(bad), invalid_tokens=bad)


async def _direct_replay[T](
    _conn: DbConnection,
    *,
    execute: Callable[[], Awaitable[T]],
    **_kwargs: object,
) -> SimpleNamespace:
    return SimpleNamespace(value=await execute(), replayed=False)


async def test_migration_0007_and_vocab_crdt_context_sentence() -> None:
    migration_mod = __import__(
        f"{_migrations_pkg}.0007_phase_bc_features",
        fromlist=["revision", "down_revision", "_IDEMPOTENT_DDL"],
    )
    assert migration_mod.revision == "0007_phase_bc_features"
    assert migration_mod.down_revision == "0006_security_and_quest_guards"
    ddl = migration_mod._IDEMPOTENT_DDL
    assert "context_sentence" in ddl
    assert "last_streak_push_date" in ddl
    assert "last_srs_push_date" in ddl
    assert "vocab_practice_date" in ddl
    assert "vocab_reviews_today" in ddl
    assert "vocab_hearts_earned_today" in ddl

    now = datetime(2026, 5, 10, 12, 0, tzinfo=UTC)
    item_default = VocabCrdtUpsertParams(
        vocab_id=uuid7(),
        word="habit",
        translation="привычка",
        stability=1.0,
        difficulty_fsrs=5.0,
        easiness_factor=2.5,
        interval_days=1,
        repetition=1,
        lapse_count=0,
        consecutive_failures=0,
        is_leech=False,
        last_reviewed_at=now,
        next_review_at=now + timedelta(days=1),
        updated_at=now,
    )
    assert item_default.context_sentence is None

    item_with_ctx = VocabCrdtUpsertParams(
        vocab_id=uuid7(),
        word="resilient",
        translation="устойчивый",
        context_sentence="She remained resilient under pressure.",
        stability=1.0,
        difficulty_fsrs=5.0,
        easiness_factor=2.5,
        interval_days=1,
        repetition=1,
        lapse_count=0,
        consecutive_failures=0,
        is_leech=False,
        last_reviewed_at=now,
        next_review_at=now + timedelta(days=1),
        updated_at=now,
    )
    conn = _RecordingConn()
    await vocab_repo.upsert_vocab_crdt_batch(
        cast(DbConnection, conn),
        user_id=uuid7(),
        items=[item_default, item_with_ctx],
    )
    assert len(conn.executemany_calls) == 1
    sql, rows = conn.executemany_calls[0]
    assert "COALESCE(NULLIF(EXCLUDED.context_sentence, ''), vocab_items.context_sentence)" in sql
    assert rows[0][4] is None
    assert rows[1][4] == "She remained resilient under pressure."


async def test_targeted_grammar_lesson_prioritizes_node_and_tops_up(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    user = _make_user(elo_rating=1200)
    principal = Principal(user_id=user.id, session_id=uuid7())
    settings = _settings()
    node = KnowledgeNodeRow(
        id=uuid7(),
        code="present_perfect",
        title="Present Perfect",
        cefr_level="B1",
    )
    targeted = [
        _make_exercise(exercise_type="multiple_choice", difficulty_elo=1180),
        _make_exercise(exercise_type="fill_blank", difficulty_elo=1210),
        _make_exercise(exercise_type="translation", difficulty_elo=1230),
    ]
    pool_types = [
        "multiple_choice",
        "word_order",
        "fill_blank",
        "listening",
        "translation",
        "speaking",
        "matching_pairs",
        "multiple_choice",
    ]
    regular = [
        _make_exercise(exercise_type=et, difficulty_elo=1160 + idx * 15)
        for idx, et in enumerate(pool_types)
    ]
    all_exercises = tuple([*targeted, *regular])
    captured_ids: list[UUID] = []

    async def fake_find_user(_c: Any, **_: Any) -> UserRow:
        return user

    async def fake_find_node(_c: Any, code: str) -> KnowledgeNodeRow | None:
        return node if code == "present_perfect" else None

    async def fake_targeted(_c: Any, node_id: UUID) -> tuple[ExerciseRow, ...]:
        assert node_id == node.id
        return tuple(targeted)

    async def fake_playable(_c: Any) -> tuple[ExerciseRow, ...]:
        return all_exercises

    async def fake_interests(_c: Any, _uid: UUID) -> tuple[str, ...]:
        return ("daily",)

    async def fake_due_vocab(_c: Any, **_: Any) -> tuple[tuple[VocabRow, ...], int]:
        return (), 0

    async def fake_recency(_c: Any, **_: Any) -> dict[UUID, int]:
        return {}

    async def fake_create_session(
        _c: Any,
        *,
        user_id: UUID,
        exercise_ids: Sequence[UUID],
        remaining_hearts: int,
        state: str,
        keep_active: int,
    ) -> LessonSessionRow:
        del keep_active
        captured_ids.clear()
        captured_ids.extend(exercise_ids)
        return LessonSessionRow(
            id=uuid7(),
            user_id=user_id,
            started_at=datetime.now(UTC),
            completed_at=None,
            state=state,
            current_index=0,
            remaining_hearts=remaining_hearts,
            combo_streak=0,
            correct_count=0,
            has_used_silence_forgiveness=False,
            freeze_expires_at=None,
            accuracy_ratio=0.0,
            xp_earned=0,
            hearts_lost=0,
            perfect_count=0,
            speaking_correct_count=0,
        )

    monkeypatch.setattr(lesson_service.user_repo, "find_user", fake_find_user)
    monkeypatch.setattr(lesson_service.user_repo, "get_user_interests", fake_interests)
    monkeypatch.setattr(lesson_service.lesson_repo, "find_knowledge_node_by_code", fake_find_node)
    monkeypatch.setattr(
        lesson_service.lesson_repo,
        "list_playable_exercises_for_grammar_node",
        fake_targeted,
    )
    monkeypatch.setattr(lesson_service.lesson_repo, "list_playable_exercises", fake_playable)
    monkeypatch.setattr(lesson_service.vocab_repo, "list_vocab_items", fake_due_vocab)
    monkeypatch.setattr(
        lesson_service.lesson_repo,
        "get_recent_user_exercise_recency",
        fake_recency,
    )
    monkeypatch.setattr(lesson_service.lesson_repo, "create_lesson_session", fake_create_session)
    monkeypatch.setattr(lesson_service, "replay_mutation", _direct_replay)

    resp = await lesson_service.generate_lesson(
        cast(DbConnection, _RecordingConn()),
        settings=settings,
        principal=principal,
        request_body=GenerateLessonRequest(grammar_topic_code="  present_perfect  "),
        mutation_key=uuid7(),
    )
    assert len(resp.exercises) == 7
    assert len(set(captured_ids)) == 7
    targeted_id_set = {ex.id for ex in targeted}
    assert set(captured_ids[:3]) == targeted_id_set
    assert all(ex_id not in targeted_id_set for ex_id in captured_ids[3:])

    with pytest.raises(CatalogException) as unknown_exc:
        await lesson_service.generate_lesson(
            cast(DbConnection, _RecordingConn()),
            settings=settings,
            principal=principal,
            request_body=GenerateLessonRequest(grammar_topic_code="nonexistent_node"),
            mutation_key=uuid7(),
        )
    assert unknown_exc.value.code == "GRAMMAR_TOPIC_NOT_FOUND"

    blank_req = GenerateLessonRequest(grammar_topic_code="   ")
    assert blank_req.grammar_topic_code is None


async def test_vocab_context_sentence_xp_cap_streak_and_heart_recovery(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    req_with_ctx = CreateVocabItemRequest(
        word="  resilient  ",
        translation="  устойчивый  ",
        context_sentence="  She is resilient in tough times.  ",
    )
    assert req_with_ctx.context_sentence == "She is resilient in tough times."
    req_blank_ctx = CreateVocabItemRequest(
        word="habit",
        translation="привычка",
        context_sentence="   ",
    )
    assert req_blank_ctx.context_sentence is None

    user_state: dict[str, Any] = {
        "user": _make_user(
            hearts=0,
            timezone="Europe/Moscow",
            last_heart_regen_at=datetime(2026, 5, 10, 10, 0, tzinfo=UTC),
        )
    }
    vocab_item = _make_vocab(
        user_id=user_state["user"].id,
        context_sentence=req_with_ctx.context_sentence,
    )
    principal = Principal(user_id=user_state["user"].id, session_id=uuid7())
    settings = _settings()
    ledger_calls: list[dict[str, Any]] = []
    streak_calls: list[dict[str, Any]] = []
    quest_calls: list[dict[str, Any]] = []

    async def fake_create_vocab(_c: Any, **kwargs: Any) -> VocabRow:
        return _make_vocab(
            user_id=kwargs["user_id"],
            word=kwargs["word"],
            translation=kwargs["translation"],
            context_sentence=kwargs["context_sentence"],
        )

    async def fake_find_user(_c: Any, **_: Any) -> UserRow:
        return cast(UserRow, user_state["user"])

    async def fake_get_vocab(_c: Any, **_: Any) -> VocabRow:
        return vocab_item

    async def fake_update_review(_c: Any, **kwargs: Any) -> VocabRow:
        return _make_vocab(
            user_id=vocab_item.user_id,
            vocab_id=vocab_item.id,
            word=vocab_item.word,
            translation=vocab_item.translation,
            context_sentence=vocab_item.context_sentence,
        )

    async def fake_append_ledger(_c: Any, **kwargs: Any) -> None:
        ledger_calls.append(kwargs)

    async def fake_record_streak(_c: Any, **kwargs: Any) -> None:
        streak_calls.append(kwargs)

    async def fake_advance_quests(_c: Any, **kwargs: Any) -> None:
        quest_calls.append(kwargs)

    async def fake_update_practice(_c: Any, **kwargs: Any) -> UserRow:
        prev = cast(UserRow, user_state["user"])
        updated = UserRow(
            id=prev.id,
            email=prev.email,
            password_hash=prev.password_hash,
            display_name=prev.display_name,
            native_language=prev.native_language,
            target_language=prev.target_language,
            current_level=prev.current_level,
            elo_rating=prev.elo_rating,
            calibration_exercises_completed=prev.calibration_exercises_completed,
            hearts=kwargs["hearts"],
            last_heart_regen_at=kwargs["last_heart_regen_at"],
            gems=prev.gems,
            total_xp=prev.total_xp,
            daily_xp_earned=prev.daily_xp_earned,
            daily_goal_xp=prev.daily_goal_xp,
            current_streak=prev.current_streak,
            longest_streak=prev.longest_streak,
            last_activity_date=prev.last_activity_date,
            streak_freezes=prev.streak_freezes,
            subscription_tier=prev.subscription_tier,
            preferred_session_mode=prev.preferred_session_mode,
            timezone=prev.timezone,
            created_at=prev.created_at,
            updated_at=prev.updated_at,
            vocab_practice_date=kwargs["vocab_practice_date"],
            vocab_reviews_today=kwargs["vocab_reviews_today"],
            vocab_hearts_earned_today=kwargs["vocab_hearts_earned_today"],
        )
        user_state["user"] = updated
        return updated

    monkeypatch.setattr(vocab_service.vocab_repo, "create_vocab_item", fake_create_vocab)
    monkeypatch.setattr(vocab_service.user_repo, "find_user", fake_find_user)
    monkeypatch.setattr(vocab_service.vocab_repo, "get_vocab_item", fake_get_vocab)
    monkeypatch.setattr(vocab_service.vocab_repo, "update_vocab_review_state", fake_update_review)
    monkeypatch.setattr(vocab_service.economy_repo, "append_ledger_entry", fake_append_ledger)
    monkeypatch.setattr(
        vocab_service.economy_service,
        "record_daily_activity_and_streak",
        fake_record_streak,
    )
    monkeypatch.setattr(
        vocab_service.economy_service,
        "advance_quests_progress",
        fake_advance_quests,
    )
    monkeypatch.setattr(
        vocab_service.user_repo,
        "update_user_vocab_practice_and_hearts",
        fake_update_practice,
    )
    monkeypatch.setattr(vocab_service, "replay_mutation", _direct_replay)

    created = await vocab_service.create_vocab_item(
        cast(DbConnection, _RecordingConn()),
        settings=settings,
        principal=principal,
        request_body=req_with_ctx,
        mutation_key=uuid7(),
    )
    assert created.context_sentence == "She is resilient in tough times."

    again_res = await vocab_service.review_vocab_item(
        cast(DbConnection, _RecordingConn()),
        settings=settings,
        principal=principal,
        vocab_id=vocab_item.id,
        request_body=VocabReviewRequest(rating=1, algorithm=SrsAlgorithmMode.FSRS6),
        mutation_key=uuid7(),
    )
    assert again_res.xp_awarded == 0
    assert again_res.heart_restored is False
    assert again_res.hearts == 0
    assert again_res.practice_reviews_today == 0
    assert again_res.practice_heart_target == 3

    results = []
    for _ in range(9):
        res = await vocab_service.review_vocab_item(
            cast(DbConnection, _RecordingConn()),
            settings=settings,
            principal=principal,
            vocab_id=vocab_item.id,
            request_body=VocabReviewRequest(rating=3, algorithm=SrsAlgorithmMode.FSRS6),
            mutation_key=uuid7(),
        )
        results.append(res)

    assert [r.xp_awarded for r in results] == [5, 5, 5, 5, 5, 5, 0, 0, 0]
    assert [r.heart_restored for r in results] == [
        False,
        False,
        True,
        False,
        False,
        True,
        False,
        False,
        False,
    ]
    assert [r.hearts for r in results] == [0, 0, 1, 1, 1, 2, 2, 2, 2]
    assert [r.practice_reviews_today for r in results] == [1, 2, 3, 4, 5, 6, 7, 8, 9]
    assert len(ledger_calls) == 6
    assert all(
        call["operation_type"] == "lesson_reward"
        and call["xp_delta"] == 5
        and call["reference_entity_type"] == "vocab_review"
        and call["reference_entity_id"] == vocab_item.id
        for call in ledger_calls
    )
    assert len(streak_calls) == 6
    assert len(quest_calls) == 6
    assert all(
        call["action_increments"] == {DomainQuestActionType.earn_xp: 5}
        for call in quest_calls
    )

    prev_user = cast(UserRow, user_state["user"])
    user_state["user"] = UserRow(
        **{
            **{
                field: getattr(prev_user, field)
                for field in UserRow.__dataclass_fields__
            },
            "vocab_practice_date": date(2020, 1, 1),
        }
    )
    next_day_res = await vocab_service.review_vocab_item(
        cast(DbConnection, _RecordingConn()),
        settings=settings,
        principal=principal,
        vocab_id=vocab_item.id,
        request_body=VocabReviewRequest(rating=4, algorithm=SrsAlgorithmMode.FSRS6),
        mutation_key=uuid7(),
    )
    assert next_day_res.xp_awarded == 5
    assert next_day_res.practice_reviews_today == 1


async def test_placement_grammar_seeding_c1_b1_a1_and_no_downgrade(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    nodes = (
        KnowledgeNodeRow(id=uuid7(), code="n_a1", title="A1", cefr_level="A1"),
        KnowledgeNodeRow(id=uuid7(), code="n_a2", title="A2", cefr_level="A2"),
        KnowledgeNodeRow(id=uuid7(), code="n_b1", title="B1", cefr_level="B1"),
        KnowledgeNodeRow(id=uuid7(), code="n_b2", title="B2", cefr_level="B2"),
        KnowledgeNodeRow(id=uuid7(), code="n_c1", title="C1", cefr_level="C1"),
        KnowledgeNodeRow(id=uuid7(), code="n_c2", title="C2", cefr_level="C2"),
    )
    by_code = {n.code: n.id for n in nodes}

    async def fake_list_nodes(_c: Any) -> tuple[KnowledgeNodeRow, ...]:
        return nodes

    recorded_seeds: list[dict[UUID, float]] = []

    async def fake_seed_floor(
        _c: Any,
        *,
        user_id: UUID,
        mastery_by_node_id: Mapping[UUID, float],
    ) -> None:
        del user_id
        recorded_seeds.append(dict(mastery_by_node_id))

    uid = uuid7()
    sql_conn = _RecordingConn()
    await lesson_repo.seed_user_knowledge_mastery_floor(
        cast(DbConnection, sql_conn),
        user_id=uid,
        mastery_by_node_id={by_code["n_a1"]: 0.85, by_code["n_a2"]: 0.70},
    )
    assert len(sql_conn.executemany_calls) == 1
    upsert_sql = sql_conn.executemany_calls[0][0]
    assert "GREATEST(user_knowledge_mastery.mastery, EXCLUDED.mastery)" in upsert_sql

    monkeypatch.setattr(placement_service.lesson_repo, "list_knowledge_nodes", fake_list_nodes)
    monkeypatch.setattr(
        placement_service.lesson_repo,
        "seed_user_knowledge_mastery_floor",
        fake_seed_floor,
    )

    await placement_service._seed_grammar_mastery_for_cefr(
        cast(DbConnection, _RecordingConn()),
        user_id=uid,
        cefr_level=DomainCefrLevel.c1,
    )
    assert recorded_seeds[-1] == {
        by_code["n_a1"]: 0.85,
        by_code["n_a2"]: 0.85,
        by_code["n_b1"]: 0.85,
        by_code["n_b2"]: 0.70,
    }

    await placement_service._seed_grammar_mastery_for_cefr(
        cast(DbConnection, _RecordingConn()),
        user_id=uid,
        cefr_level=DomainCefrLevel.b1,
    )
    assert recorded_seeds[-1] == {
        by_code["n_a1"]: 0.85,
        by_code["n_a2"]: 0.70,
    }

    seed_count_before_a1 = len(recorded_seeds)
    await placement_service._seed_grammar_mastery_for_cefr(
        cast(DbConnection, _RecordingConn()),
        user_id=uid,
        cefr_level=DomainCefrLevel.a1,
    )
    assert len(recorded_seeds) == seed_count_before_a1

    user = _make_user(user_id=uid, elo_rating=1400, current_level="B1")
    ex = _make_exercise(difficulty_elo=1400, cefr_level="B1")
    session = PlacementRow(
        id=uuid7(),
        user_id=uid,
        questions_completed=4,
        total_questions=5,
        current_estimated_elo=1400,
        current_target_difficulty=1400,
        answers_history=(),
        is_finished=False,
        started_at=datetime.now(UTC),
        completed_at=None,
    )
    seeded_on_finish: list[DomainCefrLevel] = []

    async def fake_find_user(_c: Any, **_: Any) -> UserRow:
        return user

    async def fake_get_placement(_c: Any, **_: Any) -> PlacementRow:
        return session

    async def fake_playable(_c: Any) -> tuple[ExerciseRow, ...]:
        return (ex,)

    async def fake_recency(_c: Any, **_: Any) -> dict[UUID, int]:
        return {}

    async def fake_update_placement(_c: Any, **kwargs: Any) -> PlacementRow:
        return PlacementRow(
            id=session.id,
            user_id=uid,
            questions_completed=kwargs["questions_completed"],
            total_questions=session.total_questions,
            current_estimated_elo=kwargs["current_estimated_elo"],
            current_target_difficulty=kwargs["current_target_difficulty"],
            answers_history=tuple(kwargs["answers_history"]),
            is_finished=kwargs["is_finished"],
            started_at=session.started_at,
            completed_at=kwargs["completed_at"],
        )

    async def fake_update_elo(_c: Any, **_: Any) -> UserRow:
        return user

    async def spy_seed(_c: Any, *, user_id: UUID, cefr_level: DomainCefrLevel) -> None:
        assert user_id == uid
        seeded_on_finish.append(cefr_level)

    monkeypatch.setattr(placement_service.user_repo, "find_user", fake_find_user)
    monkeypatch.setattr(placement_service.lesson_repo, "get_placement_session", fake_get_placement)
    monkeypatch.setattr(placement_service.lesson_repo, "list_playable_exercises", fake_playable)
    monkeypatch.setattr(
        placement_service.lesson_repo,
        "get_recent_user_exercise_recency",
        fake_recency,
    )
    monkeypatch.setattr(
        placement_service.lesson_repo,
        "update_placement_session",
        fake_update_placement,
    )
    monkeypatch.setattr(
        placement_service.user_repo,
        "update_user_elo_and_calibration",
        fake_update_elo,
    )
    monkeypatch.setattr(placement_service, "_seed_grammar_mastery_for_cefr", spy_seed)
    monkeypatch.setattr(placement_service, "replay_mutation", _direct_replay)

    finished_resp = await placement_service.submit_placement_answer(
        cast(DbConnection, _RecordingConn()),
        settings=_settings(),
        principal=Principal(user_id=uid, session_id=uuid7()),
        session_id=session.id,
        request_body=PlacementAnswerRequest(
            exercise_id=ex.id,
            user_answer="works",
            response_time_seconds=3.0,
        ),
        mutation_key=uuid7(),
    )
    assert finished_resp.is_finished is True
    assert len(seeded_on_finish) == 1


async def test_timezone_push_dispatcher_windows_dedup_and_token_cleanup(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now_utc = datetime(2026, 5, 10, 17, 15, tzinfo=UTC)
    uid_streak_moscow = uuid7()
    uid_streak_already_sent = uuid7()
    uid_srs_london = uuid7()
    uid_srs_ny_morning = uuid7()
    uid_invalid_tz_outside = uuid7()

    msk_valid_id = secrets.token_hex(8)
    msk_dedup_id = secrets.token_hex(8)
    ldn_valid_id = secrets.token_hex(8)
    ldn_dead_id = secrets.token_hex(8)
    ny_few_id = secrets.token_hex(8)
    badtz_id = secrets.token_hex(8)

    candidates = (
        PushDispatchCandidateRow(
            user_id=uid_streak_moscow,
            timezone="Europe/Moscow",
            current_streak=5,
            last_activity_date=date(2026, 5, 9),
            last_streak_push_date=None,
            last_srs_push_date=None,
            due_vocab_count=7,
            devices=(PushRecipientDevice(fcm_token=msk_valid_id, locale="ru"),),
        ),
        PushDispatchCandidateRow(
            user_id=uid_streak_already_sent,
            timezone="Europe/Moscow",
            current_streak=4,
            last_activity_date=date(2026, 5, 9),
            last_streak_push_date=date(2026, 5, 10),
            last_srs_push_date=date(2026, 5, 10),
            due_vocab_count=5,
            devices=(PushRecipientDevice(fcm_token=msk_dedup_id, locale="ru"),),
        ),
        PushDispatchCandidateRow(
            user_id=uid_srs_london,
            timezone="Europe/London",
            current_streak=3,
            last_activity_date=date(2026, 5, 10),
            last_streak_push_date=None,
            last_srs_push_date=None,
            due_vocab_count=4,
            devices=(
                PushRecipientDevice(fcm_token=ldn_valid_id, locale="en"),
                PushRecipientDevice(fcm_token=ldn_dead_id, locale="en"),
            ),
        ),
        PushDispatchCandidateRow(
            user_id=uid_srs_ny_morning,
            timezone="America/New_York",
            current_streak=0,
            last_activity_date=None,
            last_streak_push_date=None,
            last_srs_push_date=None,
            due_vocab_count=2,
            devices=(PushRecipientDevice(fcm_token=ny_few_id, locale="en"),),
        ),
        PushDispatchCandidateRow(
            user_id=uid_invalid_tz_outside,
            timezone="Invalid/Zone",
            current_streak=2,
            last_activity_date=None,
            last_streak_push_date=None,
            last_srs_push_date=None,
            due_vocab_count=10,
            devices=(PushRecipientDevice(fcm_token=badtz_id, locale="ru"),),
        ),
    )
    streak_marked: list[tuple[UUID, date]] = []
    srs_marked: list[tuple[UUID, date]] = []
    deleted_tokens: list[str] = []

    async def fake_candidates(
        _c: Any,
        *,
        now: datetime,
    ) -> tuple[PushDispatchCandidateRow, ...]:
        assert now == now_utc
        return candidates

    async def fake_mark_streak(_c: Any, *, user_id: UUID, push_date: date) -> None:
        streak_marked.append((user_id, push_date))

    async def fake_mark_srs(_c: Any, *, user_id: UUID, push_date: date) -> None:
        srs_marked.append((user_id, push_date))

    async def fake_delete_tokens(_c: Any, *, tokens: Sequence[str]) -> int:
        deleted_tokens.extend(tokens)
        return len(tokens)

    monkeypatch.setattr(push_repo, "list_push_dispatch_candidates", fake_candidates)
    monkeypatch.setattr(push_repo, "mark_streak_push_sent", fake_mark_streak)
    monkeypatch.setattr(push_repo, "mark_srs_push_sent", fake_mark_srs)
    monkeypatch.setattr(push_repo, "delete_push_devices_by_tokens", fake_delete_tokens)

    fake_fcm = _FakeFcmClient(invalid_tokens=(ldn_dead_id,))
    res = await notification_service.dispatch_scheduled_notifications(
        cast(DbConnection, _RecordingConn()),
        settings=_settings(),
        client=fake_fcm,
        now=now_utc,
    )
    assert res.evaluated_users == 5
    assert res.streak_pushes_sent == 1
    assert res.srs_pushes_sent == 1
    assert res.invalid_tokens_removed == 1
    assert streak_marked == [(uid_streak_moscow, date(2026, 5, 10))]
    assert srs_marked == [(uid_srs_london, date(2026, 5, 10))]
    assert deleted_tokens == [ldn_dead_id]
    assert len(fake_fcm.sent_messages) == 2
    assert fake_fcm.sent_messages[0][1].data == {"route": "/learn", "kind": "streak_risk"}
    assert fake_fcm.sent_messages[1][1].data == {"route": "/vocab/review", "kind": "srs_due"}
    assert "4" in fake_fcm.sent_messages[1][1].body


async def test_dispatch_endpoint_cron_secret_fail_closed_and_fcm_reuse(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    import app.main as main_module

    unconfigured_app = create_app(_settings(internal_cron_secret=SecretStr("")))
    async def _fake_conn_dep() -> Any:
        yield cast(DbConnection, _RecordingConn())

    unconfigured_app.dependency_overrides[get_connection] = _fake_conn_dep
    transport_unconf = httpx.ASGITransport(app=unconfigured_app)
    async with httpx.AsyncClient(transport=transport_unconf, base_url="http://test") as client:
        r_empty = await client.post("/api/v1/notifications/dispatch")
        assert r_empty.status_code == 403
        r_blank_hdr = await client.post(
            "/api/v1/notifications/dispatch",
            headers={"X-Internal-Cron-Secret": ""},
        )
        assert r_blank_hdr.status_code == 403

    cron_value = secrets.token_urlsafe(24)
    configured_app = create_app(_settings(internal_cron_secret=SecretStr(cron_value)))
    fake_fcm = _FakeFcmClient()
    configured_app.state.fcm_client = fake_fcm
    configured_app.dependency_overrides[get_connection] = _fake_conn_dep
    received_clients: list[FcmClient] = []

    async def fake_dispatch(
        _c: Any,
        *,
        settings: Settings,
        client: FcmClient | None = None,
        now: datetime | None = None,
    ) -> Any:
        del settings, now
        assert client is not None
        received_clients.append(client)
        return notification_service.PushDispatchResponse(
            evaluated_users=2,
            streak_pushes_sent=1,
            srs_pushes_sent=0,
            invalid_tokens_removed=0,
        )

    monkeypatch.setattr(
        notification_service,
        "dispatch_scheduled_notifications",
        fake_dispatch,
    )

    transport_conf = httpx.ASGITransport(app=configured_app)
    async with httpx.AsyncClient(transport=transport_conf, base_url="http://test") as client:
        r_missing = await client.post("/api/v1/notifications/dispatch")
        assert r_missing.status_code == 403
        r_wrong = await client.post(
            "/api/v1/notifications/dispatch",
            headers={"X-Internal-Cron-Secret": "wrong-value"},
        )
        assert r_wrong.status_code == 403
        r_ok = await client.post(
            "/api/v1/notifications/dispatch",
            headers={
                "X-Internal-Cron-Secret": cron_value,
                "Idempotency-Key": str(uuid7()),
            },
        )
        assert r_ok.status_code == 200
        assert r_ok.json() == {
            "evaluated_users": 2,
            "streak_pushes_sent": 1,
            "srs_pushes_sent": 0,
            "invalid_tokens_removed": 0,
        }
    assert received_clients == [fake_fcm]

    async def _fake_open(_s: Settings) -> object:
        return object()

    async def _fake_close(_p: object) -> None:
        return None

    created_tasks: list[asyncio.Task[Any]] = []
    real_create_task = asyncio.create_task

    def _spy_create_task(coro: Any, *args: Any, **kwargs: Any) -> asyncio.Task[Any]:
        task = real_create_task(coro, *args, **kwargs)
        created_tasks.append(task)
        return task

    monkeypatch.setattr(main_module, "open_database_pool", _fake_open)
    monkeypatch.setattr(main_module, "close_database_pool", _fake_close)
    monkeypatch.setattr(main_module.asyncio, "create_task", _spy_create_task)

    sched_app = create_app(_settings(push_scheduler_interval_seconds=60))
    async with sched_app.router.lifespan_context(sched_app):
        assert isinstance(sched_app.state.fcm_client, FcmClient)
        assert len(created_tasks) == 1
        assert get_fcm_client(SimpleNamespace(app=sched_app)) is sched_app.state.fcm_client
    assert created_tasks[0].cancelled()
