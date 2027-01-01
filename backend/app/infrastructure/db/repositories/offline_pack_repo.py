import json
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import datetime
from typing import Final
from uuid import UUID

import asyncpg

from app.domain.rounding import clamp_float, clamp_int
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow
from app.infrastructure.db.repositories.reading_repo import (
    ReadingGroupRow,
    ReadingPassageRow,
    ReadingQuestionRow,
)
from app.infrastructure.db.repositories.row_codec import (
    opt_json_object_tuple,
    opt_str,
    opt_str_tuple,
    req_bool,
    req_int,
    req_json_object_tuple,
    req_str,
    req_str_tuple,
    req_uuid,
)

_SQL_FETCH_PLAYABLE_EXERCISES_BY_ELO: Final[str] = (
    "SELECT id, exercise_type::text AS exercise_type, topic, question, correct_answer, "
    "acceptable_answers, distractors, options, matching_pairs, audio_text, explanation, "
    "selection_mode, interest_codes, subtopics, requires_passage, requires_media, source_ref, "
    "required_morpheme_suffix, difficulty_elo, cefr_level::text AS cefr_level "
    "FROM exercises "
    "WHERE NOT requires_passage AND NOT requires_media "
    "ORDER BY ABS(difficulty_elo - $1) ASC, id ASC"
)

_SQL_FETCH_EXERCISES_BY_IDS: Final[str] = (
    "SELECT id, exercise_type::text AS exercise_type, topic, question, correct_answer, "
    "acceptable_answers, distractors, options, matching_pairs, audio_text, explanation, "
    "selection_mode, interest_codes, subtopics, requires_passage, requires_media, source_ref, "
    "required_morpheme_suffix, difficulty_elo, cefr_level::text AS cefr_level "
    "FROM exercises "
    "WHERE id = ANY($1::uuid[])"
)

_SQL_FETCH_PLAYABLE_PASSAGES: Final[str] = (
    "SELECT p.id, p.source_test_id, p.passage_number, p.title, p.subtitle, p.text, "
    "p.paragraphs, p.word_count, p.estimated_minutes, p.primary_interest, p.interest_codes, "
    "p.subtopics, p.cefr_level::text AS cefr_level, p.difficulty_elo "
    "FROM reading_passages p "
    "WHERE EXISTS ("
    "    SELECT 1 FROM reading_question_groups g "
    "    JOIN reading_questions q ON q.group_id = g.id "
    "    WHERE g.passage_id = p.id AND g.media_status IN ('ready', 'not_required')"
    ") "
    "ORDER BY p.cefr_level ASC, p.id ASC"
)

_SQL_FETCH_PLAYABLE_GROUPS_FOR_PASSAGES: Final[str] = (
    "SELECT id, passage_id, sort_order, question_type, selection_mode, instruction, "
    "context_title, context_text, has_word_bank, requires_media, media_status, options "
    "FROM reading_question_groups "
    "WHERE passage_id = ANY($1::varchar[]) AND media_status IN ('ready', 'not_required') "
    "ORDER BY passage_id ASC, sort_order ASC, id ASC"
)

_SQL_FETCH_QUESTIONS_FOR_GROUPS: Final[str] = (
    "SELECT id, group_id, question_number, text, options, correct_answer, "
    "correct_answers, acceptable_answers, explanation, location_in_text, "
    "cefr_level::text AS cefr_level, difficulty_elo "
    "FROM reading_questions "
    "WHERE group_id = ANY($1::varchar[]) "
    "ORDER BY question_number ASC, id ASC"
)

_SQL_INSERT_OFFLINE_LESSON: Final[str] = (
    "INSERT INTO lesson_sessions "
    "(id, user_id, started_at, completed_at, state, current_index, remaining_hearts, "
    "combo_streak, correct_count, has_used_silence_forgiveness, freeze_expires_at, "
    "accuracy_ratio, xp_earned, hearts_lost, perfect_count, speaking_correct_count) "
    "VALUES ($1, $2, $3, $4, 'completed'::lesson_state, $5, $6, $7, $8, FALSE, NULL, "
    "$9, $10, $11, $12, $13) "
    "ON CONFLICT (id) DO NOTHING "
    "RETURNING id"
)

_SQL_INSERT_OFFLINE_LESSON_ITEM: Final[str] = (
    "INSERT INTO lesson_session_items (lesson_id, slot_index, exercise_id) "
    "VALUES ($1, $2, $3) "
    "ON CONFLICT (lesson_id, slot_index) DO NOTHING"
)

