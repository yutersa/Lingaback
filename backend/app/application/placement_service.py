import hashlib
from collections.abc import Mapping, Sequence
from datetime import UTC, datetime, timedelta
from typing import Final
from uuid import UUID

from app.application import (
    build_exercise_summary,
    encode_model,
    model_decoder,
    user_row_to_domain,
)
from app.application.context import Principal
from app.config import Settings
from app.domain.elo import (
    EloIrtCalculator,
    PlacementTestAnswer,
    PlacementTestEngine,
    PlacementTestState,
)
from app.domain.models import CefrLevel as DomainCefrLevel
from app.domain.string_metrics import DamerauLevenshteinMatcher
from app.errors import CatalogException, ErrorDetailItem
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import lesson_repo, user_repo
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow, PlacementRow
from app.schemas.common import CefrLevel, ExerciseSummary
from app.schemas.placement import (
    PlacementAnswerRecord,
    PlacementAnswerRequest,
    PlacementSessionResponse,
    PlacementSkipTypeRequest,
    StartPlacementRequest,
)


def _parse_answer_record(item: Mapping[str, object]) -> PlacementAnswerRecord:
    raw_id = item.get("exercise_id")
    raw_correct = item.get("is_correct")
    raw_time = item.get("response_time_seconds")
    raw_elo = item.get("estimated_elo_after")
    if not isinstance(raw_id, str) or not isinstance(raw_correct, bool):
        raise TypeError("Invalid placement answer history record")
    if isinstance(raw_time, bool) or not isinstance(raw_time, (int, float)):
        raise TypeError("Invalid placement response_time_seconds")
    if isinstance(raw_elo, bool) or not isinstance(raw_elo, int):
        raise TypeError("Invalid placement estimated_elo_after")
    return PlacementAnswerRecord(
        exercise_id=UUID(raw_id),
        is_correct=raw_correct,
        response_time_seconds=float(raw_time),
        estimated_elo_after=raw_elo,
    )


def _session_tie_key(session_id: UUID, exercise_id: UUID) -> bytes:
    return hashlib.blake2b(
        f"{session_id}:{exercise_id}".encode(),
        digest_size=8,
    ).digest()


def select_next_exercise(
    exercises: Sequence[ExerciseRow],
    *,
    target_difficulty: int,
    answered_ids: set[UUID],
    shuffle_secret: str,
    session_id: UUID,
    excluded_types: frozenset[str] = frozenset(),
    prior_seen_ids: frozenset[UUID] = frozenset(),
) -> ExerciseSummary | None:
    if not exercises:
        return None
    eligible = [ex for ex in exercises if ex.exercise_type not in excluded_types]
    candidate_pool = eligible if eligible else list(exercises)
    unused = [ex for ex in candidate_pool if ex.id not in answered_ids]
    pool = unused if unused else candidate_pool
    fresh = [ex for ex in pool if ex.id not in prior_seen_ids]
    selection_pool = fresh if fresh else pool
    calc = EloIrtCalculator()
    chosen = min(
        selection_pool,
        key=lambda ex: (
            abs(ex.difficulty_elo - target_difficulty) // 60,
            -round(calc.calculate_fisher_information(target_difficulty, ex.difficulty_elo), 2),
            _session_tie_key(session_id, ex.id),
        ),
    )
    return build_exercise_summary(
        chosen,
        shuffle_secret=shuffle_secret,
        session_id=session_id,
    )


def _build_placement_response(
    session: PlacementRow,
    exercises: Sequence[ExerciseRow],
    *,
    shuffle_secret: str,
    prior_seen_ids: frozenset[UUID] = frozenset(),
) -> PlacementSessionResponse:
    history = [_parse_answer_record(item) for item in session.answers_history]
    answered_ids = {rec.exercise_id for rec in history}
    next_exercise = (
        None
        if session.is_finished
        else select_next_exercise(
            exercises,
            target_difficulty=session.current_target_difficulty,
            answered_ids=answered_ids,
            shuffle_secret=shuffle_secret,
            session_id=session.id,
            excluded_types=frozenset(session.excluded_types),
            prior_seen_ids=prior_seen_ids,
        )
    )
    estimated_level = CefrLevel(DomainCefrLevel.from_elo(session.current_estimated_elo).label)
    return PlacementSessionResponse(
        id=session.id,
        user_id=session.user_id,
        questions_completed=session.questions_completed,
        total_questions=session.total_questions,
        current_estimated_elo=session.current_estimated_elo,
        current_target_difficulty=session.current_target_difficulty,
        estimated_cefr_level=estimated_level,
        is_finished=session.is_finished,
        answers_history=history,
        next_exercise=next_exercise,
        started_at=session.started_at,
        completed_at=session.completed_at,
    )


