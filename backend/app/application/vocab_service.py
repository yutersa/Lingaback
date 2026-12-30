import re
from datetime import UTC, datetime
from typing import Final
from uuid import UUID

from app.application import (
    build_vocab_response,
    economy_service,
    encode_model,
    model_decoder,
    vocab_row_to_domain,
)
from app.application.context import Principal
from app.config import Settings
from app.domain.models import QuestActionType as DomainQuestActionType
from app.domain.rounding import clamp_float, clamp_int, delta_ms_trunc
from app.domain.srs import LeechDetector, Sm2FsrsHybridEngine, SrsEngineMode
from app.domain.time_utils import resolve_user_local_date
from app.errors import CatalogException, ErrorDetailItem
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import (
    economy_repo,
    user_repo,
    vocab_lookup_repo,
    vocab_repo,
)
from app.infrastructure.db.repositories.user_repo import UserRow
from app.infrastructure.dictionary import (
    YANDEX_DICT_ATTRIBUTION,
    ExternalDictionaryLookupClient,
    VocabLookupClientProtocol,
)
from app.schemas.common import SrsAlgorithmMode
from app.schemas.vocab import (
    CreateVocabItemRequest,
    UpdateVocabItemRequest,
    VocabItemResponse,
    VocabListResponse,
    VocabLookupResponse,
    VocabLookupSuggestion,
    VocabReviewRequest,
    VocabReviewResponse,
)

_RATING_TO_SM2_Q: Final[dict[int, int]] = {1: 1, 2: 3, 3: 4, 4: 5}
_VOCAB_REVIEW_XP: Final[int] = 5
_VOCAB_DAILY_XP_CAP_REVIEWS: Final[int] = 6
_VOCAB_HEART_RECOVERY_STEP: Final[int] = 3
_VOCAB_MAX_HEARTS_PER_DAY: Final[int] = 2
_MAX_USER_HEARTS: Final[int] = 5
_LOOKUP_WHITESPACE_RE: Final[re.Pattern[str]] = re.compile(r"\s+")
_LOOKUP_MAX_QUERY_LENGTH: Final[int] = 120
_LOOKUP_MAX_SUGGESTIONS: Final[int] = 8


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


