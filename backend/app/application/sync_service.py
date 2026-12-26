from collections.abc import Sequence
from datetime import UTC, datetime, timedelta
from typing import Final
from uuid import UUID, uuid7

from app.application import (
    build_economy_balance,
    encode_model,
    model_decoder,
    vocab_row_to_domain,
)
from app.application.context import Principal
from app.config import Settings
from app.domain.crdt import CrdtStateMerger
from app.domain.models import VocabItemDomainModel
from app.domain.rounding import clamp_float, clamp_int, ensure_utc
from app.errors import CatalogException
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import user_repo, vocab_repo
from app.infrastructure.db.repositories.vocab_repo import VocabCrdtUpsertParams
from app.schemas.sync import CrdtSyncRequest, CrdtSyncResponse, CrdtVocabUpdateItem

_MAX_FUTURE_SKEW: Final[timedelta] = timedelta(seconds=120)
_MAX_NEXT_REVIEW_HORIZON: Final[timedelta] = timedelta(days=36500)


def validate_vocab_timestamps(
    updates: Sequence[CrdtVocabUpdateItem],
    *,
    now: datetime,
) -> None:
    max_allowed_ts = now + _MAX_FUTURE_SKEW
    max_next_review_ts = now + _MAX_NEXT_REVIEW_HORIZON
    for item in updates:
        if ensure_utc(item.updated_at) > max_allowed_ts:
            raise CatalogException("CLOCK_TAMPERING_DETECTED")
        if item.last_reviewed_at is not None and ensure_utc(item.last_reviewed_at) > max_allowed_ts:
            raise CatalogException("CLOCK_TAMPERING_DETECTED")
        if ensure_utc(item.next_review_at) > max_next_review_ts:
            raise CatalogException("CLOCK_TAMPERING_DETECTED")


def _incoming_to_domain(user_id: UUID, item: CrdtVocabUpdateItem) -> VocabItemDomainModel:
    cleaned_word = item.word.strip()
    return VocabItemDomainModel(
        id=cleaned_word.lower(),
        user_id=str(user_id),
        word=cleaned_word,
        translation=item.translation.strip(),
        repetition=item.repetition,
        interval=item.interval_days,
        easiness_factor=item.easiness_factor,
        lapse_count=item.lapse_count,
        stability=item.stability,
        difficulty_fsrs=item.difficulty_fsrs,
        consecutive_failures=item.consecutive_failures,
        is_leech=item.is_leech,
        next_review_date_utc=ensure_utc(item.next_review_at),
        last_reviewed_at_utc=(
            ensure_utc(item.last_reviewed_at) if item.last_reviewed_at is not None else None
        ),
        updated_at_utc=ensure_utc(item.updated_at),
    )


def _collapse_incoming_vocab(
    merger: CrdtStateMerger,
    *,
    user_id: UUID,
    updates: Sequence[CrdtVocabUpdateItem],
) -> tuple[list[VocabItemDomainModel], dict[str, datetime]]:
    by_word: dict[str, VocabItemDomainModel] = {}
    updated_at_by_word: dict[str, datetime] = {}
    for item in updates:
        word = item.word.strip()
        if not word:
            raise CatalogException("CRDT_SYNC_CONFLICT")
        word_key = word.lower()
        domain_item = _incoming_to_domain(user_id, item)
        incoming_ts = ensure_utc(item.updated_at)
        existing_ts = updated_at_by_word.get(word_key)
        updated_at_by_word[word_key] = (
            max(existing_ts, incoming_ts) if existing_ts is not None else incoming_ts
        )
        prior = by_word.get(word_key)
        if prior is None:
            by_word[word_key] = domain_item
        else:
            merged_pair = merger.merge_vocab_items(
                local_items=[domain_item],
                remote_items=[prior],
            )
            by_word[word_key] = merged_pair[0]
    return list(by_word.values()), updated_at_by_word


