from collections.abc import Awaitable, Callable, Mapping, Sequence
from dataclasses import replace
from datetime import UTC, datetime, timedelta
from types import SimpleNamespace
from typing import cast
from uuid import UUID, uuid7

import pytest
from pydantic import SecretStr, ValidationError

from app.application import sync_service
from app.application.context import Principal
from app.config import Settings
from app.domain.gamification import XpCalculator
from app.domain.models import CefrLevel as DomainCefrLevel
from app.domain.models import QuestActionType as DomainQuestActionType
from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import offline_pack_repo
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow
from app.infrastructure.db.repositories.offline_pack_repo import OfflineReadingPassageBundle
from app.infrastructure.db.repositories.reading_repo import (
    ReadingGroupRow,
    ReadingPassageRow,
    ReadingQuestionRow,
)
from app.infrastructure.db.repositories.user_repo import UserRow
from app.infrastructure.db.repositories.vocab_repo import VocabCrdtUpsertParams, VocabRow
from app.main import create_app
from app.schemas.reading import ReadingAnswerInput
from app.schemas.sync import (
    CrdtSyncRequest,
    CrdtSyncResponse,
    CrdtVocabUpdateItem,
    OfflineLessonAnswerItem,
    OfflineLessonSubmission,
    OfflineReadingSubmission,
)


def _make_user(
    user_id: UUID,
    now: datetime,
    *,
    elo_rating: int = 1200,
    total_xp: int = 0,
    gems: int = 0,
    hearts: int = 4,
    current_streak: int = 0,
) -> UserRow:
    return UserRow(
        id=user_id,
        email="offline@example.com",
        password_hash=None,
        display_name="Offline Learner",
        native_language="ru",
        target_language="en",
        current_level="A2",
        elo_rating=elo_rating,
        calibration_exercises_completed=4,
        hearts=hearts,
        last_heart_regen_at=None,
        gems=gems,
        total_xp=total_xp,
        daily_xp_earned=0,
        daily_goal_xp=50,
        current_streak=current_streak,
        longest_streak=current_streak,
        last_activity_date=None,
        streak_freezes=0,
        subscription_tier="free",
        preferred_session_mode="auto",
        timezone="UTC",
        created_at=now,
        updated_at=now,
    )


def _make_exercise(
    *,
    exercise_id: UUID | None = None,
    exercise_type: str = "multiple_choice",
    topic: str = "daily",
    question: str = "She ___ coffee every morning.",
    correct_answer: str = "drinks",
    acceptable_answers: tuple[str, ...] = ("drinks",),
    distractors: tuple[str, ...] = ("drink", "drank", "drinking"),
    options: tuple[str, ...] = ("drink", "drinks", "drank", "drinking"),
    matching_pairs: tuple[dict[str, object], ...] | None = None,
    audio_text: str | None = None,
    explanation: str | None = "Third-person singular takes -s.",
    selection_mode: str = "single",
    interest_codes: tuple[str, ...] = ("daily",),
    required_morpheme_suffix: str | None = None,
    difficulty_elo: int = 1150,
    cefr_level: str = "A2",
) -> ExerciseRow:
    return ExerciseRow(
        id=exercise_id or uuid7(),
        exercise_type=exercise_type,
        topic=topic,
        question=question,
        correct_answer=correct_answer,
        acceptable_answers=acceptable_answers,
        distractors=distractors,
        options=options,
        matching_pairs=matching_pairs,
        audio_text=audio_text,
        explanation=explanation,
        selection_mode=selection_mode,
        interest_codes=interest_codes,
        subtopics=(),
        requires_passage=False,
        requires_media=False,
        source_ref=None,
        required_morpheme_suffix=required_morpheme_suffix,
        difficulty_elo=difficulty_elo,
        cefr_level=cefr_level,
    )


def _make_reading_bundle(
    passage_id: str = "ielts-01-p1",
    *,
    primary_interest: str = "science",
) -> OfflineReadingPassageBundle:
    passage = ReadingPassageRow(
        id=passage_id,
        source_test_id="ielts-01",
        passage_number=1,
        title="Urban Forests",
        subtitle="Cooling cities naturally",
        text="Urban trees lower temperatures in summer.",
        paragraphs=({"id": "p1", "text": "Urban trees lower temperatures in summer."},),
        word_count=6,
        estimated_minutes=3,
        primary_interest=primary_interest,
        interest_codes=(primary_interest,),
        subtopics=(),
        cefr_level="B1",
        difficulty_elo=1350,
    )
    group_single = ReadingGroupRow(
        id=f"{passage_id}-g1",
        passage_id=passage_id,
        sort_order=1,
        question_type="true_false_ng",
        selection_mode="single",
        instruction="Choose TRUE, FALSE, or NOT GIVEN.",
        context_title=None,
        context_text=None,
        has_word_bank=False,
        requires_media=False,
        media_status="not_required",
        options=("TRUE", "FALSE", "NOT GIVEN"),
    )
    group_multi = ReadingGroupRow(
        id=f"{passage_id}-g2",
        passage_id=passage_id,
        sort_order=2,
        question_type="multi_select",
        selection_mode="multiple",
        instruction="Choose TWO letters.",
        context_title=None,
        context_text=None,
        has_word_bank=False,
        requires_media=False,
        media_status="ready",
        options=("A", "B", "C", "D"),
    )
    q1 = ReadingQuestionRow(
        id=f"{passage_id}-q1",
        group_id=group_single.id,
        question_number=1,
        text="Urban trees cool cities in summer.",
        options=("TRUE", "FALSE", "NOT GIVEN"),
        correct_answer="TRUE",
        correct_answers=("TRUE",),
        acceptable_answers=("T",),
        explanation="  Stated in paragraph 1.  ",
        location_in_text="p1",
        cefr_level="B1",
        difficulty_elo=1320,
    )
    q2 = ReadingQuestionRow(
        id=f"{passage_id}-q2",
        group_id=group_multi.id,
        question_number=2,
        text="Which two benefits are mentioned?",
        options=("A", "B", "C", "D"),
        correct_answer="A, C",
        correct_answers=("A", "C"),
        acceptable_answers=(),
        explanation="Paragraph 1 highlights A and C.",
        location_in_text="p1",
        cefr_level="B1",
        difficulty_elo=1380,
    )
    return OfflineReadingPassageBundle(
        passage=passage,
        groups=(group_single, group_multi),
        questions=(q1, q2),
    )


def test_sync_schemas_validation_and_context_sentence_normalization() -> None:
    now = datetime.now(UTC)
    item_blank = CrdtVocabUpdateItem(
        word="  resilient ",
        translation="  устойчивый ",
        context_sentence="   ",
        stability=2.0,
        difficulty_fsrs=5.0,
        easiness_factor=2.5,
        interval_days=3,
        repetition=1,
        lapse_count=0,
        consecutive_failures=0,
        is_leech=False,
        last_reviewed_at=now,
        next_review_at=now + timedelta(days=3),
        updated_at=now,
    )
    assert item_blank.word == "resilient"
    assert item_blank.translation == "устойчивый"
    assert item_blank.context_sentence is None

    item_with_ctx = CrdtVocabUpdateItem(
        word="resilient",
        translation="устойчивый",
        context_sentence="  She remained resilient under pressure.  ",
        stability=2.0,
        difficulty_fsrs=5.0,
        easiness_factor=2.5,
        interval_days=3,
        repetition=1,
        lapse_count=0,
        consecutive_failures=0,
        is_leech=False,
        last_reviewed_at=now,
        next_review_at=now + timedelta(days=3),
        updated_at=now,
    )
    assert item_with_ctx.context_sentence == "She remained resilient under pressure."

    reading_sub = OfflineReadingSubmission(
        session_id=uuid7(),
        passage_id="  ielts-01-p1  ",
        duration_seconds=120,
        answers=[ReadingAnswerInput(question_id="q1", answer="TRUE")],
    )
    assert reading_sub.passage_id == "ielts-01-p1"

    with pytest.raises(ValidationError):
        OfflineLessonSubmission(
            lesson_id=uuid7(),
            started_at=now - timedelta(minutes=2),
            completed_at=now,
            answers=[],
        )

    with pytest.raises(ValidationError):
        OfflineLessonAnswerItem(
            exercise_id=uuid7(),
            user_answer="ok",
            response_time_seconds=2.0,
            accuracy_score=101,
        )

    req = CrdtSyncRequest(device_id="dev-0001", vocab_updates=[])
    assert req.offline_lesson_submissions == []
    assert req.offline_reading_submissions == []


