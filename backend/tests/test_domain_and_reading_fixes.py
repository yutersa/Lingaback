from collections.abc import Awaitable, Callable
from datetime import UTC, datetime, timedelta
from types import SimpleNamespace
from typing import cast
from uuid import UUID, uuid7

import pytest
from pydantic import SecretStr

from app.application import lesson_service, reading_service
from app.application.context import Principal
from app.config import Settings
from app.domain.fsm import (
    LessonFeedbackBadState,
    LessonStateMachine,
    LessonSubmitAnswerEvent,
    LessonWrongAnswerEffect,
)
from app.domain.models import (
    CefrLevel,
    ExerciseDomainModel,
    ExerciseType,
    VocabItemDomainModel,
)
from app.domain.srs import Sm2FsrsHybridEngine
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import reading_repo
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow, LessonSessionRow
from app.infrastructure.db.repositories.reading_repo import ReadingPassageRow
from app.infrastructure.db.repositories.user_repo import UserRow
from app.schemas.lesson import (
    LessonAnswerRequest,
    LessonEvaluationResponse,
    LessonPronunciationRequest,
)


def _make_exercise_row(
    *,
    exercise_type: str,
    correct_answer: str,
    options: tuple[str, ...] = (),
    distractors: tuple[str, ...] = (),
    explanation: str | None = None,
    audio_text: str | None = None,
) -> ExerciseRow:
    return ExerciseRow(
        id=uuid7(),
        exercise_type=exercise_type,
        topic="grammar",
        question="Prompt",
        correct_answer=correct_answer,
        acceptable_answers=(correct_answer,),
        distractors=distractors,
        options=options,
        matching_pairs=None,
        audio_text=audio_text,
        explanation=explanation,
        selection_mode="single",
        interest_codes=("daily",),
        subtopics=(),
        requires_passage=False,
        requires_media=False,
        source_ref=None,
        required_morpheme_suffix=None,
        difficulty_elo=1200,
        cefr_level="B1",
    )


def _make_user_row(user_id: UUID, now: datetime) -> UserRow:
    return UserRow(
        id=user_id,
        email="learner@example.com",
        password_hash=None,
        display_name="Learner",
        native_language="ru",
        target_language="en",
        current_level="B1",
        elo_rating=1200,
        calibration_exercises_completed=5,
        hearts=5,
        last_heart_regen_at=None,
        gems=100,
        total_xp=50,
        daily_xp_earned=20,
        daily_goal_xp=50,
        current_streak=1,
        longest_streak=1,
        last_activity_date=None,
        streak_freezes=0,
        subscription_tier="free",
        preferred_session_mode="auto",
        timezone="UTC",
        created_at=now,
        updated_at=now,
    )


def _make_session_row(
    *,
    session_id: UUID,
    user_id: UUID,
    now: datetime,
    state: str = "in_progress",
    remaining_hearts: int = 5,
    combo_streak: int = 0,
    correct_count: int = 0,
    accuracy_ratio: float = 0.0,
    xp_earned: int = 0,
    hearts_lost: int = 0,
    perfect_count: int = 0,
    speaking_correct_count: int = 0,
    has_used_silence_forgiveness: bool = False,
) -> LessonSessionRow:
    return LessonSessionRow(
        id=session_id,
        user_id=user_id,
        started_at=now,
        completed_at=None,
        state=state,
        current_index=0,
        remaining_hearts=remaining_hearts,
        combo_streak=combo_streak,
        correct_count=correct_count,
        has_used_silence_forgiveness=has_used_silence_forgiveness,
        freeze_expires_at=None,
        accuracy_ratio=accuracy_ratio,
        xp_earned=xp_earned,
        hearts_lost=hearts_lost,
        perfect_count=perfect_count,
        speaking_correct_count=speaking_correct_count,
    )


def test_vocab_create_new_initial_stability_is_positive() -> None:
    item = VocabItemDomainModel.create_new(
        id="v1",
        user_id="u1",
        word="resilient",
        translation="устойчивый",
    )
    assert item.stability == 0.4


def test_fsrs6_five_agains_leech_and_monotonic_lapses() -> None:
    engine = Sm2FsrsHybridEngine()
    card = VocabItemDomainModel.create_new(
        id="v1",
        user_id="u1",
        word="anachronism",
        translation="анахронизм",
    )
    review_time = datetime(2026, 10, 14, 12, 0, tzinfo=UTC)
    prev_lapses = 0
    for step in range(1, 6):
        review_time = review_time + timedelta(days=1)
        card = engine.schedule_fsrs6(
            item=card,
            grade=1,
            review_time_utc=review_time,
        )
        assert card.repetition == 0
        assert card.consecutive_failures == step
        assert card.lapse_count > prev_lapses
        assert card.lapse_count == step
        assert 0.01 <= card.stability <= 36500.0
        assert 1 <= card.interval <= 36500
        assert card.is_leech is (step == 5)
        prev_lapses = card.lapse_count


