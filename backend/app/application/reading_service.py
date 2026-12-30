from collections.abc import Sequence
from datetime import UTC, datetime
from typing import Final, Literal
from uuid import UUID

from app.application import encode_model, model_decoder
from app.application.context import Principal
from app.application.economy_service import (
    add_xp_to_user_league,
    advance_quests_progress,
    record_daily_activity_and_streak,
)
from app.config import Settings
from app.domain.models import CefrLevel as DomainCefrLevel
from app.domain.models import QuestActionType as DomainQuestActionType
from app.domain.models import SessionModeAdvisor, UserSessionMode
from app.domain.rounding import clamp_float
from app.domain.string_metrics import DamerauLevenshteinMatcher
from app.errors import CatalogException
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import economy_repo, reading_repo, user_repo
from app.infrastructure.db.repositories.reading_repo import (
    ReadingGroupRow,
    ReadingPassageRow,
    ReadingQuestionRow,
    ReadingSessionAnswerRow,
    ReadingSessionRow,
)
from app.schemas.common import CefrLevel, PresetSessionMode
from app.schemas.reading import (
    ReadingAnswerEvaluationItem,
    ReadingAnswerInput,
    ReadingParagraphItem,
    ReadingPassageDetail,
    ReadingPassageListResponse,
    ReadingPassageSummary,
    ReadingQuestionClientItem,
    ReadingQuestionGroupClientItem,
    ReadingSessionResponse,
    SessionPresetItem,
    SessionPresetListResponse,
    StartReadingSessionRequest,
    SubmitReadingAnswersRequest,
)

_READING_REWARD_GEMS: Final[int] = 30
_PLAYABLE_MEDIA_STATUSES: Final[frozenset[str]] = frozenset({"ready", "not_required"})


def _build_passage_detail(
    passage: ReadingPassageRow,
    groups: Sequence[ReadingGroupRow],
    questions_by_group: dict[str, list[ReadingQuestionRow]],
) -> ReadingPassageDetail:
    paragraphs = [
        ReadingParagraphItem(
            id=str(item.get("id", f"p{idx + 1}")),
            text=str(item.get("text", "")),
        )
        for idx, item in enumerate(passage.paragraphs)
        if str(item.get("text", "")).strip()
    ]
    if not paragraphs and passage.text.strip():
        paragraphs = [ReadingParagraphItem(id="p1", text=passage.text.strip())]

    client_groups: list[ReadingQuestionGroupClientItem] = []
    for group in groups:
        q_items = questions_by_group.get(group.id, [])
        if not q_items:
            continue
        sel_mode: Literal["single", "multiple"] = (
            "multiple" if group.selection_mode == "multiple" else "single"
        )
        client_groups.append(
            ReadingQuestionGroupClientItem(
                id=group.id,
                sort_order=group.sort_order,
                question_type=group.question_type,
                selection_mode=sel_mode,
                instruction=group.instruction,
                context_title=group.context_title,
                context_text=group.context_text,
                has_word_bank=group.has_word_bank,
                options=list(group.options),
                questions=[
                    ReadingQuestionClientItem(
                        id=q.id,
                        question_number=q.question_number,
                        text=q.text,
                        options=list(q.options) if q.options is not None else None,
                        cefr_level=CefrLevel(q.cefr_level),
                        difficulty_elo=q.difficulty_elo,
                    )
                    for q in q_items
                ],
            )
        )

    return ReadingPassageDetail(
        id=passage.id,
        title=passage.title,
        subtitle=passage.subtitle,
        paragraphs=paragraphs,
        word_count=passage.word_count,
        estimated_minutes=passage.estimated_minutes,
        primary_interest=passage.primary_interest,
        interest_codes=list(passage.interest_codes),
        cefr_level=CefrLevel(passage.cefr_level),
        difficulty_elo=passage.difficulty_elo,
        groups=client_groups,
    )


def evaluate_reading_question(
    *,
    question: ReadingQuestionRow,
    selection_mode: str,
    submitted: ReadingAnswerInput | None,
) -> tuple[list[str], bool]:
    if selection_mode == "multiple":
        raw_answers = (
            submitted.answers
            if submitted is not None and submitted.answers is not None
            else (
                [s.strip() for s in submitted.answer.split(",") if s.strip()]
                if submitted is not None and submitted.answer.strip()
                else []
            )
        )
        cleaned_user = [item.strip() for item in raw_answers if item.strip()]
        correct_list = (
            list(question.correct_answers)
            if question.correct_answers
            else [s.strip() for s in question.correct_answer.split(",") if s.strip()]
        )
        if not cleaned_user:
            return [], False
        res = DamerauLevenshteinMatcher().match_multi_select(
            user_answers=cleaned_user,
            correct_answers=correct_list,
        )
        return cleaned_user, res.is_correct

    single_raw = (
        submitted.answer.strip()
        if submitted is not None and submitted.answer.strip()
        else (
            submitted.answers[0].strip()
            if submitted is not None and submitted.answers and submitted.answers[0].strip()
            else ""
        )
    )
    if not single_raw:
        return [], False
    res = DamerauLevenshteinMatcher().match(
        user_answer=single_raw,
        correct_answer=question.correct_answer,
        acceptable_answers=question.acceptable_answers,
        allow_typos=not question.options,
    )
    return [single_raw], res.is_correct


