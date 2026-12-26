from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from datetime import datetime
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_datetime,
    opt_json_object_tuple,
    opt_str,
    req_bool,
    req_datetime,
    req_float,
    req_int,
    req_json_object_tuple,
    req_str,
    req_str_tuple,
    req_uuid,
)

_SQL_LIST_PLAYABLE_EXERCISES: Final[str] = (
    "SELECT id, exercise_type::text AS exercise_type, topic, question, correct_answer, "
    "acceptable_answers, distractors, options, matching_pairs, audio_text, explanation, "
    "selection_mode, interest_codes, subtopics, requires_passage, requires_media, source_ref, "
    "required_morpheme_suffix, difficulty_elo, cefr_level::text AS cefr_level "
    "FROM exercises WHERE NOT requires_passage AND NOT requires_media "
    "ORDER BY difficulty_elo ASC, id ASC"
)

_SQL_LIST_PLAYABLE_EXERCISES_FOR_NODE: Final[str] = (
    "SELECT e.id, e.exercise_type::text AS exercise_type, e.topic, e.question, "
    "e.correct_answer, e.acceptable_answers, e.distractors, e.options, e.matching_pairs, "
    "e.audio_text, e.explanation, e.selection_mode, e.interest_codes, e.subtopics, "
    "e.requires_passage, e.requires_media, e.source_ref, e.required_morpheme_suffix, "
    "e.difficulty_elo, e.cefr_level::text AS cefr_level "
    "FROM exercises e "
    "JOIN exercise_knowledge_nodes ekn ON ekn.exercise_id = e.id "
    "WHERE ekn.node_id = $1 AND NOT e.requires_passage AND NOT e.requires_media "
    "ORDER BY e.difficulty_elo ASC, e.id ASC"
)

_SQL_INSERT_PLACEMENT: Final[str] = (
    "INSERT INTO placement_sessions "
    "(id, user_id, total_questions, current_estimated_elo, current_target_difficulty) "
    "VALUES ($1, $2, $3, $4, $5) "
    "RETURNING id, user_id, questions_completed, total_questions, current_estimated_elo, "
    "current_target_difficulty, answers_history, excluded_types, is_finished, "
    "started_at, completed_at"
)

_SQL_GET_PLACEMENT: Final[str] = (
    "SELECT id, user_id, questions_completed, total_questions, current_estimated_elo, "
    "current_target_difficulty, answers_history, excluded_types, is_finished, "
    "started_at, completed_at "
    "FROM placement_sessions WHERE user_id = $1 AND id = $2"
)

_SQL_GET_PLACEMENT_LOCK: Final[str] = (
    "SELECT id, user_id, questions_completed, total_questions, current_estimated_elo, "
    "current_target_difficulty, answers_history, excluded_types, is_finished, "
    "started_at, completed_at "
    "FROM placement_sessions WHERE user_id = $1 AND id = $2 FOR UPDATE"
)

_SQL_UPDATE_PLACEMENT: Final[str] = (
    "UPDATE placement_sessions "
    "SET questions_completed = $3, current_estimated_elo = $4, "
    "current_target_difficulty = $5, answers_history = $6::jsonb, "
    "is_finished = $7, completed_at = $8 "
    "WHERE user_id = $1 AND id = $2 "
    "RETURNING id, user_id, questions_completed, total_questions, current_estimated_elo, "
    "current_target_difficulty, answers_history, excluded_types, is_finished, "
    "started_at, completed_at"
)

_SQL_UPDATE_PLACEMENT_EXCLUDED_TYPES: Final[str] = (
    "UPDATE placement_sessions "
    "SET excluded_types = $3::jsonb "
    "WHERE user_id = $1 AND id = $2 "
    "RETURNING id, user_id, questions_completed, total_questions, current_estimated_elo, "
    "current_target_difficulty, answers_history, excluded_types, is_finished, "
    "started_at, completed_at"
)

