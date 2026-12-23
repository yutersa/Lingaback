import re
from collections.abc import Sequence
from dataclasses import dataclass

from app.domain.models import CefrLevel, ExerciseDomainModel, ExerciseType, UserDomainModel
from app.domain.rounding import clamp_int, round_half_away


class EloIrtCalculator:
    def __init__(
        self,
        *,
        use_dynamic_k: bool = True,
        k_min: float = 32.0,
        k_max: float = 240.0,
        alpha: float = 0.5,
    ) -> None:
        self.use_dynamic_k = use_dynamic_k
        self.k_min = k_min
        self.k_max = k_max
        self.alpha = alpha

    def calculate_expected_score(self, user_elo: int, exercise_difficulty: int) -> float:
        exponent = (exercise_difficulty - user_elo) / 400.0
        return 1.0 / (1.0 + (10.0**exponent))

    def calculate_fisher_information(self, user_elo: int, exercise_difficulty: int) -> float:
        e = self.calculate_expected_score(user_elo, exercise_difficulty)
        return 4.0 * e * (1.0 - e)

    def calculate_k(self, calibration_exercises_completed: int) -> float:
        if not self.use_dynamic_k:
            return 32.0
        denom = 1.0 + self.alpha * calibration_exercises_completed
        return self.k_min + (self.k_max - self.k_min) / denom

    def calculate_new_elo(
        self,
        *,
        current_user_elo: int,
        exercise_difficulty: int,
        is_correct: bool,
        calibration_exercises_completed: int,
    ) -> int:
        expected = self.calculate_expected_score(current_user_elo, exercise_difficulty)
        actual = 1.0 if is_correct else 0.0
        k = self.calculate_k(calibration_exercises_completed)
        raw_new_elo = current_user_elo + k * (actual - expected)
        return clamp_int(round_half_away(raw_new_elo), 100, 3000)

    def update_user_after_exercise(
        self,
        *,
        user: UserDomainModel,
        exercise_difficulty: int,
        is_correct: bool,
    ) -> UserDomainModel:
        new_elo = self.calculate_new_elo(
            current_user_elo=user.elo_rating,
            exercise_difficulty=exercise_difficulty,
            is_correct=is_correct,
            calibration_exercises_completed=user.calibration_exercises_completed,
        )
        return user.copy_with(
            elo_rating=new_elo,
            current_level=CefrLevel.from_elo(new_elo),
            calibration_exercises_completed=user.calibration_exercises_completed + 1,
        )

    def update_user_after_lesson(
        self,
        *,
        user: UserDomainModel,
        average_exercise_difficulty: float,
        accuracy_ratio: float,
    ) -> UserDomainModel:
        expected = self.calculate_expected_score(
            user.elo_rating,
            round_half_away(average_exercise_difficulty),
        )
        lesson_score = 1.0 if accuracy_ratio >= 0.70 else 0.0
        k = self.calculate_k(user.calibration_exercises_completed)
        raw_new_elo = user.elo_rating + k * (lesson_score - expected)
        new_elo = clamp_int(round_half_away(raw_new_elo), 100, 3000)
        return user.copy_with(
            elo_rating=new_elo,
            current_level=CefrLevel.from_elo(new_elo),
            calibration_exercises_completed=user.calibration_exercises_completed + 1,
        )


@dataclass(frozen=True)
class DifficultyBreakdown:
    base_elo: int
    mech_offset: int
    lex_offset: int
    synt_offset: int
    phon_offset: int
    word_count: int
    estimated_elo: int
    estimated_level: CefrLevel


