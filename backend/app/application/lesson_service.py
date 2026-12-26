import hashlib
import json
from collections.abc import Mapping, Sequence
from datetime import UTC, datetime
from typing import Final, cast
from uuid import UUID

from app.application import (
    build_exercise_summary,
    encode_model,
    exercise_row_to_domain,
    model_decoder,
    user_row_to_domain,
    vocab_row_to_domain,
)
from app.application.context import Principal
from app.application.economy_service import (
    add_xp_to_user_league,
    advance_quests_progress,
    record_daily_activity_and_streak,
)
from app.config import Settings
from app.domain.elo import EloIrtCalculator
from app.domain.fsm import (
    LessonCompletedState,
    LessonCorrectAnswerEffect,
    LessonFeedbackBadState,
    LessonFeedbackGoodState,
    LessonGameOverState,
    LessonInProgressState,
    LessonLoadingState,
    LessonNextExerciseEvent,
    LessonRefillHeartsEvent,
    LessonSilentAudioRetryEffect,
    LessonStateMachine,
    LessonSubmitAnswerEvent,
    LessonSubmitPronunciationEvent,
    LessonWrongAnswerEffect,
)
from app.domain.fsm import LessonState as DomainLessonState
from app.domain.gamification import HeartRegenEngine, ShopEconomyEngine
from app.domain.lesson_optimizer import FlowChannelLessonBuilder, GrammarKnowledgeGraph
from app.domain.models import (
    ExerciseDomainModel,
    PronunciationEvaluationResult,
)
from app.domain.models import QuestActionType as DomainQuestActionType
from app.domain.rounding import clamp_float, clamp_int
from app.domain.string_metrics import DamerauLevenshteinMatcher, StringMatchResult
from app.errors import CatalogException, ErrorDetailItem
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import (
    economy_repo,
    lesson_repo,
    reading_repo,
    user_repo,
    vocab_repo,
)
from app.infrastructure.db.repositories.lesson_repo import (
    ExerciseRow,
    KnowledgeNodeRow,
    LessonSessionRow,
)
from app.infrastructure.db.repositories.user_repo import UserRow
from app.schemas.common import CefrLevel, LessonState
from app.schemas.lesson import (
    GenerateLessonRequest,
    GrammarEdgeItem,
    GrammarGraphResponse,
    GrammarNodeItem,
    LessonAnswerRequest,
    LessonEvaluationResponse,
    LessonPronunciationRequest,
    LessonSessionResponse,
    LessonSkipTypeRequest,
)

_LESSON_REWARD_GEMS: Final[int] = 25


class _RestorableLessonStateMachine(LessonStateMachine):
    def restore(
        self,
        *,
        row: LessonSessionRow,
        now: datetime,
        effective_hearts: int,
    ) -> None:
        self._total_xp_earned = row.xp_earned
        self._correct_count = row.correct_count
        self._combo_streak = row.combo_streak
        self._remaining_hearts = effective_hearts
        self._state = self._build_domain_state(row, now, effective_hearts)

    def _build_domain_state(
        self,
        row: LessonSessionRow,
        now: datetime,
        effective_hearts: int,
    ) -> DomainLessonState:
        if row.state == "loading":
            return LessonLoadingState()
        if row.state == "game_over":
            return LessonGameOverState(
                frozen_exercise_index=row.current_index,
                freeze_expires_at_utc=row.freeze_expires_at or now,
            )
        if row.state == "completed":
            return LessonCompletedState(
                total_xp_earned=row.xp_earned,
                total_exercises=len(self.exercises),
                correct_answers=row.correct_count,
                accuracy_ratio=row.accuracy_ratio,
                duration_ms=0,
            )
        idx = min(row.current_index, max(0, len(self.exercises) - 1))
        current_ex = self.exercises[idx]
        if row.state == "feedback_good":
            return LessonFeedbackGoodState(
                current_index=idx,
                current_exercise=current_ex,
                earned_xp=0,
                combo_streak=row.combo_streak,
            )
        if row.state == "feedback_bad":
            return LessonFeedbackBadState(
                current_index=idx,
                current_exercise=current_ex,
                remaining_hearts=effective_hearts,
                correct_answer=current_ex.correct_answer,
            )
        return LessonInProgressState(
            current_index=idx,
            current_exercise=current_ex,
            combo_streak=row.combo_streak,
            remaining_hearts=effective_hearts,
            has_used_silence_forgiveness=row.has_used_silence_forgiveness,
        )


def _domain_state_to_db(state: DomainLessonState) -> str:
    if isinstance(state, LessonLoadingState):
        return "loading"
    if isinstance(state, LessonInProgressState):
        return "in_progress"
    if isinstance(state, LessonFeedbackGoodState):
        return "feedback_good"
    if isinstance(state, LessonFeedbackBadState):
        return "feedback_bad"
    if isinstance(state, LessonGameOverState):
        return "game_over"
    if isinstance(state, LessonCompletedState):
        return "completed"
    return "in_progress"