_SQL_INSERT_LESSON: Final[str] = (
    "INSERT INTO lesson_sessions (id, user_id, state, remaining_hearts) "
    "VALUES ($1, $2, $3::lesson_state, $4) "
    "RETURNING id, user_id, started_at, completed_at, state::text AS state, current_index, "
    "remaining_hearts, combo_streak, correct_count, has_used_silence_forgiveness, "
    "freeze_expires_at, accuracy_ratio, xp_earned, hearts_lost, "
    "perfect_count, speaking_correct_count"
)

_SQL_GET_LESSON: Final[str] = (
    "SELECT id, user_id, started_at, completed_at, state::text AS state, current_index, "
    "remaining_hearts, combo_streak, correct_count, has_used_silence_forgiveness, "
    "freeze_expires_at, accuracy_ratio, xp_earned, hearts_lost, "
    "perfect_count, speaking_correct_count "
    "FROM lesson_sessions WHERE user_id = $1 AND id = $2"
)

_SQL_GET_LESSON_LOCK: Final[str] = (
    "SELECT id, user_id, started_at, completed_at, state::text AS state, current_index, "
    "remaining_hearts, combo_streak, correct_count, has_used_silence_forgiveness, "
    "freeze_expires_at, accuracy_ratio, xp_earned, hearts_lost, "
    "perfect_count, speaking_correct_count "
    "FROM lesson_sessions WHERE user_id = $1 AND id = $2 FOR UPDATE"
)

_SQL_GET_LESSON_EXERCISES: Final[str] = (
    "SELECT e.id, e.exercise_type::text AS exercise_type, e.topic, e.question, "
    "e.correct_answer, e.acceptable_answers, e.distractors, e.options, e.matching_pairs, "
    "e.audio_text, e.explanation, e.selection_mode, e.interest_codes, e.subtopics, "
    "e.requires_passage, e.requires_media, e.source_ref, e.required_morpheme_suffix, "
    "e.difficulty_elo, e.cefr_level::text AS cefr_level "
    "FROM lesson_session_items lsi "
    "JOIN exercises e ON e.id = lsi.exercise_id "
    "WHERE lsi.lesson_id = $1 "
    "ORDER BY lsi.slot_index ASC"
)

_SQL_UPDATE_LESSON: Final[str] = (
    "UPDATE lesson_sessions "
    "SET state = $3::lesson_state, current_index = $4, remaining_hearts = $5, "
    "combo_streak = $6, correct_count = $7, has_used_silence_forgiveness = $8, "
    "freeze_expires_at = $9, accuracy_ratio = $10, xp_earned = $11, "
    "hearts_lost = $12, completed_at = $13, "
    "perfect_count = $14, speaking_correct_count = $15 "
    "WHERE user_id = $1 AND id = $2 "
    "RETURNING id, user_id, started_at, completed_at, state::text AS state, current_index, "
    "remaining_hearts, combo_streak, correct_count, has_used_silence_forgiveness, "
    "freeze_expires_at, accuracy_ratio, xp_earned, hearts_lost, "
    "perfect_count, speaking_correct_count"
)


@dataclass(frozen=True, slots=True)
class ExerciseRow:
    id: UUID
    exercise_type: str
    topic: str
    question: str
    correct_answer: str
    acceptable_answers: tuple[str, ...]
    distractors: tuple[str, ...]
    options: tuple[str, ...]
    matching_pairs: tuple[dict[str, object], ...] | None
    audio_text: str | None
    explanation: str | None
    selection_mode: str
    interest_codes: tuple[str, ...]
    subtopics: tuple[str, ...]
    requires_passage: bool
    requires_media: bool
    source_ref: str | None
    required_morpheme_suffix: str | None
    difficulty_elo: int
    cefr_level: str


@dataclass(frozen=True, slots=True)
class KnowledgeNodeRow:
    id: UUID
    code: str
    title: str
    cefr_level: str


@dataclass(frozen=True, slots=True)
class KnowledgePrerequisiteRow:
    node_id: UUID
    prerequisite_id: UUID