async def lookup_vocab_translations(
    conn: DbConnection,
    *,
    settings: Settings,
    query: str,
    context: str | None = None,
    client: VocabLookupClientProtocol | None = None,
) -> VocabLookupResponse:
    normalized_query = _LOOKUP_WHITESPACE_RE.sub(" ", query.strip()).lower()
    if not normalized_query or len(normalized_query) > _LOOKUP_MAX_QUERY_LENGTH:
        raise CatalogException(
            "VALIDATION_ERROR",
            details=(ErrorDetailItem(field="q", issue="must be between 1 and 120 characters"),),
        )

    cached = await vocab_lookup_repo.get_cached_lookup(
        conn,
        normalized_query=normalized_query,
    )
    if cached is not None:
        return VocabLookupResponse(
            query=normalized_query,
            lemma=cached.lemma,
            transcription=cached.transcription,
            source=cached.source,
            attribution=YANDEX_DICT_ATTRIBUTION if cached.source == "yandex_dict" else None,
            suggestions=[
                VocabLookupSuggestion(
                    translation=item.translation,
                    part_of_speech=item.part_of_speech,
                )
                for item in cached.suggestions[:_LOOKUP_MAX_SUGGESTIONS]
            ],
        )

    lookup_client = client if client is not None else ExternalDictionaryLookupClient(settings)
    result = await lookup_client.lookup(normalized_query, context=context)
    if result is None or not result.suggestions:
        return VocabLookupResponse(
            query=normalized_query,
            lemma=None,
            transcription=None,
            source="none",
            attribution=None,
            suggestions=[],
        )

    capped_suggestions = result.suggestions[:_LOOKUP_MAX_SUGGESTIONS]
    await vocab_lookup_repo.upsert_cached_lookup(
        conn,
        normalized_query=normalized_query,
        lemma=result.lemma,
        transcription=result.transcription,
        source=result.source,
        suggestions=capped_suggestions,
    )
    attribution = (
        result.attribution
        if result.attribution is not None
        else (YANDEX_DICT_ATTRIBUTION if result.source == "yandex_dict" else None)
    )
    return VocabLookupResponse(
        query=normalized_query,
        lemma=result.lemma,
        transcription=result.transcription,
        source=result.source,
        attribution=attribution,
        suggestions=[
            VocabLookupSuggestion(
                translation=item.translation,
                part_of_speech=item.part_of_speech,
            )
            for item in capped_suggestions
        ],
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
            context_sentence=request_body.context_sentence,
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


async def update_vocab_item(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    vocab_id: UUID,
    request_body: UpdateVocabItemRequest,
    mutation_key: UUID,
) -> VocabItemResponse:
    async def _execute() -> VocabItemResponse:
        now = datetime.now(UTC)
        existing = await vocab_repo.get_vocab_item(
            conn,
            user_id=principal.user_id,
            vocab_id=vocab_id,
            for_update=True,
        )
        if existing is None:
            raise CatalogException("VOCAB_NOT_FOUND")
        next_word = request_body.word if request_body.word is not None else existing.word
        next_translation = (
            request_body.translation
            if request_body.translation is not None
            else existing.translation
        )
        if request_body.clear_context_sentence:
            next_context: str | None = None
        elif request_body.context_sentence is not None:
            next_context = request_body.context_sentence
        else:
            next_context = existing.context_sentence
        updated = await vocab_repo.update_vocab_item(
            conn,
            user_id=principal.user_id,
            vocab_id=vocab_id,
            word=next_word,
            translation=next_translation,
            context_sentence=next_context,
            updated_at=now,
        )
        if updated is None:
            raise CatalogException("VOCAB_NOT_FOUND")
        return build_vocab_response(updated)

    payload: dict[str, object] = {
        "vocab_id": str(vocab_id),
        **request_body.model_dump(mode="json"),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:vocab:update:{vocab_id}",
        key=mutation_key,
        operation="updateVocabItem",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(VocabItemResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def delete_vocab_item(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    vocab_id: UUID,
    mutation_key: UUID,
) -> None:
    async def _execute() -> None:
        deleted = await vocab_repo.delete_vocab_item(
            conn,
            user_id=principal.user_id,
            vocab_id=vocab_id,
        )
        if not deleted:
            raise CatalogException("VOCAB_NOT_FOUND")

    await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:vocab:delete:{vocab_id}",
        key=mutation_key,
        operation="deleteVocabItem",
        payload={"vocab_id": str(vocab_id)},
        execute=_execute,
        encode=lambda _: b"",
        decode=lambda _: None,
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )


async def _apply_vocab_practice_rewards(
    conn: DbConnection,
    *,
    user: UserRow,
    vocab_id: UUID,
    rating: int,
    mutation_key: UUID,
    now: datetime,
) -> tuple[int, bool, int, int]:
    local_today = resolve_user_local_date(now, user.timezone)
    if user.vocab_practice_date != local_today:
        reviews_today = 0
        hearts_earned_today = 0
    else:
        reviews_today = user.vocab_reviews_today
        hearts_earned_today = user.vocab_hearts_earned_today

    xp_awarded = 0
    heart_restored = False
    next_hearts = user.hearts
    next_last_heart_regen_at = user.last_heart_regen_at

    if rating >= 2:
        reviews_today += 1
        if reviews_today <= _VOCAB_DAILY_XP_CAP_REVIEWS:
            xp_awarded = _VOCAB_REVIEW_XP
            await economy_repo.append_ledger_entry(
                conn,
                user_id=user.id,
                idempotency_key=mutation_key,
                operation_type="lesson_reward",
                xp_delta=xp_awarded,
                reference_entity_type="vocab_review",
                reference_entity_id=vocab_id,
            )
            await economy_service.record_daily_activity_and_streak(
                conn,
                user=user,
                xp_earned=xp_awarded,
                mutation_key=mutation_key,
                reference_entity_type="vocab_review",
                reference_entity_id=vocab_id,
                now=now,
            )
            await economy_service.advance_quests_progress(
                conn,
                user_id=user.id,
                action_increments={DomainQuestActionType.earn_xp: xp_awarded},
                now=now,
                timezone=user.timezone,
            )
        if (
            reviews_today % _VOCAB_HEART_RECOVERY_STEP == 0
            and next_hearts < _MAX_USER_HEARTS
            and hearts_earned_today < _VOCAB_MAX_HEARTS_PER_DAY
        ):
            next_hearts += 1
            hearts_earned_today += 1
            heart_restored = True
            if next_hearts >= _MAX_USER_HEARTS:
                next_last_heart_regen_at = None

    await user_repo.update_user_vocab_practice_and_hearts(
        conn,
        user_id=user.id,
        vocab_practice_date=local_today,
        vocab_reviews_today=reviews_today,
        vocab_hearts_earned_today=hearts_earned_today,
        hearts=next_hearts,
        last_heart_regen_at=next_last_heart_regen_at,
    )
    return xp_awarded, heart_restored, next_hearts, reviews_today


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
        user = await user_repo.find_user(
            conn,
            user_id=principal.user_id,
            for_update=True,
        )
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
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
        xp_awarded, heart_restored, next_hearts, reviews_today = (
            await _apply_vocab_practice_rewards(
                conn,
                user=user,
                vocab_id=vocab_id,
                rating=request_body.rating,
                mutation_key=mutation_key,
                now=now,
            )
        )
        return VocabReviewResponse(
            item=build_vocab_response(saved),
            algorithm=request_body.algorithm,
            retrievability=retrievability,
            scheduled_interval_days=saved.interval_days,
            xp_awarded=xp_awarded,
            heart_restored=heart_restored,
            hearts=next_hearts,
            practice_reviews_today=reviews_today,
            practice_heart_target=_VOCAB_HEART_RECOVERY_STEP,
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