def test_fsrs6_fifty_easies_and_sm2_bounds_are_clamped() -> None:
    engine = Sm2FsrsHybridEngine()
    card = VocabItemDomainModel.create_new(
        id="v2",
        user_id="u1",
        word="ubiquitous",
        translation="вездесущий",
    )
    review_time = datetime(2026, 10, 14, 12, 0, tzinfo=UTC)
    for _ in range(50):
        step_days = max(1, card.interval)
        review_time = review_time + timedelta(days=step_days)
        card = engine.schedule_fsrs6(
            item=card,
            grade=4,
            review_time_utc=review_time,
        )
        assert 0.01 <= card.stability <= 36500.0
        assert 1 <= card.interval <= 36500

    assert engine.calculate_optimal_interval(1_000_000_000.0) == 36500
    assert engine.calculate_optimal_interval(0.0) == 1

    sm2_card = VocabItemDomainModel.create_new(
        id="v3",
        user_id="u1",
        word="diligent",
        translation="прилежный",
    ).copy_with(
        repetition=2,
        interval=30000,
        easiness_factor=9.99,
        last_reviewed_at_utc=review_time,
    )
    sm2_next = engine.schedule_sm2(
        item=sm2_card,
        q=5,
        review_time_utc=review_time + timedelta(days=30000),
    )
    assert 1.3 <= sm2_next.easiness_factor <= 10.0
    assert 0 <= sm2_next.interval <= 36500


def test_closed_set_typo_fails_in_evaluator_and_fsm() -> None:
    mc_row = _make_exercise_row(
        exercise_type="multiple_choice",
        correct_answer="works",
        options=("work", "works", "worked", "working"),
        distractors=("work", "worked", "working"),
    )
    eval_res, fsm_answer = lesson_service.evaluate_exercise_answer(mc_row, "workd")
    assert eval_res.is_correct is False
    assert eval_res.has_minor_typos is False

    domain_ex = ExerciseDomainModel.create(
        id=str(mc_row.id),
        type=ExerciseType.multiple_choice,
        question=mc_row.question,
        correct_answer=mc_row.correct_answer,
        acceptable_answers=mc_row.acceptable_answers,
        topic=mc_row.topic,
        level=CefrLevel.b1,
        difficulty=mc_row.difficulty_elo,
        options=mc_row.options,
    )
    now = datetime(2026, 10, 14, 12, 0, tzinfo=UTC)
    fsm = LessonStateMachine(exercises=[domain_ex], initial_hearts=5)
    fsm.start(now)
    step = fsm.handle_event(
        LessonSubmitAnswerEvent(
            answer=fsm_answer,
            response_seconds=2.0,
            allow_typos=False,
        ),
        now,
    )
    assert isinstance(step.state, LessonFeedbackBadState)
    assert fsm.total_xp_earned == 0
    assert fsm.remaining_hearts == 4
    assert any(isinstance(eff, LessonWrongAnswerEffect) for eff in step.side_effects)

    matching_row = _make_exercise_row(
        exercise_type="matching_pairs",
        correct_answer="works",
    )
    matching_res, _ = lesson_service.evaluate_exercise_answer(matching_row, "workd")
    assert matching_res.is_correct is False

    open_fill = _make_exercise_row(
        exercise_type="fill_blank",
        correct_answer="works",
    )
    open_res, _ = lesson_service.evaluate_exercise_answer(open_fill, "workd")
    assert open_res.is_correct is True
    assert open_res.has_minor_typos is True