def test_offline_lesson_timestamp_validation_blocks_tampering() -> None:
    now = datetime.now(UTC)
    ans = OfflineLessonAnswerItem(
        exercise_id=uuid7(),
        user_answer="drinks",
        response_time_seconds=3.0,
    )
    sync_service.validate_offline_lesson_timestamps(
        [
            OfflineLessonSubmission(
                lesson_id=uuid7(),
                started_at=now - timedelta(minutes=3),
                completed_at=now + timedelta(seconds=60),
                answers=[ans],
            )
        ],
        now=now,
    )

    with pytest.raises(CatalogException) as inverted_exc:
        sync_service.validate_offline_lesson_timestamps(
            [
                OfflineLessonSubmission(
                    lesson_id=uuid7(),
                    started_at=now,
                    completed_at=now - timedelta(seconds=10),
                    answers=[ans],
                )
            ],
            now=now,
        )
    assert inverted_exc.value.code == "CLOCK_TAMPERING_DETECTED"

    with pytest.raises(CatalogException) as future_exc:
        sync_service.validate_offline_lesson_timestamps(
            [
                OfflineLessonSubmission(
                    lesson_id=uuid7(),
                    started_at=now,
                    completed_at=now + timedelta(minutes=5),
                    answers=[ans],
                )
            ],
            now=now,
        )
    assert future_exc.value.code == "CLOCK_TAMPERING_DETECTED"


def test_offline_pack_route_registered_with_expected_operation_id() -> None:
    secret = uuid7().hex + uuid7().hex
    app = create_app(Settings(jwt_secret_key=SecretStr(secret)))
    schema = app.openapi()
    paths = cast(dict[str, dict[str, dict[str, object]]], schema["paths"])
    assert "/api/v1/sync/offline-pack" in paths
    op = paths["/api/v1/sync/offline-pack"]["get"]
    assert op["operationId"] == "getOfflineSyncPack"


class _FakeOfflineRepoConn:
    def __init__(
        self,
        *,
        exercise_records: list[dict[str, object]] | None = None,
        passage_records: list[dict[str, object]] | None = None,
        group_records: list[dict[str, object]] | None = None,
        question_records: list[dict[str, object]] | None = None,
        reading_session_record: dict[str, object] | None = None,
        insert_conflict: bool = False,
        update_conflict: bool = False,
    ) -> None:
        self.exercise_records = exercise_records or []
        self.passage_records = passage_records or []
        self.group_records = group_records or []
        self.question_records = question_records or []
        self.reading_session_record = reading_session_record
        self.insert_conflict = insert_conflict
        self.update_conflict = update_conflict
        self.fetchrow_calls: list[tuple[str, tuple[object, ...]]] = []
        self.executed: list[tuple[str, tuple[object, ...]]] = []
        self.executemany_calls: list[tuple[str, list[tuple[object, ...]]]] = []

    async def fetch(self, query: str, *args: object) -> list[dict[str, object]]:
        if "FROM exercises" in query:
            return self.exercise_records
        if "FROM reading_passages p" in query:
            return self.passage_records
        if "FROM reading_question_groups" in query:
            passage_ids = set(cast(list[str], args[0]))
            return [r for r in self.group_records if str(r["passage_id"]) in passage_ids]
        if "FROM reading_questions" in query:
            group_ids = set(cast(list[str], args[0]))
            return [r for r in self.question_records if str(r["group_id"]) in group_ids]
        return []

    async def fetchrow(self, query: str, *args: object) -> dict[str, object] | None:
        self.fetchrow_calls.append((query, args))
        if "FROM reading_sessions" in query:
            return self.reading_session_record
        return None

    async def fetchval(self, query: str, *args: object) -> object:
        if "INSERT INTO lesson_sessions" in query or "INSERT INTO reading_sessions" in query:
            self.executed.append((query, args))
            return None if self.insert_conflict else args[0]
        if "UPDATE reading_sessions" in query:
            self.executed.append((query, args))
            return None if self.update_conflict else args[0]
        return False

    async def execute(self, query: str, *args: object) -> str:
        self.executed.append((query, args))
        return "OK"

    async def executemany(
        self,
        query: str,
        args: Sequence[tuple[object, ...]],
    ) -> None:
        self.executemany_calls.append((query, list(args)))


def _exercise_record(
    *,
    ex_id: UUID,
    ex_type: str,
    topic: str,
    elo: int,
    interest_codes: list[str],
) -> dict[str, object]:
    return {
        "id": ex_id,
        "exercise_type": ex_type,
        "topic": topic,
        "question": f"Q {ex_type} {elo}",
        "correct_answer": "ans",
        "acceptable_answers": ["ans"],
        "distractors": ["d1"],
        "options": ["ans", "d1"],
        "matching_pairs": None,
        "audio_text": None,
        "explanation": "Expl",
        "selection_mode": "single",
        "interest_codes": interest_codes,
        "subtopics": [],
        "requires_passage": False,
        "requires_media": False,
        "source_ref": None,
        "required_morpheme_suffix": None,
        "difficulty_elo": elo,
        "cefr_level": "B1",
    }


@pytest.mark.asyncio
async def test_offline_pack_repo_diversity_interest_priority_and_conflict_guard() -> None:
    records = [
        _exercise_record(
            ex_id=uuid7(),
            ex_type="multiple_choice",
            topic="daily",
            elo=1210,
            interest_codes=["daily"],
        ),
        _exercise_record(
            ex_id=uuid7(),
            ex_type="multiple_choice",
            topic="science",
            elo=1220,
            interest_codes=["science"],
        ),
        _exercise_record(
            ex_id=uuid7(),
            ex_type="fill_blank",
            topic="science",
            elo=1205,
            interest_codes=["science"],
        ),
        _exercise_record(
            ex_id=uuid7(),
            ex_type="translation",
            topic="travel",
            elo=1230,
            interest_codes=["travel"],
        ),
        _exercise_record(
            ex_id=uuid7(),
            ex_type="speaking",
            topic="science",
            elo=1500,
            interest_codes=["science"],
        ),
    ]
    fake_conn = _FakeOfflineRepoConn(exercise_records=records)
    selected = await offline_pack_repo.fetch_offline_exercises(
        cast(DbConnection, fake_conn),
        target_elo=1200,
        interests=["science"],
        limit=4,
    )
    assert len(selected) == 4
    assert len({row.exercise_type for row in selected}) == 4
    mc_chosen = next(row for row in selected if row.exercise_type == "multiple_choice")
    assert mc_chosen.topic == "science"

    uid = uuid7()
    conflict_conn = _FakeOfflineRepoConn(insert_conflict=True)
    now = datetime.now(UTC)
    assert (
        await offline_pack_repo.insert_completed_offline_lesson(
            cast(DbConnection, conflict_conn),
            lesson_id=uuid7(),
            user_id=uid,
            exercise_ids=[uuid7()],
            started_at=now - timedelta(minutes=1),
            completed_at=now,
            remaining_hearts=5,
            combo_streak=1,
            correct_count=1,
            accuracy_ratio=1.0,
            xp_earned=35,
        )
        is False
    )
    assert conflict_conn.executemany_calls == []


