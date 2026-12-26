from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from typing import Final, Literal
from uuid import UUID, uuid7

from app.application import (
    build_economy_balance,
    build_exercise_summary,
    encode_model,
    model_decoder,
    user_row_to_domain,
    vocab_row_to_domain,
)
from app.application import economy_service, lesson_service, reading_service
from app.application.context import Principal
from app.config import Settings
from app.domain.crdt import CrdtStateMerger
from app.domain.elo import EloIrtCalculator
from app.domain.gamification import XpCalculator
from app.domain.models import CefrLevel as DomainCefrLevel
from app.domain.models import QuestActionType as DomainQuestActionType
from app.domain.models import UserDomainModel, VocabItemDomainModel
from app.domain.rounding import clamp_float, clamp_int, ensure_utc
from app.domain.string_metrics import DamerauLevenshteinMatcher
from app.errors import CatalogException
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import (
    economy_repo,
    lesson_repo,
    offline_pack_repo,
    reading_repo,
    user_repo,
    vocab_repo,
)
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow
from app.infrastructure.db.repositories.offline_pack_repo import OfflineReadingPassageBundle
from app.infrastructure.db.repositories.reading_repo import ReadingQuestionRow
from app.infrastructure.db.repositories.user_repo import UserRow
from app.infrastructure.db.repositories.vocab_repo import VocabCrdtUpsertParams
from app.schemas.common import CefrLevel
from app.schemas.reading import (
    ReadingParagraphItem,
    ReadingPassageDetail,
    ReadingQuestionClientItem,
    ReadingQuestionGroupClientItem,
)
from app.schemas.sync import (
    CrdtSyncRequest,
    CrdtSyncResponse,
    CrdtVocabUpdateItem,
    OfflineExercisePackItem,
    OfflineLessonAnswerItem,
    OfflineLessonSubmission,
    OfflineReadingPackItem,
    OfflineReadingSubmission,
    OfflineSyncPackResponse,
)

_MAX_FUTURE_SKEW: Final[timedelta] = timedelta(seconds=120)
_MAX_NEXT_REVIEW_HORIZON: Final[timedelta] = timedelta(days=36500)
_MAX_VERIFIED_XP_PER_SYNC: Final[int] = 2000


@dataclass(frozen=True, slots=True)
class _OfflineSyncTotals:
    verified_xp: int = 0
    completed_lessons: int = 0
    perfect_answers: int = 0
    speaking_correct: int = 0


@dataclass(frozen=True, slots=True)
class _EvaluatedOfflineLesson:
    exercise_ids: tuple[UUID, ...]
    correct_count: int
    combo_streak: int
    accuracy_ratio: float
    xp_earned: int
    perfect_count: int
    speaking_correct_count: int
    updated_user: UserDomainModel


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


def validate_offline_lesson_timestamps(
    submissions: Sequence[OfflineLessonSubmission],
    *,
    now: datetime,
) -> None:
    max_allowed_ts = now + _MAX_FUTURE_SKEW
    for submission in submissions:
        started_at = ensure_utc(submission.started_at)
        completed_at = ensure_utc(submission.completed_at)
        if started_at > completed_at or completed_at > max_allowed_ts:
            raise CatalogException("CLOCK_TAMPERING_DETECTED")


def _build_offline_exercise_item(
    row: ExerciseRow,
    *,
    shuffle_secret: str | None,
) -> OfflineExercisePackItem:
    summary = build_exercise_summary(row, shuffle_secret=shuffle_secret)
    explanation = (
        row.explanation.strip() if row.explanation is not None and row.explanation.strip() else None
    )
    sel_mode: Literal["single", "multiple"] = (
        "multiple" if row.selection_mode == "multiple" else "single"
    )
    return OfflineExercisePackItem(
        id=summary.id,
        exercise_type=summary.exercise_type,
        topic=summary.topic,
        question=summary.question,
        distractors=list(row.distractors),
        options=summary.options,
        matching=summary.matching,
        audio_text=summary.audio_text or row.audio_text,
        expected_text=summary.expected_text,
        explanation_available=explanation is not None,
        explanation=explanation,
        selection_mode=sel_mode,
        required_morpheme_suffix=row.required_morpheme_suffix,
        difficulty_elo=summary.difficulty_elo,
        cefr_level=summary.cefr_level,
        correct_answer=row.correct_answer,
        acceptable_answers=list(row.acceptable_answers),
    )


