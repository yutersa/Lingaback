from collections.abc import Sequence
from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Final
from uuid import UUID, uuid7

import asyncpg

from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import (
    opt_datetime,
    opt_str,
    req_bool,
    req_datetime,
    req_float,
    req_int,
    req_str,
    req_uuid,
)

_SQL_LIST_ALL: Final[str] = (
    "SELECT id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at "
    "FROM vocab_items WHERE user_id = $1 "
    "ORDER BY next_review_at ASC, id ASC LIMIT $2 OFFSET $3"
)

_SQL_LIST_DUE: Final[str] = (
    "SELECT id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at "
    "FROM vocab_items WHERE user_id = $1 AND next_review_at <= $2 "
    "ORDER BY next_review_at ASC, id ASC LIMIT $3 OFFSET $4"
)

_SQL_GET_ITEM: Final[str] = (
    "SELECT id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at "
    "FROM vocab_items WHERE user_id = $1 AND id = $2"
)

_SQL_GET_ITEM_LOCK: Final[str] = (
    "SELECT id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at "
    "FROM vocab_items WHERE user_id = $1 AND id = $2 FOR UPDATE"
)

_SQL_GET_BY_LOWER_WORDS: Final[str] = (
    "SELECT id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at "
    "FROM vocab_items WHERE user_id = $1 AND LOWER(word) = ANY($2::varchar[]) "
    "ORDER BY id ASC"
)

_SQL_GET_BY_LOWER_WORDS_LOCK: Final[str] = f"{_SQL_GET_BY_LOWER_WORDS} FOR UPDATE"

_SQL_INSERT_ITEM: Final[str] = (
    "INSERT INTO vocab_items (id, user_id, word, translation, context_sentence) "
    "VALUES ($1, $2, $3, $4, $5) "
    "RETURNING id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at"
)

_SQL_UPDATE_ITEM: Final[str] = (
    "UPDATE vocab_items "
    "SET word = $3, translation = $4, context_sentence = $5, updated_at = $6 "
    "WHERE user_id = $1 AND id = $2 "
    "RETURNING id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at"
)

_SQL_DELETE_ITEM: Final[str] = (
    "DELETE FROM vocab_items WHERE user_id = $1 AND id = $2 RETURNING id"
)

_SQL_UPDATE_REVIEW: Final[str] = (
    "UPDATE vocab_items "
    "SET stability = $3, difficulty_fsrs = $4, easiness_factor = $5, "
    "interval_days = $6, repetition = $7, lapse_count = $8, "
    "consecutive_failures = $9, is_leech = $10, last_reviewed_at = $11, "
    "next_review_at = $12, updated_at = $13 "
    "WHERE user_id = $1 AND id = $2 "
    "RETURNING id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, "
    "last_reviewed_at, next_review_at, updated_at"
)

_SQL_UPSERT_CRDT_BODY: Final[str] = (
    "INSERT INTO vocab_items "
    "(id, user_id, word, translation, context_sentence, stability, difficulty_fsrs, "
    "easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, "
    "is_leech, last_reviewed_at, next_review_at, updated_at) "
    "VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16) "
    "ON CONFLICT (user_id, LOWER(word)) DO UPDATE SET "
    "translation = EXCLUDED.translation, "
    "context_sentence = COALESCE("
    "NULLIF(EXCLUDED.context_sentence, ''), vocab_items.context_sentence), "
    "stability = EXCLUDED.stability, "
    "difficulty_fsrs = EXCLUDED.difficulty_fsrs, "
    "easiness_factor = EXCLUDED.easiness_factor, "
    "interval_days = EXCLUDED.interval_days, "
    "repetition = EXCLUDED.repetition, "
    "lapse_count = EXCLUDED.lapse_count, "
    "consecutive_failures = EXCLUDED.consecutive_failures, "
    "is_leech = EXCLUDED.is_leech, "
    "last_reviewed_at = EXCLUDED.last_reviewed_at, "
    "next_review_at = EXCLUDED.next_review_at, "
    "updated_at = EXCLUDED.updated_at"
)


@dataclass(frozen=True, slots=True)
class VocabCrdtUpsertParams:
    vocab_id: UUID
    word: str
    translation: str
    stability: float
    difficulty_fsrs: float
    easiness_factor: float
    interval_days: int
    repetition: int
    lapse_count: int
    consecutive_failures: int
    is_leech: bool
    last_reviewed_at: datetime | None
    next_review_at: datetime
    updated_at: datetime
    context_sentence: str | None = None


@dataclass(frozen=True, slots=True)
class VocabRow:
    id: UUID
    user_id: UUID
    word: str
    translation: str
    stability: float
    difficulty_fsrs: float
    easiness_factor: float
    interval_days: int
    repetition: int
    lapse_count: int
    consecutive_failures: int
    is_leech: bool
    last_reviewed_at: datetime | None
    next_review_at: datetime
    updated_at: datetime
    context_sentence: str | None = None


VocabItemRow = VocabRow


def _opt_present_str(record: asyncpg.Record, field: str) -> str | None:
    if field not in record:
        return None
    return opt_str(record, field)


def _map_vocab(record: asyncpg.Record) -> VocabRow:
    return VocabRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        word=req_str(record, "word"),
        translation=req_str(record, "translation"),
        context_sentence=_opt_present_str(record, "context_sentence"),
        stability=req_float(record, "stability"),
        difficulty_fsrs=req_float(record, "difficulty_fsrs"),
        easiness_factor=req_float(record, "easiness_factor"),
        interval_days=req_int(record, "interval_days"),
        repetition=req_int(record, "repetition"),
        lapse_count=req_int(record, "lapse_count"),
        consecutive_failures=req_int(record, "consecutive_failures"),
        is_leech=req_bool(record, "is_leech"),
        last_reviewed_at=opt_datetime(record, "last_reviewed_at"),
        next_review_at=req_datetime(record, "next_review_at"),
        updated_at=req_datetime(record, "updated_at"),
    )