def _build_lesson_response(
    session: LessonSessionRow,
    exercises: Sequence[ExerciseRow],
    *,
    shuffle_secret: str,
) -> LessonSessionResponse:
    return LessonSessionResponse(
        id=session.id,
        user_id=session.user_id,
        state=LessonState(session.state),
        current_index=session.current_index,
        remaining_hearts=session.remaining_hearts,
        combo_streak=session.combo_streak,
        correct_count=session.correct_count,
        has_used_silence_forgiveness=session.has_used_silence_forgiveness,
        freeze_expires_at=session.freeze_expires_at,
        accuracy_ratio=session.accuracy_ratio,
        xp_earned=session.xp_earned,
        hearts_lost=session.hearts_lost,
        exercises=[
            build_exercise_summary(
                ex,
                shuffle_secret=shuffle_secret,
                session_id=session.id,
            )
            for ex in exercises
        ],
        started_at=session.started_at,
        completed_at=session.completed_at,
    )


async def _load_grammar_context(
    conn: DbConnection,
    user_id: UUID,
) -> tuple[
    tuple[KnowledgeNodeRow, ...],
    GrammarKnowledgeGraph,
    dict[str, float],
    list[GrammarEdgeItem],
]:
    nodes, prereqs, mastery_by_id = await lesson_repo.load_grammar_graph_rows(conn, user_id)

    code_by_id = {node.id: node.code for node in nodes}
    graph = GrammarKnowledgeGraph()
    for node in nodes:
        graph.add_topic(node.code)

    edges: list[GrammarEdgeItem] = []
    for edge in prereqs:
        prereq_code = code_by_id.get(edge.prerequisite_id)
        target_code = code_by_id.get(edge.node_id)
        if prereq_code is not None and target_code is not None:
            graph.add_topic(target_code, prerequisites=[prereq_code])
            edges.append(
                GrammarEdgeItem(
                    prerequisite_code=prereq_code,
                    target_code=target_code,
                ),
            )

    mastery_by_code = {node.code: mastery_by_id.get(node.id, 0.0) for node in nodes}
    return nodes, graph, mastery_by_code, edges


def _build_grammar_node_item(
    node: KnowledgeNodeRow,
    graph: GrammarKnowledgeGraph,
    mastery_by_code: dict[str, float],
) -> GrammarNodeItem:
    return GrammarNodeItem(
        id=node.id,
        code=node.code,
        title=node.title,
        cefr_level=CefrLevel(node.cefr_level),
        mastery=mastery_by_code.get(node.code, 0.0),
        prerequisite_codes=graph.get_immediate_prerequisites(node.code),
        weak_prerequisite_codes=graph.find_weak_prerequisites(node.code, mastery_by_code),
    )


async def get_grammar_graph(
    conn: DbConnection,
    *,
    principal: Principal,
) -> GrammarGraphResponse:
    nodes, graph, mastery_by_code, edges = await _load_grammar_context(conn, principal.user_id)
    return GrammarGraphResponse(
        nodes=[_build_grammar_node_item(node, graph, mastery_by_code) for node in nodes],
        edges=edges,
    )


async def _maybe_regen_hearts_before_lesson(
    conn: DbConnection,
    *,
    user: UserRow,
    now: datetime,
) -> UserRow:
    engine = HeartRegenEngine()
    if user.subscription_tier == "premium" or user.hearts >= engine.max_hearts:
        return user
    regen = engine.evaluate_heart_regeneration(user_row_to_domain(user), now)
    if regen.hearts != user.hearts or regen.last_heart_regen_time_utc != user.last_heart_regen_at:
        return await user_repo.update_user_hearts(
            conn,
            user_id=user.id,
            hearts=regen.hearts,
            last_heart_regen_at=regen.last_heart_regen_time_utc,
        )
    return user


async def _resolve_effective_focus_interest(
    conn: DbConnection,
    body: GenerateLessonRequest,
) -> str | None:
    if body.preset_id is None:
        return body.focus_interest
    preset = await reading_repo.get_session_preset(conn, body.preset_id)
    if preset is None:
        raise CatalogException("PRESET_NOT_FOUND")
    if body.focus_interest is not None:
        return body.focus_interest
    return preset.interest_codes[0] if preset.interest_codes else None