@dataclass(frozen=True, slots=True)
class PlacementRow:
    id: UUID
    user_id: UUID
    questions_completed: int
    total_questions: int
    current_estimated_elo: int
    current_target_difficulty: int
    answers_history: tuple[dict[str, object], ...]
    is_finished: bool
    started_at: datetime
    completed_at: datetime | None
    excluded_types: tuple[str, ...] = ()


@dataclass(frozen=True, slots=True)
class LessonSessionRow:
    id: UUID
    user_id: UUID
    started_at: datetime
    completed_at: datetime | None
    state: str
    current_index: int
    remaining_hearts: int
    combo_streak: int
    correct_count: int
    has_used_silence_forgiveness: bool
    freeze_expires_at: datetime | None
    accuracy_ratio: float
    xp_earned: int
    hearts_lost: int
    perfect_count: int
    speaking_correct_count: int


def _map_exercise(record: asyncpg.Record) -> ExerciseRow:
    return ExerciseRow(
        id=req_uuid(record, "id"),
        exercise_type=req_str(record, "exercise_type"),
        topic=req_str(record, "topic"),
        question=req_str(record, "question"),
        correct_answer=req_str(record, "correct_answer"),
        acceptable_answers=req_str_tuple(record, "acceptable_answers"),
        distractors=req_str_tuple(record, "distractors"),
        options=req_str_tuple(record, "options"),
        matching_pairs=opt_json_object_tuple(record, "matching_pairs"),
        audio_text=opt_str(record, "audio_text"),
        explanation=opt_str(record, "explanation"),
        selection_mode=req_str(record, "selection_mode"),
        interest_codes=req_str_tuple(record, "interest_codes"),
        subtopics=req_str_tuple(record, "subtopics"),
        requires_passage=req_bool(record, "requires_passage"),
        requires_media=req_bool(record, "requires_media"),
        source_ref=opt_str(record, "source_ref"),
        required_morpheme_suffix=opt_str(record, "required_morpheme_suffix"),
        difficulty_elo=req_int(record, "difficulty_elo"),
        cefr_level=req_str(record, "cefr_level"),
    )


def _map_knowledge_node(record: asyncpg.Record) -> KnowledgeNodeRow:
    return KnowledgeNodeRow(
        id=req_uuid(record, "id"),
        code=req_str(record, "code"),
        title=req_str(record, "title"),
        cefr_level=req_str(record, "cefr_level"),
    )


def _map_placement(record: asyncpg.Record) -> PlacementRow:
    return PlacementRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        questions_completed=req_int(record, "questions_completed"),
        total_questions=req_int(record, "total_questions"),
        current_estimated_elo=req_int(record, "current_estimated_elo"),
        current_target_difficulty=req_int(record, "current_target_difficulty"),
        answers_history=req_json_object_tuple(record, "answers_history"),
        excluded_types=req_str_tuple(record, "excluded_types"),
        is_finished=req_bool(record, "is_finished"),
        started_at=req_datetime(record, "started_at"),
        completed_at=opt_datetime(record, "completed_at"),
    )


def _map_lesson(record: asyncpg.Record) -> LessonSessionRow:
    return LessonSessionRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        started_at=req_datetime(record, "started_at"),
        completed_at=opt_datetime(record, "completed_at"),
        state=req_str(record, "state"),
        current_index=req_int(record, "current_index"),
        remaining_hearts=req_int(record, "remaining_hearts"),
        combo_streak=req_int(record, "combo_streak"),
        correct_count=req_int(record, "correct_count"),
        has_used_silence_forgiveness=req_bool(record, "has_used_silence_forgiveness"),
        freeze_expires_at=opt_datetime(record, "freeze_expires_at"),
        accuracy_ratio=req_float(record, "accuracy_ratio"),
        xp_earned=req_int(record, "xp_earned"),
        hearts_lost=req_int(record, "hearts_lost"),
        perfect_count=req_int(record, "perfect_count"),
        speaking_correct_count=req_int(record, "speaking_correct_count"),
    )