_SQL_GET_READING_SESSION_SYNC_STATE: Final[str] = (
    "SELECT user_id, passage_id, status "
    "FROM reading_sessions "
    "WHERE id = $1"
)

_SQL_GET_READING_SESSION_SYNC_STATE_LOCK: Final[str] = (
    "SELECT user_id, passage_id, status "
    "FROM reading_sessions "
    "WHERE id = $1 "
    "FOR UPDATE"
)

_SQL_INSERT_OFFLINE_READING: Final[str] = (
    "INSERT INTO reading_sessions "
    "(id, user_id, passage_id, status, total_questions, correct_count, accuracy_ratio, "
    "xp_earned, duration_seconds, started_at, completed_at) "
    "VALUES ($1, $2, $3, 'completed', $4, $5, $6, $7, $8, $9, $10) "
    "ON CONFLICT (id) DO NOTHING "
    "RETURNING id"
)

_SQL_COMPLETE_IN_PROGRESS_OFFLINE_READING: Final[str] = (
    "UPDATE reading_sessions "
    "SET status = 'completed', total_questions = $4, correct_count = $5, "
    "accuracy_ratio = $6, xp_earned = $7, duration_seconds = $8, completed_at = $9 "
    "WHERE id = $1 AND user_id = $2 AND passage_id = $3 AND status = 'in_progress' "
    "RETURNING id"
)

_SQL_INSERT_OFFLINE_READING_ANSWER: Final[str] = (
    "INSERT INTO reading_session_answers "
    "(session_id, question_id, user_answer_json, is_correct) "
    "VALUES ($1, $2, ($3::text)::jsonb, $4) "
    "ON CONFLICT (session_id, question_id) DO NOTHING"
)

_SQL_UPSERT_OFFLINE_READING_ANSWER: Final[str] = (
    "INSERT INTO reading_session_answers "
    "(session_id, question_id, user_answer_json, is_correct) "
    "VALUES ($1, $2, ($3::text)::jsonb, $4) "
    "ON CONFLICT (session_id, question_id) DO UPDATE SET "
    "user_answer_json = EXCLUDED.user_answer_json, "
    "is_correct = EXCLUDED.is_correct, "
    "answered_at = NOW()"
)

_SQL_UPSERT_DEVICE_WATERMARK: Final[str] = (
    "INSERT INTO crdt_device_watermarks (user_id, device_id, xp_applied, gems_applied, updated_at) "
    "VALUES ($1, $2, $3, $4, NOW()) "
    "ON CONFLICT (user_id, device_id) DO UPDATE SET "
    "xp_applied = GREATEST(crdt_device_watermarks.xp_applied, EXCLUDED.xp_applied), "
    "gems_applied = GREATEST(crdt_device_watermarks.gems_applied, EXCLUDED.gems_applied), "
    "updated_at = NOW()"
)

_INTEREST_ELO_BONUS: Final[int] = 60


@dataclass(frozen=True, slots=True)
class OfflineReadingPassageBundle:
    passage: ReadingPassageRow
    groups: tuple[ReadingGroupRow, ...]
    questions: tuple[ReadingQuestionRow, ...]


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


def _normalize_interests(interests: Sequence[str]) -> frozenset[str]:
    return frozenset(code.strip().lower() for code in interests if code.strip())


def _exercise_rank_key(
    row: ExerciseRow,
    target_elo: int,
    interest_set: frozenset[str],
) -> tuple[int, int, str]:
    elo_diff = abs(row.difficulty_elo - target_elo)
    topic_match = row.topic.lower() in interest_set
    code_match = bool({code.lower() for code in row.interest_codes} & interest_set)
    effective_distance = elo_diff - (_INTEREST_ELO_BONUS if (topic_match or code_match) else 0)
    return (effective_distance, elo_diff, str(row.id))


def _select_diverse_exercises(
    candidates: Sequence[ExerciseRow],
    *,
    target_elo: int,
    interests: Sequence[str],
    limit: int,
) -> list[ExerciseRow]:
    if limit <= 0 or not candidates:
        return []
    interest_set = _normalize_interests(interests)
    buckets: dict[str, list[ExerciseRow]] = {}
    for row in candidates:
        buckets.setdefault(row.exercise_type, []).append(row)
    for bucket in buckets.values():
        bucket.sort(key=lambda row: _exercise_rank_key(row, target_elo, interest_set))

    ordered_types = sorted(
        buckets.keys(),
        key=lambda ex_type: (
            _exercise_rank_key(buckets[ex_type][0], target_elo, interest_set),
            ex_type,
        ),
    )
    selected: list[ExerciseRow] = []
    depth = 0
    while len(selected) < limit:
        added_in_round = False
        for ex_type in ordered_types:
            bucket = buckets[ex_type]
            if depth < len(bucket):
                selected.append(bucket[depth])
                added_in_round = True
                if len(selected) >= limit:
                    break
        if not added_in_round:
            break
        depth += 1
    return selected