def _build_evaluations(
    ordered_questions: Sequence[ReadingQuestionRow],
    answers_by_qid: dict[str, ReadingSessionAnswerRow],
) -> list[ReadingAnswerEvaluationItem]:
    items: list[ReadingAnswerEvaluationItem] = []
    for q in ordered_questions:
        ans = answers_by_qid.get(q.id)
        items.append(
            ReadingAnswerEvaluationItem(
                question_id=q.id,
                user_answers=list(ans.user_answers) if ans is not None else [],
                correct_answer=q.correct_answer,
                correct_answers=list(q.correct_answers)
                if q.correct_answers
                else [q.correct_answer],
                is_correct=ans.is_correct if ans is not None else False,
                explanation=q.explanation,
                location_in_text=q.location_in_text,
            )
        )
    return items


async def _load_playable_passage(
    conn: DbConnection,
    passage_id: str,
) -> tuple[
    ReadingPassageRow,
    list[ReadingGroupRow],
    dict[str, list[ReadingQuestionRow]],
    list[ReadingQuestionRow],
    dict[str, str],
]:
    bundle = await reading_repo.load_passage_bundle(conn, passage_id)
    if bundle is None:
        raise CatalogException("PASSAGE_NOT_FOUND")
    passage, ready_groups, questions = bundle
    groups = list(ready_groups)
    questions_by_group: dict[str, list[ReadingQuestionRow]] = {}
    group_mode_by_qid: dict[str, str] = {}
    group_mode_map = {g.id: g.selection_mode for g in groups}
    for q in questions:
        questions_by_group.setdefault(q.group_id, []).append(q)
        group_mode_by_qid[q.id] = group_mode_map.get(q.group_id, "single")
    ordered_questions: list[ReadingQuestionRow] = []
    playable_groups: list[ReadingGroupRow] = []
    for g in groups:
        g_qs = questions_by_group.get(g.id, [])
        if g_qs:
            playable_groups.append(g)
            ordered_questions.extend(g_qs)
    return passage, playable_groups, questions_by_group, ordered_questions, group_mode_by_qid


def _build_session_response(
    *,
    session: ReadingSessionRow,
    passage: ReadingPassageRow,
    groups: Sequence[ReadingGroupRow],
    questions_by_group: dict[str, list[ReadingQuestionRow]],
    evaluations: list[ReadingAnswerEvaluationItem],
) -> ReadingSessionResponse:
    status_lit: Literal["in_progress", "completed"] = (
        "completed" if session.status == "completed" else "in_progress"
    )
    gems_awarded = (
        _READING_REWARD_GEMS if (status_lit == "completed" and session.xp_earned > 0) else 0
    )
    return ReadingSessionResponse(
        id=session.id,
        user_id=session.user_id,
        status=status_lit,
        total_questions=session.total_questions,
        correct_count=session.correct_count,
        accuracy_ratio=session.accuracy_ratio,
        xp_earned=session.xp_earned,
        gems_awarded=gems_awarded,
        duration_seconds=session.duration_seconds,
        passage=_build_passage_detail(passage, groups, questions_by_group),
        evaluations=evaluations,
        started_at=session.started_at,
        completed_at=session.completed_at,
    )