async def list_playable_exercises(conn: DbConnection) -> tuple[ExerciseRow, ...]:
    rows = await conn.fetch(_SQL_LIST_PLAYABLE_EXERCISES)
    return tuple(_map_exercise(row) for row in rows)


async def find_knowledge_node_by_code(
    conn: DbConnection,
    code: str,
) -> KnowledgeNodeRow | None:
    row = await conn.fetchrow(
        "SELECT id, code, title, cefr_level::text AS cefr_level "
        "FROM knowledge_nodes WHERE code = $1",
        code,
    )
    return _map_knowledge_node(row) if row is not None else None


async def list_playable_exercises_for_grammar_node(
    conn: DbConnection,
    node_id: UUID,
) -> tuple[ExerciseRow, ...]:
    rows = await conn.fetch(_SQL_LIST_PLAYABLE_EXERCISES_FOR_NODE, node_id)
    return tuple(_map_exercise(row) for row in rows)


def _record_min_recency(recency: dict[UUID, int], exercise_id: UUID, age: int) -> None:
    prev = recency.get(exercise_id)
    if prev is None or age < prev:
        recency[exercise_id] = age


def _merge_placement_recency(
    recency: dict[UUID, int],
    placement_rows: Sequence[asyncpg.Record],
) -> None:
    for age, p_row in enumerate(placement_rows):
        history = req_json_object_tuple(p_row, "answers_history")
        for entry in history:
            raw_id = entry.get("exercise_id")
            if not isinstance(raw_id, str):
                continue
            try:
                eid = UUID(raw_id)
            except ValueError:
                continue
            _record_min_recency(recency, eid, age)


async def get_recent_user_exercise_recency(
    conn: DbConnection,
    *,
    user_id: UUID,
    before: datetime | None = None,
    limit_lessons: int = 10,
    limit_placements: int = 4,
) -> dict[UUID, int]:
    recency: dict[UUID, int] = {}

    if before is None:
        lesson_rows = await conn.fetch(
            "SELECT id FROM lesson_sessions "
            "WHERE user_id = $1 "
            "ORDER BY started_at DESC, id DESC LIMIT $2",
            user_id,
            limit_lessons,
        )
    else:
        lesson_rows = await conn.fetch(
            "SELECT id FROM lesson_sessions "
            "WHERE user_id = $1 AND started_at < $3 "
            "ORDER BY started_at DESC, id DESC LIMIT $2",
            user_id,
            limit_lessons,
            before,
        )
    lesson_ids = [req_uuid(row, "id") for row in lesson_rows]
    if lesson_ids:
        lesson_rank = {lid: idx for idx, lid in enumerate(lesson_ids)}
        item_rows = await conn.fetch(
            "SELECT lesson_id, exercise_id FROM lesson_session_items "
            "WHERE lesson_id = ANY($1::uuid[])",
            lesson_ids,
        )
        for item_row in item_rows:
            lid = req_uuid(item_row, "lesson_id")
            eid = req_uuid(item_row, "exercise_id")
            _record_min_recency(recency, eid, lesson_rank.get(lid, limit_lessons))

    if before is None:
        placement_rows = await conn.fetch(
            "SELECT answers_history FROM placement_sessions "
            "WHERE user_id = $1 "
            "ORDER BY started_at DESC, id DESC LIMIT $2",
            user_id,
            limit_placements,
        )
    else:
        placement_rows = await conn.fetch(
            "SELECT answers_history FROM placement_sessions "
            "WHERE user_id = $1 AND started_at < $3 "
            "ORDER BY started_at DESC, id DESC LIMIT $2",
            user_id,
            limit_placements,
            before,
        )
    _merge_placement_recency(recency, placement_rows)

    return recency


