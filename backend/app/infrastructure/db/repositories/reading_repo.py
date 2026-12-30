import json
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import datetime
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_datetime,
    opt_str,
    opt_str_tuple,
    req_bool,
    req_datetime,
    req_float,
    req_int,
    req_json_dict,
    req_json_object_tuple,
    req_str,
    req_str_tuple,
    req_uuid,
)

_PLAYABLE_MEDIA_STATUSES: Final[frozenset[str]] = frozenset({"ready", "not_required"})

_SQL_LIST_PRESETS: Final[str] = (
    "SELECT id, title_ru, title_en, session_mode::text AS session_mode, "
    "min_cefr_level::text AS min_cefr_level, recommended_for_levels, interest_codes, "
    "target_duration_minutes, selection_config "
    "FROM session_presets ORDER BY target_duration_minutes ASC, id ASC"
)


@dataclass(frozen=True, slots=True)
class SessionPresetRow:
    id: str
    title_ru: str
    title_en: str
    session_mode: str
    min_cefr_level: str
    recommended_for_levels: tuple[str, ...]
    interest_codes: tuple[str, ...]
    target_duration_minutes: int
    selection_config: dict[str, object]


@dataclass(frozen=True, slots=True)
class ReadingPassageSummaryRow:
    id: str
    source_test_id: str
    passage_number: int
    title: str
    subtitle: str
    word_count: int
    estimated_minutes: int
    primary_interest: str
    interest_codes: tuple[str, ...]
    subtopics: tuple[str, ...]
    cefr_level: str
    difficulty_elo: int


@dataclass(frozen=True, slots=True)
class ReadingPassageRow:
    id: str
    source_test_id: str
    passage_number: int
    title: str
    subtitle: str
    text: str
    paragraphs: tuple[dict[str, object], ...]
    word_count: int
    estimated_minutes: int
    primary_interest: str
    interest_codes: tuple[str, ...]
    subtopics: tuple[str, ...]
    cefr_level: str
    difficulty_elo: int


@dataclass(frozen=True, slots=True)
class ReadingGroupRow:
    id: str
    passage_id: str
    sort_order: int
    question_type: str
    selection_mode: str
    instruction: str
    context_title: str | None
    context_text: str | None
    has_word_bank: bool
    requires_media: bool
    media_status: str
    options: tuple[str, ...]


@dataclass(frozen=True, slots=True)
class ReadingQuestionRow:
    id: str
    group_id: str
    question_number: int
    text: str
    options: tuple[str, ...] | None
    correct_answer: str
    correct_answers: tuple[str, ...]
    acceptable_answers: tuple[str, ...]
    explanation: str | None
    location_in_text: str | None
    cefr_level: str
    difficulty_elo: int


@dataclass(frozen=True, slots=True)
class ReadingSessionRow:
    id: UUID
    user_id: UUID
    passage_id: str
    status: str
    total_questions: int
    correct_count: int
    accuracy_ratio: float
    xp_earned: int
    duration_seconds: int
    started_at: datetime
    completed_at: datetime | None


@dataclass(frozen=True, slots=True)
class ReadingSessionAnswerRow:
    session_id: UUID
    question_id: str
    user_answers: tuple[str, ...]
    is_correct: bool


def _map_preset(record: asyncpg.Record) -> SessionPresetRow:
    return SessionPresetRow(
        id=req_str(record, "id"),
        title_ru=req_str(record, "title_ru"),
        title_en=req_str(record, "title_en"),
        session_mode=req_str(record, "session_mode"),
        min_cefr_level=req_str(record, "min_cefr_level"),
        recommended_for_levels=req_str_tuple(record, "recommended_for_levels"),
        interest_codes=req_str_tuple(record, "interest_codes"),
        target_duration_minutes=req_int(record, "target_duration_minutes"),
        selection_config=req_json_dict(record, "selection_config"),
    )


def _map_passage_summary(record: asyncpg.Record) -> ReadingPassageSummaryRow:
    return ReadingPassageSummaryRow(
        id=req_str(record, "id"),
        source_test_id=req_str(record, "source_test_id"),
        passage_number=req_int(record, "passage_number"),
        title=req_str(record, "title"),
        subtitle=req_str(record, "subtitle"),
        word_count=req_int(record, "word_count"),
        estimated_minutes=req_int(record, "estimated_minutes"),
        primary_interest=req_str(record, "primary_interest"),
        interest_codes=req_str_tuple(record, "interest_codes"),
        subtopics=req_str_tuple(record, "subtopics"),
        cefr_level=req_str(record, "cefr_level"),
        difficulty_elo=req_int(record, "difficulty_elo"),
    )


