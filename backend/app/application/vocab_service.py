from datetime import UTC, datetime
from typing import Final
from uuid import UUID

from app.application import (
    build_vocab_response,
    encode_model,
    model_decoder,
    vocab_row_to_domain,
)
from app.application.context import Principal
from app.config import Settings
from app.domain.rounding import clamp_float, clamp_int, delta_ms_trunc
from app.domain.srs import LeechDetector, Sm2FsrsHybridEngine, SrsEngineMode
from app.errors import CatalogException
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import vocab_repo
from app.schemas.common import SrsAlgorithmMode
from app.schemas.vocab import (
    CreateVocabItemRequest,
    VocabItemResponse,
    VocabListResponse,
    VocabReviewRequest,
    VocabReviewResponse,
)

_RATING_TO_SM2_Q: Final[dict[int, int]] = {1: 1, 2: 3, 3: 4, 4: 5}


def _compute_retrievability(
    engine: Sm2FsrsHybridEngine,
    *,
    last_reviewed_at: datetime | None,
    stability: float,
    now: datetime,
) -> float:
    if last_reviewed_at is None:
        return 1.0
    elapsed_days = max(0.0, delta_ms_trunc(now, last_reviewed_at) / 86_400_000.0)
    return clamp_float(engine.calculate_retention(elapsed_days, stability), 0.0, 1.0)


async def list_vocab_items(
    conn: DbConnection,
    *,
    principal: Principal,
    due_only: bool,
    limit: int,
    offset: int,
) -> VocabListResponse:
    rows, total = await vocab_repo.list_vocab_items(
        conn,
        user_id=principal.user_id,
        due_only=due_only,
        limit=limit,
        offset=offset,
    )
    return VocabListResponse(
        items=[build_vocab_response(row) for row in rows],
        total=total,
    )


async def create_vocab_item(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: CreateVocabItemRequest,
    mutation_key: UUID,
) -> VocabItemResponse:
    async def _execute() -> VocabItemResponse:
        created = await vocab_repo.create_vocab_item(
            conn,
            user_id=principal.user_id,
            word=request_body.word.strip(),
            translation=request_body.translation.strip(),
        )
        return build_vocab_response(created)

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:vocab:create",
        key=mutation_key,
        operation="createVocabItem",
        payload=request_body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(VocabItemResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def review_vocab_item(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    vocab_id: UUID,
    request_body: VocabReviewRequest,
    mutation_key: UUID,
) -> VocabReviewResponse:
    async def _execute() -> VocabReviewResponse:
        now = datetime.now(UTC)
        row = await vocab_repo.get_vocab_item(
            conn,
            user_id=principal.user_id,
            vocab_id=vocab_id,
            for_update=True,
        )
        if row is None:
            raise CatalogException("VOCAB_NOT_FOUND")

        domain_item = vocab_row_to_domain(row)
        engine_mode = (
            SrsEngineMode.fsrs6
            if request_body.algorithm == SrsAlgorithmMode.FSRS6
            else SrsEngineMode.sm2
        )
        engine = Sm2FsrsHybridEngine(
            mode=engine_mode,
            target_retention=request_body.desired_retention,
        )
        retrievability = _compute_retrievability(
            engine,
            last_reviewed_at=domain_item.last_reviewed_at_utc,
            stability=domain_item.stability,
            now=now,
        )
        if request_body.algorithm == SrsAlgorithmMode.FSRS6:
            updated = engine.schedule_fsrs6(
                item=domain_item,
                grade=request_body.rating,
                review_time_utc=now,
            )
        else:
            q_score = _RATING_TO_SM2_Q[request_body.rating]
            updated = engine.schedule_sm2(
                item=domain_item,
                q=q_score,
                review_time_utc=now,
            )

        is_leech = updated.is_leech or LeechDetector.is_leech(updated.consecutive_failures)
        saved = await vocab_repo.update_vocab_review_state(
            conn,
            user_id=principal.user_id,
            vocab_id=vocab_id,
            stability=clamp_float(updated.stability, 0.01, 36500.0),
            difficulty_fsrs=updated.difficulty_fsrs,
            easiness_factor=clamp_float(updated.easiness_factor, 1.3, 10.0),
            interval_days=clamp_int(updated.interval, 0, 36500),
            repetition=updated.repetition,
            lapse_count=updated.lapse_count,
            consecutive_failures=updated.consecutive_failures,
            is_leech=is_leech,
            last_reviewed_at=updated.last_reviewed_at_utc,
            next_review_at=updated.next_review_date_utc or now,
            updated_at=now,
        )
        if saved is None:
            raise CatalogException("VOCAB_NOT_FOUND")
        return VocabReviewResponse(
            item=build_vocab_response(saved),
            algorithm=request_body.algorithm,
            retrievability=retrievability,
            scheduled_interval_days=saved.interval_days,
        )

    payload: dict[str, object] = {
        "vocab_id": str(vocab_id),
        **request_body.model_dump(mode="json"),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:vocab:review:{vocab_id}",
        key=mutation_key,
        operation="reviewVocabItem",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(VocabReviewResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value