async def has_recent_completed_placement(
    conn: DbConnection,
    *,
    user_id: UUID,
    since: datetime,
) -> bool:
    exists: object = await conn.fetchval(
        "SELECT EXISTS ("
        "    SELECT 1 FROM placement_sessions "
        "    WHERE user_id = $1 AND is_finished = TRUE "
        "    AND completed_at IS NOT NULL AND completed_at >= $2"
        ")",
        user_id,
        since,
    )
    return bool(exists)


async def list_knowledge_nodes(conn: DbConnection) -> tuple[KnowledgeNodeRow, ...]:
    rows = await conn.fetch(
        "SELECT id, code, title, cefr_level::text AS cefr_level "
        "FROM knowledge_nodes ORDER BY id ASC"
    )
    return tuple(_map_knowledge_node(row) for row in rows)


async def _list_knowledge_prerequisites(
    conn: DbConnection,
) -> tuple[KnowledgePrerequisiteRow, ...]:
    rows = await conn.fetch(
        "SELECT node_id, prerequisite_id "
        "FROM knowledge_prerequisites ORDER BY node_id ASC, prerequisite_id ASC"
    )
    return tuple(
        KnowledgePrerequisiteRow(
            node_id=req_uuid(row, "node_id"),
            prerequisite_id=req_uuid(row, "prerequisite_id"),
        )
        for row in rows
    )


async def _get_user_knowledge_mastery(
    conn: DbConnection,
    user_id: UUID,
) -> dict[UUID, float]:
    rows = await conn.fetch(
        "SELECT node_id, mastery FROM user_knowledge_mastery WHERE user_id = $1",
        user_id,
    )
    return {req_uuid(row, "node_id"): req_float(row, "mastery") for row in rows}


async def load_grammar_graph_rows(
    conn: DbConnection,
    user_id: UUID,
) -> tuple[tuple[KnowledgeNodeRow, ...], tuple[KnowledgePrerequisiteRow, ...], dict[UUID, float]]:
    nodes = await list_knowledge_nodes(conn)
    prereqs = await _list_knowledge_prerequisites(conn)
    mastery_by_id = await _get_user_knowledge_mastery(conn, user_id)
    return nodes, prereqs, mastery_by_id


async def seed_user_knowledge_mastery_floor(
    conn: DbConnection,
    *,
    user_id: UUID,
    mastery_by_node_id: Mapping[UUID, float],
) -> None:
    if not mastery_by_node_id:
        return
    await conn.executemany(
        "INSERT INTO user_knowledge_mastery (user_id, node_id, mastery, updated_at) "
        "VALUES ($1, $2, $3, NOW()) "
        "ON CONFLICT (user_id, node_id) DO UPDATE "
        "SET mastery = GREATEST(user_knowledge_mastery.mastery, EXCLUDED.mastery), "
        "updated_at = NOW()",
        [(user_id, node_id, mastery) for node_id, mastery in mastery_by_node_id.items()],
    )


async def _upsert_user_knowledge_mastery(
    conn: DbConnection,
    *,
    user_id: UUID,
    node_id: UUID,
    mastery: float,
) -> float:
    stored: object = await conn.fetchval(
        "INSERT INTO user_knowledge_mastery (user_id, node_id, mastery, updated_at) "
        "VALUES ($1, $2, $3, NOW()) "
        "ON CONFLICT (user_id, node_id) DO UPDATE "
        "SET mastery = EXCLUDED.mastery, updated_at = NOW() "
        "RETURNING mastery",
        user_id,
        node_id,
        mastery,
    )
    if isinstance(stored, bool) or not isinstance(stored, (int, float)):
        raise TypeError("user_knowledge_mastery.mastery must return float")
    return float(stored)


async def apply_exercise_mastery(
    conn: DbConnection,
    *,
    user_id: UUID,
    exercise_ids: Sequence[UUID],
    accuracy_ratio: float,
) -> None:
    node_ids = await _get_exercise_knowledge_node_ids(conn, exercise_ids)
    if not node_ids:
        return
    mastery_by_id = await _get_user_knowledge_mastery(conn, user_id)
    for node_id in node_ids:
        old_mastery = mastery_by_id.get(node_id, 0.0)
        new_mastery = max(0.0, min(1.0, old_mastery * 0.7 + accuracy_ratio * 0.3))
        await _upsert_user_knowledge_mastery(
            conn,
            user_id=user_id,
            node_id=node_id,
            mastery=new_mastery,
        )


