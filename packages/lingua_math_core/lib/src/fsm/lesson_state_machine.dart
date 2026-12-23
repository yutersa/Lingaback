import 'package:lingua_math_core/src/fsm/lesson_state.dart';
import 'package:lingua_math_core/src/gamification/xp_calculator.dart';
import 'package:lingua_math_core/src/models/exercise_domain_model.dart';
import 'package:lingua_math_core/src/models/exercise_type.dart';
import 'package:lingua_math_core/src/string_metrics/damerau_levenshtein_matcher.dart';
import 'package:meta/meta.dart';

@immutable
final class const LessonStepResult({
  required final LessonState state,
  required final List<LessonSideEffect> sideEffects,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonStepResult &&
          runtimeType == other.runtimeType &&
          state == other.state;

  @override
  int get hashCode => state.hashCode;
}

final class LessonStateMachine({
  required List<ExerciseDomainModel> exercises,
  final int initialHearts = 5,
  final bool isPremium = false,
  final DamerauLevenshteinMatcher? stringMatcher,
  final XpCalculator? xpCalculator,
  final DateTime? startTimeUtc,
}) {
  final List<ExerciseDomainModel> exercises = List<ExerciseDomainModel>.of(
    exercises,
  );
  final DamerauLevenshteinMatcher _stringMatcher =
      stringMatcher ?? DamerauLevenshteinMatcher();
  final XpCalculator _xpCalculator = xpCalculator ?? const XpCalculator();
  DateTime? _startTimeUtc = startTimeUtc;

  LessonState _state = const LessonLoadingState();
  LessonState get state => _state;

  int _totalXpEarned = 0;
  int _correctCount = 0;
  int _comboStreak = 0;
  int _remainingHearts = 5;

  int get totalXpEarned => _totalXpEarned;
  int get correctCount => _correctCount;
  int get comboStreak => _comboStreak;
  int get remainingHearts => _remainingHearts;

  LessonStepResult start(DateTime nowUtc) {
    _startTimeUtc ??= nowUtc;
    _remainingHearts = isPremium ? 5 : initialHearts;
    _comboStreak = 0;
    _totalXpEarned = 0;
    _correctCount = 0;

    if (exercises.isEmpty) {
      _state = const LessonCompletedState(
        totalXpEarned: 0,
        totalExercises: 0,
        correctAnswers: 0,
        accuracyRatio: 1.0,
        duration: Duration.zero,
      );
      return LessonStepResult(
        state: _state,
        sideEffects: const [LessonFinishedEffect(0, 1.0)],
      );
    }

    _state = LessonInProgressState(
      currentIndex: 0,
      currentExercise: exercises[0],
      comboStreak: 0,
      remainingHearts: _remainingHearts,
      hasUsedSilenceForgiveness: false,
    );

    return LessonStepResult(state: _state, sideEffects: const []);
  }

  LessonStepResult handleEvent(LessonEvent event, DateTime nowUtc) {
    _startTimeUtc ??= nowUtc;

    switch (event) {
      case LessonStartEvent(:final exercises):
        this.exercises
          ..clear()
          ..addAll(exercises);
        return start(nowUtc);

      case LessonSubmitAnswerEvent(
        :final answer,
        :final responseSeconds,
        :final usedHint,
      ):
        final currState = _state;
        if (currState is! LessonInProgressState) {
          return LessonStepResult(state: _state, sideEffects: const []);
        }

        final exercise = currState.currentExercise;
        final matchResult = _stringMatcher.match(
          userAnswer: answer,
          correctAnswer: exercise.correctAnswer,
          acceptableAnswers: exercise.acceptableAnswers,
          requiredMorphemeSuffix: exercise.requiredMorphemeSuffix,
        );

        if (matchResult.isCorrect) {
          _comboStreak += 1;
          _correctCount += 1;
          final earnedXp = _xpCalculator.calculateExerciseXp(
            isCorrect: true,
            level: exercise.level,
            comboStreak: _comboStreak,
            responseSeconds: responseSeconds,
            usedHint: usedHint,
          );
          _totalXpEarned += earnedXp;

          _state = LessonFeedbackGoodState(
            currentIndex: currState.currentIndex,
            currentExercise: exercise,
            earnedXp: earnedXp,
            comboStreak: _comboStreak,
          );

          return LessonStepResult(
            state: _state,
            sideEffects: [LessonCorrectAnswerEffect(earnedXp, _comboStreak)],
          );
        } else {
          _comboStreak = 0;
          if (!isPremium && _remainingHearts > 0) {
            _remainingHearts -= 1;
          }

          _state = LessonFeedbackBadState(
            currentIndex: currState.currentIndex,
            currentExercise: exercise,
            remainingHearts: _remainingHearts,
            correctAnswer: exercise.correctAnswer,
          );

          return LessonStepResult(
            state: _state,
            sideEffects: [LessonWrongAnswerEffect(_remainingHearts)],
          );
        }

      case LessonSubmitPronunciationEvent(
        :final result,
        :final responseSeconds,
      ):
        final currState = _state;
        if (currState is! LessonInProgressState) {
          return LessonStepResult(state: _state, sideEffects: const []);
        }

        final exercise = currState.currentExercise;
        if (exercise.type != ExerciseType.speaking) {
          return LessonStepResult(state: _state, sideEffects: const []);
        }
        if (result.isSilentOrNoise &&
            !currState.hasUsedSilenceForgiveness) {
          _state = currState.copyWith(hasUsedSilenceForgiveness: true);
          return LessonStepResult(
            state: _state,
            sideEffects: [LessonSilentAudioRetryEffect(currState.currentIndex)],
          );
        }

        if (result.isCorrect) {
          _comboStreak += 1;
          _correctCount += 1;
          final earnedXp = _xpCalculator.calculateExerciseXp(
            isCorrect: true,
            level: exercise.level,
            comboStreak: _comboStreak,
            responseSeconds: responseSeconds,
          );
          _totalXpEarned += earnedXp;

          _state = LessonFeedbackGoodState(
            currentIndex: currState.currentIndex,
            currentExercise: exercise,
            earnedXp: earnedXp,
            comboStreak: _comboStreak,
          );

          return LessonStepResult(
            state: _state,
            sideEffects: [LessonCorrectAnswerEffect(earnedXp, _comboStreak)],
          );
        } else {
          _comboStreak = 0;
          if (!isPremium && _remainingHearts > 0) {
            _remainingHearts -= 1;
          }

          _state = LessonFeedbackBadState(
            currentIndex: currState.currentIndex,
            currentExercise: exercise,
            remainingHearts: _remainingHearts,
            correctAnswer: exercise.expectedText ?? exercise.correctAnswer,
          );

          return LessonStepResult(
            state: _state,
            sideEffects: [LessonWrongAnswerEffect(_remainingHearts)],
          );
        }

      case LessonNextExerciseEvent():
        final currState = _state;
        if (currState is LessonGameOverState &&
            nowUtc.isAfter(currState.freezeExpiresAtUtc)) {
          final resumeIndex = currState.frozenExerciseIndex;
          _remainingHearts = initialHearts;
          _state = LessonInProgressState(
            currentIndex: resumeIndex,
            currentExercise: exercises[resumeIndex],
            comboStreak: 0,
            remainingHearts: initialHearts,
            hasUsedSilenceForgiveness: false,
          );
          return LessonStepResult(state: _state, sideEffects: const []);
        }
        if (currState is LessonFeedbackBadState &&
            currState.remainingHearts == 0 &&
            !isPremium) {
          final freezeExpiresAtUtc = nowUtc.add(const Duration(minutes: 15));
          _state = LessonGameOverState(
            frozenExerciseIndex: currState.currentIndex,
            freezeExpiresAtUtc: freezeExpiresAtUtc,
          );
          return LessonStepResult(
            state: _state,
            sideEffects: [LessonHeartsExhaustedEffect(freezeExpiresAtUtc)],
          );
        }

        final int currentIndex;
        if (currState is LessonFeedbackGoodState) {
          currentIndex = currState.currentIndex;
        } else if (currState is LessonFeedbackBadState) {
          currentIndex = currState.currentIndex;
        } else {
          return LessonStepResult(state: _state, sideEffects: const []);
        }

        final nextIndex = currentIndex + 1;
        if (nextIndex >= exercises.length) {
          final totalExercises = exercises.length;
          final accuracy = totalExercises > 0
              ? _correctCount / totalExercises.toDouble()
              : 1.0;
          final completionXp = _xpCalculator.calculateLessonCompletionXp(
            exercisesCount: totalExercises,
            correctCount: _correctCount,
            accumulatedExerciseXp: _totalXpEarned,
          );
          _totalXpEarned = completionXp;
          final duration = _startTimeUtc != null
              ? nowUtc.difference(_startTimeUtc!)
              : Duration.zero;

          _state = LessonCompletedState(
            totalXpEarned: _totalXpEarned,
            totalExercises: totalExercises,
            correctAnswers: _correctCount,
            accuracyRatio: accuracy,
            duration: duration,
          );

          return LessonStepResult(
            state: _state,
            sideEffects: [LessonFinishedEffect(_totalXpEarned, accuracy)],
          );
        } else {
          _state = LessonInProgressState(
            currentIndex: nextIndex,
            currentExercise: exercises[nextIndex],
            comboStreak: _comboStreak,
            remainingHearts: _remainingHearts,
            hasUsedSilenceForgiveness: false,
          );
          return LessonStepResult(state: _state, sideEffects: const []);
        }

      case LessonRefillHeartsEvent(:final newHearts):
        _remainingHearts = newHearts;
        final currState = _state;
        if (currState is LessonInProgressState) {
          _state = currState.copyWith(remainingHearts: _remainingHearts);
          return LessonStepResult(state: _state, sideEffects: const []);
        }
        if (currState is LessonFeedbackBadState) {
          _state = LessonFeedbackBadState(
            currentIndex: currState.currentIndex,
            currentExercise: currState.currentExercise,
            remainingHearts: _remainingHearts,
            correctAnswer: currState.correctAnswer,
          );
          return LessonStepResult(state: _state, sideEffects: const []);
        }
        if (currState is LessonGameOverState) {
          final resumeIndex = currState.frozenExerciseIndex;
          _state = LessonInProgressState(
            currentIndex: resumeIndex,
            currentExercise: exercises[resumeIndex],
            comboStreak: 0,
            remainingHearts: _remainingHearts,
            hasUsedSilenceForgiveness: false,
          );
          return LessonStepResult(state: _state, sideEffects: const []);
        }
        return LessonStepResult(state: _state, sideEffects: const []);
    }
  }
}