async def list_session_presets(
    conn: DbConnection,
    *,
    principal: Principal,
) -> SessionPresetListResponse:
    user = await user_repo.find_user(conn, user_id=principal.user_id)
    if user is None:
        raise CatalogException("USER_NOT_FOUND")
    interests = set(i.lower() for i in await user_repo.get_user_interests(conn, user.id))
    user_level = DomainCefrLevel(user.current_level.lower())
    user_mode = UserSessionMode(user.preferred_session_mode)
    recommend_long = SessionModeAdvisor.should_recommend_long_reading(
        level=user_level,
        preferred_mode=user_mode,
    )

    presets = await reading_repo.list_session_presets(conn)
    items: list[SessionPresetItem] = []
    for preset in presets:
        level_match = user.current_level in preset.recommended_for_levels
        interest_match = bool({c.lower() for c in preset.interest_codes} & interests)
        if preset.session_mode == "long_reading":
            is_recommended = recommend_long and (level_match or not preset.recommended_for_levels)
        elif preset.session_mode == "interest_preset":
            is_recommended = interest_match or level_match
        else:
            is_recommended = (not recommend_long) or level_match
        items.append(
            SessionPresetItem(
                id=preset.id,
                title_ru=preset.title_ru,
                title_en=preset.title_en,
                session_mode=PresetSessionMode(preset.session_mode),
                min_cefr_level=CefrLevel(preset.min_cefr_level),
                recommended_for_levels=[CefrLevel(lvl) for lvl in preset.recommended_for_levels],
                interest_codes=list(preset.interest_codes),
                target_duration_minutes=preset.target_duration_minutes,
                is_recommended=is_recommended,
            )
        )

    items.sort(key=lambda item: (not item.is_recommended, item.target_duration_minutes, item.id))
    return SessionPresetListResponse(presets=items)


async def list_reading_passages(
    conn: DbConnection,
    *,
    interest: str | None = None,
    cefr_level: CefrLevel | None = None,
    exclude_missing_media: bool = True,
) -> ReadingPassageListResponse:
    interest_filter = (
        interest.strip().lower() if interest is not None and interest.strip() else None
    )
    cefr_filter = cefr_level.value if cefr_level is not None else None
    if interest_filter is None and cefr_filter is None:
        passages, groups_meta = await reading_repo.list_passages_with_meta(conn)
    else:
        passages, groups_meta = await reading_repo.list_passages_with_meta(
            conn,
            interest=interest_filter,
            cefr_level=cefr_filter,
        )
    ready_counts: dict[str, int] = {}
    total_counts: dict[str, int] = {}
    has_unavailable: dict[str, bool] = {}
    for passage_id, media_status, q_count in groups_meta:
        total_counts[passage_id] = total_counts.get(passage_id, 0) + q_count
        if media_status in _PLAYABLE_MEDIA_STATUSES:
            ready_counts[passage_id] = ready_counts.get(passage_id, 0) + q_count
        else:
            has_unavailable[passage_id] = True

    summaries: list[ReadingPassageSummary] = []
    for p in passages:
        ready_q = ready_counts.get(p.id, 0)
        total_q = total_counts.get(p.id, 0)
        if exclude_missing_media and ready_q == 0:
            continue
        if cefr_level is not None and p.cefr_level != cefr_level.value:
            continue
        if interest_filter is not None:
            codes_lower = {p.primary_interest.lower(), *(c.lower() for c in p.interest_codes)}
            if interest_filter not in codes_lower:
                continue
        summaries.append(
            ReadingPassageSummary(
                id=p.id,
                title=p.title,
                subtitle=p.subtitle,
                word_count=p.word_count,
                estimated_minutes=p.estimated_minutes,
                primary_interest=p.primary_interest,
                interest_codes=list(p.interest_codes),
                cefr_level=CefrLevel(p.cefr_level),
                difficulty_elo=p.difficulty_elo,
                question_count=ready_q if exclude_missing_media else total_q,
                has_unavailable_media=has_unavailable.get(p.id, False),
            )
        )
    return ReadingPassageListResponse(passages=summaries)