async def create_placement_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    total_questions: int = 15,
    initial_elo: int = 1300,
    initial_target_difficulty: int = 1300,
    session_id: UUID | None = None,
) -> PlacementRow:
    target_id = session_id if session_id is not None else uuid7()
    row = await conn.fetchrow(
        _SQL_INSERT_PLACEMENT,
        target_id,
        user_id,
        total_questions,
        initial_elo,
        initial_target_difficulty,
    )
    if row is None:
        raise RuntimeError("INSERT INTO placement_sessions returned no row")
    return _map_placement(row)


async def get_placement_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    session_id: UUID,
    for_update: bool = False,
) -> PlacementRow | None:
    query = _SQL_GET_PLACEMENT_LOCK if for_update else _SQL_GET_PLACEMENT
    row = await conn.fetchrow(query, user_id, session_id)
    return _map_placement(row) if row is not None else None


async def update_placement_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    session_id: UUID,
    questions_completed: int,
    current_estimated_elo: int,
    current_target_difficulty: int,
    answers_history: Sequence[Mapping[str, object]],
    is_finished: bool,
    completed_at: datetime | None,
) -> PlacementRow | None:
    serialized_history = [dict(item) for item in answers_history]
    row = await conn.fetchrow(
        _SQL_UPDATE_PLACEMENT,
        user_id,
        session_id,
        questions_completed,
        current_estimated_elo,
        current_target_difficulty,
        serialized_history,
        is_finished,
        completed_at,
    )
    return _map_placement(row) if row is not None else None


async def update_placement_excluded_types(
    conn: DbConnection,
    *,
    user_id: UUID,
    session_id: UUID,
    excluded_types: Sequence[str],
) -> PlacementRow | None:
    row = await conn.fetchrow(
        _SQL_UPDATE_PLACEMENT_EXCLUDED_TYPES,
        user_id,
        session_id,
        list(excluded_types),
    )
    return _map_placement(row) if row is not None else None


async def replace_lesson_session_items(
    conn: DbConnection,
    *,
    lesson_id: UUID,
    replacements: Mapping[int, UUID],
) -> None:
    if not replacements:
        return
    await conn.executemany(
        "UPDATE lesson_session_items SET exercise_id = $3 WHERE lesson_id = $1 AND slot_index = $2",
        [(lesson_id, slot_idx, exercise_id) for slot_idx, exercise_id in replacements.items()],
    )


async def reset_lesson_silence_forgiveness(
    conn: DbConnection,
    *,
    user_id: UUID,
    lesson_id: UUID,
) -> LessonSessionRow | None:
    row = await conn.fetchrow(
        "UPDATE lesson_sessions SET has_used_silence_forgiveness = FALSE "
        "WHERE user_id = $1 AND id = $2 "
        "RETURNING id, user_id, started_at, completed_at, state::text AS state, current_index, "
        "remaining_hearts, combo_streak, correct_count, has_used_silence_forgiveness, "
        "freeze_expires_at, accuracy_ratio, xp_earned, hearts_lost, "
        "perfect_count, speaking_correct_count",
        user_id,
        lesson_id,
    )
    return _map_lesson(row) if row is not None else None


