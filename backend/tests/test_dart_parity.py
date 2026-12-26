import json
import os
import shutil
import subprocess
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

import pytest

from app.domain.crdt import CrdtStateMerger
from app.domain.elo import EloIrtCalculator, ExerciseDifficultyEstimator, PlacementTestEngine
from app.domain.fsm import (
    LessonNextExerciseEvent,
    LessonStateMachine,
    LessonSubmitAnswerEvent,
    LessonSubmitPronunciationEvent,
)
from app.domain.gamification import HeartRegenEngine, StreakEvaluator
from app.domain.lesson_optimizer import GrammarKnowledgeGraph
from app.domain.models import (
    CefrLevel,
    ExerciseDomainModel,
    ExerciseType,
    LocalDate,
    PronunciationEvaluationResult,
    UserDomainModel,
    VocabItemDomainModel,
)
from app.domain.srs import ObjectiveQualityGrader, Sm2FsrsHybridEngine
from app.domain.string_metrics import DamerauLevenshteinMatcher, TextNormalizer
from app.domain.time_clock import AntiCheatTimeValidator


def _run_dart_golden() -> dict[str, Any]:
    env_repo = os.environ.get("LINGUA_MATH_CORE_REPO")
    repo_root = (
        Path(env_repo)
        if env_repo
        else Path(__file__).resolve().parents[2] / "packages" / "lingua_math_core"
    )
    script_path = Path(__file__).resolve().parent / "dart_golden_dump.dart"
    packages_file = repo_root / ".dart_tool" / "package_config.json"
    dart_bin = shutil.which("dart") or "dart"
    proc = subprocess.run(
        [dart_bin, f"--packages={packages_file}", "run", str(script_path)],
        cwd=str(repo_root),
        capture_output=True,
        text=True,
        encoding="utf-8",
        check=True,
    )
    loaded: dict[str, Any] = json.loads(proc.stdout)
    return loaded