@pytest.mark.asyncio
async def test_get_offline_sync_pack_returns_exercises_and_reading_answer_keys(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    user_id = uuid7()
    principal = Principal(user_id=user_id, session_id=uuid7())
    settings = Settings(jwt_secret_key=SecretStr("offline-pack-test-secret-32-bytes-min"))
    user_row = _make_user(user_id, now, elo_rating=1300)

    ex_mc = _make_exercise(
        exercise_type="multiple_choice",
        correct_answer="visited",
        acceptable_answers=("visited",),
        options=("visit", "visited", "visiting", "visits"),
        distractors=("visit", "visiting", "visits"),
        explanation="  Past simple regular verb.  ",
        required_morpheme_suffix="ed",
    )
    ex_match = _make_exercise(
        exercise_type="matching_pairs",
        correct_answer="wake up:просыпаться,breakfast:завтрак",
        acceptable_answers=("wake up:просыпаться,breakfast:завтрак",),
        options=(),
        distractors=(),
        matching_pairs=(
            {"left": "wake up", "right": "просыпаться"},
            {"left": "breakfast", "right": "завтрак"},
        ),
        explanation=None,
    )
    reading_bundle = _make_reading_bundle("ielts-01-p1")

    async def _fake_find_user(
        _conn: DbConnection,
        *,
        user_id: UUID,
        for_update: bool = False,
    ) -> UserRow:
        return user_row

    async def _fake_interests(_conn: DbConnection, _user_id: UUID) -> tuple[str, ...]:
        return ("science", "daily")

    async def _fake_exercises(
        _conn: DbConnection,
        *,
        target_elo: int,
        interests: Sequence[str],
        limit: int,
    ) -> list[ExerciseRow]:
        assert target_elo == 1300
        assert tuple(interests) == ("science", "daily")
        assert limit == 20
        return [ex_mc, ex_match]

    async def _fake_passages(
        _conn: DbConnection,
        *,
        interests: Sequence[str],
        limit: int,
    ) -> list[OfflineReadingPassageBundle]:
        assert limit == 3
        return [reading_bundle]

    monkeypatch.setattr(sync_service.user_repo, "find_user", _fake_find_user)
    monkeypatch.setattr(sync_service.user_repo, "get_user_interests", _fake_interests)
    monkeypatch.setattr(
        sync_service.offline_pack_repo,
        "fetch_offline_exercises",
        _fake_exercises,
    )
    monkeypatch.setattr(
        sync_service.offline_pack_repo,
        "fetch_offline_reading_passages",
        _fake_passages,
    )

    pack = await sync_service.get_offline_sync_pack(
        cast(DbConnection, object()),
        principal=principal,
        exercise_limit=20,
        reading_limit=3,
        settings=settings,
    )

    assert len(pack.exercises) == 2
    mc_out = pack.exercises[0]
    assert mc_out.correct_answer == "visited"
    assert mc_out.acceptable_answers == ["visited"]
    assert mc_out.explanation == "Past simple regular verb."
    assert mc_out.explanation_available is True
    assert mc_out.required_morpheme_suffix == "ed"
    assert set(mc_out.options) == {"visit", "visited", "visiting", "visits"}

    match_out = pack.exercises[1]
    assert match_out.matching is not None
    assert match_out.matching.left == ["wake up", "breakfast"]
    assert set(match_out.matching.right) == {"просыпаться", "завтрак"}
    assert match_out.explanation is None
    assert match_out.explanation_available is False

    assert len(pack.reading_passages) == 1
    r_out = pack.reading_passages[0]
    assert r_out.passage.id == "ielts-01-p1"
    assert len(r_out.passage.groups) == 2
    assert r_out.answer_keys["ielts-01-p1-q1"] == ["TRUE", "T"]
    assert r_out.answer_keys["ielts-01-p1-q2"] == ["A", "C"]
    assert r_out.explanations["ielts-01-p1-q1"] == "Stated in paragraph 1."
    assert r_out.explanations["ielts-01-p1-q2"] == "Paragraph 1 highlights A and C."


class _SyncHarness:
    def __init__(self, user: UserRow) -> None:
        self.user = user
        self.exercises: dict[UUID, ExerciseRow] = {}
        self.passages: dict[str, OfflineReadingPassageBundle] = {}
        self.existing_lesson_ids: set[UUID] = set()
        self.reading_sessions: dict[UUID, dict[str, object]] = {}
        self.reading_sync_state_calls: list[tuple[UUID, bool]] = []
        self.rewarded_passages: set[str] = set()
        self.inserted_lessons: list[dict[str, object]] = []
        self.inserted_readings: list[dict[str, object]] = []
        self.completed_readings: list[dict[str, object]] = []
        self.force_complete_reading_fail: bool = False
        self.ledger_entries: list[dict[str, object]] = []
        self.watermarks: list[dict[str, object]] = []
        self.streak_calls: list[dict[str, object]] = []
        self.quest_calls: list[dict[DomainQuestActionType, int]] = []
        self.league_calls: list[int] = []
        self.mastery_calls: list[tuple[tuple[UUID, ...], float]] = []
        self.elo_updates: list[tuple[int, str, int]] = []
        self.existing_vocab: dict[str, VocabRow] = {}
        self.vocab_batches: list[list[VocabCrdtUpsertParams]] = []

    async def _find_user(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        for_update: bool = False,
    ) -> UserRow:
        return self.user

    async def _update_elo(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        elo_rating: int,
        current_level: str,
        calibration_exercises_completed: int,
    ) -> UserRow:
        self.elo_updates.append((elo_rating, current_level, calibration_exercises_completed))
        self.user = replace(
            self.user,
            elo_rating=elo_rating,
            current_level=current_level,
            calibration_exercises_completed=calibration_exercises_completed,
        )
        return self.user

    async def _get_vocab(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        lower_words: Sequence[str],
    ) -> dict[str, VocabRow]:
        return {w: self.existing_vocab[w] for w in lower_words if w in self.existing_vocab}

    async def _upsert_vocab(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        items: Sequence[VocabCrdtUpsertParams],
    ) -> None:
        self.vocab_batches.append(list(items))

    async def _lesson_exists(self, _conn: DbConnection, *, lesson_id: UUID) -> bool:
        return lesson_id in self.existing_lesson_ids

    async def _fetch_ex(
        self,
        _conn: DbConnection,
        *,
        exercise_ids: Sequence[UUID],
    ) -> dict[UUID, ExerciseRow]:
        return {eid: self.exercises[eid] for eid in exercise_ids if eid in self.exercises}

    async def _insert_lesson(self, _conn: DbConnection, **kwargs: object) -> bool:
        lid = cast(UUID, kwargs["lesson_id"])
        if lid in self.existing_lesson_ids:
            return False
        self.existing_lesson_ids.add(lid)
        self.inserted_lessons.append(dict(kwargs))
        return True

    async def _apply_mastery(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        exercise_ids: Sequence[UUID],
        accuracy_ratio: float,
    ) -> None:
        self.mastery_calls.append((tuple(exercise_ids), accuracy_ratio))

    async def _get_reading_sync_state(
        self,
        _conn: DbConnection,
        *,
        session_id: UUID,
        for_update: bool = False,
    ) -> tuple[UUID, str, str] | None:
        self.reading_sync_state_calls.append((session_id, for_update))
        existing = self.reading_sessions.get(session_id)
        if existing is None:
            return None
        return (
            cast(UUID, existing["user_id"]),
            cast(str, existing["passage_id"]),
            cast(str, existing["status"]),
        )

    async def _load_passage(
        self,
        _conn: DbConnection,
        passage_id: str,
    ) -> tuple[
        ReadingPassageRow,
        tuple[ReadingGroupRow, ...],
        tuple[ReadingQuestionRow, ...],
    ] | None:
        bundle = self.passages.get(passage_id)
        if bundle is None:
            return None
        return bundle.passage, bundle.groups, bundle.questions

    async def _has_rewarded(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        passage_id: str,
    ) -> bool:
        return passage_id in self.rewarded_passages

    async def _insert_reading(self, _conn: DbConnection, **kwargs: object) -> bool:
        sid = cast(UUID, kwargs["session_id"])
        if sid in self.reading_sessions:
            return False
        record = dict(kwargs)
        record["status"] = "completed"
        self.reading_sessions[sid] = record
        self.inserted_readings.append(dict(kwargs))
        if cast(int, kwargs["xp_earned"]) > 0:
            self.rewarded_passages.add(cast(str, kwargs["passage_id"]))
        return True

    async def _complete_reading(self, _conn: DbConnection, **kwargs: object) -> bool:
        if self.force_complete_reading_fail:
            return False
        sid = cast(UUID, kwargs["session_id"])
        existing = self.reading_sessions.get(sid)
        if (
            existing is None
            or existing["user_id"] != kwargs["user_id"]
            or existing["passage_id"] != kwargs["passage_id"]
            or existing["status"] != "in_progress"
        ):
            return False
        existing["status"] = "completed"
        existing["total_questions"] = kwargs["total_questions"]
        existing["correct_count"] = kwargs["correct_count"]
        existing["accuracy_ratio"] = kwargs["accuracy_ratio"]
        existing["xp_earned"] = kwargs["xp_earned"]
        existing["duration_seconds"] = kwargs["duration_seconds"]
        existing["completed_at"] = kwargs["completed_at"]
        existing["answers"] = list(
            cast(Sequence[tuple[str, Sequence[str], bool]], kwargs["answers"])
        )
        self.completed_readings.append(dict(kwargs))
        if cast(int, kwargs["xp_earned"]) > 0:
            self.rewarded_passages.add(cast(str, kwargs["passage_id"]))
        return True

    async def _append_ledger(self, _conn: DbConnection, **kwargs: object) -> None:
        self.ledger_entries.append(dict(kwargs))
        xp_delta = cast(int, kwargs.get("xp_delta", 0))
        gems_delta = cast(int, kwargs.get("gems_delta", 0))
        self.user = replace(
            self.user,
            total_xp=self.user.total_xp + xp_delta,
            gems=self.user.gems + gems_delta,
        )

    async def _upsert_watermark(self, _conn: DbConnection, **kwargs: object) -> None:
        self.watermarks.append(dict(kwargs))

    async def _record_streak(self, _conn: DbConnection, **kwargs: object) -> None:
        self.streak_calls.append(dict(kwargs))
        xp_earned = cast(int, kwargs["xp_earned"])
        self.user = replace(
            self.user,
            daily_xp_earned=self.user.daily_xp_earned + xp_earned,
            current_streak=max(1, self.user.current_streak),
            longest_streak=max(1, self.user.longest_streak),
        )

    async def _advance_quests(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        action_increments: Mapping[DomainQuestActionType, int],
        now: datetime,
        timezone: str = "UTC",
    ) -> None:
        self.quest_calls.append(dict(action_increments))

    async def _add_league_xp(
        self,
        _conn: DbConnection,
        *,
        user_id: UUID,
        xp_earned: int,
        now: datetime,
    ) -> None:
        self.league_calls.append(xp_earned)

    async def _fake_replay(
        self,
        _conn: DbConnection,
        *,
        execute: Callable[[], Awaitable[CrdtSyncResponse]],
        **_kwargs: object,
    ) -> SimpleNamespace:
        return SimpleNamespace(value=await execute(), replayed=False)

    def install(self, monkeypatch: pytest.MonkeyPatch) -> None:
        monkeypatch.setattr(sync_service.user_repo, "find_user", self._find_user)
        monkeypatch.setattr(
            sync_service.user_repo,
            "update_user_elo_and_calibration",
            self._update_elo,
        )
        monkeypatch.setattr(
            sync_service.vocab_repo,
            "get_vocab_items_by_lower_words",
            self._get_vocab,
        )
        monkeypatch.setattr(sync_service.vocab_repo, "upsert_vocab_crdt_batch", self._upsert_vocab)
        monkeypatch.setattr(
            sync_service.offline_pack_repo,
            "lesson_session_exists",
            self._lesson_exists,
        )
        monkeypatch.setattr(
            sync_service.offline_pack_repo,
            "fetch_exercises_by_ids",
            self._fetch_ex,
        )
        monkeypatch.setattr(
            sync_service.offline_pack_repo,
            "insert_completed_offline_lesson",
            self._insert_lesson,
        )
        monkeypatch.setattr(sync_service.lesson_repo, "apply_exercise_mastery", self._apply_mastery)
        monkeypatch.setattr(
            sync_service.offline_pack_repo,
            "get_reading_session_sync_state",
            self._get_reading_sync_state,
        )
        monkeypatch.setattr(sync_service.reading_repo, "load_passage_bundle", self._load_passage)
        monkeypatch.setattr(
            sync_service.reading_repo,
            "has_rewarded_completion_for_passage",
            self._has_rewarded,
        )
        monkeypatch.setattr(
            sync_service.offline_pack_repo,
            "insert_completed_offline_reading",
            self._insert_reading,
        )
        monkeypatch.setattr(
            sync_service.offline_pack_repo,
            "complete_in_progress_offline_reading",
            self._complete_reading,
        )
        monkeypatch.setattr(sync_service.economy_repo, "append_ledger_entry", self._append_ledger)
        monkeypatch.setattr(
            sync_service.offline_pack_repo,
            "upsert_device_watermark",
            self._upsert_watermark,
        )
        monkeypatch.setattr(
            sync_service.economy_service,
            "record_daily_activity_and_streak",
            self._record_streak,
        )
        monkeypatch.setattr(
            sync_service.economy_service,
            "advance_quests_progress",
            self._advance_quests,
        )
        monkeypatch.setattr(
            sync_service.economy_service,
            "add_xp_to_user_league",
            self._add_league_xp,
        )
        monkeypatch.setattr(sync_service, "replay_mutation", self._fake_replay)


@pytest.mark.asyncio
async def test_crdt_sync_anticheat_ignores_raw_xp_and_gems_counters(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    uid = uuid7()
    harness = _SyncHarness(_make_user(uid, now, total_xp=100, gems=50, hearts=3))
    harness.install(monkeypatch)
    settings = Settings(jwt_secret_key=SecretStr("sync-anticheat-test-secret-32-bytes"))
    principal = Principal(user_id=uid, session_id=uuid7())

    resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="cheat-phone-01",
            xp_g_counter={"cheat-phone-01": 99_999},
            gems_g_counter={"cheat-phone-01": 50_000},
            vocab_updates=[
                CrdtVocabUpdateItem(
                    word="ephemeral",
                    translation="мимолётный",
                    context_sentence="Fame can be ephemeral.",
                    stability=3.0,
                    difficulty_fsrs=4.5,
                    easiness_factor=2.5,
                    interval_days=4,
                    repetition=2,
                    lapse_count=0,
                    consecutive_failures=0,
                    is_leech=False,
                    last_reviewed_at=now,
                    next_review_at=now + timedelta(days=4),
                    updated_at=now,
                )
            ],
        ),
        mutation_key=uuid7(),
    )

    assert resp.merged_xp_delta == 0
    assert resp.merged_gems_delta == 0
    assert resp.merged_vocab_count == 1
    assert resp.balance.total_xp == 100
    assert resp.balance.gems == 50
    assert resp.balance.hearts == 3
    assert harness.ledger_entries == []
    assert harness.watermarks == []
    assert harness.streak_calls == []
    assert harness.quest_calls == []
    assert harness.league_calls == []
    assert len(harness.vocab_batches) == 1
    assert len(harness.vocab_batches[0]) == 1
    assert harness.vocab_batches[0][0].word == "ephemeral"
    assert harness.vocab_batches[0][0].context_sentence == "Fame can be ephemeral."