def _map_passage(record: asyncpg.Record) -> ReadingPassageRow:
    return ReadingPassageRow(
        id=req_str(record, "id"),
        source_test_id=req_str(record, "source_test_id"),
        passage_number=req_int(record, "passage_number"),
        title=req_str(record, "title"),
        subtitle=req_str(record, "subtitle"),
        text=req_str(record, "text"),
        paragraphs=req_json_object_tuple(record, "paragraphs"),
        word_count=req_int(record, "word_count"),
        estimated_minutes=req_int(record, "estimated_minutes"),
        primary_interest=req_str(record, "primary_interest"),
        interest_codes=req_str_tuple(record, "interest_codes"),
        subtopics=req_str_tuple(record, "subtopics"),
        cefr_level=req_str(record, "cefr_level"),
        difficulty_elo=req_int(record, "difficulty_elo"),
    )


def _map_group(record: asyncpg.Record) -> ReadingGroupRow:
    return ReadingGroupRow(
        id=req_str(record, "id"),
        passage_id=req_str(record, "passage_id"),
        sort_order=req_int(record, "sort_order"),
        question_type=req_str(record, "question_type"),
        selection_mode=req_str(record, "selection_mode"),
        instruction=req_str(record, "instruction"),
        context_title=opt_str(record, "context_title"),
        context_text=opt_str(record, "context_text"),
        has_word_bank=req_bool(record, "has_word_bank"),
        requires_media=req_bool(record, "requires_media"),
        media_status=req_str(record, "media_status"),
        options=req_str_tuple(record, "options"),
    )


def _map_question(record: asyncpg.Record) -> ReadingQuestionRow:
    return ReadingQuestionRow(
        id=req_str(record, "id"),
        group_id=req_str(record, "group_id"),
        question_number=req_int(record, "question_number"),
        text=req_str(record, "text"),
        options=opt_str_tuple(record, "options"),
        correct_answer=req_str(record, "correct_answer"),
        correct_answers=req_str_tuple(record, "correct_answers"),
        acceptable_answers=req_str_tuple(record, "acceptable_answers"),
        explanation=opt_str(record, "explanation"),
        location_in_text=opt_str(record, "location_in_text"),
        cefr_level=req_str(record, "cefr_level"),
        difficulty_elo=req_int(record, "difficulty_elo"),
    )


def _map_session(record: asyncpg.Record) -> ReadingSessionRow:
    return ReadingSessionRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        passage_id=req_str(record, "passage_id"),
        status=req_str(record, "status"),
        total_questions=req_int(record, "total_questions"),
        correct_count=req_int(record, "correct_count"),
        accuracy_ratio=req_float(record, "accuracy_ratio"),
        xp_earned=req_int(record, "xp_earned"),
        duration_seconds=req_int(record, "duration_seconds"),
        started_at=req_datetime(record, "started_at"),
        completed_at=opt_datetime(record, "completed_at"),
    )


async def list_session_presets(conn: DbConnection) -> tuple[SessionPresetRow, ...]:
    rows = await conn.fetch(_SQL_LIST_PRESETS)
    return tuple(_map_preset(row) for row in rows)


async def get_session_preset(conn: DbConnection, preset_id: str) -> SessionPresetRow | None:
    row = await conn.fetchrow(
        "SELECT id, title_ru, title_en, session_mode::text AS session_mode, "
        "min_cefr_level::text AS min_cefr_level, recommended_for_levels, interest_codes, "
        "target_duration_minutes, selection_config "
        "FROM session_presets WHERE id = $1",
        preset_id,
    )
    return _map_preset(row) if row is not None else None


_SQL_LIST_PASSAGES_SUMMARY: Final[str] = (
    "SELECT id, source_test_id, passage_number, title, subtitle, "
    "word_count, estimated_minutes, primary_interest, interest_codes, subtopics, "
    "cefr_level::text AS cefr_level, difficulty_elo "
    "FROM reading_passages "
    "WHERE ($1::cefr_level IS NULL OR cefr_level = $1::cefr_level) "
    "AND ($2::text IS NULL OR LOWER(primary_interest) = $2 "
    "OR EXISTS ("
    "SELECT 1 FROM jsonb_array_elements_text(interest_codes) AS code "
    "WHERE LOWER(code) = $2"
    ")) "
    "ORDER BY cefr_level ASC, id ASC"
)