def _assert_srs_parity(golden: dict[str, Any], t0: datetime) -> None:
    srs_engine = Sm2FsrsHybridEngine()
    srs_overdue_engine = Sm2FsrsHybridEngine(enable_overdue_bonus=True)

    for i, val in enumerate(golden["retention_grid"]):
        assert srs_engine.calculate_retention(i * 3.0, 5.2) == pytest.approx(val, abs=1e-9)
    for i, val in enumerate(golden["urgency_grid"]):
        assert srs_engine.calculate_urgency(i * 3.0, 5.2) == pytest.approx(val, abs=1e-9)
    for s, val in zip(
        [0.0, 0.5, 1.0, 2.3065, 5.5, 12.7, 30.0],
        golden["optimal_intervals"],
        strict=True,
    ):
        assert srs_engine.calculate_optimal_interval(s) == val

    fsrs_card = VocabItemDomainModel.create_new(
        id="v1",
        user_id="u1",
        word="ephemeral",
        translation="t",
    ).copy_with(stability=1.0, difficulty_fsrs=5.0, easiness_factor=2.5, next_review_date_utc=t0)
    sm2_card = fsrs_card

    steps = [(3, 4, 0), (3, 4, 3), (4, 5, 48), (2, 3, 120), (1, 1, 240), (3, 4, 264)]
    cur_time = t0
    for (grade, q, hours), exp in zip(steps, golden["srs_trace"], strict=True):
        cur_time = cur_time + timedelta(hours=hours)
        fsrs_card = srs_engine.schedule_fsrs6(
            item=fsrs_card,
            grade=grade,
            review_time_utc=cur_time,
        )
        sm2_card = srs_engine.schedule_sm2(item=sm2_card, q=q, review_time_utc=cur_time)
        assert fsrs_card.interval == exp["fsrs_interval"]
        assert fsrs_card.stability == pytest.approx(exp["fsrs_stability"], abs=1e-9)
        assert fsrs_card.difficulty_fsrs == pytest.approx(exp["fsrs_difficulty"], abs=1e-9)
        assert fsrs_card.repetition == exp["fsrs_rep"]
        assert fsrs_card.lapse_count == exp["fsrs_lapses"]
        assert fsrs_card.consecutive_failures == exp["fsrs_fail"]
        assert fsrs_card.is_leech is exp["fsrs_leech"]
        assert sm2_card.interval == exp["sm2_interval"]
        assert sm2_card.easiness_factor == pytest.approx(exp["sm2_ef"], abs=1e-9)
        assert sm2_card.repetition == exp["sm2_rep"]
        assert sm2_card.lapse_count == exp["sm2_lapses"]
        assert sm2_card.consecutive_failures == exp["sm2_fail"]
        assert sm2_card.is_leech is exp["sm2_leech"]

    overdue_sm2 = VocabItemDomainModel.create_new(
        id="v2",
        user_id="u1",
        word="w",
        translation="t",
    ).copy_with(repetition=2, interval=6, easiness_factor=2.5, last_reviewed_at_utc=t0)
    overdue_sm2 = srs_overdue_engine.schedule_sm2(
        item=overdue_sm2,
        q=4,
        review_time_utc=t0 + timedelta(days=16),
    )
    assert overdue_sm2.interval == golden["overdue_sm2_interval"]

    leech_sm2 = sm2_card
    leech_fsrs = fsrs_card
    lt = cur_time
    for _ in range(6):
        lt = lt + timedelta(days=1)
        leech_sm2 = srs_engine.schedule_sm2(item=leech_sm2, q=1, review_time_utc=lt)
        leech_fsrs = srs_engine.schedule_fsrs6(item=leech_fsrs, grade=1, review_time_utc=lt)
    assert leech_sm2.interval == golden["leech_sm2"]["interval"]
    assert leech_sm2.easiness_factor == pytest.approx(golden["leech_sm2"]["ef"], abs=1e-9)
    assert leech_sm2.is_leech is golden["leech_sm2"]["leech"]
    assert leech_fsrs.interval == golden["leech_fsrs"]["interval"]
    assert leech_fsrs.is_leech is golden["leech_fsrs"]["leech"]
    assert leech_fsrs.is_leech is True
    assert leech_fsrs.repetition == golden["leech_fsrs"]["rep"]

    grader = ObjectiveQualityGrader()
    g_cases = [
        grader.grade_recall(
            is_correct=False,
            normative_seconds=4.0,
            actual_response_seconds=2.0,
            is_silent_or_noise=True,
        ),
        grader.grade_recall(
            is_correct=False,
            normative_seconds=4.0,
            actual_response_seconds=2.0,
            used_hint=True,
        ),
        grader.grade_recall(
            is_correct=False,
            normative_seconds=4.0,
            actual_response_seconds=2.0,
        ),
        grader.grade_recall(
            is_correct=True,
            normative_seconds=4.0,
            actual_response_seconds=1.0,
            used_hint=True,
        ),
        grader.grade_recall(
            is_correct=True,
            normative_seconds=4.0,
            actual_response_seconds=1.0,
            has_minor_typos=True,
        ),
        grader.grade_recall(
            is_correct=True,
            normative_seconds=4.0,
            actual_response_seconds=4.0,
        ),
        grader.grade_recall(
            is_correct=True,
            normative_seconds=4.0,
            actual_response_seconds=4.1,
        ),
    ]
    for got, exp in zip(g_cases, golden["grader_cases"], strict=True):
        assert got.q == exp["q"]
        assert got.grade == exp["grade"]


def _assert_elo_and_dag_parity(golden: dict[str, Any], dummy_user: UserDomainModel) -> None:
    elo_dyn = EloIrtCalculator()
    elo_stat = EloIrtCalculator(use_dynamic_k=False)
    assert [
        elo_dyn.calculate_new_elo(
            current_user_elo=1400,
            exercise_difficulty=1400,
            is_correct=True,
            calibration_exercises_completed=0,
        ),
        elo_dyn.calculate_new_elo(
            current_user_elo=1400,
            exercise_difficulty=1400,
            is_correct=False,
            calibration_exercises_completed=3,
        ),
        elo_stat.calculate_new_elo(
            current_user_elo=1400,
            exercise_difficulty=1550,
            is_correct=True,
            calibration_exercises_completed=0,
        ),
        elo_dyn.calculate_new_elo(
            current_user_elo=105,
            exercise_difficulty=2800,
            is_correct=False,
            calibration_exercises_completed=0,
        ),
    ] == golden["elo_samples"]

    low_after = elo_dyn.update_user_after_lesson(
        user=dummy_user,
        average_exercise_difficulty=1200.5,
        accuracy_ratio=0.699,
    )
    high_after = elo_dyn.update_user_after_lesson(
        user=dummy_user,
        average_exercise_difficulty=1200.5,
        accuracy_ratio=0.70,
    )
    assert low_after.elo_rating == golden["after_lesson"]["low_elo"]
    assert high_after.elo_rating == golden["after_lesson"]["high_elo"]

    est = ExerciseDifficultyEstimator()
    long_question = (
        "Although the committee had reviewed the proposal that the minister submitted "
        "before the recess they postponed"
    )
    assert [
        est.estimate_difficulty(
            level=CefrLevel.b1,
            type=ExerciseType.multiple_choice,
            question_text="Choose the correct preposition: She is interested ___ physics.",
            answer_text="in",
        ),
        est.estimate_difficulty(
            level=CefrLevel.c1,
            type=ExerciseType.speaking,
            question_text=long_question,
            answer_text="postponed",
            target_phonemes=["p0", "p1", "p2", "p3"],
            clause_count=4,
        ),
    ] == golden["est_samples"]

    p_engine = PlacementTestEngine()
    p_state = p_engine.start_test()
    p_answers = [
        True,
        False,
        True,
        True,
        False,
        True,
        False,
        False,
        True,
        True,
        True,
        False,
        True,
        False,
        True,
    ]
    for ans, exp in zip(p_answers, golden["placement_trace"], strict=True):
        p_state = p_engine.process_answer(current_state=p_state, is_correct=ans)
        assert p_state.questions_completed == exp["q"]
        assert p_state.current_estimated_elo == exp["elo"]
        assert p_state.current_target_difficulty == exp["target"]
        assert p_state.estimated_level.value == exp["level"]
        assert p_state.is_finished is exp["finished"]

    dag = GrammarKnowledgeGraph.default_curriculum()
    assert dag.get_all_ancestors("conditionals_second") == golden["dag_ancestors"]
    assert (
        dag.find_weak_prerequisites(
            "conditionals_second",
            {"present_simple": 0.90, "past_simple": 0.74, "conditionals_first": 0.75},
        )
        == golden["dag_weak"]
    )