async def create_lesson_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    exercise_ids: Sequence[UUID],
    remaining_hearts: int,
    state: str = "in_progress",
    lesson_id: UUID | None = None,
    keep_active: int = 2,
) -> LessonSessionRow:
    if len(exercise_ids) != 7:
        raise ValueError("A lesson session requires exactly 7 exercise IDs")
    await _prune_excess_active_lessons(conn, user_id=user_id, keep_latest=keep_active)
    target_id = lesson_id if lesson_id is not None else uuid7()
    row = await conn.fetchrow(_SQL_INSERT_LESSON, target_id, user_id, state, remaining_hearts)
    if row is None:
        raise RuntimeError("INSERT INTO lesson_sessions returned no row")
    await conn.executemany(
        "INSERT INTO lesson_session_items (lesson_id, slot_index, exercise_id) VALUES ($1, $2, $3)",
        [(target_id, idx, exercise_id) for idx, exercise_id in enumerate(exercise_ids)],
    )
    return _map_lesson(row)


async def _get_lesson_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    lesson_id: UUID,
    for_update: bool = False,
) -> LessonSessionRow | None:
    query = _SQL_GET_LESSON_LOCK if for_update else _SQL_GET_LESSON
    row = await conn.fetchrow(query, user_id, lesson_id)
    return _map_lesson(row) if row is not None else None


async def _get_lesson_exercises(
    conn: DbConnection,
    lesson_id: UUID,
) -> tuple[ExerciseRow, ...]:
    rows = await conn.fetch(_SQL_GET_LESSON_EXERCISES, lesson_id)
    return tuple(_map_exercise(row) for row in rows)


async def load_lesson_bundle(
    conn: DbConnection,
    *,
    user_id: UUID,
    lesson_id: UUID,
    for_update: bool = False,
) -> tuple[LessonSessionRow, tuple[ExerciseRow, ...]] | None:
    session = await _get_lesson_session(
        conn,
        user_id=user_id,
        lesson_id=lesson_id,
        for_update=for_update,
    )
    if session is None:
        return None
    exercises = await _get_lesson_exercises(conn, lesson_id)
    return session, exercises


async def update_lesson_session(
    conn: DbConnection,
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
    perfect_count: int = 0,
    speaking_correct_count: int = 0,
) -> LessonSessionRow | None:
    row = await conn.fetchrow(
        _SQL_UPDATE_LESSON,
        user_id,
        lesson_id,
        state,
        current_index,
        remaining_hearts,
        combo_streak,
        correct_count,
        has_used_silence_forgiveness,
        freeze_expires_at,
        accuracy_ratio,
        xp_earned,
        hearts_lost,
        completed_at,
        perfect_count,
        speaking_correct_count,
    )
    return _map_lesson(row) if row is not None else None


async def _get_exercise_knowledge_node_ids(
    conn: DbConnection,
    exercise_ids: Sequence[UUID],
) -> tuple[UUID, ...]:
    if not exercise_ids:
        return ()
    rows = await conn.fetch(
        "SELECT DISTINCT node_id FROM exercise_knowledge_nodes WHERE exercise_id = ANY($1::uuid[])",
        list(exercise_ids),
    )
    return tuple(req_uuid(row, "node_id") for row in rows)


async def unfreeze_game_over_lessons(
    conn: DbConnection,
    *,
    user_id: UUID,
    new_hearts: int = 5,
) -> int:
    rows = await conn.fetch(
        "UPDATE lesson_sessions "
        "SET state = 'in_progress'::lesson_state, remaining_hearts = $2, "
        "freeze_expires_at = NULL, combo_streak = 0, has_used_silence_forgiveness = FALSE "
        "WHERE user_id = $1 AND state = 'game_over'::lesson_state "
        "RETURNING id",
        user_id,
        new_hearts,
    )
    return len(rows)


async def _prune_excess_active_lessons(
    conn: DbConnection,
    *,
    user_id: UUID,
    keep_latest: int = 2,
) -> int:
    rows = await conn.fetch(
        "DELETE FROM lesson_sessions "
        "WHERE id IN ("
        "    SELECT id FROM lesson_sessions "
        "    WHERE user_id = $1 AND state <> 'completed'::lesson_state "
        "    ORDER BY started_at DESC, id DESC "
        "    OFFSET $2"
        ") RETURNING id",
        user_id,
        keep_latest,
    )
    return len(rows)