def _question_answer_keys(question: ReadingQuestionRow, selection_mode: str) -> list[str]:
    if selection_mode == "multiple":
        raw_keys = (
            list(question.correct_answers)
            if question.correct_answers
            else [part.strip() for part in question.correct_answer.split(",") if part.strip()]
        )
    else:
        raw_keys = [
            question.correct_answer,
            *question.correct_answers,
            *question.acceptable_answers,
        ]
    return list(dict.fromkeys(key.strip() for key in raw_keys if key.strip()))


def _build_offline_reading_pack_item(
    bundle: OfflineReadingPassageBundle,
) -> OfflineReadingPackItem:
    passage = bundle.passage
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

    questions_by_group: dict[str, list[ReadingQuestionRow]] = {}
    for question in bundle.questions:
        questions_by_group.setdefault(question.group_id, []).append(question)

    client_groups: list[ReadingQuestionGroupClientItem] = []
    answer_keys: dict[str, list[str]] = {}
    explanations: dict[str, str | None] = {}

    for group in bundle.groups:
        group_questions = questions_by_group.get(group.id, [])
        if not group_questions:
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
                    for q in group_questions
                ],
            )
        )
        for q in group_questions:
            answer_keys[q.id] = _question_answer_keys(q, sel_mode)
            explanations[q.id] = (
                q.explanation.strip()
                if q.explanation is not None and q.explanation.strip()
                else None
            )

    detail = ReadingPassageDetail(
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
    return OfflineReadingPackItem(
        passage=detail,
        answer_keys=answer_keys,
        explanations=explanations,
    )


async def get_offline_sync_pack(
    conn: DbConnection,
    *,
    principal: Principal,
    exercise_limit: int = 40,
    reading_limit: int = 5,
    settings: Settings | None = None,
) -> OfflineSyncPackResponse:
    user = await user_repo.find_user(conn, user_id=principal.user_id)
    if user is None:
        raise CatalogException("USER_NOT_FOUND")
    interests = await user_repo.get_user_interests(conn, user.id)
    shuffle_secret = (
        settings.jwt_secret_key.get_secret_value() if settings is not None else None
    )
    exercise_rows = await offline_pack_repo.fetch_offline_exercises(
        conn,
        target_elo=user.elo_rating,
        interests=interests,
        limit=exercise_limit,
    )
    reading_bundles = await offline_pack_repo.fetch_offline_reading_passages(
        conn,
        interests=interests,
        limit=reading_limit,
    )
    return OfflineSyncPackResponse(
        exercises=[
            _build_offline_exercise_item(row, shuffle_secret=shuffle_secret)
            for row in exercise_rows
        ],
        reading_passages=[
            _build_offline_reading_pack_item(bundle) for bundle in reading_bundles
        ],
        generated_at=datetime.now(UTC),
    )


def _non_empty_context(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = value.strip()
    return cleaned[:500] if cleaned else None


def _incoming_to_domain(user_id: UUID, item: CrdtVocabUpdateItem) -> VocabItemDomainModel:
    cleaned_word = item.word.strip()
    return VocabItemDomainModel(
        id=cleaned_word.lower(),
        user_id=str(user_id),
        word=cleaned_word,
        translation=item.translation.strip(),
        context_sentence=_non_empty_context(item.context_sentence),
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
) -> tuple[list[VocabItemDomainModel], dict[str, datetime], dict[str, str]]:
    by_word: dict[str, VocabItemDomainModel] = {}
    updated_at_by_word: dict[str, datetime] = {}
    context_by_word: dict[str, str] = {}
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
        cleaned_context = _non_empty_context(item.context_sentence)
        if cleaned_context is not None:
            context_by_word[word_key] = cleaned_context
        prior = by_word.get(word_key)
        if prior is None:
            by_word[word_key] = domain_item
        else:
            merged_pair = merger.merge_vocab_items(
                local_items=[domain_item],
                remote_items=[prior],
            )
            by_word[word_key] = merged_pair[0]
    return list(by_word.values()), updated_at_by_word, context_by_word


async def _merge_and_upsert_vocab(
    conn: DbConnection,
    *,
    merger: CrdtStateMerger,
    user_id: UUID,
    updates: Sequence[CrdtVocabUpdateItem],
) -> int:
    if not updates:
        return 0
    incoming_items, updated_at_by_word, context_by_word = _collapse_incoming_vocab(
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
                context_sentence=domain_row.context_sentence,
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
        existing_context = (
            _non_empty_context(existing_row.context_sentence) if existing_row is not None else None
        )
        effective_context = (
            _non_empty_context(merged.context_sentence)
            or context_by_word.get(word_key)
            or existing_context
        )
        batch_params.append(
            VocabCrdtUpsertParams(
                vocab_id=existing_row.id if existing_row is not None else uuid7(),
                word=existing_row.word if existing_row is not None else merged.word,
                translation=merged.translation,
                context_sentence=effective_context,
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


def _grade_offline_pronunciation(
    exercise: ExerciseRow,
    answer: OfflineLessonAnswerItem,
) -> tuple[bool, bool, bool]:
    transcript = answer.user_answer.strip()
    if not transcript:
        return False, False, False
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
    claimed = answer.accuracy_score if answer.accuracy_score is not None else bound_score
    effective_score = min(claimed, bound_score)
    is_correct = effective_score >= 70
    return is_correct, is_correct, is_correct


def _grade_offline_lesson_answer(
    exercise: ExerciseRow,
    answer: OfflineLessonAnswerItem,
) -> tuple[bool, bool, bool]:
    if answer.is_pronunciation and exercise.exercise_type == "speaking":
        return _grade_offline_pronunciation(exercise, answer)
    match_result, _ = lesson_service.evaluate_exercise_answer(exercise, answer.user_answer)
    is_perfect = match_result.is_correct and not match_result.has_minor_typos
    is_speaking_ok = match_result.is_correct and exercise.exercise_type == "speaking"
    return match_result.is_correct, is_perfect, is_speaking_ok


def _evaluate_offline_lesson_submission(
    submission: OfflineLessonSubmission,
    *,
    exercises_by_id: Mapping[UUID, ExerciseRow],
    user_domain: UserDomainModel,
) -> _EvaluatedOfflineLesson | None:
    xp_calc = XpCalculator()
    elo_calc = EloIrtCalculator()
    seen_ex_ids: set[UUID] = set()
    evaluated_ids: list[UUID] = []
    running_user = user_domain
    correct_count = 0
    combo_streak = 0
    perfect_count = 0
    speaking_correct_count = 0
    accumulated_xp = 0

    for answer in submission.answers:
        if answer.exercise_id in seen_ex_ids:
            continue
        exercise = exercises_by_id.get(answer.exercise_id)
        if exercise is None or exercise.requires_passage or exercise.requires_media:
            continue
        seen_ex_ids.add(answer.exercise_id)
        evaluated_ids.append(exercise.id)
        is_correct, is_perfect, is_speaking_ok = _grade_offline_lesson_answer(exercise, answer)
        if is_correct:
            correct_count += 1
            combo_streak += 1
            accumulated_xp += xp_calc.calculate_exercise_xp(
                is_correct=True,
                level=DomainCefrLevel(exercise.cefr_level.lower()),
                combo_streak=combo_streak,
                response_seconds=answer.response_time_seconds,
            )
        else:
            combo_streak = 0
        if is_perfect:
            perfect_count += 1
        if is_speaking_ok:
            speaking_correct_count += 1
        running_user = elo_calc.update_user_after_exercise(
            user=running_user,
            exercise_difficulty=exercise.difficulty_elo,
            is_correct=is_correct,
        )

    if not evaluated_ids:
        return None
    accuracy_ratio = clamp_float(correct_count / len(evaluated_ids), 0.0, 1.0)
    xp_earned = xp_calc.calculate_lesson_completion_xp(
        exercises_count=len(evaluated_ids),
        correct_count=correct_count,
        accumulated_exercise_xp=accumulated_xp,
    )
    return _EvaluatedOfflineLesson(
        exercise_ids=tuple(evaluated_ids),
        correct_count=correct_count,
        combo_streak=combo_streak,
        accuracy_ratio=accuracy_ratio,
        xp_earned=xp_earned,
        perfect_count=perfect_count,
        speaking_correct_count=speaking_correct_count,
        updated_user=running_user,
    )


async def _filter_new_lesson_submissions(
    conn: DbConnection,
    submissions: Sequence[OfflineLessonSubmission],
) -> list[OfflineLessonSubmission]:
    pending: list[OfflineLessonSubmission] = []
    seen_lesson_ids: set[UUID] = set()
    for submission in submissions:
        if submission.lesson_id in seen_lesson_ids:
            continue
        seen_lesson_ids.add(submission.lesson_id)
        if await offline_pack_repo.lesson_session_exists(conn, lesson_id=submission.lesson_id):
            continue
        pending.append(submission)
    return pending


async def _reconcile_offline_lessons(
    conn: DbConnection,
    *,
    user: UserRow,
    submissions: Sequence[OfflineLessonSubmission],
) -> _OfflineSyncTotals:
    if not submissions:
        return _OfflineSyncTotals()
    pending_submissions = await _filter_new_lesson_submissions(conn, submissions)
    if not pending_submissions:
        return _OfflineSyncTotals()

    all_exercise_ids = [
        answer.exercise_id
        for submission in pending_submissions
        for answer in submission.answers
    ]
    exercises_by_id = await offline_pack_repo.fetch_exercises_by_ids(
        conn,
        exercise_ids=all_exercise_ids,
    )
    current_domain = user_row_to_domain(user)
    verified_xp = 0
    completed_lessons = 0
    perfect_answers = 0
    speaking_correct = 0

    for submission in pending_submissions:
        evaluated = _evaluate_offline_lesson_submission(
            submission,
            exercises_by_id=exercises_by_id,
            user_domain=current_domain,
        )
        if evaluated is None:
            continue
        inserted = await offline_pack_repo.insert_completed_offline_lesson(
            conn,
            lesson_id=submission.lesson_id,
            user_id=user.id,
            exercise_ids=evaluated.exercise_ids,
            started_at=ensure_utc(submission.started_at),
            completed_at=ensure_utc(submission.completed_at),
            remaining_hearts=user.hearts,
            combo_streak=evaluated.combo_streak,
            correct_count=evaluated.correct_count,
            accuracy_ratio=evaluated.accuracy_ratio,
            xp_earned=evaluated.xp_earned,
            hearts_lost=0,
            perfect_count=evaluated.perfect_count,
            speaking_correct_count=evaluated.speaking_correct_count,
        )
        if not inserted:
            continue
        current_domain = evaluated.updated_user
        verified_xp += evaluated.xp_earned
        completed_lessons += 1 if evaluated.correct_count > 0 else 0
        perfect_answers += evaluated.perfect_count
        speaking_correct += evaluated.speaking_correct_count
        await lesson_repo.apply_exercise_mastery(
            conn,
            user_id=user.id,
            exercise_ids=evaluated.exercise_ids,
            accuracy_ratio=evaluated.accuracy_ratio,
        )

    if (
        current_domain.elo_rating != user.elo_rating
        or current_domain.calibration_exercises_completed != user.calibration_exercises_completed
    ):
        await user_repo.update_user_elo_and_calibration(
            conn,
            user_id=user.id,
            elo_rating=current_domain.elo_rating,
            current_level=current_domain.current_level.label,
            calibration_exercises_completed=current_domain.calibration_exercises_completed,
        )
    return _OfflineSyncTotals(
        verified_xp=verified_xp,
        completed_lessons=completed_lessons,
        perfect_answers=perfect_answers,
        speaking_correct=speaking_correct,
    )


async def _resolve_reading_sync_action(
    conn: DbConnection,
    *,
    user_id: UUID,
    submission: OfflineReadingSubmission,
) -> Literal["insert", "complete", "skip"]:
    existing_state = await offline_pack_repo.get_reading_session_sync_state(
        conn,
        session_id=submission.session_id,
        for_update=True,
    )
    if existing_state is None:
        return "insert"
    owner_id, existing_passage_id, existing_status = existing_state
    if (
        owner_id == user_id
        and existing_passage_id == submission.passage_id
        and existing_status == "in_progress"
    ):
        return "complete"
    return "skip"


async def _persist_offline_reading(
    conn: DbConnection,
    *,
    action: Literal["insert", "complete"],
    submission: OfflineReadingSubmission,
    user_id: UUID,
    passage_id: str,
    total_questions: int,
    correct_count: int,
    accuracy_ratio: float,
    xp_earned: int,
    now: datetime,
    answers: Sequence[tuple[str, Sequence[str], bool]],
) -> bool:
    if action == "complete":
        return await offline_pack_repo.complete_in_progress_offline_reading(
            conn,
            session_id=submission.session_id,
            user_id=user_id,
            passage_id=passage_id,
            total_questions=total_questions,
            correct_count=correct_count,
            accuracy_ratio=accuracy_ratio,
            xp_earned=xp_earned,
            duration_seconds=submission.duration_seconds,
            completed_at=now,
            answers=answers,
        )
    started_at = now - timedelta(seconds=submission.duration_seconds)
    return await offline_pack_repo.insert_completed_offline_reading(
        conn,
        session_id=submission.session_id,
        user_id=user_id,
        passage_id=passage_id,
        total_questions=total_questions,
        correct_count=correct_count,
        accuracy_ratio=accuracy_ratio,
        xp_earned=xp_earned,
        duration_seconds=submission.duration_seconds,
        started_at=started_at,
        completed_at=now,
        answers=answers,
    )


async def _reconcile_single_offline_reading(
    conn: DbConnection,
    *,
    user: UserRow,
    submission: OfflineReadingSubmission,
    rewarded_passages: set[str],
    now: datetime,
) -> _OfflineSyncTotals:
    action = await _resolve_reading_sync_action(
        conn,
        user_id=user.id,
        submission=submission,
    )
    if action == "skip":
        return _OfflineSyncTotals()
    bundle = await reading_repo.load_passage_bundle(conn, submission.passage_id)
    if bundle is None:
        return _OfflineSyncTotals()
    passage, ready_groups, questions = bundle
    questions_by_group: dict[str, list[ReadingQuestionRow]] = {}
    group_mode_map = {group.id: group.selection_mode for group in ready_groups}
    for question in questions:
        questions_by_group.setdefault(question.group_id, []).append(question)
    ordered_questions: list[ReadingQuestionRow] = []
    for group in ready_groups:
        ordered_questions.extend(questions_by_group.get(group.id, []))
    if not ordered_questions:
        return _OfflineSyncTotals()

    submitted_by_qid = {item.question_id: item for item in submission.answers}
    graded_rows: list[tuple[str, Sequence[str], bool]] = []
    correct_count = 0
    for question in ordered_questions:
        sel_mode = group_mode_map.get(question.group_id, "single")
        user_ans, is_ok = reading_service.evaluate_reading_question(
            question=question,
            selection_mode=sel_mode,
            submitted=submitted_by_qid.get(question.id),
        )
        if is_ok:
            correct_count += 1
        graded_rows.append((question.id, user_ans, is_ok))

    already_rewarded = (
        passage.id in rewarded_passages
        or await reading_repo.has_rewarded_completion_for_passage(
            conn,
            user_id=user.id,
            passage_id=passage.id,
        )
    )
    accuracy_ratio = clamp_float(correct_count / len(ordered_questions), 0.0, 1.0)
    should_reward = correct_count > 0 and not already_rewarded
    xp_earned = (
        (correct_count * 12 + (20 if accuracy_ratio >= 0.8 else 0)) if should_reward else 0
    )
    persisted = await _persist_offline_reading(
        conn,
        action=action,
        submission=submission,
        user_id=user.id,
        passage_id=passage.id,
        total_questions=len(ordered_questions),
        correct_count=correct_count,
        accuracy_ratio=accuracy_ratio,
        xp_earned=xp_earned,
        now=now,
        answers=graded_rows,
    )
    if not persisted:
        return _OfflineSyncTotals()
    if should_reward:
        rewarded_passages.add(passage.id)
        return _OfflineSyncTotals(
            verified_xp=xp_earned,
            completed_lessons=1,
            perfect_answers=correct_count,
        )
    return _OfflineSyncTotals()


async def _reconcile_offline_readings(
    conn: DbConnection,
    *,
    user: UserRow,
    submissions: Sequence[OfflineReadingSubmission],
    now: datetime,
) -> _OfflineSyncTotals:
    if not submissions:
        return _OfflineSyncTotals()
    seen_session_ids: set[UUID] = set()
    rewarded_passages: set[str] = set()
    verified_xp = 0
    completed_lessons = 0
    perfect_answers = 0

    for submission in submissions:
        if submission.session_id in seen_session_ids:
            continue
        seen_session_ids.add(submission.session_id)
        delta = await _reconcile_single_offline_reading(
            conn,
            user=user,
            submission=submission,
            rewarded_passages=rewarded_passages,
            now=now,
        )
        verified_xp += delta.verified_xp
        completed_lessons += delta.completed_lessons
        perfect_answers += delta.perfect_answers

    return _OfflineSyncTotals(
        verified_xp=verified_xp,
        completed_lessons=completed_lessons,
        perfect_answers=perfect_answers,
    )


async def _apply_verified_offline_rewards(
    conn: DbConnection,
    *,
    user: UserRow,
    request_body: CrdtSyncRequest,
    mutation_key: UUID,
    totals: _OfflineSyncTotals,
    now: datetime,
) -> int:
    capped_xp = min(totals.verified_xp, _MAX_VERIFIED_XP_PER_SYNC)
    if capped_xp <= 0:
        return 0
    await economy_repo.append_ledger_entry(
        conn,
        user_id=user.id,
        idempotency_key=mutation_key,
        operation_type="crdt_offline_sync",
        gems_delta=0,
        xp_delta=capped_xp,
        reference_entity_type="crdt_sync",
        source_device_id=request_body.device_id,
    )
    claimed_xp = request_body.xp_g_counter.get(request_body.device_id, 0)
    claimed_gems = request_body.gems_g_counter.get(request_body.device_id, 0)
    await offline_pack_repo.upsert_device_watermark(
        conn,
        user_id=user.id,
        device_id=request_body.device_id,
        xp_counter=max(claimed_xp, capped_xp),
        gems_counter=claimed_gems,
    )
    await economy_service.record_daily_activity_and_streak(
        conn,
        user=user,
        xp_earned=capped_xp,
        mutation_key=mutation_key,
        reference_entity_type="crdt_sync",
        reference_entity_id=None,
        now=now,
    )
    await economy_service.advance_quests_progress(
        conn,
        user_id=user.id,
        action_increments={
            DomainQuestActionType.earn_xp: capped_xp,
            DomainQuestActionType.complete_lessons: totals.completed_lessons,
            DomainQuestActionType.perfect_answers: totals.perfect_answers,
            DomainQuestActionType.speak_words: totals.speaking_correct,
        },
        now=now,
        timezone=user.timezone,
    )
    await economy_service.add_xp_to_user_league(
        conn,
        user_id=user.id,
        xp_earned=capped_xp,
        now=now,
    )
    return capped_xp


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
        validate_offline_lesson_timestamps(request_body.offline_lesson_submissions, now=now)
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
        lesson_totals = await _reconcile_offline_lessons(
            conn,
            user=user,
            submissions=request_body.offline_lesson_submissions,
        )
        reading_totals = await _reconcile_offline_readings(
            conn,
            user=user,
            submissions=request_body.offline_reading_submissions,
            now=now,
        )
        combined = _OfflineSyncTotals(
            verified_xp=lesson_totals.verified_xp + reading_totals.verified_xp,
            completed_lessons=lesson_totals.completed_lessons + reading_totals.completed_lessons,
            perfect_answers=lesson_totals.perfect_answers + reading_totals.perfect_answers,
            speaking_correct=lesson_totals.speaking_correct + reading_totals.speaking_correct,
        )
        merged_xp_delta = await _apply_verified_offline_rewards(
            conn,
            user=user,
            request_body=request_body,
            mutation_key=mutation_key,
            totals=combined,
            now=now,
        )

        refreshed = await user_repo.find_user(conn, user_id=user.id)
        if refreshed is None:
            raise CatalogException("USER_NOT_FOUND")
        return CrdtSyncResponse(
            merged_xp_delta=merged_xp_delta,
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