async def _merge_and_upsert_vocab(
    conn: DbConnection,
    *,
    merger: CrdtStateMerger,
    user_id: UUID,
    updates: Sequence[CrdtVocabUpdateItem],
) -> int:
    if not updates:
        return 0
    incoming_items, updated_at_by_word = _collapse_incoming_vocab(
        merger,
        user_id=user_id,
        updates=updates,
    )
    lower_words = [item.word.lower() for item in incoming_items]
    existing_by_word = await vocab_repo.get_vocab_items_by_lower_words(
        conn,
        user_id=user_id,
        lower_words=lower_words,
    )
    remote_items: list[VocabItemDomainModel] = []
    for word_key, row in existing_by_word.items():
        domain_row = vocab_row_to_domain(row)
        remote_items.append(
            VocabItemDomainModel(
                id=word_key,
                user_id=domain_row.user_id,
                word=domain_row.word,
                translation=domain_row.translation,
                repetition=domain_row.repetition,
                interval=domain_row.interval,
                easiness_factor=domain_row.easiness_factor,
                lapse_count=domain_row.lapse_count,
                stability=domain_row.stability,
                difficulty_fsrs=domain_row.difficulty_fsrs,
                consecutive_failures=domain_row.consecutive_failures,
                is_leech=domain_row.is_leech,
                next_review_date_utc=domain_row.next_review_date_utc,
                last_reviewed_at_utc=domain_row.last_reviewed_at_utc,
                updated_at_utc=domain_row.updated_at_utc,
            ),
        )

    merged_items = merger.merge_vocab_items(
        local_items=incoming_items,
        remote_items=remote_items,
    )
    batch_params: list[VocabCrdtUpsertParams] = []
    for merged in merged_items:
        word_key = merged.word.lower()
        existing_row = existing_by_word.get(word_key)
        incoming_ts = updated_at_by_word[word_key]
        effective_updated_at = (
            max(ensure_utc(existing_row.updated_at), incoming_ts)
            if existing_row is not None
            else incoming_ts
        )
        batch_params.append(
            VocabCrdtUpsertParams(
                vocab_id=existing_row.id if existing_row is not None else uuid7(),
                word=existing_row.word if existing_row is not None else merged.word,
                translation=merged.translation,
                stability=clamp_float(merged.stability, 0.01, 36500.0),
                difficulty_fsrs=merged.difficulty_fsrs,
                easiness_factor=clamp_float(merged.easiness_factor, 1.3, 10.0),
                interval_days=clamp_int(merged.interval, 0, 36500),
                repetition=merged.repetition,
                lapse_count=merged.lapse_count,
                consecutive_failures=merged.consecutive_failures,
                is_leech=merged.is_leech,
                last_reviewed_at=merged.last_reviewed_at_utc,
                next_review_at=merged.next_review_date_utc or effective_updated_at,
                updated_at=effective_updated_at,
            )
        )
    await vocab_repo.upsert_vocab_crdt_batch(conn, user_id=user_id, items=batch_params)
    return len(merged_items)


async def sync_offline_crdt(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: CrdtSyncRequest,
    mutation_key: UUID,
) -> CrdtSyncResponse:
    async def _execute() -> CrdtSyncResponse:
        now = datetime.now(UTC)
        validate_vocab_timestamps(request_body.vocab_updates, now=now)
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")

        merger = CrdtStateMerger()
        merged_vocab_count = await _merge_and_upsert_vocab(
            conn,
            merger=merger,
            user_id=user.id,
            updates=request_body.vocab_updates,
        )

        refreshed = await user_repo.find_user(conn, user_id=user.id)
        if refreshed is None:
            raise CatalogException("USER_NOT_FOUND")
        return CrdtSyncResponse(
            merged_xp_delta=0,
            merged_gems_delta=0,
            merged_vocab_count=merged_vocab_count,
            balance=build_economy_balance(refreshed),
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:sync:crdt",
        key=mutation_key,
        operation="syncOfflineCrdt",
        payload=request_body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(CrdtSyncResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value
