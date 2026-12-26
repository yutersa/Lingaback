import hashlib
import hmac
import secrets
from collections.abc import Callable, Sequence
from datetime import UTC, datetime
from typing import Final
from uuid import UUID

from pydantic import BaseModel

from app.domain.time_utils import resolve_user_local_date
from app.schemas.auth import UserProfileResponse
from app.schemas.common import (
    CefrLevel,
    EconomyOperationType,
    ExerciseSummary,
    ExerciseType,
    MatchingPayload,
    SubscriptionTier,
    UserSessionMode,
)
from app.schemas.economy import EconomyBalanceResponse, EconomyLedgerEntryResponse
from app.schemas.vocab import VocabItemResponse
from app.domain.models import (
    CefrLevel as DomainCefrLevel,
)
from app.domain.models import (
    ExerciseDomainModel,
    LocalDate,
    UserDomainModel,
    VocabItemDomainModel,
)
from app.domain.models import (
    ExerciseType as DomainExerciseType,
)
from app.domain.models import (
    SubscriptionTier as DomainSubscriptionTier,
)
from app.infrastructure.db.repositories.economy_repo import LedgerEntryRow
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow
from app.infrastructure.db.repositories.user_repo import UserRow
from app.infrastructure.db.repositories.vocab_repo import VocabRow

_DB_TO_DOMAIN_EXERCISE_TYPE: Final[dict[str, DomainExerciseType]] = {
    "matching_pairs": DomainExerciseType.matching_pairs,
    "multiple_choice": DomainExerciseType.multiple_choice,
    "word_order": DomainExerciseType.word_order,
    "fill_blank": DomainExerciseType.fill_blank,
    "listening": DomainExerciseType.listening,
    "translation": DomainExerciseType.translation,
    "speaking": DomainExerciseType.speaking,
}


def encode_model(model: BaseModel) -> bytes:
    return model.model_dump_json().encode("utf-8")


def model_decoder[M: BaseModel](model_cls: type[M]) -> Callable[[bytes], M]:
    def _decode(raw: bytes) -> M:
        return model_cls.model_validate_json(raw)

    return _decode


def exercise_type_to_domain(db_type: str) -> DomainExerciseType:
    return _DB_TO_DOMAIN_EXERCISE_TYPE[db_type]


def user_row_to_domain(user: UserRow, interests: Sequence[str] = ()) -> UserDomainModel:
    last_played = (
        LocalDate(
            user.last_activity_date.year,
            user.last_activity_date.month,
            user.last_activity_date.day,
        )
        if user.last_activity_date is not None
        else None
    )
    tier = DomainSubscriptionTier(user.subscription_tier)
    return UserDomainModel(
        id=str(user.id),
        email=user.email,
        display_name=user.display_name,
        native_language=user.native_language,
        target_language=user.target_language,
        current_level=DomainCefrLevel(user.current_level.lower()),
        elo_rating=user.elo_rating,
        hearts=user.hearts,
        current_streak=user.current_streak,
        longest_streak=user.longest_streak,
        streak_freezes=user.streak_freezes,
        gems=user.gems,
        total_xp=user.total_xp,
        daily_xp_earned=user.daily_xp_earned,
        is_premium=tier == DomainSubscriptionTier.premium,
        subscription_tier=tier,
        interests=tuple(interests),
        daily_goal_xp=user.daily_goal_xp,
        calibration_exercises_completed=user.calibration_exercises_completed,
        last_heart_regen_time_utc=user.last_heart_regen_at,
        last_played_date=last_played,
        timezone=user.timezone,
    )


def _extract_matching_pairs(row: ExerciseRow) -> list[tuple[str, str]]:
    if row.matching_pairs:
        pairs: list[tuple[str, str]] = []
        for item in row.matching_pairs:
            left = item.get("left")
            right = item.get("right")
            if isinstance(left, str) and isinstance(right, str):
                pairs.append((left, right))
        if pairs:
            return pairs
    parsed: list[tuple[str, str]] = []
    for chunk in row.correct_answer.split(","):
        if ":" in chunk:
            left, right = chunk.split(":", maxsplit=1)
            if left.strip() and right.strip():
                parsed.append((left.strip(), right.strip()))
    return parsed