async def fetch_offline_exercises(
    conn: DbConnection,
    *,
    target_elo: int,
    interests: Sequence[str],
    limit: int,
) -> list[ExerciseRow]:
    if limit <= 0:
        return []
    clamped_elo = clamp_int(target_elo, 100, 3000)
    rows = await conn.fetch(_SQL_FETCH_PLAYABLE_EXERCISES_BY_ELO, clamped_elo)
    candidates = [_map_exercise(record) for record in rows]
    return _select_diverse_exercises(
        candidates,
        target_elo=clamped_elo,
        interests=interests,
        limit=limit,
    )


def _passage_rank_key(
    passage: ReadingPassageRow,
    interest_set: frozenset[str],
) -> tuple[int, str, str]:
    codes_lower = {passage.primary_interest.lower(), *(c.lower() for c in passage.interest_codes)}
    matches = bool(codes_lower & interest_set)
    return (0 if matches else 1, passage.cefr_level, passage.id)


async def fetch_offline_reading_passages(
    conn: DbConnection,
    *,
    interests: Sequence[str],
    limit: int,
) -> list[OfflineReadingPassageBundle]:
    if limit <= 0:
        return []
    passage_records = await conn.fetch(_SQL_FETCH_PLAYABLE_PASSAGES)
    if not passage_records:
        return []
    interest_set = _normalize_interests(interests)
    passages = [_map_passage(record) for record in passage_records]
    passages.sort(key=lambda passage: _passage_rank_key(passage, interest_set))
    chosen_passages = passages[:limit]

    chosen_ids = [passage.id for passage in chosen_passages]
    group_records = await conn.fetch(_SQL_FETCH_PLAYABLE_GROUPS_FOR_PASSAGES, chosen_ids)
    groups = [_map_group(record) for record in group_records]
    if not groups:
        return []

    group_ids = [group.id for group in groups]
    question_records = await conn.fetch(_SQL_FETCH_QUESTIONS_FOR_GROUPS, group_ids)
    questions_by_group: dict[str, list[ReadingQuestionRow]] = {}
    for record in question_records:
        question = _map_question(record)
        questions_by_group.setdefault(question.group_id, []).append(question)

    groups_by_passage: dict[str, list[ReadingGroupRow]] = {}
    for group in groups:
        if questions_by_group.get(group.id):
            groups_by_passage.setdefault(group.passage_id, []).append(group)

    bundles: list[OfflineReadingPassageBundle] = []
    for passage in chosen_passages:
        p_groups = groups_by_passage.get(passage.id, [])
        if not p_groups:
            continue
        p_questions: list[ReadingQuestionRow] = []
        for group in p_groups:
            p_questions.extend(questions_by_group.get(group.id, []))
        bundles.append(
            OfflineReadingPassageBundle(
                passage=passage,
                groups=tuple(p_groups),
                questions=tuple(p_questions),
            )
        )
    return bundles


async def fetch_exercises_by_ids(
    conn: DbConnection,
    *,
    exercise_ids: Sequence[UUID],
) -> dict[UUID, ExerciseRow]:
    if not exercise_ids:
        return {}
    unique_ids = list(dict.fromkeys(exercise_ids))
    records = await conn.fetch(_SQL_FETCH_EXERCISES_BY_IDS, unique_ids)
    return {row.id: row for row in (_map_exercise(record) for record in records)}


async def lesson_session_exists(
    conn: DbConnection,
    *,
    lesson_id: UUID,
) -> bool:
    exists: object = await conn.fetchval(
        "SELECT EXISTS (SELECT 1 FROM lesson_sessions WHERE id = $1)",
        lesson_id,
    )
    return bool(exists)