class _FakeReadingConn:
    def __init__(self) -> None:
        self.requested_group_ids: list[str] = []

    async def fetchrow(self, query: str, *args: object) -> dict[str, object] | None:
        if "FROM reading_passages WHERE id = $1" in query:
            return {
                "id": str(args[0]),
                "source_test_id": "src-1",
                "passage_number": 1,
                "title": "Urban Trees",
                "subtitle": "How canopy affects heat",
                "text": "Trees cool cities.",
                "paragraphs": [{"id": "p1", "text": "Trees cool cities."}],
                "word_count": 3,
                "estimated_minutes": 1,
                "primary_interest": "science",
                "interest_codes": ["science"],
                "subtopics": [],
                "cefr_level": "B1",
                "difficulty_elo": 1350,
            }
        return None

    async def fetch(self, query: str, *args: object) -> list[dict[str, object]]:
        if "FROM reading_question_groups WHERE passage_id = $1" in query:
            return [
                {
                    "id": "g-not-req",
                    "passage_id": str(args[0]),
                    "sort_order": 1,
                    "question_type": "multiple_choice",
                    "selection_mode": "single",
                    "instruction": "Choose one",
                    "context_title": None,
                    "context_text": None,
                    "has_word_bank": False,
                    "requires_media": False,
                    "media_status": "not_required",
                    "options": ["A", "B"],
                },
                {
                    "id": "g-ready",
                    "passage_id": str(args[0]),
                    "sort_order": 2,
                    "question_type": "multiple_choice",
                    "selection_mode": "single",
                    "instruction": "Choose one",
                    "context_title": None,
                    "context_text": None,
                    "has_word_bank": False,
                    "requires_media": True,
                    "media_status": "ready",
                    "options": ["A", "B"],
                },
                {
                    "id": "g-missing",
                    "passage_id": str(args[0]),
                    "sort_order": 3,
                    "question_type": "listening_gap",
                    "selection_mode": "single",
                    "instruction": "Listen",
                    "context_title": None,
                    "context_text": None,
                    "has_word_bank": False,
                    "requires_media": True,
                    "media_status": "missing",
                    "options": [],
                },
                {
                    "id": "g-pending",
                    "passage_id": str(args[0]),
                    "sort_order": 4,
                    "question_type": "listening_gap",
                    "selection_mode": "single",
                    "instruction": "Listen",
                    "context_title": None,
                    "context_text": None,
                    "has_word_bank": False,
                    "requires_media": True,
                    "media_status": "pending",
                    "options": [],
                },
                {
                    "id": "g-unavailable",
                    "passage_id": str(args[0]),
                    "sort_order": 5,
                    "question_type": "listening_gap",
                    "selection_mode": "single",
                    "instruction": "Listen",
                    "context_title": None,
                    "context_text": None,
                    "has_word_bank": False,
                    "requires_media": True,
                    "media_status": "unavailable",
                    "options": [],
                },
            ]
        if "FROM reading_questions WHERE group_id = ANY" in query:
            group_ids = cast(list[str], args[0])
            self.requested_group_ids = list(group_ids)
            return [
                {
                    "id": f"q-{gid}",
                    "group_id": gid,
                    "question_number": idx + 1,
                    "text": f"Question {idx + 1}",
                    "options": ["A", "B"],
                    "correct_answer": "A",
                    "correct_answers": ["A"],
                    "acceptable_answers": [],
                    "explanation": "Exp",
                    "location_in_text": "p1",
                    "cefr_level": "B1",
                    "difficulty_elo": 1350,
                }
                for idx, gid in enumerate(group_ids)
            ]
        return []