def _assert_string_parity(golden: dict[str, Any]) -> None:
    normalizer = TextNormalizer()
    matcher = DamerauLevenshteinMatcher(normalizer)
    assert [
        normalizer.normalize("Don\u2019t `won't` I'm   finished!!  "),
        normalizer.normalize("Hello, world... how are you?"),
        DamerauLevenshteinMatcher.compute_distance("ca", "abc"),
        DamerauLevenshteinMatcher.compute_distance("recieve", "receive"),
        DamerauLevenshteinMatcher.compute_distance("cafe", "café"),
    ] == golden["str_samples"]

    m_cases = [
        matcher.match(user_answer="recieve", correct_answer="receive"),
        matcher.match(user_answer="ab", correct_answer="ac"),
        matcher.match(
            user_answer="walk",
            correct_answer="walked",
            required_morpheme_suffix="ed",
        ),
        matcher.match(
            user_answer="walked",
            correct_answer="worked",
            required_morpheme_suffix="ed",
        ),
        matcher.match(
            user_answer="acept",
            correct_answer="receive",
            acceptable_answers=["accept", "admit"],
        ),
    ]
    for got, exp in zip(m_cases, golden["match_cases"], strict=True):
        assert got.is_correct is exp["is_correct"]
        assert got.has_minor_typos is exp["minor"]
        assert got.accuracy_percentage == exp["acc"]
        assert got.needs_semantic_ai_check is exp["ai"]
        assert got.edit_distance == exp["dist"]
        assert got.matched_answer == exp["matched"]