async def insert_completed_offline_lesson(
    conn: DbConnection,
    *,
    lesson_id: UUID,
    user_id: UUID,
    exercise_ids: Sequence[UUID],
    started_at: datetime,
    completed_at: datetime,
    remaining_hearts: int,
    combo_streak: int,
    correct_count: int,
    accuracy_ratio: float,
    xp_earned: int,
    hearts_lost: int = 0,
    perfect_count: int = 0,
    speaking_correct_count: int = 0,
) -> bool:
    bounded_ids = list(exercise_ids[:7])
    if not bounded_ids:
        return False
    inserted_id: object = await conn.fetchval(
        _SQL_INSERT_OFFLINE_LESSON,
        lesson_id,
        user_id,
        started_at,
        completed_at,
        len(bounded_ids),
        clamp_int(remaining_hearts, 0, 5),
        max(0, combo_streak),
        max(0, correct_count),
        clamp_float(accuracy_ratio, 0.0, 1.0),
        max(0, xp_earned),
        max(0, hearts_lost),
        max(0, perfect_count),
        max(0, speaking_correct_count),
    )
    if inserted_id is None:
        return False
    await conn.executemany(
        _SQL_INSERT_OFFLINE_LESSON_ITEM,
        [(lesson_id, slot_idx, ex_id) for slot_idx, ex_id in enumerate(bounded_ids)],
    )
    return True


async def get_reading_session_sync_state(
    conn: DbConnection,
    *,
    session_id: UUID,
    for_update: bool = False,
) -> tuple[UUID, str, str] | None:
    query = (
        _SQL_GET_READING_SESSION_SYNC_STATE_LOCK
        if for_update
        else _SQL_GET_READING_SESSION_SYNC_STATE
    )
    record = await conn.fetchrow(query, session_id)
    if record is None:
        return None
    return (
        req_uuid(record, "user_id"),
        req_str(record, "passage_id"),
        req_str(record, "status"),
    )


async def insert_completed_offline_reading(
    conn: DbConnection,
    *,
    session_id: UUID,
    user_id: UUID,
    passage_id: str,
    total_questions: int,
    correct_count: int,
    accuracy_ratio: float,
    xp_earned: int,
    duration_seconds: int,
    started_at: datetime,
    completed_at: datetime,
    answers: Sequence[tuple[str, Sequence[str], bool]],
) -> bool:
    if total_questions <= 0:
        return False
    inserted_id: object = await conn.fetchval(
        _SQL_INSERT_OFFLINE_READING,
        session_id,
        user_id,
        passage_id,
        total_questions,
        max(0, correct_count),
        clamp_float(accuracy_ratio, 0.0, 1.0),
        max(0, xp_earned),
        max(0, duration_seconds),
        started_at,
        completed_at,
    )
    if inserted_id is None:
        return False
    if answers:
        await conn.executemany(
            _SQL_INSERT_OFFLINE_READING_ANSWER,
            [
                (session_id, question_id, json.dumps(list(user_answers)), is_correct)
                for question_id, user_answers, is_correct in answers
            ],
        )
    return True


async def complete_in_progress_offline_reading(
    conn: DbConnection,
    *,
    session_id: UUID,
    user_id: UUID,
    passage_id: str,
    total_questions: int,
    correct_count: int,
    accuracy_ratio: float,
    xp_earned: int,
    duration_seconds: int,
    completed_at: datetime,
    answers: Sequence[tuple[str, Sequence[str], bool]],
) -> bool:
    if total_questions <= 0:
        return False
    updated_id: object = await conn.fetchval(
        _SQL_COMPLETE_IN_PROGRESS_OFFLINE_READING,
        session_id,
        user_id,
        passage_id,
        total_questions,
        max(0, correct_count),
        clamp_float(accuracy_ratio, 0.0, 1.0),
        max(0, xp_earned),
        max(0, duration_seconds),
        completed_at,
    )
    if updated_id is None:
        return False
    if answers:
        await conn.executemany(
            _SQL_UPSERT_OFFLINE_READING_ANSWER,
            [
                (session_id, question_id, json.dumps(list(user_answers)), is_correct)
                for question_id, user_answers, is_correct in answers
            ],
        )
    return True


async def upsert_device_watermark(
    conn: DbConnection,
    *,
    user_id: UUID,
    device_id: str,
    xp_counter: int,
    gems_counter: int,
) -> None:
    cleaned_device = device_id.strip()
    if not cleaned_device:
        return
    await conn.execute(
        _SQL_UPSERT_DEVICE_WATERMARK,
        user_id,
        cleaned_device,
        clamp_int(xp_counter, 0, 2_147_483_647),
        clamp_int(gems_counter, 0, 2_147_483_647),
    )