@pytest.mark.asyncio
async def test_reading_not_required_groups_pass_bundle_and_listing(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    fake_conn = _FakeReadingConn()
    bundle = await reading_repo.load_passage_bundle(cast(DbConnection, fake_conn), "p1")
    assert bundle is not None
    _, groups, questions = bundle
    assert [g.id for g in groups] == ["g-not-req", "g-ready"]
    assert fake_conn.requested_group_ids == ["g-not-req", "g-ready"]
    assert [q.group_id for q in questions] == ["g-not-req", "g-ready"]

    def _passage(pid: str) -> ReadingPassageRow:
        return ReadingPassageRow(
            id=pid,
            source_test_id="src",
            passage_number=1,
            title=pid,
            subtitle="sub",
            text="body",
            paragraphs=({"id": "p1", "text": "body"},),
            word_count=1,
            estimated_minutes=1,
            primary_interest="science",
            interest_codes=("science",),
            subtopics=(),
            cefr_level="B1",
            difficulty_elo=1300,
        )

    async def _fake_list_meta(
        _conn: DbConnection,
    ) -> tuple[tuple[ReadingPassageRow, ...], tuple[tuple[str, str, int], ...]]:
        passages = (_passage("p-not-req"), _passage("p-mixed"), _passage("p-missing"))
        meta = (
            ("p-not-req", "not_required", 4),
            ("p-mixed", "ready", 2),
            ("p-mixed", "pending", 1),
            ("p-missing", "missing", 3),
        )
        return passages, meta

    monkeypatch.setattr(reading_repo, "list_passages_with_meta", _fake_list_meta)
    listing = await reading_service.list_reading_passages(cast(DbConnection, fake_conn))
    by_id = {item.id: item for item in listing.passages}
    assert set(by_id.keys()) == {"p-not-req", "p-mixed"}
    assert by_id["p-not-req"].question_count == 4
    assert by_id["p-not-req"].has_unavailable_media is False
    assert by_id["p-mixed"].question_count == 2
    assert by_id["p-mixed"].has_unavailable_media is True


@pytest.mark.asyncio
async def test_lesson_evaluation_response_returns_explanation_for_answer_and_pronunciation(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime(2026, 10, 14, 12, 0, tzinfo=UTC)
    user_id = uuid7()
    lesson_id = uuid7()
    principal = Principal(user_id=user_id, session_id=uuid7())
    settings = Settings(jwt_secret_key=SecretStr("unit-test-secret-key-at-least-32-bytes"))
    user_row = _make_user_row(user_id, now)
    session_row = _make_session_row(session_id=lesson_id, user_id=user_id, now=now)

    mc_ex = _make_exercise_row(
        exercise_type="multiple_choice",
        correct_answer="works",
        options=("work", "works"),
        distractors=("work",),
        explanation="  Third person singular takes -s.  ",
    )
    speaking_ex = _make_exercise_row(
        exercise_type="speaking",
        correct_answer="Good morning",
        audio_text="Good morning",
        explanation="   ",
    )
    speaking_ex_with_text = _make_exercise_row(
        exercise_type="speaking",
        correct_answer="Good morning",
        audio_text="Good morning",
        explanation="  Use falling intonation.  ",
    )

    current_exercises: tuple[ExerciseRow, ...] = (mc_ex,)

    async def _fake_find_user(
        _conn: DbConnection,
        *,
        user_id: UUID,
        for_update: bool = False,
    ) -> UserRow:
        return user_row

    async def _fake_load_bundle(
        _conn: DbConnection,
        *,
        user_id: UUID,
        lesson_id: UUID,
        for_update: bool = False,
    ) -> tuple[LessonSessionRow, tuple[ExerciseRow, ...]]:
        return session_row, current_exercises

    async def _fake_update_elo(
        _conn: DbConnection,
        **_kwargs: object,
    ) -> UserRow:
        return user_row

    async def _fake_update_hearts(
        _conn: DbConnection,
        **_kwargs: object,
    ) -> UserRow:
        return user_row

    async def _fake_update_session(
        _conn: DbConnection,
        *,
        user_id: UUID,
        lesson_id: UUID,
        state: str,
        current_index: int,
        remaining_hearts: int,
        combo_streak: int,
        correct_count: int,
        has_used_silence_forgiveness: bool,
        freeze_expires_at: datetime | None,
        accuracy_ratio: float,
        xp_earned: int,
        hearts_lost: int,
        completed_at: datetime | None,
        perfect_count: int,
        speaking_correct_count: int,
    ) -> LessonSessionRow:
        return _make_session_row(
            session_id=lesson_id,
            user_id=user_id,
            now=now,
            state=state,
            remaining_hearts=remaining_hearts,
            combo_streak=combo_streak,
            correct_count=correct_count,
            accuracy_ratio=accuracy_ratio,
            xp_earned=xp_earned,
            hearts_lost=hearts_lost,
            perfect_count=perfect_count,
            speaking_correct_count=speaking_correct_count,
            has_used_silence_forgiveness=has_used_silence_forgiveness,
        )

    async def _fake_replay(
        _conn: DbConnection,
        *,
        execute: Callable[[], Awaitable[LessonEvaluationResponse]],
        **_kwargs: object,
    ) -> SimpleNamespace:
        return SimpleNamespace(value=await execute(), replayed=False)

    monkeypatch.setattr(lesson_service.user_repo, "find_user", _fake_find_user)
    monkeypatch.setattr(
        lesson_service.user_repo,
        "update_user_elo_and_calibration",
        _fake_update_elo,
    )
    monkeypatch.setattr(lesson_service.user_repo, "update_user_hearts", _fake_update_hearts)
    monkeypatch.setattr(lesson_service.lesson_repo, "load_lesson_bundle", _fake_load_bundle)
    monkeypatch.setattr(lesson_service.lesson_repo, "update_lesson_session", _fake_update_session)
    monkeypatch.setattr(lesson_service, "replay_mutation", _fake_replay)

    fake_conn = cast(DbConnection, object())
    mc_resp = await lesson_service.submit_lesson_answer(
        fake_conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        request_body=LessonAnswerRequest(user_answer="workd", response_time_seconds=2.0),
        mutation_key=uuid7(),
    )
    assert mc_resp.is_correct is False
    assert mc_resp.xp_awarded == 0
    assert mc_resp.session.remaining_hearts == 4
    assert mc_resp.explanation == "Third person singular takes -s."

    current_exercises = (speaking_ex,)
    blank_resp = await lesson_service.submit_lesson_pronunciation(
        fake_conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        request_body=LessonPronunciationRequest(
            accuracy_score=95,
            transcript="Good morning",
            is_silent_or_noise=False,
        ),
        mutation_key=uuid7(),
    )
    assert blank_resp.is_correct is True
    assert blank_resp.explanation is None

    current_exercises = (speaking_ex_with_text,)
    pron_resp = await lesson_service.submit_lesson_pronunciation(
        fake_conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        request_body=LessonPronunciationRequest(
            accuracy_score=95,
            transcript="Good morning",
            is_silent_or_noise=False,
        ),
        mutation_key=uuid7(),
    )
    assert pron_resp.is_correct is True
    assert pron_resp.explanation == "Use falling intonation."