async def _list_reading_passages_summary(
    conn: DbConnection,
    *,
    interest: str | None = None,
    cefr_level: str | None = None,
) -> tuple[ReadingPassageSummaryRow, ...]:
    cleaned_interest = (
        interest.strip().lower() if interest is not None and interest.strip() else None
    )
    rows = await conn.fetch(_SQL_LIST_PASSAGES_SUMMARY, cefr_level, cleaned_interest)
    return tuple(_map_passage_summary(row) for row in rows)


async def _get_reading_passage(conn: DbConnection, passage_id: str) -> ReadingPassageRow | None:
    row = await conn.fetchrow(
        "SELECT id, source_test_id, passage_number, title, subtitle, text, paragraphs, "
        "word_count, estimated_minutes, primary_interest, interest_codes, subtopics, "
        "cefr_level::text AS cefr_level, difficulty_elo "
        "FROM reading_passages WHERE id = $1",
        passage_id,
    )
    return _map_passage(row) if row is not None else None


async def _list_groups_for_passage(
    conn: DbConnection,
    passage_id: str,
) -> tuple[ReadingGroupRow, ...]:
    rows = await conn.fetch(
        "SELECT id, passage_id, sort_order, question_type, selection_mode, instruction, "
        "context_title, context_text, has_word_bank, requires_media, media_status, options "
        "FROM reading_question_groups WHERE passage_id = $1 ORDER BY sort_order ASC, id ASC",
        passage_id,
    )
    return tuple(_map_group(row) for row in rows)


async def _list_all_groups_meta(conn: DbConnection) -> tuple[tuple[str, str, int], ...]:
    rows = await conn.fetch(
        "SELECT g.passage_id, g.media_status, COUNT(q.id)::int AS q_count "
        "FROM reading_question_groups g "
        "LEFT JOIN reading_questions q ON q.group_id = g.id "
        "GROUP BY g.id, g.passage_id, g.media_status"
    )
    return tuple(
        (req_str(r, "passage_id"), req_str(r, "media_status"), req_int(r, "q_count")) for r in rows
    )


async def _list_questions_for_groups(
    conn: DbConnection,
    group_ids: Sequence[str],
) -> tuple[ReadingQuestionRow, ...]:
    if not group_ids:
        return ()
    rows = await conn.fetch(
        "SELECT id, group_id, question_number, text, options, correct_answer, "
        "correct_answers, acceptable_answers, explanation, location_in_text, "
        "cefr_level::text AS cefr_level, difficulty_elo "
        "FROM reading_questions WHERE group_id = ANY($1::varchar[]) "
        "ORDER BY question_number ASC, id ASC",
        list(group_ids),
    )
    return tuple(_map_question(row) for row in rows)


async def list_passages_with_meta(
    conn: DbConnection,
    *,
    interest: str | None = None,
    cefr_level: str | None = None,
) -> tuple[tuple[ReadingPassageSummaryRow, ...], tuple[tuple[str, str, int], ...]]:
    passages = await _list_reading_passages_summary(
        conn,
        interest=interest,
        cefr_level=cefr_level,
    )
    groups_meta = await _list_all_groups_meta(conn)
    return passages, groups_meta


async def load_passage_bundle(
    conn: DbConnection,
    passage_id: str,
) -> tuple[ReadingPassageRow, tuple[ReadingGroupRow, ...], tuple[ReadingQuestionRow, ...]] | None:
    passage = await _get_reading_passage(conn, passage_id)
    if passage is None:
        return None
    groups = await _list_groups_for_passage(conn, passage.id)
    ready_groups = tuple(g for g in groups if g.media_status in _PLAYABLE_MEDIA_STATUSES)
    questions = await _list_questions_for_groups(conn, [g.id for g in ready_groups])
    return passage, ready_groups, questions


async def create_reading_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    passage_id: str,
    total_questions: int,
    session_id: UUID | None = None,
) -> ReadingSessionRow:
    target_id = session_id if session_id is not None else uuid7()
    row = await conn.fetchrow(
        "INSERT INTO reading_sessions (id, user_id, passage_id, total_questions) "
        "VALUES ($1, $2, $3, $4) "
        "RETURNING id, user_id, passage_id, status, total_questions, correct_count, "
        "accuracy_ratio, xp_earned, duration_seconds, started_at, completed_at",
        target_id,
        user_id,
        passage_id,
        total_questions,
    )
    if row is None:
        raise RuntimeError("INSERT INTO reading_sessions returned no row")
    return _map_session(row)


_SQL_GET_SESSION: Final[str] = (
    "SELECT id, user_id, passage_id, status, total_questions, correct_count, "
    "accuracy_ratio, xp_earned, duration_seconds, started_at, completed_at "
    "FROM reading_sessions WHERE user_id = $1 AND id = $2"
)