def exercise_row_to_domain(row: ExerciseRow) -> ExerciseDomainModel:
    domain_type = exercise_type_to_domain(row.exercise_type)
    pairs_map = (
        dict(_extract_matching_pairs(row))
        if domain_type == DomainExerciseType.matching_pairs
        else None
    )
    options = row.options if row.options else row.distractors
    expected_text = (
        row.audio_text or row.correct_answer
        if domain_type in (DomainExerciseType.speaking, DomainExerciseType.listening)
        else None
    )
    return ExerciseDomainModel.create(
        id=str(row.id),
        type=domain_type,
        question=row.question,
        correct_answer=row.correct_answer,
        acceptable_answers=row.acceptable_answers,
        topic=row.topic,
        level=DomainCefrLevel(row.cefr_level.lower()),
        difficulty=row.difficulty_elo,
        options=options,
        pairs=pairs_map,
        expected_text=expected_text,
        audio_text=row.audio_text,
        explanation=row.explanation,
        selection_mode=row.selection_mode,
        interest_codes=row.interest_codes,
        requires_media=row.requires_media,
        required_morpheme_suffix=row.required_morpheme_suffix,
    )


def vocab_row_to_domain(row: VocabRow) -> VocabItemDomainModel:
    return VocabItemDomainModel(
        id=str(row.id),
        user_id=str(row.user_id),
        word=row.word,
        translation=row.translation,
        context_sentence=row.context_sentence,
        repetition=row.repetition,
        interval=row.interval_days,
        easiness_factor=row.easiness_factor,
        lapse_count=row.lapse_count,
        stability=row.stability,
        difficulty_fsrs=row.difficulty_fsrs,
        consecutive_failures=row.consecutive_failures,
        is_leech=row.is_leech,
        next_review_date_utc=row.next_review_at,
        last_reviewed_at_utc=row.last_reviewed_at,
        updated_at_utc=row.updated_at,
    )


def effective_daily_xp(user: UserRow, now_utc: datetime | None = None) -> int:
    if user.last_activity_date is None:
        return 0
    effective_now = now_utc if now_utc is not None else datetime.now(UTC)
    if user.last_activity_date != resolve_user_local_date(effective_now, user.timezone):
        return 0
    return user.daily_xp_earned


def build_user_profile(
    user: UserRow,
    interests: Sequence[str],
    *,
    now_utc: datetime | None = None,
) -> UserProfileResponse:
    return UserProfileResponse(
        id=user.id,
        email=user.email,
        display_name=user.display_name,
        native_language=user.native_language,
        target_language=user.target_language,
        current_level=CefrLevel(user.current_level),
        elo_rating=user.elo_rating,
        calibration_exercises_completed=user.calibration_exercises_completed,
        hearts=user.hearts,
        last_heart_regen_at=user.last_heart_regen_at,
        gems=user.gems,
        total_xp=user.total_xp,
        daily_xp_earned=effective_daily_xp(user, now_utc),
        daily_goal_xp=user.daily_goal_xp,
        current_streak=user.current_streak,
        longest_streak=user.longest_streak,
        last_activity_date=user.last_activity_date,
        streak_freezes=user.streak_freezes,
        subscription_tier=SubscriptionTier(user.subscription_tier),
        preferred_session_mode=UserSessionMode(user.preferred_session_mode),
        timezone=user.timezone,
        interests=list(interests),
        created_at=user.created_at,
        updated_at=user.updated_at,
    )


def build_economy_balance(
    user: UserRow,
    *,
    now_utc: datetime | None = None,
) -> EconomyBalanceResponse:
    return EconomyBalanceResponse(
        gems=user.gems,
        total_xp=user.total_xp,
        daily_xp_earned=effective_daily_xp(user, now_utc),
        daily_goal_xp=user.daily_goal_xp,
        hearts=user.hearts,
        last_heart_regen_at=user.last_heart_regen_at,
        current_streak=user.current_streak,
        longest_streak=user.longest_streak,
        streak_freezes=user.streak_freezes,
        subscription_tier=SubscriptionTier(user.subscription_tier),
    )