class ExerciseDifficultyEstimator:
    @staticmethod
    def _count_words(text: str | None) -> int:
        if text is None:
            return 0
        stripped = text.strip()
        if not stripped:
            return 0
        return sum(1 for part in re.split(r"\s+", stripped) if part)

    def estimate_with_breakdown(
        self,
        *,
        level: CefrLevel,
        type: ExerciseType,
        question_text: str | None = None,
        answer_text: str | None = None,
        target_phonemes: Sequence[str] | None = None,
        word_count: int = 0,
        clause_count: int = 1,
    ) -> DifficultyBreakdown:
        base_elo = level.base_prior_elo
        mech_offset = type.cognitive_elo_offset
        effective_words = (
            word_count
            if word_count > 0
            else (self._count_words(question_text) + self._count_words(answer_text))
        )
        lex_offset = clamp_int((effective_words - 6) * 4 if effective_words > 6 else 0, 0, 80)
        synt_offset = clamp_int((clause_count - 1) * 15 if clause_count > 1 else 0, 0, 60)
        phon_offset = (
            clamp_int(len(target_phonemes) * 20, 0, 100)
            if (type == ExerciseType.speaking and target_phonemes is not None)
            else 0
        )
        raw = base_elo + mech_offset + lex_offset + synt_offset + phon_offset
        est = clamp_int(raw, 100, 3000)
        return DifficultyBreakdown(
            base_elo=base_elo,
            mech_offset=mech_offset,
            lex_offset=lex_offset,
            synt_offset=synt_offset,
            phon_offset=phon_offset,
            word_count=effective_words,
            estimated_elo=est,
            estimated_level=CefrLevel.from_elo(est),
        )

    def estimate_difficulty(
        self,
        *,
        level: CefrLevel,
        type: ExerciseType,
        question_text: str | None = None,
        answer_text: str | None = None,
        target_phonemes: Sequence[str] | None = None,
        word_count: int = 0,
        clause_count: int = 1,
    ) -> int:
        return self.estimate_with_breakdown(
            level=level,
            type=type,
            question_text=question_text,
            answer_text=answer_text,
            target_phonemes=target_phonemes,
            word_count=word_count,
            clause_count=clause_count,
        ).estimated_elo

    def estimate_for_exercise(self, exercise: ExerciseDomainModel) -> int:
        return self.estimate_difficulty(
            level=exercise.level,
            type=exercise.type,
            question_text=exercise.question,
            answer_text=exercise.correct_answer,
            target_phonemes=exercise.target_phonemes,
        )


@dataclass(frozen=True)
class PlacementTestAnswer:
    question_number: int
    target_difficulty: int
    is_correct: bool
    resulting_elo: int


@dataclass(frozen=True)
class PlacementTestState:
    questions_completed: int
    current_target_difficulty: int
    current_estimated_elo: int
    answers_history: tuple[PlacementTestAnswer, ...]
    is_finished: bool
    estimated_level: CefrLevel


class PlacementTestEngine:
    def __init__(
        self,
        *,
        total_questions: int = 15,
        initial_difficulty: int = 1300,
        step_size: int = 150,
        elo_calculator: EloIrtCalculator | None = None,
    ) -> None:
        self.total_questions = total_questions
        self.initial_difficulty = initial_difficulty
        self.step_size = step_size
        self.elo_calculator = elo_calculator or EloIrtCalculator()

    def start_test(self, *, is_beginner_onboarding: bool = False) -> PlacementTestState:
        if is_beginner_onboarding:
            return PlacementTestState(
                questions_completed=15,
                current_target_difficulty=900,
                current_estimated_elo=900,
                answers_history=(),
                is_finished=True,
                estimated_level=CefrLevel.a1,
            )
        return PlacementTestState(
            questions_completed=0,
            current_target_difficulty=self.initial_difficulty,
            current_estimated_elo=self.initial_difficulty,
            answers_history=(),
            is_finished=False,
            estimated_level=CefrLevel.from_elo(self.initial_difficulty),
        )

    def process_answer(
        self,
        *,
        current_state: PlacementTestState,
        is_correct: bool,
    ) -> PlacementTestState:
        if current_state.is_finished:
            return current_state

        next_completed = current_state.questions_completed + 1
        new_elo = self.elo_calculator.calculate_new_elo(
            current_user_elo=current_state.current_estimated_elo,
            exercise_difficulty=current_state.current_target_difficulty,
            is_correct=is_correct,
            calibration_exercises_completed=current_state.questions_completed,
        )
        next_target = clamp_int(
            current_state.current_target_difficulty + self.step_size
            if is_correct
            else current_state.current_target_difficulty - self.step_size,
            100,
            3000,
        )
        answer = PlacementTestAnswer(
            question_number=next_completed,
            target_difficulty=current_state.current_target_difficulty,
            is_correct=is_correct,
            resulting_elo=new_elo,
        )
        return PlacementTestState(
            questions_completed=next_completed,
            current_target_difficulty=next_target,
            current_estimated_elo=new_elo,
            answers_history=(*current_state.answers_history, answer),
            is_finished=next_completed >= self.total_questions,
            estimated_level=CefrLevel.from_elo(new_elo),
        )

    def apply_test_result_to_user(
        self,
        *,
        user: UserDomainModel,
        state: PlacementTestState,
    ) -> UserDomainModel:
        final_elo = state.current_estimated_elo
        completed = user.calibration_exercises_completed + state.questions_completed
        return user.copy_with(
            elo_rating=final_elo,
            current_level=CefrLevel.from_elo(final_elo),
            calibration_exercises_completed=completed,
        )