@pytest.mark.asyncio
async def test_crdt_sync_wires_and_preserves_vocab_context_sentence_in_upsert_params(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    older = now - timedelta(hours=2)
    newer = now - timedelta(minutes=5)
    uid = uuid7()
    harness = _SyncHarness(_make_user(uid, now))
    harness.existing_vocab = {
        "remote_wins": VocabRow(
            id=uuid7(),
            user_id=uid,
            word="remote_wins",
            translation="удалённый",
            context_sentence=None,
            stability=4.0,
            difficulty_fsrs=4.0,
            easiness_factor=2.5,
            interval_days=5,
            repetition=3,
            lapse_count=0,
            consecutive_failures=0,
            is_leech=False,
            last_reviewed_at=newer,
            next_review_at=now + timedelta(days=5),
            updated_at=newer,
        ),
        "keep_existing": VocabRow(
            id=uuid7(),
            user_id=uid,
            word="keep_existing",
            translation="сохранить",
            context_sentence="Existing server sentence.",
            stability=1.0,
            difficulty_fsrs=5.0,
            easiness_factor=2.5,
            interval_days=1,
            repetition=1,
            lapse_count=0,
            consecutive_failures=0,
            is_leech=False,
            last_reviewed_at=older,
            next_review_at=now + timedelta(days=1),
            updated_at=older,
        ),
        "update_winner": VocabRow(
            id=uuid7(),
            user_id=uid,
            word="update_winner",
            translation="обновить",
            context_sentence="Old server sentence.",
            stability=1.0,
            difficulty_fsrs=5.0,
            easiness_factor=2.5,
            interval_days=1,
            repetition=1,
            lapse_count=0,
            consecutive_failures=0,
            is_leech=False,
            last_reviewed_at=older,
            next_review_at=now + timedelta(days=1),
            updated_at=older,
        ),
    }
    harness.install(monkeypatch)
    settings = Settings(jwt_secret_key=SecretStr("sync-context-test-secret-32-bytes-min"))
    principal = Principal(user_id=uid, session_id=uuid7())

    resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="ctx-phone-01",
            vocab_updates=[
                CrdtVocabUpdateItem(
                    word="remote_wins",
                    translation="удалённый",
                    context_sentence="Incoming fallback context.",
                    stability=1.5,
                    difficulty_fsrs=5.0,
                    easiness_factor=2.5,
                    interval_days=2,
                    repetition=1,
                    lapse_count=0,
                    consecutive_failures=0,
                    is_leech=False,
                    last_reviewed_at=older,
                    next_review_at=now + timedelta(days=2),
                    updated_at=older,
                ),
                CrdtVocabUpdateItem(
                    word="keep_existing",
                    translation="сохранить",
                    context_sentence=None,
                    stability=3.0,
                    difficulty_fsrs=4.5,
                    easiness_factor=2.5,
                    interval_days=4,
                    repetition=2,
                    lapse_count=0,
                    consecutive_failures=0,
                    is_leech=False,
                    last_reviewed_at=newer,
                    next_review_at=now + timedelta(days=4),
                    updated_at=newer,
                ),
                CrdtVocabUpdateItem(
                    word="update_winner",
                    translation="обновить",
                    context_sentence="Newer client context.",
                    stability=3.5,
                    difficulty_fsrs=4.2,
                    easiness_factor=2.5,
                    interval_days=5,
                    repetition=2,
                    lapse_count=0,
                    consecutive_failures=0,
                    is_leech=False,
                    last_reviewed_at=newer,
                    next_review_at=now + timedelta(days=5),
                    updated_at=newer,
                ),
            ],
        ),
        mutation_key=uuid7(),
    )

    assert resp.merged_vocab_count == 3
    assert len(harness.vocab_batches) == 1
    by_word = {item.word: item for item in harness.vocab_batches[0]}
    assert by_word["remote_wins"].context_sentence == "Incoming fallback context."
    assert by_word["keep_existing"].context_sentence == "Existing server sentence."
    assert by_word["update_winner"].context_sentence == "Newer client context."