def _assert_fsm_and_gamification_parity(
    golden: dict[str, Any],
    t0: datetime,
    dummy_user: UserDomainModel,
) -> None:
    ex_list = [
        ExerciseDomainModel.create(
            id=f"f{i}",
            type=ExerciseType.speaking if i == 1 else ExerciseType.multiple_choice,
            question=f"Q{i}",
            correct_answer="ok",
            acceptable_answers=[],
            topic="daily",
            level=CefrLevel.b1,
            difficulty=1300,
        )
        for i in range(4)
    ]
    fsm = LessonStateMachine(exercises=ex_list, initial_hearts=2)
    f0 = fsm.start(t0)
    f1 = fsm.handle_event(
        LessonSubmitAnswerEvent(answer="ok", response_seconds=3.0),
        t0 + timedelta(seconds=3),
    )
    f2 = fsm.handle_event(LessonNextExerciseEvent(), t0 + timedelta(seconds=4))
    silent_pron = PronunciationEvaluationResult.evaluate(accuracy_score=0)
    f3 = fsm.handle_event(
        LessonSubmitPronunciationEvent(result=silent_pron, response_seconds=2.0),
        t0 + timedelta(seconds=6),
    )
    f4 = fsm.handle_event(
        LessonSubmitPronunciationEvent(result=silent_pron, response_seconds=2.0),
        t0 + timedelta(seconds=8),
    )
    f5 = fsm.handle_event(LessonNextExerciseEvent(), t0 + timedelta(seconds=9))
    f6 = fsm.handle_event(
        LessonSubmitAnswerEvent(answer="bad", response_seconds=5.0),
        t0 + timedelta(seconds=14),
    )
    f7 = fsm.handle_event(LessonNextExerciseEvent(), t0 + timedelta(seconds=15))
    f8 = fsm.handle_event(LessonNextExerciseEvent(), t0 + timedelta(minutes=15, seconds=15))
    f9 = fsm.handle_event(LessonNextExerciseEvent(), t0 + timedelta(minutes=15, seconds=16))

    trace_states = [type(r.state).__name__ for r in (f0, f1, f2, f3, f4, f5, f6, f7, f8, f9)]
    assert trace_states == golden["fsm_trace"][:10]
    assert fsm.total_xp_earned == golden["fsm_trace"][10]
    assert fsm.remaining_hearts == golden["fsm_trace"][11]

    validator = AntiCheatTimeValidator(initial_server_utc=t0, initial_monotonic_ms=10000)
    snap_ok = validator.evaluate_time(t0 + timedelta(seconds=120), 10000)
    snap_tamper = validator.evaluate_time(t0 + timedelta(seconds=121), 10000)
    snap_back = validator.evaluate_time(t0 - timedelta(seconds=500), 10000)
    assert snap_ok.is_clock_tampered is golden["anticheat"]["ok_tamper"]
    assert snap_tamper.is_clock_tampered is golden["anticheat"]["over_tamper"]
    assert snap_back.is_clock_tampered is golden["anticheat"]["back_tamper"]

    heart_eng = HeartRegenEngine()
    h_user = dummy_user.copy_with(hearts=2, last_heart_regen_time_utc=t0)
    h_regen = heart_eng.evaluate_heart_regeneration(
        h_user,
        t0 + timedelta(hours=9, minutes=30),
    )
    assert h_regen.hearts == golden["heart_regen"]["hearts"]
    assert h_regen.last_heart_regen_time_utc is not None
    assert h_regen.last_heart_regen_time_utc == datetime.fromisoformat(
        golden["heart_regen"]["anchor"],
    )

    streak_eval = StreakEvaluator()
    s_user = dummy_user.copy_with(
        current_streak=5,
        longest_streak=10,
        streak_freezes=1,
        last_played_date=LocalDate(2026, 10, 14),
    )
    s_preserved = streak_eval.evaluate_on_lesson_complete(
        user=s_user,
        lesson_date=LocalDate(2026, 10, 16),
    )
    s_broken = streak_eval.evaluate_on_lesson_complete(
        user=s_user,
        lesson_date=LocalDate(2026, 10, 17),
    )
    assert s_preserved.new_streak == golden["streak_preserved"]["streak"]
    assert s_preserved.freezes_used == golden["streak_preserved"]["used"]
    assert s_preserved.updated_user.streak_freezes == golden["streak_preserved"]["freezes_left"]
    assert s_broken.new_streak == golden["streak_broken"]["streak"]
    assert s_broken.is_streak_broken is golden["streak_broken"]["broken"]
    assert s_broken.freezes_used == golden["streak_broken"]["used"]
    assert s_broken.updated_user.streak_freezes == golden["streak_broken"]["freezes_left"]

    merger = CrdtStateMerger()
    u_local = dummy_user.copy_with(
        total_xp=540,
        gems=300,
        current_streak=11,
        calibration_exercises_completed=10,
        interests=("travel", "business"),
        last_played_date=LocalDate(2026, 10, 14),
    )
    u_remote = dummy_user.copy_with(
        total_xp=500,
        gems=100,
        current_streak=10,
        calibration_exercises_completed=10,
        elo_rating=1600,
        interests=("travel", "science"),
        last_played_date=LocalDate(2026, 10, 14),
    )
    u_merged = merger.merge_user_state(
        local=u_local,
        remote=u_remote,
        xp_delta_from_offline=40,
        gems_delta_from_offline=-200,
    )
    assert u_merged.total_xp == golden["crdt_merged"]["xp"]
    assert u_merged.gems == golden["crdt_merged"]["gems"]
    assert u_merged.current_streak == golden["crdt_merged"]["streak"]
    assert u_merged.elo_rating == golden["crdt_merged"]["elo"]
    assert list(u_merged.interests) == golden["crdt_merged"]["interests"]


def test_exact_parity_with_dart_core() -> None:
    golden = _run_dart_golden()
    t0 = datetime(2026, 10, 14, 12, 0, tzinfo=UTC)
    dummy_user = UserDomainModel.create_new(
        id="u1",
        email="u1@example.com",
        display_name="Test",
        native_language="ru",
        target_language="en",
        elo_rating=1200,
    )
    _assert_srs_parity(golden, t0)
    _assert_elo_and_dag_parity(golden, dummy_user)
    _assert_string_parity(golden)
    _assert_fsm_and_gamification_parity(golden, t0, dummy_user)
