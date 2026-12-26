from collections.abc import Sequence
from dataclasses import dataclass, replace
from datetime import datetime, timedelta

from app.domain.gamification import XpCalculator
from app.domain.models import ExerciseDomainModel, ExerciseType, PronunciationEvaluationResult
from app.domain.rounding import ensure_utc
from app.domain.string_metrics import DamerauLevenshteinMatcher


@dataclass(frozen=True)
class LessonLoadingState:
    state_name: str = "loading"


@dataclass(frozen=True)
class LessonInProgressState:
    current_index: int
    current_exercise: ExerciseDomainModel
    combo_streak: int
    remaining_hearts: int
    has_used_silence_forgiveness: bool
    state_name: str = "inProgress"


@dataclass(frozen=True)
class LessonAnswerEvaluatingState:
    current_index: int
    current_exercise: ExerciseDomainModel
    state_name: str = "answerEvaluating"


@dataclass(frozen=True)
class LessonFeedbackGoodState:
    current_index: int
    current_exercise: ExerciseDomainModel
    earned_xp: int
    combo_streak: int
    state_name: str = "feedbackGood"


@dataclass(frozen=True)
class LessonFeedbackBadState:
    current_index: int
    current_exercise: ExerciseDomainModel
    remaining_hearts: int
    correct_answer: str
    state_name: str = "feedbackBad"


@dataclass(frozen=True)
class LessonGameOverState:
    frozen_exercise_index: int
    freeze_expires_at_utc: datetime
    state_name: str = "gameOver"


@dataclass(frozen=True)
class LessonCompletedState:
    total_xp_earned: int
    total_exercises: int
    correct_answers: int
    accuracy_ratio: float
    duration_ms: int
    state_name: str = "completed"


LessonState = (
    LessonLoadingState
    | LessonInProgressState
    | LessonAnswerEvaluatingState
    | LessonFeedbackGoodState
    | LessonFeedbackBadState
    | LessonGameOverState
    | LessonCompletedState
)


@dataclass(frozen=True)
class LessonStartEvent:
    exercises: tuple[ExerciseDomainModel, ...]


@dataclass(frozen=True)
class LessonSubmitAnswerEvent:
    answer: str
    response_seconds: float = 0.0
    used_hint: bool = False
    allow_typos: bool = True


@dataclass(frozen=True)
class LessonSubmitPronunciationEvent:
    result: PronunciationEvaluationResult
    response_seconds: float = 0.0


@dataclass(frozen=True)
class LessonNextExerciseEvent:
    pass


@dataclass(frozen=True)
class LessonRefillHeartsEvent:
    new_hearts: int


LessonEvent = (
    LessonStartEvent
    | LessonSubmitAnswerEvent
    | LessonSubmitPronunciationEvent
    | LessonNextExerciseEvent
    | LessonRefillHeartsEvent
)


@dataclass(frozen=True)
class LessonCorrectAnswerEffect:
    xp_earned: int
    combo_streak: int
    effect_name: str = "LessonCorrectAnswerEffect"


@dataclass(frozen=True)
class LessonWrongAnswerEffect:
    remaining_hearts: int
    effect_name: str = "LessonWrongAnswerEffect"


@dataclass(frozen=True)
class LessonSilentAudioRetryEffect:
    exercise_index: int
    effect_name: str = "LessonSilentAudioRetryEffect"


@dataclass(frozen=True)
class LessonHeartsExhaustedEffect:
    freeze_expires_at_utc: datetime
    effect_name: str = "LessonHeartsExhaustedEffect"


@dataclass(frozen=True)
class LessonFinishedEffect:
    total_xp: int
    accuracy_ratio: float
    effect_name: str = "LessonFinishedEffect"


LessonSideEffect = (
    LessonCorrectAnswerEffect
    | LessonWrongAnswerEffect
    | LessonSilentAudioRetryEffect
    | LessonHeartsExhaustedEffect
    | LessonFinishedEffect
)


@dataclass(frozen=True)
class LessonStepResult:
    state: LessonState
    side_effects: tuple[LessonSideEffect, ...]