_PROCESS_SHUFFLE_SECRET: Final[bytes] = secrets.token_bytes(32)


def _keyed_shuffle[T](items: list[T], *, secret: bytes, context: bytes) -> None:
    decorated = [
        (
            hmac.new(secret, context + idx.to_bytes(4, "big"), hashlib.sha256).digest(),
            val,
        )
        for idx, val in enumerate(items)
    ]
    decorated.sort(key=lambda entry: entry[0])
    items[:] = [entry[1] for entry in decorated]


def build_exercise_summary(
    row: ExerciseRow,
    *,
    shuffle_secret: str | None = None,
    session_id: UUID | None = None,
) -> ExerciseSummary:
    effective_secret = (
        shuffle_secret.encode("utf-8") if shuffle_secret else _PROCESS_SHUFFLE_SECRET
    )
    shuffle_context = (session_id.bytes if session_id is not None else b"") + row.id.bytes

    options: list[str] = list(row.options)
    if row.exercise_type in {"multiple_choice", "fill_blank"}:
        if not options and row.distractors:
            options = list(dict.fromkeys([row.correct_answer, *row.distractors]))
        elif row.exercise_type == "multiple_choice" and row.correct_answer not in options:
            options = list(dict.fromkeys([row.correct_answer, *options]))
        if len(options) > 1:
            _keyed_shuffle(
                options,
                secret=effective_secret,
                context=b"options:" + shuffle_context,
            )

    matching: MatchingPayload | None = None
    if row.exercise_type == "matching_pairs":
        pairs = _extract_matching_pairs(row)
        left = [item[0] for item in pairs]
        right = [item[1] for item in pairs]
        if len(right) > 1:
            shuffled_right = list(right)
            _keyed_shuffle(
                shuffled_right,
                secret=effective_secret,
                context=b"matching:" + shuffle_context,
            )
            if shuffled_right == right:
                shuffled_right = [*right[1:], right[0]]
            right = shuffled_right
        matching = MatchingPayload(left=left, right=right)

    audio_text: str | None = None
    expected_text: str | None = None
    if row.exercise_type == "speaking":
        audio_text = row.audio_text or row.correct_answer
        expected_text = audio_text
    elif row.exercise_type == "listening":
        audio_text = row.audio_text or row.correct_answer

    return ExerciseSummary(
        id=row.id,
        exercise_type=ExerciseType(row.exercise_type),
        topic=row.topic,
        question=row.question,
        distractors=[],
        options=options,
        matching=matching,
        audio_text=audio_text,
        expected_text=expected_text,
        explanation_available=bool(row.explanation and row.explanation.strip()),
        selection_mode=row.selection_mode,
        difficulty_elo=row.difficulty_elo,
        cefr_level=CefrLevel(row.cefr_level),
    )


def build_vocab_response(row: VocabRow) -> VocabItemResponse:
    return VocabItemResponse(
        id=row.id,
        user_id=row.user_id,
        word=row.word,
        translation=row.translation,
        context_sentence=row.context_sentence,
        stability=row.stability,
        difficulty_fsrs=row.difficulty_fsrs,
        easiness_factor=row.easiness_factor,
        interval_days=row.interval_days,
        repetition=row.repetition,
        lapse_count=row.lapse_count,
        consecutive_failures=row.consecutive_failures,
        is_leech=row.is_leech,
        last_reviewed_at=row.last_reviewed_at,
        next_review_at=row.next_review_at,
        updated_at=row.updated_at,
    )


def build_ledger_entry_response(row: LedgerEntryRow) -> EconomyLedgerEntryResponse:
    return EconomyLedgerEntryResponse(
        id=row.id,
        user_id=row.user_id,
        idempotency_key=row.idempotency_key,
        operation_type=EconomyOperationType(row.operation_type),
        gems_delta=row.gems_delta,
        xp_delta=row.xp_delta,
        streak_freezes_delta=row.streak_freezes_delta,
        reference_entity_type=row.reference_entity_type,
        reference_entity_id=row.reference_entity_id,
        source_device_id=row.source_device_id,
        created_at=row.created_at,
    )