async def list_vocab_items(
    conn: DbConnection,
    *,
    user_id: UUID,
    due_only: bool = False,
    limit: int = 50,
    offset: int = 0,
    now: datetime | None = None,
) -> tuple[tuple[VocabRow, ...], int]:
    if due_only:
        cutoff = now if now is not None else datetime.now(UTC)
        total_raw: object = await conn.fetchval(
            "SELECT COUNT(*) FROM vocab_items WHERE user_id = $1 AND next_review_at <= $2",
            user_id,
            cutoff,
        )
        rows = await conn.fetch(_SQL_LIST_DUE, user_id, cutoff, limit, offset)
    else:
        total_raw = await conn.fetchval(
            "SELECT COUNT(*) FROM vocab_items WHERE user_id = $1",
            user_id,
        )
        rows = await conn.fetch(_SQL_LIST_ALL, user_id, limit, offset)
    if isinstance(total_raw, bool) or not isinstance(total_raw, int):
        raise TypeError("COUNT(*) must return int")
    return tuple(_map_vocab(row) for row in rows), total_raw


async def get_vocab_item(
    conn: DbConnection,
    *,
    user_id: UUID,
    vocab_id: UUID,
    for_update: bool = False,
) -> VocabRow | None:
    query = _SQL_GET_ITEM_LOCK if for_update else _SQL_GET_ITEM
    row = await conn.fetchrow(query, user_id, vocab_id)
    return _map_vocab(row) if row is not None else None


async def get_vocab_items_by_lower_words(
    conn: DbConnection,
    *,
    user_id: UUID,
    lower_words: Sequence[str],
    for_update: bool = True,
) -> dict[str, VocabRow]:
    if not lower_words:
        return {}
    query = _SQL_GET_BY_LOWER_WORDS_LOCK if for_update else _SQL_GET_BY_LOWER_WORDS
    rows = await conn.fetch(query, user_id, list(lower_words))
    result: dict[str, VocabRow] = {}
    for record in rows:
        mapped = _map_vocab(record)
        result[mapped.word.lower()] = mapped
    return result


async def upsert_vocab_crdt_batch(
    conn: DbConnection,
    *,
    user_id: UUID,
    items: Sequence[VocabCrdtUpsertParams],
) -> None:
    if not items:
        return
    await conn.executemany(
        _SQL_UPSERT_CRDT_BODY,
        [
            (
                item.vocab_id,
                user_id,
                item.word,
                item.translation,
                item.context_sentence,
                item.stability,
                item.difficulty_fsrs,
                item.easiness_factor,
                item.interval_days,
                item.repetition,
                item.lapse_count,
                item.consecutive_failures,
                item.is_leech,
                item.last_reviewed_at,
                item.next_review_at,
                item.updated_at,
            )
            for item in items
        ],
    )


async def create_vocab_item(
    conn: DbConnection,
    *,
    user_id: UUID,
    word: str,
    translation: str,
    context_sentence: str | None = None,
    vocab_id: UUID | None = None,
) -> VocabRow:
    target_id = vocab_id if vocab_id is not None else uuid7()
    try:
        row = await conn.fetchrow(
            _SQL_INSERT_ITEM,
            target_id,
            user_id,
            word,
            translation,
            context_sentence,
        )
    except asyncpg.UniqueViolationError as exc:
        raise CatalogException("VOCAB_ALREADY_EXISTS") from exc
    if row is None:
        raise RuntimeError("INSERT INTO vocab_items returned no row")
    return _map_vocab(row)


async def update_vocab_item(
    conn: DbConnection,
    *,
    user_id: UUID,
    vocab_id: UUID,
    word: str,
    translation: str,
    context_sentence: str | None,
    updated_at: datetime | None = None,
) -> VocabRow | None:
    timestamp = updated_at if updated_at is not None else datetime.now(UTC)
    try:
        row = await conn.fetchrow(
            _SQL_UPDATE_ITEM,
            user_id,
            vocab_id,
            word,
            translation,
            context_sentence,
            timestamp,
        )
    except asyncpg.UniqueViolationError as exc:
        raise CatalogException("VOCAB_ALREADY_EXISTS") from exc
    return _map_vocab(row) if row is not None else None


async def delete_vocab_item(
    conn: DbConnection,
    *,
    user_id: UUID,
    vocab_id: UUID,
) -> bool:
    deleted: object = await conn.fetchval(_SQL_DELETE_ITEM, user_id, vocab_id)
    return deleted is not None


async def update_vocab_review_state(
    conn: DbConnection,
    *,
    user_id: UUID,
    vocab_id: UUID,
    stability: float,
    difficulty_fsrs: float,
    easiness_factor: float,
    interval_days: int,
    repetition: int,
    lapse_count: int,
    consecutive_failures: int,
    is_leech: bool,
    last_reviewed_at: datetime | None,
    next_review_at: datetime,
    updated_at: datetime | None = None,
) -> VocabRow | None:
    timestamp = updated_at if updated_at is not None else datetime.now(UTC)
    row = await conn.fetchrow(
        _SQL_UPDATE_REVIEW,
        user_id,
        vocab_id,
        stability,
        difficulty_fsrs,
        easiness_factor,
        interval_days,
        repetition,
        lapse_count,
        consecutive_failures,
        is_leech,
        last_reviewed_at,
        next_review_at,
        timestamp,
    )
    return _map_vocab(row) if row is not None else None