@pytest.mark.asyncio
async def test_crdt_sync_verified_offline_lesson_grading_dedup_and_pronunciation_guard(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    uid = uuid7()
    harness = _SyncHarness(_make_user(uid, now, elo_rating=1200, total_xp=0, hearts=5))
    ex_mc = _make_exercise(
        exercise_type="multiple_choice",
        correct_answer="drinks",
        options=("drink", "drinks", "drank", "drinking"),
        cefr_level="A2",
        difficulty_elo=1200,
    )
    ex_open = _make_exercise(
        exercise_type="translation",
        correct_answer="Where is the subway?",
        acceptable_answers=("Where is the metro?",),
        options=(),
        distractors=(),
        cefr_level="B1",
        difficulty_elo=1300,
    )
    ex_speak = _make_exercise(
        exercise_type="speaking",
        correct_answer="I usually walk to the library",
        acceptable_answers=("I usually walk to the library.",),
        options=(),
        distractors=(),
        audio_text="I usually walk to the library",
        cefr_level="B1",
        difficulty_elo=1350,
    )
    harness.exercises = {ex_mc.id: ex_mc, ex_open.id: ex_open, ex_speak.id: ex_speak}
    harness.install(monkeypatch)
    settings = Settings(jwt_secret_key=SecretStr("sync-lesson-test-secret-32-bytes-min"))
    principal = Principal(user_id=uid, session_id=uuid7())

    wrong_lesson_id = uuid7()
    wrong_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-dev-01",
            vocab_updates=[],
            offline_lesson_submissions=[
                OfflineLessonSubmission(
                    lesson_id=wrong_lesson_id,
                    started_at=now - timedelta(minutes=2),
                    completed_at=now - timedelta(seconds=10),
                    answers=[
                        OfflineLessonAnswerItem(
                            exercise_id=ex_mc.id,
                            user_answer="drinkd",
                            response_time_seconds=3.0,
                        ),
                        OfflineLessonAnswerItem(
                            exercise_id=ex_speak.id,
                            user_answer="banana zebra rocket",
                            response_time_seconds=4.0,
                            is_pronunciation=True,
                            accuracy_score=100,
                        ),
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )
    assert wrong_resp.merged_xp_delta == 0
    assert harness.ledger_entries == []
    assert len(harness.inserted_lessons) == 1
    assert harness.inserted_lessons[0]["correct_count"] == 0
    assert harness.inserted_lessons[0]["xp_earned"] == 0
    assert harness.elo_updates[-1][0] < 1200

    good_lesson_id = uuid7()
    mutation_key = uuid7()
    good_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-dev-01",
            xp_g_counter={"offline-dev-01": 10},
            gems_g_counter={"offline-dev-01": 0},
            vocab_updates=[],
            offline_lesson_submissions=[
                OfflineLessonSubmission(
                    lesson_id=good_lesson_id,
                    started_at=now - timedelta(minutes=3),
                    completed_at=now - timedelta(seconds=5),
                    answers=[
                        OfflineLessonAnswerItem(
                            exercise_id=ex_mc.id,
                            user_answer="drinks",
                            response_time_seconds=4.0,
                        ),
                        OfflineLessonAnswerItem(
                            exercise_id=ex_open.id,
                            user_answer="Where is the metro?",
                            response_time_seconds=6.0,
                        ),
                        OfflineLessonAnswerItem(
                            exercise_id=ex_speak.id,
                            user_answer="I usually walk to the library",
                            response_time_seconds=5.0,
                            is_pronunciation=True,
                            accuracy_score=92,
                        ),
                    ],
                )
            ],
        ),
        mutation_key=mutation_key,
    )

    xp_calc = XpCalculator()
    expected_xp = xp_calc.calculate_lesson_completion_xp(
        exercises_count=3,
        correct_count=3,
        accumulated_exercise_xp=(
            xp_calc.calculate_exercise_xp(
                is_correct=True,
                level=DomainCefrLevel.a2,
                combo_streak=1,
                response_seconds=4.0,
            )
            + xp_calc.calculate_exercise_xp(
                is_correct=True,
                level=DomainCefrLevel.b1,
                combo_streak=2,
                response_seconds=6.0,
            )
            + xp_calc.calculate_exercise_xp(
                is_correct=True,
                level=DomainCefrLevel.b1,
                combo_streak=3,
                response_seconds=5.0,
            )
        ),
    )
    assert good_resp.merged_xp_delta == expected_xp
    assert good_resp.merged_gems_delta == 0
    assert good_resp.balance.total_xp == expected_xp
    assert len(harness.ledger_entries) == 1
    assert harness.ledger_entries[0]["operation_type"] == "crdt_offline_sync"
    assert harness.ledger_entries[0]["xp_delta"] == expected_xp
    assert harness.ledger_entries[0]["idempotency_key"] == mutation_key
    assert harness.ledger_entries[0]["source_device_id"] == "offline-dev-01"
    assert len(harness.watermarks) == 1
    assert harness.watermarks[0]["xp_counter"] == expected_xp
    assert len(harness.streak_calls) == 1
    assert harness.streak_calls[0]["xp_earned"] == expected_xp
    assert harness.quest_calls[-1][DomainQuestActionType.earn_xp] == expected_xp
    assert harness.quest_calls[-1][DomainQuestActionType.complete_lessons] == 1
    assert harness.quest_calls[-1][DomainQuestActionType.speak_words] == 1
    assert harness.league_calls == [expected_xp]
    assert len(harness.mastery_calls) == 2

    dup_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-dev-01",
            vocab_updates=[],
            offline_lesson_submissions=[
                OfflineLessonSubmission(
                    lesson_id=good_lesson_id,
                    started_at=now - timedelta(minutes=3),
                    completed_at=now - timedelta(seconds=5),
                    answers=[
                        OfflineLessonAnswerItem(
                            exercise_id=ex_mc.id,
                            user_answer="drinks",
                            response_time_seconds=4.0,
                        )
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )
    assert dup_resp.merged_xp_delta == 0
    assert dup_resp.balance.total_xp == expected_xp
    assert len(harness.ledger_entries) == 1


@pytest.mark.asyncio
async def test_crdt_sync_verified_offline_reading_grading_dedup_and_no_refarm(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    uid = uuid7()
    harness = _SyncHarness(_make_user(uid, now, total_xp=0))
    bundle = _make_reading_bundle("ielts-01-p1")
    harness.passages["ielts-01-p1"] = bundle
    harness.install(monkeypatch)
    settings = Settings(jwt_secret_key=SecretStr("sync-reading-test-secret-32-bytes-min"))
    principal = Principal(user_id=uid, session_id=uuid7())

    session_1 = uuid7()
    resp_1 = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-reader-01",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=session_1,
                    passage_id="ielts-01-p1",
                    duration_seconds=180,
                    answers=[
                        ReadingAnswerInput(question_id="ielts-01-p1-q1", answer="true"),
                        ReadingAnswerInput(question_id="ielts-01-p1-q2", answers=["c", "a"]),
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )

    expected_reading_xp = 2 * 12 + 20
    assert resp_1.merged_xp_delta == expected_reading_xp
    assert resp_1.merged_gems_delta == 0
    assert resp_1.balance.total_xp == expected_reading_xp
    assert len(harness.inserted_readings) == 1
    assert harness.inserted_readings[0]["correct_count"] == 2
    assert harness.inserted_readings[0]["xp_earned"] == expected_reading_xp
    assert len(harness.ledger_entries) == 1
    assert harness.ledger_entries[0]["xp_delta"] == expected_reading_xp
    assert len(harness.streak_calls) == 1

    dup_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-reader-01",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=session_1,
                    passage_id="ielts-01-p1",
                    duration_seconds=180,
                    answers=[
                        ReadingAnswerInput(question_id="ielts-01-p1-q1", answer="true"),
                        ReadingAnswerInput(question_id="ielts-01-p1-q2", answers=["a", "c"]),
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )
    assert dup_resp.merged_xp_delta == 0
    assert len(harness.inserted_readings) == 1

    refarm_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-reader-01",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=uuid7(),
                    passage_id="ielts-01-p1",
                    duration_seconds=90,
                    answers=[
                        ReadingAnswerInput(question_id="ielts-01-p1-q1", answer="true"),
                        ReadingAnswerInput(question_id="ielts-01-p1-q2", answers=["a", "c"]),
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )
    assert refarm_resp.merged_xp_delta == 0
    assert len(harness.inserted_readings) == 2
    assert harness.inserted_readings[1]["xp_earned"] == 0
    assert len(harness.ledger_entries) == 1


@pytest.mark.asyncio
async def test_offline_pack_repo_reading_passages_interest_order_and_empty_group_skip() -> None:
    passage_records: list[dict[str, object]] = [
        {
            "id": "p-daily",
            "source_test_id": "t1",
            "passage_number": 1,
            "title": "Daily Routines",
            "subtitle": "",
            "text": "Morning coffee.",
            "paragraphs": [{"id": "p1", "text": "Morning coffee."}],
            "word_count": 2,
            "estimated_minutes": 1,
            "primary_interest": "daily",
            "interest_codes": ["daily"],
            "subtopics": [],
            "cefr_level": "A2",
            "difficulty_elo": 1150,
        },
        {
            "id": "p-sci",
            "source_test_id": "t2",
            "passage_number": 1,
            "title": "Quantum Optics",
            "subtitle": "",
            "text": "Photons carry momentum.",
            "paragraphs": [{"id": "p1", "text": "Photons carry momentum."}],
            "word_count": 3,
            "estimated_minutes": 2,
            "primary_interest": "science",
            "interest_codes": ["science"],
            "subtopics": [],
            "cefr_level": "B2",
            "difficulty_elo": 1550,
        },
    ]
    group_records: list[dict[str, object]] = [
        {
            "id": "g-sci-1",
            "passage_id": "p-sci",
            "sort_order": 1,
            "question_type": "multiple_choice",
            "selection_mode": "single",
            "instruction": "Pick one",
            "context_title": None,
            "context_text": None,
            "has_word_bank": False,
            "requires_media": False,
            "media_status": "not_required",
            "options": ["A", "B"],
        },
        {
            "id": "g-sci-empty",
            "passage_id": "p-sci",
            "sort_order": 2,
            "question_type": "multiple_choice",
            "selection_mode": "single",
            "instruction": "Empty group",
            "context_title": None,
            "context_text": None,
            "has_word_bank": False,
            "requires_media": False,
            "media_status": "ready",
            "options": [],
        },
        {
            "id": "g-daily-1",
            "passage_id": "p-daily",
            "sort_order": 1,
            "question_type": "multiple_choice",
            "selection_mode": "single",
            "instruction": "Pick one",
            "context_title": None,
            "context_text": None,
            "has_word_bank": False,
            "requires_media": False,
            "media_status": "not_required",
            "options": ["A", "B"],
        },
    ]
    question_records: list[dict[str, object]] = [
        {
            "id": "q-sci-1",
            "group_id": "g-sci-1",
            "question_number": 1,
            "text": "What carries momentum?",
            "options": ["Photons", "Rocks"],
            "correct_answer": "Photons",
            "correct_answers": ["Photons"],
            "acceptable_answers": [],
            "explanation": "Paragraph 1.",
            "location_in_text": "p1",
            "cefr_level": "B2",
            "difficulty_elo": 1550,
        },
        {
            "id": "q-daily-1",
            "group_id": "g-daily-1",
            "question_number": 1,
            "text": "What drink?",
            "options": ["Coffee", "Tea"],
            "correct_answer": "Coffee",
            "correct_answers": ["Coffee"],
            "acceptable_answers": [],
            "explanation": "Morning coffee.",
            "location_in_text": "p1",
            "cefr_level": "A2",
            "difficulty_elo": 1150,
        },
    ]
    conn = _FakeOfflineRepoConn(
        passage_records=passage_records,
        group_records=group_records,
        question_records=question_records,
    )
    bundles = await offline_pack_repo.fetch_offline_reading_passages(
        cast(DbConnection, conn),
        interests=["science"],
        limit=2,
    )
    assert [b.passage.id for b in bundles] == ["p-sci", "p-daily"]
    assert [g.id for g in bundles[0].groups] == ["g-sci-1"]
    assert [q.id for q in bundles[0].questions] == ["q-sci-1"]


@pytest.mark.asyncio
async def test_crdt_sync_caps_verified_xp_dedups_repeated_exercise_and_handles_wrong_reading(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    uid = uuid7()
    harness = _SyncHarness(_make_user(uid, now, elo_rating=1500, total_xp=0))
    exercises = [
        _make_exercise(
            exercise_type="translation",
            correct_answer=f"answer {i}",
            acceptable_answers=(f"answer {i}",),
            options=(),
            distractors=(),
            cefr_level="C2",
            difficulty_elo=2100,
        )
        for i in range(7)
    ]
    harness.exercises = {ex.id: ex for ex in exercises}
    harness.passages["ielts-01-p1"] = _make_reading_bundle("ielts-01-p1")
    harness.install(monkeypatch)
    settings = Settings(jwt_secret_key=SecretStr("sync-cap-test-secret-32-bytes-minimum"))
    principal = Principal(user_id=uid, session_id=uuid7())

    wrong_reading_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-cap-01",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=uuid7(),
                    passage_id="ielts-01-p1",
                    duration_seconds=60,
                    answers=[
                        ReadingAnswerInput(question_id="ielts-01-p1-q1", answer="FALSE"),
                        ReadingAnswerInput(question_id="ielts-01-p1-q2", answers=["B", "D"]),
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )
    assert wrong_reading_resp.merged_xp_delta == 0
    assert len(harness.inserted_readings) == 1
    assert harness.inserted_readings[0]["correct_count"] == 0
    assert harness.ledger_entries == []

    dup_ex = exercises[0]
    repeated_lesson_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-cap-01",
            vocab_updates=[],
            offline_lesson_submissions=[
                OfflineLessonSubmission(
                    lesson_id=uuid7(),
                    started_at=now - timedelta(minutes=2),
                    completed_at=now - timedelta(seconds=10),
                    answers=[
                        OfflineLessonAnswerItem(
                            exercise_id=dup_ex.id,
                            user_answer="answer 0",
                            response_time_seconds=2.0,
                        )
                        for _ in range(7)
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )
    xp_calc = XpCalculator()
    single_ex_xp = xp_calc.calculate_lesson_completion_xp(
        exercises_count=1,
        correct_count=1,
        accumulated_exercise_xp=xp_calc.calculate_exercise_xp(
            is_correct=True,
            level=DomainCefrLevel.c2,
            combo_streak=1,
            response_seconds=2.0,
        ),
    )
    assert repeated_lesson_resp.merged_xp_delta == single_ex_xp
    assert harness.inserted_lessons[-1]["correct_count"] == 1

    many_lessons = [
        OfflineLessonSubmission(
            lesson_id=uuid7(),
            started_at=now - timedelta(minutes=10),
            completed_at=now - timedelta(seconds=5),
            answers=[
                OfflineLessonAnswerItem(
                    exercise_id=ex.id,
                    user_answer=f"answer {idx}",
                    response_time_seconds=2.0,
                )
                for idx, ex in enumerate(exercises)
            ],
        )
        for _ in range(15)
    ]
    cap_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-cap-01",
            vocab_updates=[],
            offline_lesson_submissions=many_lessons,
        ),
        mutation_key=uuid7(),
    )
    assert cap_resp.merged_xp_delta == 2000
    assert harness.ledger_entries[-1]["xp_delta"] == 2000


@pytest.mark.asyncio
async def test_offline_pack_repo_reading_sync_state_and_in_progress_completion() -> None:
    uid = uuid7()
    sid = uuid7()
    now = datetime.now(UTC)

    missing_conn = _FakeOfflineRepoConn(reading_session_record=None)
    assert (
        await offline_pack_repo.get_reading_session_sync_state(
            cast(DbConnection, missing_conn),
            session_id=sid,
        )
        is None
    )
    assert len(missing_conn.fetchrow_calls) == 1
    assert "FOR UPDATE" not in missing_conn.fetchrow_calls[0][0]

    locked_conn = _FakeOfflineRepoConn(
        reading_session_record={
            "user_id": uid,
            "passage_id": "ielts-01-p1",
            "status": "in_progress",
        }
    )
    state = await offline_pack_repo.get_reading_session_sync_state(
        cast(DbConnection, locked_conn),
        session_id=sid,
        for_update=True,
    )
    assert state == (uid, "ielts-01-p1", "in_progress")
    assert len(locked_conn.fetchrow_calls) == 1
    assert "FOR UPDATE" in locked_conn.fetchrow_calls[0][0]

    ok = await offline_pack_repo.complete_in_progress_offline_reading(
        cast(DbConnection, locked_conn),
        session_id=sid,
        user_id=uid,
        passage_id="ielts-01-p1",
        total_questions=2,
        correct_count=2,
        accuracy_ratio=1.2,
        xp_earned=44,
        duration_seconds=120,
        completed_at=now,
        answers=[("ielts-01-p1-q1", ["TRUE"], True)],
    )
    assert ok is True
    assert len(locked_conn.executed) == 1
    update_sql, update_args = locked_conn.executed[0]
    assert "status = 'in_progress'" in update_sql
    assert update_args == (sid, uid, "ielts-01-p1", 2, 2, 1.0, 44, 120, now)
    assert len(locked_conn.executemany_calls) == 1
    upsert_sql, upsert_rows = locked_conn.executemany_calls[0]
    assert "ON CONFLICT (session_id, question_id) DO UPDATE" in upsert_sql
    assert upsert_rows == [(sid, "ielts-01-p1-q1", '["TRUE"]', True)]

    conflict_conn = _FakeOfflineRepoConn(update_conflict=True)
    assert (
        await offline_pack_repo.complete_in_progress_offline_reading(
            cast(DbConnection, conflict_conn),
            session_id=sid,
            user_id=uid,
            passage_id="ielts-01-p1",
            total_questions=2,
            correct_count=2,
            accuracy_ratio=1.0,
            xp_earned=44,
            duration_seconds=120,
            completed_at=now,
            answers=[("ielts-01-p1-q1", ["TRUE"], True)],
        )
        is False
    )
    assert conflict_conn.executemany_calls == []

    zero_q_conn = _FakeOfflineRepoConn()
    assert (
        await offline_pack_repo.complete_in_progress_offline_reading(
            cast(DbConnection, zero_q_conn),
            session_id=sid,
            user_id=uid,
            passage_id="ielts-01-p1",
            total_questions=0,
            correct_count=0,
            accuracy_ratio=0.0,
            xp_earned=0,
            duration_seconds=10,
            completed_at=now,
            answers=[],
        )
        is False
    )
    assert zero_q_conn.executed == []


@pytest.mark.asyncio
async def test_crdt_sync_completes_online_started_in_progress_reading_session(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    uid = uuid7()
    harness = _SyncHarness(_make_user(uid, now, total_xp=0))
    harness.passages["ielts-01-p1"] = _make_reading_bundle("ielts-01-p1")
    online_session_id = uuid7()
    harness.reading_sessions[online_session_id] = {
        "user_id": uid,
        "passage_id": "ielts-01-p1",
        "status": "in_progress",
        "total_questions": 2,
        "correct_count": 0,
        "accuracy_ratio": 0.0,
        "xp_earned": 0,
        "duration_seconds": 0,
        "completed_at": None,
        "answers": [("ielts-01-p1-q1", ["FALSE"], False)],
    }
    harness.install(monkeypatch)
    settings = Settings(jwt_secret_key=SecretStr("sync-online-reading-secret-32-bytes"))
    principal = Principal(user_id=uid, session_id=uuid7())

    resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-reader-online-start",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=online_session_id,
                    passage_id="ielts-01-p1",
                    duration_seconds=165,
                    answers=[
                        ReadingAnswerInput(question_id="ielts-01-p1-q1", answer="true"),
                        ReadingAnswerInput(question_id="ielts-01-p1-q2", answers=["c", "a"]),
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )

    expected_xp = 2 * 12 + 20
    assert resp.merged_xp_delta == expected_xp
    assert resp.merged_gems_delta == 0
    assert resp.balance.total_xp == expected_xp
    assert harness.reading_sync_state_calls == [(online_session_id, True)]
    assert harness.inserted_readings == []
    assert len(harness.completed_readings) == 1
    stored = harness.reading_sessions[online_session_id]
    assert stored["status"] == "completed"
    assert stored["total_questions"] == 2
    assert stored["correct_count"] == 2
    assert stored["accuracy_ratio"] == 1.0
    assert stored["xp_earned"] == expected_xp
    assert stored["duration_seconds"] == 165
    assert stored["completed_at"] is not None
    assert stored["answers"] == [
        ("ielts-01-p1-q1", ["true"], True),
        ("ielts-01-p1-q2", ["c", "a"], True),
    ]
    assert len(harness.ledger_entries) == 1
    assert harness.ledger_entries[0]["xp_delta"] == expected_xp
    assert harness.quest_calls[-1][DomainQuestActionType.complete_lessons] == 1
    assert harness.quest_calls[-1][DomainQuestActionType.perfect_answers] == 2

    second_in_progress_id = uuid7()
    harness.reading_sessions[second_in_progress_id] = {
        "user_id": uid,
        "passage_id": "ielts-01-p1",
        "status": "in_progress",
        "total_questions": 2,
        "correct_count": 0,
        "accuracy_ratio": 0.0,
        "xp_earned": 0,
        "duration_seconds": 0,
        "completed_at": None,
        "answers": [],
    }
    refarm_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-reader-online-start",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=second_in_progress_id,
                    passage_id="ielts-01-p1",
                    duration_seconds=95,
                    answers=[
                        ReadingAnswerInput(question_id="ielts-01-p1-q1", answer="true"),
                        ReadingAnswerInput(question_id="ielts-01-p1-q2", answers=["a", "c"]),
                    ],
                )
            ],
        ),
        mutation_key=uuid7(),
    )

    assert refarm_resp.merged_xp_delta == 0
    assert refarm_resp.balance.total_xp == expected_xp
    assert len(harness.completed_readings) == 2
    assert harness.reading_sessions[second_in_progress_id]["status"] == "completed"
    assert harness.reading_sessions[second_in_progress_id]["xp_earned"] == 0
    assert harness.reading_sessions[second_in_progress_id]["answers"] == [
        ("ielts-01-p1-q1", ["true"], True),
        ("ielts-01-p1-q2", ["a", "c"], True),
    ]
    assert len(harness.ledger_entries) == 1


@pytest.mark.asyncio
async def test_crdt_sync_skips_completed_foreign_and_mismatched_reading_sessions(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    now = datetime.now(UTC)
    uid = uuid7()
    foreign_uid = uuid7()
    harness = _SyncHarness(_make_user(uid, now, total_xp=0))
    harness.passages["ielts-01-p1"] = _make_reading_bundle("ielts-01-p1")

    completed_sid = uuid7()
    completed_snapshot = {
        "user_id": uid,
        "passage_id": "ielts-01-p1",
        "status": "completed",
        "total_questions": 2,
        "correct_count": 1,
        "accuracy_ratio": 0.5,
        "xp_earned": 12,
        "duration_seconds": 80,
        "completed_at": now - timedelta(minutes=10),
        "answers": [("ielts-01-p1-q1", ["TRUE"], True)],
    }
    foreign_sid = uuid7()
    foreign_snapshot = {
        "user_id": foreign_uid,
        "passage_id": "ielts-01-p1",
        "status": "in_progress",
        "total_questions": 2,
        "correct_count": 0,
        "accuracy_ratio": 0.0,
        "xp_earned": 0,
        "duration_seconds": 0,
        "completed_at": None,
        "answers": [],
    }
    mismatched_sid = uuid7()
    mismatched_snapshot = {
        "user_id": uid,
        "passage_id": "ielts-99-other",
        "status": "in_progress",
        "total_questions": 2,
        "correct_count": 0,
        "accuracy_ratio": 0.0,
        "xp_earned": 0,
        "duration_seconds": 0,
        "completed_at": None,
        "answers": [],
    }
    harness.reading_sessions[completed_sid] = dict(completed_snapshot)
    harness.reading_sessions[foreign_sid] = dict(foreign_snapshot)
    harness.reading_sessions[mismatched_sid] = dict(mismatched_snapshot)
    harness.install(monkeypatch)
    settings = Settings(jwt_secret_key=SecretStr("sync-guard-reading-secret-32-bytes"))
    principal = Principal(user_id=uid, session_id=uuid7())

    perfect_answers = [
        ReadingAnswerInput(question_id="ielts-01-p1-q1", answer="TRUE"),
        ReadingAnswerInput(question_id="ielts-01-p1-q2", answers=["A", "C"]),
    ]
    resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-guard-01",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=completed_sid,
                    passage_id="ielts-01-p1",
                    duration_seconds=120,
                    answers=perfect_answers,
                ),
                OfflineReadingSubmission(
                    session_id=foreign_sid,
                    passage_id="ielts-01-p1",
                    duration_seconds=120,
                    answers=perfect_answers,
                ),
                OfflineReadingSubmission(
                    session_id=mismatched_sid,
                    passage_id="ielts-01-p1",
                    duration_seconds=120,
                    answers=perfect_answers,
                ),
            ],
        ),
        mutation_key=uuid7(),
    )

    assert resp.merged_xp_delta == 0
    assert resp.merged_gems_delta == 0
    assert resp.balance.total_xp == 0
    assert harness.inserted_readings == []
    assert harness.completed_readings == []
    assert harness.ledger_entries == []
    assert harness.streak_calls == []
    assert harness.quest_calls == []
    assert harness.league_calls == []
    assert harness.reading_sessions[completed_sid] == completed_snapshot
    assert harness.reading_sessions[foreign_sid] == foreign_snapshot
    assert harness.reading_sessions[mismatched_sid] == mismatched_snapshot

    raced_sid = uuid7()
    harness.reading_sessions[raced_sid] = {
        "user_id": uid,
        "passage_id": "ielts-01-p1",
        "status": "in_progress",
        "total_questions": 2,
        "correct_count": 0,
        "accuracy_ratio": 0.0,
        "xp_earned": 0,
        "duration_seconds": 0,
        "completed_at": None,
        "answers": [],
    }
    harness.force_complete_reading_fail = True
    raced_resp = await sync_service.sync_offline_crdt(
        cast(DbConnection, object()),
        settings=settings,
        principal=principal,
        request_body=CrdtSyncRequest(
            device_id="offline-guard-01",
            vocab_updates=[],
            offline_reading_submissions=[
                OfflineReadingSubmission(
                    session_id=raced_sid,
                    passage_id="ielts-01-p1",
                    duration_seconds=120,
                    answers=perfect_answers,
                )
            ],
        ),
        mutation_key=uuid7(),
    )
    assert raced_resp.merged_xp_delta == 0
    assert harness.ledger_entries == []
    assert "ielts-01-p1" not in harness.rewarded_passages


def test_fetch_playable_passages_sql_avoids_distinct_order_by_mismatch() -> None:
    sql = offline_pack_repo._SQL_FETCH_PLAYABLE_PASSAGES
    assert "SELECT DISTINCT" not in sql
    assert "WHERE EXISTS" in sql
    assert "ORDER BY p.cefr_level ASC, p.id ASC" in sql