async def start_reading_session(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: StartReadingSessionRequest,
    mutation_key: UUID,
) -> ReadingSessionResponse:
    async def _execute() -> ReadingSessionResponse:
        passage, groups, questions_by_group, ordered_questions, _ = await _load_playable_passage(
            conn,
            request_body.passage_id,
        )
        if not ordered_questions:
            raise CatalogException("MEDIA_REQUIRED_UNAVAILABLE")
        session = await reading_repo.create_reading_session(
            conn,
            user_id=principal.user_id,
            passage_id=passage.id,
            total_questions=len(ordered_questions),
        )
        return _build_session_response(
            session=session,
            passage=passage,
            groups=groups,
            questions_by_group=questions_by_group,
            evaluations=[],
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:reading:start",
        key=mutation_key,
        operation="startReadingSession",
        payload=request_body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(ReadingSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def get_reading_session(
    conn: DbConnection,
    *,
    principal: Principal,
    session_id: UUID,
) -> ReadingSessionResponse:
    loaded = await reading_repo.load_reading_session(
        conn,
        user_id=principal.user_id,
        session_id=session_id,
        include_answers=True,
    )
    if loaded is None:
        raise CatalogException("READING_SESSION_NOT_FOUND")
    session, saved_answers = loaded
    passage, groups, questions_by_group, ordered_questions, _ = await _load_playable_passage(
        conn,
        session.passage_id,
    )
    evaluations: list[ReadingAnswerEvaluationItem] = []
    if session.status == "completed":
        evaluations = _build_evaluations(ordered_questions, saved_answers)
    return _build_session_response(
        session=session,
        passage=passage,
        groups=groups,
        questions_by_group=questions_by_group,
        evaluations=evaluations,
    )


async def submit_reading_answers(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    session_id: UUID,
    request_body: SubmitReadingAnswersRequest,
    mutation_key: UUID,
) -> ReadingSessionResponse:
    async def _execute() -> ReadingSessionResponse:
        now = datetime.now(UTC)
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        loaded_session = await reading_repo.load_reading_session(
            conn,
            user_id=user.id,
            session_id=session_id,
            for_update=True,
        )
        if loaded_session is None:
            raise CatalogException("READING_SESSION_NOT_FOUND")
        session, _ = loaded_session
        if session.status == "completed":
            raise CatalogException("READING_SESSION_ALREADY_FINISHED")

        (
            passage,
            groups,
            questions_by_group,
            ordered_questions,
            group_mode_by_qid,
        ) = await _load_playable_passage(conn, session.passage_id)
        submitted_by_qid = {item.question_id: item for item in request_body.answers}
        graded_rows: list[tuple[str, Sequence[str], bool]] = []
        answer_rows_map: dict[str, ReadingSessionAnswerRow] = {}
        correct_count = 0
        for q in ordered_questions:
            sel_mode = group_mode_by_qid.get(q.id, "single")
            user_ans, is_ok = evaluate_reading_question(
                question=q,
                selection_mode=sel_mode,
                submitted=submitted_by_qid.get(q.id),
            )
            if is_ok:
                correct_count += 1
            graded_rows.append((q.id, user_ans, is_ok))
            answer_rows_map[q.id] = ReadingSessionAnswerRow(
                session_id=session.id,
                question_id=q.id,
                user_answers=tuple(user_ans),
                is_correct=is_ok,
            )

        already_rewarded = await reading_repo.has_rewarded_completion_for_passage(
            conn,
            user_id=user.id,
            passage_id=session.passage_id,
        )
        total_q = max(1, len(ordered_questions))
        accuracy_ratio = clamp_float(correct_count / total_q, 0.0, 1.0)
        should_reward = correct_count > 0 and not already_rewarded
        xp_earned = (
            (correct_count * 12 + (20 if accuracy_ratio >= 0.8 else 0)) if should_reward else 0
        )
        gems_awarded = _READING_REWARD_GEMS if should_reward else 0

        completed = await reading_repo.finish_reading_session(
            conn,
            user_id=user.id,
            session_id=session.id,
            answers=graded_rows,
            correct_count=correct_count,
            accuracy_ratio=accuracy_ratio,
            xp_earned=xp_earned,
            duration_seconds=request_body.duration_seconds,
            completed_at=now,
        )
        if completed is None:
            raise CatalogException("READING_SESSION_NOT_FOUND")

        if should_reward:
            await economy_repo.append_ledger_entry(
                conn,
                user_id=user.id,
                idempotency_key=mutation_key,
                operation_type="lesson_reward",
                gems_delta=gems_awarded,
                xp_delta=xp_earned,
                reference_entity_type="reading_session",
                reference_entity_id=session.id,
            )
            await record_daily_activity_and_streak(
                conn,
                user=user,
                xp_earned=xp_earned,
                mutation_key=mutation_key,
                reference_entity_type="reading_session",
                reference_entity_id=session.id,
                now=now,
            )
            await advance_quests_progress(
                conn,
                user_id=user.id,
                action_increments={
                    DomainQuestActionType.earn_xp: xp_earned,
                    DomainQuestActionType.complete_lessons: 1,
                    DomainQuestActionType.perfect_answers: correct_count,
                },
                now=now,
                timezone=user.timezone,
            )
            await add_xp_to_user_league(
                conn,
                user_id=user.id,
                xp_earned=xp_earned,
                now=now,
            )

        evaluations = _build_evaluations(ordered_questions, answer_rows_map)
        return _build_session_response(
            session=completed,
            passage=passage,
            groups=groups,
            questions_by_group=questions_by_group,
            evaluations=evaluations,
        )

    payload: dict[str, object] = {
        "session_id": str(session_id),
        **request_body.model_dump(mode="json"),
    }
    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:reading:answers:{session_id}",
        key=mutation_key,
        operation="submitReadingAnswers",
        payload=payload,
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(ReadingSessionResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value