def _reconstruct_placement_state(
    session: PlacementRow,
    history: Sequence[PlacementAnswerRecord],
) -> PlacementTestState:
    domain_answers: list[PlacementTestAnswer] = []
    for idx, rec in enumerate(history):
        raw_target = (
            session.answers_history[idx].get("target_difficulty")
            if idx < len(session.answers_history)
            else None
        )
        target_difficulty = (
            raw_target
            if isinstance(raw_target, int) and not isinstance(raw_target, bool)
            else session.current_target_difficulty
        )
        domain_answers.append(
            PlacementTestAnswer(
                question_number=idx + 1,
                target_difficulty=target_difficulty,
                is_correct=rec.is_correct,
                resulting_elo=rec.estimated_elo_after,
            )
        )
    return PlacementTestState(
        questions_completed=session.questions_completed,
        current_target_difficulty=session.current_target_difficulty,
        current_estimated_elo=session.current_estimated_elo,
        answers_history=tuple(domain_answers),
        is_finished=session.is_finished,
        estimated_level=DomainCefrLevel.from_elo(session.current_estimated_elo),
    )


_PLACEMENT_RETAKE_COOLDOWN: Final[timedelta] = timedelta(hours=24)
_SEED_MASTERY_ONE_BELOW: Final[float] = 0.70
_SEED_MASTERY_TWO_PLUS_BELOW: Final[float] = 0.85


async def _seed_grammar_mastery_for_cefr(
    conn: DbConnection,
    *,
    user_id: UUID,
    cefr_level: DomainCefrLevel,
) -> None:
    if cefr_level.difficulty_tier <= 0:
        return
    nodes = await lesson_repo.list_knowledge_nodes(conn)
    mastery_by_node_id: dict[UUID, float] = {}
    for node in nodes:
        node_level = DomainCefrLevel(node.cefr_level.lower())
        gap = cefr_level.difficulty_tier - node_level.difficulty_tier
        if gap == 1:
            mastery_by_node_id[node.id] = _SEED_MASTERY_ONE_BELOW
        elif gap >= 2:
            mastery_by_node_id[node.id] = _SEED_MASTERY_TWO_PLUS_BELOW
    if mastery_by_node_id:
        await lesson_repo.seed_user_knowledge_mastery_floor(
            conn,
            user_id=user_id,
            mastery_by_node_id=mastery_by_node_id,
        )