def _select_lesson_exercises(
    *,
    user: UserRow,
    interests: Sequence[str],
    eligible_rows: Sequence[ExerciseRow],
    targeted_rows: Sequence[ExerciseRow],
    due_vocab_rows: Sequence[vocab_repo.VocabRow],
    corridor_margin: int,
    focus_interest: str | None,
    seed: int,
    recent_recency: Mapping[UUID, int],
) -> list[ExerciseRow]:
    lesson_size = FlowChannelLessonBuilder.k_lesson_exercise_count
    builder = FlowChannelLessonBuilder()
    domain_user = user_row_to_domain(user, interests)
    due_vocab = [vocab_row_to_domain(row) for row in due_vocab_rows]
    recent_ages = {str(ex_id): age for ex_id, age in recent_recency.items()}
    by_id: dict[str, ExerciseRow] = {str(row.id): row for row in eligible_rows}
    by_id.update({str(row.id): row for row in targeted_rows})

    if targeted_rows:
        if len(targeted_rows) >= lesson_size:
            picked = builder.build_lesson(
                user=domain_user,
                candidate_pool=[exercise_row_to_domain(row) for row in targeted_rows],
                due_vocab=due_vocab,
                corridor_margin=corridor_margin,
                focus_interest=focus_interest,
                seed=seed,
                recent_exercise_ages=recent_ages,
            )
            return [by_id[ex.id] for ex in picked]

        ordered_targeted = sorted(
            targeted_rows,
            key=lambda row: (
                1 if row.id in recent_recency else 0,
                -recent_recency.get(row.id, 999),
                abs(row.difficulty_elo - user.elo_rating),
                row.id,
            ),
        )
        targeted_ids = {row.id for row in ordered_targeted}
        needed = lesson_size - len(ordered_targeted)
        remaining_pool = [
            exercise_row_to_domain(row)
            for row in eligible_rows
            if row.id not in targeted_ids
        ]
        topup = builder.build_lesson(
            user=domain_user,
            candidate_pool=remaining_pool,
            due_vocab=due_vocab,
            corridor_margin=corridor_margin,
            focus_interest=focus_interest,
            seed=seed,
            recent_exercise_ages=recent_ages,
        )
        return [*ordered_targeted, *[by_id[ex.id] for ex in topup[:needed]]]

    selected = builder.build_lesson(
        user=domain_user,
        candidate_pool=[exercise_row_to_domain(row) for row in eligible_rows],
        due_vocab=due_vocab,
        corridor_margin=corridor_margin,
        focus_interest=focus_interest,
        seed=seed,
        recent_exercise_ages=recent_ages,
    )
    return [by_id[ex.id] for ex in selected]