_SQL_GET_SESSION_LOCK: Final[str] = (
    "SELECT id, user_id, passage_id, status, total_questions, correct_count, "
    "accuracy_ratio, xp_earned, duration_seconds, started_at, completed_at "
    "FROM reading_sessions WHERE user_id = $1 AND id = $2 FOR UPDATE"
)


async def _get_reading_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    session_id: UUID,
    for_update: bool = False,
) -> ReadingSessionRow | None:
    query = _SQL_GET_SESSION_LOCK if for_update else _SQL_GET_SESSION
    row = await conn.fetchrow(query, user_id, session_id)
    return _map_session(row) if row is not None else None


async def load_reading_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    session_id: UUID,
    for_update: bool = False,
    include_answers: bool = False,
) -> tuple[ReadingSessionRow, dict[str, ReadingSessionAnswerRow]] | None:
    session = await _get_reading_session(
        conn,
        user_id=user_id,
        session_id=session_id,
        for_update=for_update,
    )
    if session is None:
        return None
    answers = (
        await _list_reading_session_answers(conn, session.id)
        if include_answers and session.status == "completed"
        else {}
    )
    return session, answers


async def _complete_reading_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    session_id: UUID,
    correct_count: int,
    accuracy_ratio: float,
    xp_earned: int,
    duration_seconds: int,
    completed_at: datetime,
) -> ReadingSessionRow | None:
    row = await conn.fetchrow(
        "UPDATE reading_sessions "
        "SET status = 'completed', correct_count = $3, accuracy_ratio = $4, "
        "xp_earned = $5, duration_seconds = $6, completed_at = $7 "
        "WHERE user_id = $1 AND id = $2 "
        "RETURNING id, user_id, passage_id, status, total_questions, correct_count, "
        "accuracy_ratio, xp_earned, duration_seconds, started_at, completed_at",
        user_id,
        session_id,
        correct_count,
        accuracy_ratio,
        xp_earned,
        duration_seconds,
        completed_at,
    )
    return _map_session(row) if row is not None else None


async def _save_reading_session_answers(
    conn: DbConnection,
    *,
    session_id: UUID,
    answers: Sequence[tuple[str, Sequence[str], bool]],
) -> None:
    if not answers:
        return
    await conn.executemany(
        "INSERT INTO reading_session_answers "
        "(session_id, question_id, user_answer_json, is_correct) "
        "VALUES ($1, $2, ($3::text)::jsonb, $4) "
        "ON CONFLICT (session_id, question_id) DO UPDATE SET "
        "user_answer_json = EXCLUDED.user_answer_json, is_correct = EXCLUDED.is_correct",
        [(session_id, qid, json.dumps(list(ans)), ok) for qid, ans, ok in answers],
    )


async def finish_reading_session(
    conn: DbConnection,
    *,
    user_id: UUID,
    session_id: UUID,
    answers: Sequence[tuple[str, Sequence[str], bool]],
    correct_count: int,
    accuracy_ratio: float,
    xp_earned: int,
    duration_seconds: int,
    completed_at: datetime,
) -> ReadingSessionRow | None:
    await _save_reading_session_answers(conn, session_id=session_id, answers=answers)
    return await _complete_reading_session(
        conn,
        user_id=user_id,
        session_id=session_id,
        correct_count=correct_count,
        accuracy_ratio=accuracy_ratio,
        xp_earned=xp_earned,
        duration_seconds=duration_seconds,
        completed_at=completed_at,
    )


async def _list_reading_session_answers(
    conn: DbConnection,
    session_id: UUID,
) -> dict[str, ReadingSessionAnswerRow]:
    rows = await conn.fetch(
        "SELECT session_id, question_id, user_answer_json, is_correct "
        "FROM reading_session_answers WHERE session_id = $1",
        session_id,
    )
    result: dict[str, ReadingSessionAnswerRow] = {}
    for row in rows:
        qid = req_str(row, "question_id")
        result[qid] = ReadingSessionAnswerRow(
            session_id=req_uuid(row, "session_id"),
            question_id=qid,
            user_answers=req_str_tuple(row, "user_answer_json"),
            is_correct=req_bool(row, "is_correct"),
        )
    return result


async def has_rewarded_completion_for_passage(
    conn: DbConnection,
    *,
    user_id: UUID,
    passage_id: str,
) -> bool:
    exists: object = await conn.fetchval(
        "SELECT EXISTS ("
        "    SELECT 1 FROM reading_sessions "
        "    WHERE user_id = $1 AND passage_id = $2 "
        "    AND status = 'completed' AND xp_earned > 0"
        ")",
        user_id,
        passage_id,
    )
    return bool(exists)