async def start_placement_test(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: StartPlacementRequest | None,
    mutation_key: UUID,
) -> PlacementSessionResponse:
    body = request_body if request_body is not None else StartPlacementRequest()

    async def _execute() -> PlacementSessionResponse:
        now = datetime.now(UTC)
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        if await lesson_repo.has_recent_completed_placement(
            conn,
            user_id=user.id,
            since=now - _PLACEMENT_RETAKE_COOLDOWN,
        ):
            raise CatalogException("PLACEMENT_ALREADY_FINISHED")
        engine = PlacementTestEngine(total_questions=body.total_questions)
        initial_state = engine.start_test()
        exercises = await lesson_repo.list_playable_exercises(conn)
        session = await lesson_repo.create_placement_session(
            conn,
            user_id=principal.user_id,
            total_questions=body.total_questions,
            initial_elo=initial_state.current_estimated_elo,
            initial_target_difficulty=initial_state.current_target_difficulty,
        )
        prior_seen_ids = frozenset(
            await lesson_repo.get_recent_user_exercise_recency(
                conn,
                user_id=principal.user_id,
                before=session.started_at,
            )
        )
        return _build_placement_response(
            session,
            exercises,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
            prior_seen_ids=prior_seen_ids,
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:placement:start",
        key=mutation_key,
        operation="startPlacementTest",
        payload=body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(PlacementSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def get_placement_state(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    session_id: UUID,
) -> PlacementSessionResponse:
    session = await lesson_repo.get_placement_session(
        conn,
        user_id=principal.user_id,
        session_id=session_id,
    )
    if session is None:
        raise CatalogException("PLACEMENT_NOT_FOUND")
    exercises = await lesson_repo.list_playable_exercises(conn)
    prior_seen_ids = frozenset(
        await lesson_repo.get_recent_user_exercise_recency(
            conn,
            user_id=principal.user_id,
            before=session.started_at,
        )
    )
    return _build_placement_response(
        session,
        exercises,
        shuffle_secret=settings.jwt_secret_key.get_secret_value(),
        prior_seen_ids=prior_seen_ids,
    )


def _evaluate_placement_answer(
    exercise: ExerciseRow,
    user_answer: str,
) -> bool:
    matcher = DamerauLevenshteinMatcher()
    if exercise.selection_mode == "multiple":
        correct_items = [p.strip() for p in exercise.correct_answer.split(",") if p.strip()]
        user_items = [p.strip() for p in user_answer.split(",") if p.strip()]
        return matcher.match_multi_select(
            user_answers=user_items,
            correct_answers=correct_items,
        ).is_correct
    allow_typos = exercise.exercise_type not in {"multiple_choice", "matching_pairs"}
    return matcher.match(
        user_answer=user_answer,
        correct_answer=exercise.correct_answer,
        acceptable_answers=exercise.acceptable_answers,
        required_morpheme_suffix=exercise.required_morpheme_suffix,
        allow_typos=allow_typos,
    ).is_correct


async def submit_placement_answer(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    session_id: UUID,
    request_body: PlacementAnswerRequest,
    mutation_key: UUID,
) -> PlacementSessionResponse:
    async def _execute() -> PlacementSessionResponse:
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        session = await lesson_repo.get_placement_session(
            conn,
            user_id=principal.user_id,
            session_id=session_id,
            for_update=True,
        )
        if session is None:
            raise CatalogException("PLACEMENT_NOT_FOUND")
        if session.is_finished:
            raise CatalogException("PLACEMENT_ALREADY_FINISHED")

        all_exercises = await lesson_repo.list_playable_exercises(conn)
        exercises_by_id = {ex.id: ex for ex in all_exercises}
        exercise = exercises_by_id.get(request_body.exercise_id)
        if exercise is None:
            raise CatalogException(
                "VALIDATION_ERROR",
                details=(ErrorDetailItem(field="exercise_id", issue="exercise not found"),),
            )

        existing_history = [_parse_answer_record(item) for item in session.answers_history]
        answered_ids = {rec.exercise_id for rec in existing_history}
        if request_body.exercise_id in answered_ids and len(answered_ids) < len(all_exercises):
            raise CatalogException(
                "VALIDATION_ERROR",
                details=(ErrorDetailItem(field="exercise_id", issue="exercise already answered"),),
            )
        prior_seen_ids = frozenset(
            await lesson_repo.get_recent_user_exercise_recency(
                conn,
                user_id=principal.user_id,
                before=session.started_at,
            )
        )
        expected_next = select_next_exercise(
            all_exercises,
            target_difficulty=session.current_target_difficulty,
            answered_ids=answered_ids,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
            session_id=session.id,
            excluded_types=frozenset(session.excluded_types),
            prior_seen_ids=prior_seen_ids,
        )
        if expected_next is None or expected_next.id != request_body.exercise_id:
            raise CatalogException(
                "VALIDATION_ERROR",
                details=(
                    ErrorDetailItem(
                        field="exercise_id",
                        issue="unexpected exercise for current placement step",
                    ),
                ),
            )

        is_correct = _evaluate_placement_answer(exercise, request_body.user_answer)

        engine = PlacementTestEngine(total_questions=session.total_questions)
        current_state = _reconstruct_placement_state(session, existing_history)
        next_state = engine.process_answer(
            current_state=current_state,
            is_correct=is_correct,
        )

        new_record: dict[str, object] = {
            "exercise_id": str(exercise.id),
            "target_difficulty": session.current_target_difficulty,
            "is_correct": is_correct,
            "response_time_seconds": request_body.response_time_seconds,
            "estimated_elo_after": next_state.current_estimated_elo,
        }
        updated_history: list[Mapping[str, object]] = [*session.answers_history, new_record]
        completed_at = datetime.now(UTC) if next_state.is_finished else None
        saved_session = await lesson_repo.update_placement_session(
            conn,
            user_id=principal.user_id,
            session_id=session_id,
            questions_completed=next_state.questions_completed,
            current_estimated_elo=next_state.current_estimated_elo,
            current_target_difficulty=next_state.current_target_difficulty,
            answers_history=updated_history,
            is_finished=next_state.is_finished,
            completed_at=completed_at,
        )
        if saved_session is None:
            raise CatalogException("PLACEMENT_NOT_FOUND")

        if next_state.is_finished:
            updated_user = engine.apply_test_result_to_user(
                user=user_row_to_domain(user),
                state=next_state,
            )
            await user_repo.update_user_elo_and_calibration(
                conn,
                user_id=user.id,
                elo_rating=updated_user.elo_rating,
                current_level=updated_user.current_level.label,
                calibration_exercises_completed=updated_user.calibration_exercises_completed,
            )
            await _seed_grammar_mastery_for_cefr(
                conn,
                user_id=user.id,
                cefr_level=updated_user.current_level,
            )

        return _build_placement_response(
            saved_session,
            all_exercises,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
            prior_seen_ids=prior_seen_ids,
        )

    payload: dict[str, object] = {
        "session_id": str(session_id),
        **request_body.model_dump(mode="json"),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:placement:answer:{session_id}",
        key=mutation_key,
        operation="submitPlacementAnswer",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(PlacementSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def skip_placement_exercise_type(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    session_id: UUID,
    request_body: PlacementSkipTypeRequest,
    mutation_key: UUID,
) -> PlacementSessionResponse:
    async def _execute() -> PlacementSessionResponse:
        session = await lesson_repo.get_placement_session(
            conn,
            user_id=principal.user_id,
            session_id=session_id,
            for_update=True,
        )
        if session is None:
            raise CatalogException("PLACEMENT_NOT_FOUND")
        if session.is_finished:
            raise CatalogException("PLACEMENT_ALREADY_FINISHED")

        all_exercises = await lesson_repo.list_playable_exercises(conn)
        existing_history = [_parse_answer_record(item) for item in session.answers_history]
        answered_ids = {rec.exercise_id for rec in existing_history}
        prior_seen_ids = frozenset(
            await lesson_repo.get_recent_user_exercise_recency(
                conn,
                user_id=principal.user_id,
                before=session.started_at,
            )
        )
        expected_next = select_next_exercise(
            all_exercises,
            target_difficulty=session.current_target_difficulty,
            answered_ids=answered_ids,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
            session_id=session.id,
            excluded_types=frozenset(session.excluded_types),
            prior_seen_ids=prior_seen_ids,
        )
        if (
            expected_next is None
            or expected_next.exercise_type.value != request_body.exercise_type
        ):
            raise CatalogException(
                "VALIDATION_ERROR",
                details=(
                    ErrorDetailItem(
                        field="exercise_type",
                        issue="current exercise type does not match",
                    ),
                ),
            )

        next_excluded = list(dict.fromkeys([*session.excluded_types, request_body.exercise_type]))
        saved_session = await lesson_repo.update_placement_excluded_types(
            conn,
            user_id=principal.user_id,
            session_id=session_id,
            excluded_types=next_excluded,
        )
        if saved_session is None:
            raise CatalogException("PLACEMENT_NOT_FOUND")
        return _build_placement_response(
            saved_session,
            all_exercises,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
            prior_seen_ids=prior_seen_ids,
        )

    payload: dict[str, object] = {
        "session_id": str(session_id),
        **request_body.model_dump(mode="json"),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:placement:skip_type:{session_id}",
        key=mutation_key,
        operation="skipPlacementExerciseType",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(PlacementSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value