async def generate_lesson(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: GenerateLessonRequest | None,
    mutation_key: UUID,
) -> LessonSessionResponse:
    body = request_body if request_body is not None else GenerateLessonRequest()

    async def _execute() -> LessonSessionResponse:
        now = datetime.now(UTC)
        locked_user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if locked_user is None:
            raise CatalogException("USER_NOT_FOUND")
        user = await _maybe_regen_hearts_before_lesson(conn, user=locked_user, now=now)
        if user.subscription_tier != "premium" and user.hearts <= 0:
            raise CatalogException("LESSON_HEARTS_EXHAUSTED")

        targeted_rows: list[ExerciseRow] = []
        if body.grammar_topic_code is not None:
            grammar_node = await lesson_repo.find_knowledge_node_by_code(
                conn,
                body.grammar_topic_code,
            )
            if grammar_node is None:
                raise CatalogException("GRAMMAR_TOPIC_NOT_FOUND")
            targeted_rows = list(
                await lesson_repo.list_playable_exercises_for_grammar_node(
                    conn,
                    grammar_node.id,
                )
            )

        effective_focus = await _resolve_effective_focus_interest(conn, body)
        interests = await user_repo.get_user_interests(conn, user.id)
        eligible_rows = list(await lesson_repo.list_playable_exercises(conn))
        total_available = len({row.id for row in eligible_rows} | {row.id for row in targeted_rows})
        if total_available < FlowChannelLessonBuilder.k_lesson_exercise_count:
            raise CatalogException("LESSON_INSUFFICIENT_EXERCISES")

        due_rows, _ = await vocab_repo.list_vocab_items(
            conn,
            user_id=user.id,
            due_only=True,
            limit=200,
            offset=0,
        )
        recent_recency = await lesson_repo.get_recent_user_exercise_recency(
            conn,
            user_id=user.id,
        )
        selected_rows = _select_lesson_exercises(
            user=user,
            interests=interests,
            eligible_rows=eligible_rows,
            targeted_rows=targeted_rows,
            due_vocab_rows=due_rows,
            corridor_margin=body.corridor_margin,
            focus_interest=effective_focus,
            seed=int(mutation_key.int & 0xFFFFFFFFFFFFFFFF),
            recent_recency=recent_recency,
        )
        if len(selected_rows) < FlowChannelLessonBuilder.k_lesson_exercise_count:
            raise CatalogException("LESSON_INSUFFICIENT_EXERCISES")

        initial_hearts = 5 if user.subscription_tier == "premium" else user.hearts
        session = await lesson_repo.create_lesson_session(
            conn,
            user_id=user.id,
            exercise_ids=[row.id for row in selected_rows],
            remaining_hearts=initial_hearts,
            state="in_progress",
            keep_active=2,
        )
        return _build_lesson_response(
            session,
            selected_rows,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:lesson:generate",
        key=mutation_key,
        operation="generateLesson",
        payload=body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(LessonSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def get_lesson_session(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    lesson_id: UUID,
) -> LessonSessionResponse:
    bundle = await lesson_repo.load_lesson_bundle(
        conn,
        user_id=principal.user_id,
        lesson_id=lesson_id,
    )
    if bundle is None:
        raise CatalogException("LESSON_NOT_FOUND")
    session, exercises = bundle
    return _build_lesson_response(
        session,
        exercises,
        shuffle_secret=settings.jwt_secret_key.get_secret_value(),
    )


async def _load_locked_lesson_and_user(
    conn: DbConnection,
    *,
    user_id: UUID,
    lesson_id: UUID,
) -> tuple[UserRow, LessonSessionRow, tuple[ExerciseRow, ...]]:
    user = await user_repo.find_user(conn, user_id=user_id, for_update=True)
    if user is None:
        raise CatalogException("USER_NOT_FOUND")
    bundle = await lesson_repo.load_lesson_bundle(
        conn,
        user_id=user_id,
        lesson_id=lesson_id,
        for_update=True,
    )
    if bundle is None:
        raise CatalogException("LESSON_NOT_FOUND")
    session, exercises = bundle
    return user, session, exercises


def _restore_fsm(
    *,
    user: UserRow,
    session: LessonSessionRow,
    exercises: Sequence[ExerciseRow],
    now: datetime,
) -> _RestorableLessonStateMachine:
    domain_exercises: list[ExerciseDomainModel] = [exercise_row_to_domain(row) for row in exercises]
    effective_hearts = 5 if user.subscription_tier == "premium" else user.hearts
    fsm = _RestorableLessonStateMachine(
        exercises=domain_exercises,
        initial_hearts=5 if user.subscription_tier == "premium" else max(1, effective_hearts),
        is_premium=user.subscription_tier == "premium",
        start_time_utc=session.started_at,
    )
    fsm.restore(row=session, now=now, effective_hearts=effective_hearts)
    return fsm


async def _apply_elo_and_hearts(
    conn: DbConnection,
    *,
    user: UserRow,
    exercise_difficulty: int,
    is_correct: bool,
    now: datetime,
) -> tuple[int, int]:
    user_domain = user_row_to_domain(user)
    elo_updated = EloIrtCalculator().update_user_after_exercise(
        user=user_domain,
        exercise_difficulty=exercise_difficulty,
        is_correct=is_correct,
    )
    elo_delta = elo_updated.elo_rating - user.elo_rating
    await user_repo.update_user_elo_and_calibration(
        conn,
        user_id=user.id,
        elo_rating=elo_updated.elo_rating,
        current_level=elo_updated.current_level.label,
        calibration_exercises_completed=elo_updated.calibration_exercises_completed,
    )
    hearts_lost_delta = 0
    if not is_correct and not user_domain.is_premium:
        hearts_user = HeartRegenEngine().consume_heart(user_domain, now)
        hearts_lost_delta = max(0, user.hearts - hearts_user.hearts)
        await user_repo.update_user_hearts(
            conn,
            user_id=user.id,
            hearts=hearts_user.hearts,
            last_heart_regen_at=hearts_user.last_heart_regen_time_utc,
        )
    return elo_delta, hearts_lost_delta


def _parse_multi_select_user_answers(raw: str) -> list[str]:
    stripped = raw.strip()
    if stripped.startswith("["):
        try:
            decoded: object = json.loads(stripped)
            if isinstance(decoded, list):
                items = cast(list[object], decoded)
                return [str(item).strip() for item in items if str(item).strip()]
        except ValueError:
            pass
    return [part.strip() for part in stripped.split(",") if part.strip()]


def _exercise_allows_typos(exercise: ExerciseRow) -> bool:
    is_closed_set = exercise.exercise_type in {"multiple_choice", "matching_pairs"} or (
        exercise.exercise_type == "fill_blank" and bool(exercise.options or exercise.distractors)
    )
    return not is_closed_set


def evaluate_exercise_answer(
    exercise: ExerciseRow,
    user_answer: str,
) -> tuple[StringMatchResult, str]:
    matcher = DamerauLevenshteinMatcher()
    if exercise.selection_mode == "multiple":
        correct_items = [p.strip() for p in exercise.correct_answer.split(",") if p.strip()]
        result = matcher.match_multi_select(
            user_answers=_parse_multi_select_user_answers(user_answer),
            correct_answers=correct_items,
        )
        fsm_answer = exercise.correct_answer if result.is_correct else ""
        return result, fsm_answer
    result = matcher.match(
        user_answer=user_answer,
        correct_answer=exercise.correct_answer,
        acceptable_answers=exercise.acceptable_answers,
        required_morpheme_suffix=exercise.required_morpheme_suffix,
        allow_typos=_exercise_allows_typos(exercise),
    )
    return result, user_answer


async def submit_lesson_answer(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    lesson_id: UUID,
    request_body: LessonAnswerRequest,
    mutation_key: UUID,
) -> LessonEvaluationResponse:
    async def _execute() -> LessonEvaluationResponse:
        now = datetime.now(UTC)
        user, session, exercises = await _load_locked_lesson_and_user(
            conn,
            user_id=principal.user_id,
            lesson_id=lesson_id,
        )
        if session.state != "in_progress" or session.current_index >= len(exercises):
            raise CatalogException("LESSON_INVALID_STATE_TRANSITION")
        user = await _maybe_regen_hearts_before_lesson(conn, user=user, now=now)
        if user.subscription_tier != "premium" and user.hearts <= 0:
            raise CatalogException("LESSON_HEARTS_EXHAUSTED")

        current_ex = exercises[session.current_index]
        match_result, fsm_answer = evaluate_exercise_answer(current_ex, request_body.user_answer)
        fsm = _restore_fsm(user=user, session=session, exercises=exercises, now=now)
        step = fsm.handle_event(
            LessonSubmitAnswerEvent(
                answer=fsm_answer,
                response_seconds=request_body.response_time_seconds,
                allow_typos=_exercise_allows_typos(current_ex),
            ),
            now,
        )

        elo_delta, hearts_lost_delta = await _apply_elo_and_hearts(
            conn,
            user=user,
            exercise_difficulty=current_ex.difficulty_elo,
            is_correct=match_result.is_correct,
            now=now,
        )
        xp_awarded = next(
            (
                eff.xp_earned
                for eff in step.side_effects
                if isinstance(eff, LessonCorrectAnswerEffect)
            ),
            0,
        )
        next_perfect_count = session.perfect_count + (
            1 if (match_result.is_correct and not match_result.has_minor_typos) else 0
        )
        accuracy = clamp_float(fsm.correct_count / (session.current_index + 1), 0.0, 1.0)
        saved = await lesson_repo.update_lesson_session(
            conn,
            user_id=user.id,
            lesson_id=session.id,
            state=_domain_state_to_db(step.state),
            current_index=session.current_index,
            remaining_hearts=fsm.remaining_hearts,
            combo_streak=fsm.combo_streak,
            correct_count=fsm.correct_count,
            has_used_silence_forgiveness=session.has_used_silence_forgiveness,
            freeze_expires_at=session.freeze_expires_at,
            accuracy_ratio=accuracy,
            xp_earned=fsm.total_xp_earned,
            hearts_lost=session.hearts_lost + hearts_lost_delta,
            completed_at=session.completed_at,
            perfect_count=next_perfect_count,
            speaking_correct_count=session.speaking_correct_count,
        )
        if saved is None:
            raise CatalogException("LESSON_NOT_FOUND")

        if match_result.is_correct and match_result.has_minor_typos:
            feedback = f"Correct with minor typo: {match_result.matched_answer}"
            message_key = "lesson.feedback.correct_typo"
            matched_answer: str | None = match_result.matched_answer
        elif match_result.is_correct:
            feedback = "Correct!"
            message_key = "lesson.feedback.correct"
            matched_answer = match_result.matched_answer
        else:
            feedback = f"Expected: {current_ex.correct_answer}"
            message_key = "lesson.feedback.incorrect"
            matched_answer = None

        return LessonEvaluationResponse(
            is_correct=match_result.is_correct,
            is_typo_accepted=match_result.has_minor_typos,
            feedback=feedback,
            message_key=message_key,
            expected_answer=current_ex.correct_answer,
            matched_answer=matched_answer,
            explanation=(
                current_ex.explanation.strip()
                if current_ex.explanation and current_ex.explanation.strip()
                else None
            ),
            xp_awarded=xp_awarded,
            elo_delta=elo_delta,
            session=_build_lesson_response(
                saved,
                exercises,
                shuffle_secret=settings.jwt_secret_key.get_secret_value(),
            ),
        )

    payload: dict[str, object] = {
        "lesson_id": str(lesson_id),
        **request_body.model_dump(mode="json"),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:lesson:answer:{lesson_id}",
        key=mutation_key,
        operation="submitLessonAnswer",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(LessonEvaluationResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


def resolve_pronunciation_score(
    request_body: LessonPronunciationRequest,
    exercise: ExerciseRow,
) -> int:
    if request_body.is_silent_or_noise:
        return 0
    transcript = (request_body.transcript or "").strip()
    if not transcript:
        raise CatalogException(
            "VALIDATION_ERROR",
            details=(
                ErrorDetailItem(
                    field="transcript",
                    issue="transcript is required when audio is not silent",
                ),
            ),
        )
    transcript_match = DamerauLevenshteinMatcher().match(
        user_answer=transcript,
        correct_answer=exercise.correct_answer,
        acceptable_answers=exercise.acceptable_answers,
    )
    if transcript_match.is_correct:
        bound_score = transcript_match.accuracy_percentage
    else:
        bound_score = clamp_int(
            55 - max(0, transcript_match.edit_distance - 2) * 15,
            0,
            55,
        )
    return min(request_body.accuracy_score, bound_score)


async def submit_lesson_pronunciation(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    lesson_id: UUID,
    request_body: LessonPronunciationRequest,
    mutation_key: UUID,
) -> LessonEvaluationResponse:
    async def _execute() -> LessonEvaluationResponse:
        now = datetime.now(UTC)
        user, session, exercises = await _load_locked_lesson_and_user(
            conn,
            user_id=principal.user_id,
            lesson_id=lesson_id,
        )
        if session.state != "in_progress" or session.current_index >= len(exercises):
            raise CatalogException("LESSON_INVALID_STATE_TRANSITION")
        user = await _maybe_regen_hearts_before_lesson(conn, user=user, now=now)
        if user.subscription_tier != "premium" and user.hearts <= 0:
            raise CatalogException("LESSON_HEARTS_EXHAUSTED")

        current_ex = exercises[session.current_index]
        if current_ex.exercise_type != "speaking":
            raise CatalogException("LESSON_EXERCISE_TYPE_MISMATCH")

        effective_score = resolve_pronunciation_score(request_body, current_ex)

        pron = PronunciationEvaluationResult.evaluate(
            accuracy_score=effective_score,
            mispronounced_phonemes=request_body.mispronounced_phonemes,
            is_silent_or_noise=request_body.is_silent_or_noise,
        )
        fsm = _restore_fsm(user=user, session=session, exercises=exercises, now=now)
        step = fsm.handle_event(LessonSubmitPronunciationEvent(result=pron), now)

        silent_retry = any(
            isinstance(eff, LessonSilentAudioRetryEffect) for eff in step.side_effects
        )
        xp_awarded = next(
            (
                eff.xp_earned
                for eff in step.side_effects
                if isinstance(eff, LessonCorrectAnswerEffect)
            ),
            0,
        )
        is_wrong = any(isinstance(eff, LessonWrongAnswerEffect) for eff in step.side_effects)
        elo_delta = 0
        hearts_lost_delta = 0
        has_used_forgiveness = session.has_used_silence_forgiveness or silent_retry

        if not silent_retry:
            elo_delta, hearts_lost_delta = await _apply_elo_and_hearts(
                conn,
                user=user,
                exercise_difficulty=current_ex.difficulty_elo,
                is_correct=not is_wrong,
                now=now,
            )

        is_speaking_correct = (not silent_retry) and (not is_wrong)
        next_perfect_count = session.perfect_count + (1 if is_speaking_correct else 0)
        next_speaking_correct = session.speaking_correct_count + (1 if is_speaking_correct else 0)
        accuracy = clamp_float(fsm.correct_count / (session.current_index + 1), 0.0, 1.0)
        saved = await lesson_repo.update_lesson_session(
            conn,
            user_id=user.id,
            lesson_id=session.id,
            state=_domain_state_to_db(step.state),
            current_index=session.current_index,
            remaining_hearts=fsm.remaining_hearts,
            combo_streak=fsm.combo_streak,
            correct_count=fsm.correct_count,
            has_used_silence_forgiveness=has_used_forgiveness,
            freeze_expires_at=session.freeze_expires_at,
            accuracy_ratio=accuracy,
            xp_earned=fsm.total_xp_earned,
            hearts_lost=session.hearts_lost + hearts_lost_delta,
            completed_at=session.completed_at,
            perfect_count=next_perfect_count,
            speaking_correct_count=next_speaking_correct,
        )
        if saved is None:
            raise CatalogException("LESSON_NOT_FOUND")

        if silent_retry:
            feedback = "Audio was silent or noisy; please try speaking again."
            message_key = "lesson.feedback.silent_retry"
            matched_answer: str | None = None
        elif not is_wrong:
            feedback = "Pronunciation accepted."
            message_key = "lesson.feedback.pronunciation_accepted"
            matched_answer = request_body.transcript or current_ex.correct_answer
        else:
            feedback = f"Pronunciation below threshold. Expected: {current_ex.correct_answer}"
            message_key = "lesson.feedback.pronunciation_below_threshold"
            matched_answer = request_body.transcript

        return LessonEvaluationResponse(
            is_correct=is_speaking_correct,
            is_typo_accepted=False,
            feedback=feedback,
            message_key=message_key,
            expected_answer=current_ex.correct_answer,
            matched_answer=matched_answer,
            explanation=(
                current_ex.explanation.strip()
                if current_ex.explanation and current_ex.explanation.strip()
                else None
            ),
            xp_awarded=xp_awarded,
            elo_delta=elo_delta,
            session=_build_lesson_response(
                saved,
                exercises,
                shuffle_secret=settings.jwt_secret_key.get_secret_value(),
            ),
        )

    payload: dict[str, object] = {
        "lesson_id": str(lesson_id),
        **request_body.model_dump(mode="json"),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:lesson:pronunciation:{lesson_id}",
        key=mutation_key,
        operation="submitLessonPronunciation",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(LessonEvaluationResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def _finalize_completed_lesson(
    conn: DbConnection,
    *,
    user: UserRow,
    lesson_id: UUID,
    completed: LessonCompletedState,
    exercises: Sequence[ExerciseRow],
    perfect_count: int,
    speaking_correct_count: int,
    mutation_key: UUID,
    now: datetime,
) -> None:
    has_correct = completed.correct_answers > 0
    reward_gems = _LESSON_REWARD_GEMS if has_correct else 0
    xp_to_award = completed.total_xp_earned if has_correct else 0
    if reward_gems > 0 or xp_to_award > 0:
        await economy_repo.append_ledger_entry(
            conn,
            user_id=user.id,
            idempotency_key=mutation_key,
            operation_type="lesson_reward",
            gems_delta=reward_gems,
            xp_delta=xp_to_award,
            reference_entity_type="lesson_session",
            reference_entity_id=lesson_id,
        )
        await record_daily_activity_and_streak(
            conn,
            user=user,
            xp_earned=xp_to_award,
            mutation_key=mutation_key,
            reference_entity_type="lesson_session",
            reference_entity_id=lesson_id,
            now=now,
        )
        await add_xp_to_user_league(
            conn,
            user_id=user.id,
            xp_earned=xp_to_award,
            now=now,
        )
    action_increments: dict[DomainQuestActionType, int] = {
        DomainQuestActionType.earn_xp: xp_to_award,
        DomainQuestActionType.complete_lessons: 1 if has_correct else 0,
        DomainQuestActionType.perfect_answers: perfect_count,
        DomainQuestActionType.speak_words: speaking_correct_count,
    }
    await advance_quests_progress(
        conn,
        user_id=user.id,
        action_increments=action_increments,
        now=now,
        timezone=user.timezone,
    )
    await lesson_repo.apply_exercise_mastery(
        conn,
        user_id=user.id,
        exercise_ids=[ex.id for ex in exercises],
        accuracy_ratio=completed.accuracy_ratio,
    )


async def advance_lesson_step(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    lesson_id: UUID,
    mutation_key: UUID,
) -> LessonSessionResponse:
    async def _execute() -> LessonSessionResponse:
        now = datetime.now(UTC)
        user, session, exercises = await _load_locked_lesson_and_user(
            conn,
            user_id=principal.user_id,
            lesson_id=lesson_id,
        )
        can_unfreeze = (
            session.state == "game_over"
            and session.freeze_expires_at is not None
            and now > session.freeze_expires_at
        )
        if session.state not in {"feedback_good", "feedback_bad"} and not can_unfreeze:
            raise CatalogException("LESSON_INVALID_STATE_TRANSITION")

        if can_unfreeze and user.subscription_tier != "premium":
            regen = HeartRegenEngine().evaluate_heart_regeneration(user_row_to_domain(user), now)
            thawed_hearts = max(1, regen.hearts)
            if (
                thawed_hearts != user.hearts
                or regen.last_heart_regen_time_utc != user.last_heart_regen_at
            ):
                last_regen = None if thawed_hearts >= 5 else regen.last_heart_regen_time_utc
                user = await user_repo.update_user_hearts(
                    conn,
                    user_id=user.id,
                    hearts=thawed_hearts,
                    last_heart_regen_at=last_regen,
                )

        fsm = _restore_fsm(user=user, session=session, exercises=exercises, now=now)
        step = fsm.handle_event(LessonNextExerciseEvent(), now)
        next_state = step.state

        next_index = session.current_index
        freeze_expires_at: datetime | None = None
        completed_at: datetime | None = session.completed_at
        accuracy = session.accuracy_ratio
        xp_earned = fsm.total_xp_earned

        if isinstance(next_state, LessonInProgressState):
            next_index = next_state.current_index
        elif isinstance(next_state, LessonGameOverState):
            next_index = next_state.frozen_exercise_index
            freeze_expires_at = next_state.freeze_expires_at_utc
        elif isinstance(next_state, LessonCompletedState):
            completed_at = now
            accuracy = next_state.accuracy_ratio
            xp_earned = next_state.total_xp_earned if next_state.correct_answers > 0 else 0

        saved = await lesson_repo.update_lesson_session(
            conn,
            user_id=user.id,
            lesson_id=session.id,
            state=_domain_state_to_db(next_state),
            current_index=next_index,
            remaining_hearts=fsm.remaining_hearts,
            combo_streak=fsm.combo_streak,
            correct_count=fsm.correct_count,
            has_used_silence_forgiveness=False,
            freeze_expires_at=freeze_expires_at,
            accuracy_ratio=accuracy,
            xp_earned=xp_earned,
            hearts_lost=session.hearts_lost,
            completed_at=completed_at,
            perfect_count=session.perfect_count,
            speaking_correct_count=session.speaking_correct_count,
        )
        if saved is None:
            raise CatalogException("LESSON_NOT_FOUND")

        if isinstance(next_state, LessonCompletedState):
            await _finalize_completed_lesson(
                conn,
                user=user,
                lesson_id=session.id,
                completed=next_state,
                exercises=exercises,
                perfect_count=session.perfect_count,
                speaking_correct_count=session.speaking_correct_count,
                mutation_key=mutation_key,
                now=now,
            )
        return _build_lesson_response(
            saved,
            exercises,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:lesson:next:{lesson_id}",
        key=mutation_key,
        operation="advanceLessonStep",
        payload={"lesson_id": str(lesson_id)},
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(LessonSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def refill_lesson_hearts(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    lesson_id: UUID,
    mutation_key: UUID,
) -> LessonSessionResponse:
    async def _execute() -> LessonSessionResponse:
        now = datetime.now(UTC)
        user, session, exercises = await _load_locked_lesson_and_user(
            conn,
            user_id=principal.user_id,
            lesson_id=lesson_id,
        )
        if session.state != "game_over":
            raise CatalogException("LESSON_INVALID_STATE_TRANSITION")
        domain_user = user_row_to_domain(user)
        shop = ShopEconomyEngine()
        if domain_user.is_premium or domain_user.hearts > 0:
            restored_hearts = 5 if domain_user.is_premium else domain_user.hearts
        else:
            if not shop.can_purchase_heart_refill(domain_user):
                raise CatalogException("INSUFFICIENT_GEMS")
            await economy_repo.append_ledger_entry(
                conn,
                user_id=user.id,
                idempotency_key=mutation_key,
                operation_type="shop_heart_refill",
                gems_delta=-shop.k_heart_refill_cost_gems,
                reference_entity_type="lesson_session",
                reference_entity_id=session.id,
            )
            await user_repo.update_user_hearts(
                conn,
                user_id=user.id,
                hearts=5,
                last_heart_regen_at=None,
            )
            restored_hearts = 5
            await lesson_repo.unfreeze_game_over_lessons(conn, user_id=user.id, new_hearts=5)

        fsm = _restore_fsm(user=user, session=session, exercises=exercises, now=now)
        step = fsm.handle_event(LessonRefillHeartsEvent(new_hearts=restored_hearts), now)
        saved = await lesson_repo.update_lesson_session(
            conn,
            user_id=user.id,
            lesson_id=session.id,
            state=_domain_state_to_db(step.state),
            current_index=session.current_index,
            remaining_hearts=restored_hearts,
            combo_streak=0,
            correct_count=fsm.correct_count,
            has_used_silence_forgiveness=False,
            freeze_expires_at=None,
            accuracy_ratio=session.accuracy_ratio,
            xp_earned=fsm.total_xp_earned,
            hearts_lost=session.hearts_lost,
            completed_at=session.completed_at,
            perfect_count=session.perfect_count,
            speaking_correct_count=session.speaking_correct_count,
        )
        if saved is None:
            raise CatalogException("LESSON_NOT_FOUND")
        return _build_lesson_response(
            saved,
            exercises,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:lesson:refill:{lesson_id}",
        key=mutation_key,
        operation="refillLessonHearts",
        payload={"lesson_id": str(lesson_id)},
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(LessonSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def skip_lesson_exercise_type(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    lesson_id: UUID,
    request_body: LessonSkipTypeRequest,
    mutation_key: UUID,
) -> LessonSessionResponse:
    async def _execute() -> LessonSessionResponse:
        user, session, exercises = await _load_locked_lesson_and_user(
            conn,
            user_id=principal.user_id,
            lesson_id=lesson_id,
        )
        if session.state != "in_progress" or session.current_index >= len(exercises):
            raise CatalogException("LESSON_INVALID_STATE_TRANSITION")
        excluded_set = frozenset(request_body.excluded_types)
        current_ex = exercises[session.current_index]
        if current_ex.exercise_type not in excluded_set:
            raise CatalogException(
                "VALIDATION_ERROR",
                details=(
                    ErrorDetailItem(
                        field="excluded_types",
                        issue="current exercise type is not in excluded_types",
                    ),
                ),
            )

        all_playable = await lesson_repo.list_playable_exercises(conn)
        allowed = [ex for ex in all_playable if ex.exercise_type not in excluded_set]
        if not allowed:
            raise CatalogException("LESSON_INSUFFICIENT_EXERCISES")

        slots_to_replace = [
            idx
            for idx in range(session.current_index, len(exercises))
            if exercises[idx].exercise_type in excluded_set
        ]
        used_ids = {
            ex.id for idx, ex in enumerate(exercises) if idx not in slots_to_replace
        }
        recent_recency = await lesson_repo.get_recent_user_exercise_recency(
            conn,
            user_id=user.id,
        )
        updated_exercises = list(exercises)
        replacements: dict[int, UUID] = {}
        offsets = FlowChannelLessonBuilder.k_pacing_offsets
        for slot_idx in slots_to_replace:
            offset = offsets[slot_idx] if slot_idx < len(offsets) else 0
            target_elo = clamp_int(user.elo_rating + offset, 100, 3000)
            candidates = [ex for ex in allowed if ex.id not in used_ids]
            pool = candidates if candidates else allowed
            chosen = min(
                pool,
                key=lambda ex: (
                    1 if ex.id in recent_recency else 0,
                    -recent_recency.get(ex.id, 999),
                    abs(ex.difficulty_elo - target_elo),
                    hashlib.blake2b(
                        f"{lesson_id}:{slot_idx}:{ex.id}".encode(),
                        digest_size=8,
                    ).digest(),
                ),
            )
            replacements[slot_idx] = chosen.id
            updated_exercises[slot_idx] = chosen
            used_ids.add(chosen.id)

        await lesson_repo.replace_lesson_session_items(
            conn,
            lesson_id=lesson_id,
            replacements=replacements,
        )
        saved_session = session
        if session.has_used_silence_forgiveness:
            reset_row = await lesson_repo.reset_lesson_silence_forgiveness(
                conn,
                user_id=user.id,
                lesson_id=lesson_id,
            )
            if reset_row is not None:
                saved_session = reset_row

        return _build_lesson_response(
            saved_session,
            updated_exercises,
            shuffle_secret=settings.jwt_secret_key.get_secret_value(),
        )

    payload: dict[str, object] = {
        "lesson_id": str(lesson_id),
        "excluded_types": sorted(set(request_body.excluded_types)),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:lesson:skip_type:{lesson_id}",
        key=mutation_key,
        operation="skipLessonExerciseType",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(LessonSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value