class LessonStateMachine:
    def __init__(
        self,
        *,
        exercises: Sequence[ExerciseDomainModel],
        initial_hearts: int = 5,
        is_premium: bool = False,
        string_matcher: DamerauLevenshteinMatcher | None = None,
        xp_calculator: XpCalculator | None = None,
        start_time_utc: datetime | None = None,
    ) -> None:
        self.exercises: list[ExerciseDomainModel] = list(exercises)
        self.initial_hearts = initial_hearts
        self.is_premium = is_premium
        self._string_matcher = string_matcher or DamerauLevenshteinMatcher()
        self._xp_calculator = xp_calculator or XpCalculator()
        self._start_time_utc = ensure_utc(start_time_utc) if start_time_utc is not None else None
        self._state: LessonState = LessonLoadingState()
        self._total_xp_earned = 0
        self._correct_count = 0
        self._combo_streak = 0
        self._remaining_hearts = 5

    @property
    def state(self) -> LessonState:
        return self._state

    @property
    def total_xp_earned(self) -> int:
        return self._total_xp_earned

    @property
    def correct_count(self) -> int:
        return self._correct_count

    @property
    def combo_streak(self) -> int:
        return self._combo_streak

    @property
    def remaining_hearts(self) -> int:
        return self._remaining_hearts

    def start(self, now_utc: datetime) -> LessonStepResult:
        now = ensure_utc(now_utc)
        if self._start_time_utc is None:
            self._start_time_utc = now
        self._remaining_hearts = 5 if self.is_premium else self.initial_hearts
        self._combo_streak = 0
        self._total_xp_earned = 0
        self._correct_count = 0

        if not self.exercises:
            self._state = LessonCompletedState(
                total_xp_earned=0,
                total_exercises=0,
                correct_answers=0,
                accuracy_ratio=1.0,
                duration_ms=0,
            )
            return LessonStepResult(
                state=self._state,
                side_effects=(LessonFinishedEffect(total_xp=0, accuracy_ratio=1.0),),
            )

        self._state = LessonInProgressState(
            current_index=0,
            current_exercise=self.exercises[0],
            combo_streak=0,
            remaining_hearts=self._remaining_hearts,
            has_used_silence_forgiveness=False,
        )
        return LessonStepResult(state=self._state, side_effects=())

    def _record_correct_answer(
        self,
        curr: LessonInProgressState,
        response_seconds: float,
        used_hint: bool,
    ) -> LessonStepResult:
        ex = curr.current_exercise
        self._combo_streak += 1
        self._correct_count += 1
        xp = self._xp_calculator.calculate_exercise_xp(
            is_correct=True,
            level=ex.level,
            combo_streak=self._combo_streak,
            response_seconds=response_seconds,
            used_hint=used_hint,
        )
        self._total_xp_earned += xp
        self._state = LessonFeedbackGoodState(
            current_index=curr.current_index,
            current_exercise=ex,
            earned_xp=xp,
            combo_streak=self._combo_streak,
        )
        effect = LessonCorrectAnswerEffect(xp_earned=xp, combo_streak=self._combo_streak)
        return LessonStepResult(state=self._state, side_effects=(effect,))

    def _record_wrong_answer(
        self,
        curr: LessonInProgressState,
        correct_answer: str,
    ) -> LessonStepResult:
        self._combo_streak = 0
        if (not self.is_premium) and (self._remaining_hearts > 0):
            self._remaining_hearts -= 1
        self._state = LessonFeedbackBadState(
            current_index=curr.current_index,
            current_exercise=curr.current_exercise,
            remaining_hearts=self._remaining_hearts,
            correct_answer=correct_answer,
        )
        effect = LessonWrongAnswerEffect(remaining_hearts=self._remaining_hearts)
        return LessonStepResult(state=self._state, side_effects=(effect,))

    def _handle_submit_answer(
        self,
        event: LessonSubmitAnswerEvent,
        curr: LessonState,
    ) -> LessonStepResult:
        if not isinstance(curr, LessonInProgressState):
            return LessonStepResult(state=curr, side_effects=())
        ex = curr.current_exercise
        match_res = self._string_matcher.match(
            user_answer=event.answer,
            correct_answer=ex.correct_answer,
            acceptable_answers=ex.acceptable_answers,
            required_morpheme_suffix=ex.required_morpheme_suffix,
            allow_typos=event.allow_typos,
        )
        if match_res.is_correct:
            return self._record_correct_answer(curr, event.response_seconds, event.used_hint)
        return self._record_wrong_answer(curr, ex.correct_answer)

    def _handle_submit_pronunciation(
        self,
        event: LessonSubmitPronunciationEvent,
        curr: LessonState,
    ) -> LessonStepResult:
        if not isinstance(curr, LessonInProgressState):
            return LessonStepResult(state=curr, side_effects=())
        ex = curr.current_exercise
        if ex.type != ExerciseType.speaking:
            return LessonStepResult(state=curr, side_effects=())
        res = event.result
        if res.is_silent_or_noise and not curr.has_used_silence_forgiveness:
            self._state = replace(curr, has_used_silence_forgiveness=True)
            effect = LessonSilentAudioRetryEffect(exercise_index=curr.current_index)
            return LessonStepResult(state=self._state, side_effects=(effect,))

        if res.is_correct:
            return self._record_correct_answer(curr, event.response_seconds, False)
        expected = ex.expected_text if ex.expected_text is not None else ex.correct_answer
        return self._record_wrong_answer(curr, expected)

    def _complete_lesson(self, now: datetime) -> LessonStepResult:
        total_ex = len(self.exercises)
        accuracy = (self._correct_count / total_ex) if total_ex > 0 else 1.0
        self._total_xp_earned = self._xp_calculator.calculate_lesson_completion_xp(
            exercises_count=total_ex,
            correct_count=self._correct_count,
            accumulated_exercise_xp=self._total_xp_earned,
        )
        dur_ms = (
            int((now - self._start_time_utc).total_seconds() * 1000) if self._start_time_utc else 0
        )
        self._state = LessonCompletedState(
            total_xp_earned=self._total_xp_earned,
            total_exercises=total_ex,
            correct_answers=self._correct_count,
            accuracy_ratio=accuracy,
            duration_ms=dur_ms,
        )
        effect = LessonFinishedEffect(total_xp=self._total_xp_earned, accuracy_ratio=accuracy)
        return LessonStepResult(state=self._state, side_effects=(effect,))

    def _handle_next_exercise(self, curr: LessonState, now: datetime) -> LessonStepResult:
        if isinstance(curr, LessonGameOverState):
            if now > curr.freeze_expires_at_utc:
                self._remaining_hearts = self.initial_hearts
                idx = curr.frozen_exercise_index
                self._state = LessonInProgressState(
                    current_index=idx,
                    current_exercise=self.exercises[idx],
                    combo_streak=0,
                    remaining_hearts=self._remaining_hearts,
                    has_used_silence_forgiveness=False,
                )
            return LessonStepResult(state=self._state, side_effects=())

        if (
            isinstance(curr, LessonFeedbackBadState)
            and curr.remaining_hearts == 0
            and not self.is_premium
        ):
            freeze_expires = now + timedelta(minutes=15)
            self._state = LessonGameOverState(
                frozen_exercise_index=curr.current_index,
                freeze_expires_at_utc=freeze_expires,
            )
            effect = LessonHeartsExhaustedEffect(freeze_expires_at_utc=freeze_expires)
            return LessonStepResult(state=self._state, side_effects=(effect,))

        if isinstance(curr, LessonFeedbackGoodState | LessonFeedbackBadState):
            next_idx = curr.current_index + 1
            if next_idx >= len(self.exercises):
                return self._complete_lesson(now)
            self._state = LessonInProgressState(
                current_index=next_idx,
                current_exercise=self.exercises[next_idx],
                combo_streak=self._combo_streak,
                remaining_hearts=self._remaining_hearts,
                has_used_silence_forgiveness=False,
            )
            return LessonStepResult(state=self._state, side_effects=())

        return LessonStepResult(state=curr, side_effects=())

    def _handle_refill_hearts(
        self,
        event: LessonRefillHeartsEvent,
        curr: LessonState,
    ) -> LessonStepResult:
        self._remaining_hearts = event.new_hearts
        if isinstance(curr, LessonInProgressState | LessonFeedbackBadState):
            self._state = replace(curr, remaining_hearts=event.new_hearts)
        elif isinstance(curr, LessonGameOverState):
            idx = curr.frozen_exercise_index
            self._state = LessonInProgressState(
                current_index=idx,
                current_exercise=self.exercises[idx],
                combo_streak=0,
                remaining_hearts=event.new_hearts,
                has_used_silence_forgiveness=False,
            )
        return LessonStepResult(state=self._state, side_effects=())

    def handle_event(self, event: LessonEvent, now_utc: datetime) -> LessonStepResult:
        now = ensure_utc(now_utc)
        if self._start_time_utc is None:
            self._start_time_utc = now
        curr = self._state

        if isinstance(event, LessonStartEvent):
            self.exercises = list(event.exercises)
            return self.start(now)
        if isinstance(event, LessonSubmitAnswerEvent):
            return self._handle_submit_answer(event, curr)
        if isinstance(event, LessonSubmitPronunciationEvent):
            return self._handle_submit_pronunciation(event, curr)
        if isinstance(event, LessonNextExerciseEvent):
            return self._handle_next_exercise(curr, now)
        return self._handle_refill_hearts(event, curr)
