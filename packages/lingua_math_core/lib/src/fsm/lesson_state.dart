import 'package:lingua_math_core/src/models/exercise_domain_model.dart';
import 'package:lingua_math_core/src/models/pronunciation_result.dart';
import 'package:meta/meta.dart';

@immutable
sealed class const LessonState();

final class const LessonLoadingState() extends LessonState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is LessonLoadingState;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class const LessonInProgressState({
  required final int currentIndex,
  required final ExerciseDomainModel currentExercise,
  required final int comboStreak,
  required final int remainingHearts,
  required final bool hasUsedSilenceForgiveness,
}) extends LessonState {
  LessonInProgressState copyWith({
    int? currentIndex,
    ExerciseDomainModel? currentExercise,
    int? comboStreak,
    int? remainingHearts,
    bool? hasUsedSilenceForgiveness,
  }) => LessonInProgressState(
    currentIndex: currentIndex ?? this.currentIndex,
    currentExercise: currentExercise ?? this.currentExercise,
    comboStreak: comboStreak ?? this.comboStreak,
    remainingHearts: remainingHearts ?? this.remainingHearts,
    hasUsedSilenceForgiveness:
        hasUsedSilenceForgiveness ?? this.hasUsedSilenceForgiveness,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonInProgressState &&
          runtimeType == other.runtimeType &&
          currentIndex == other.currentIndex &&
          currentExercise == other.currentExercise &&
          comboStreak == other.comboStreak &&
          remainingHearts == other.remainingHearts &&
          hasUsedSilenceForgiveness == other.hasUsedSilenceForgiveness;

  @override
  int get hashCode => Object.hash(
    currentIndex,
    currentExercise,
    comboStreak,
    remainingHearts,
    hasUsedSilenceForgiveness,
  );
}

final class const LessonAnswerEvaluatingState({
  required final int currentIndex,
  required final ExerciseDomainModel currentExercise,
}) extends LessonState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonAnswerEvaluatingState &&
          runtimeType == other.runtimeType &&
          currentIndex == other.currentIndex &&
          currentExercise == other.currentExercise;

  @override
  int get hashCode => Object.hash(currentIndex, currentExercise);
}

final class const LessonFeedbackGoodState({
  required final int currentIndex,
  required final ExerciseDomainModel currentExercise,
  required final int earnedXp,
  required final int comboStreak,
}) extends LessonState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonFeedbackGoodState &&
          runtimeType == other.runtimeType &&
          currentIndex == other.currentIndex &&
          currentExercise == other.currentExercise &&
          earnedXp == other.earnedXp &&
          comboStreak == other.comboStreak;

  @override
  int get hashCode =>
      Object.hash(currentIndex, currentExercise, earnedXp, comboStreak);
}

final class const LessonFeedbackBadState({
  required final int currentIndex,
  required final ExerciseDomainModel currentExercise,
  required final int remainingHearts,
  required final String correctAnswer,
}) extends LessonState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonFeedbackBadState &&
          runtimeType == other.runtimeType &&
          currentIndex == other.currentIndex &&
          currentExercise == other.currentExercise &&
          remainingHearts == other.remainingHearts &&
          correctAnswer == other.correctAnswer;

  @override
  int get hashCode => Object.hash(
    currentIndex,
    currentExercise,
    remainingHearts,
    correctAnswer,
  );
}

final class const LessonGameOverState({
  required final int frozenExerciseIndex,
  required final DateTime freezeExpiresAtUtc,
}) extends LessonState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonGameOverState &&
          runtimeType == other.runtimeType &&
          frozenExerciseIndex == other.frozenExerciseIndex &&
          freezeExpiresAtUtc == other.freezeExpiresAtUtc;

  @override
  int get hashCode => Object.hash(frozenExerciseIndex, freezeExpiresAtUtc);
}

final class const LessonCompletedState({
  required final int totalXpEarned,
  required final int totalExercises,
  required final int correctAnswers,
  required final double accuracyRatio,
  required final Duration duration,
}) extends LessonState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonCompletedState &&
          runtimeType == other.runtimeType &&
          totalXpEarned == other.totalXpEarned &&
          totalExercises == other.totalExercises &&
          correctAnswers == other.correctAnswers &&
          accuracyRatio == other.accuracyRatio &&
          duration == other.duration;

  @override
  int get hashCode => Object.hash(
    totalXpEarned,
    totalExercises,
    correctAnswers,
    accuracyRatio,
    duration,
  );
}

@immutable
sealed class const LessonEvent();

final class const LessonStartEvent(final List<ExerciseDomainModel> exercises)
    extends LessonEvent;

final class const LessonSubmitAnswerEvent({
  required final String answer,
  final double responseSeconds = 0.0,
  final bool usedHint = false,
}) extends LessonEvent;

final class const LessonSubmitPronunciationEvent({
  required final PronunciationEvaluationResult result,
  final double responseSeconds = 0.0,
}) extends LessonEvent;

final class const LessonNextExerciseEvent() extends LessonEvent;

final class const LessonRefillHeartsEvent(final int newHearts)
    extends LessonEvent;

@immutable
sealed class const LessonSideEffect();

final class const LessonCorrectAnswerEffect(
  final int xpEarned,
  final int comboStreak,
) extends LessonSideEffect {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonCorrectAnswerEffect &&
          xpEarned == other.xpEarned &&
          comboStreak == other.comboStreak;

  @override
  int get hashCode => Object.hash(xpEarned, comboStreak);
}

final class const LessonWrongAnswerEffect(final int remainingHearts)
    extends LessonSideEffect {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonWrongAnswerEffect &&
          remainingHearts == other.remainingHearts;

  @override
  int get hashCode => remainingHearts.hashCode;
}

final class const LessonSilentAudioRetryEffect(final int exerciseIndex)
    extends LessonSideEffect {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonSilentAudioRetryEffect &&
          exerciseIndex == other.exerciseIndex;

  @override
  int get hashCode => exerciseIndex.hashCode;
}

final class const LessonHeartsExhaustedEffect(final DateTime freezeExpiresAtUtc)
    extends LessonSideEffect {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonHeartsExhaustedEffect &&
          freezeExpiresAtUtc == other.freezeExpiresAtUtc;

  @override
  int get hashCode => freezeExpiresAtUtc.hashCode;
}

final class const LessonFinishedEffect(
  final int totalXp,
  final double accuracyRatio,
) extends LessonSideEffect {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonFinishedEffect &&
          totalXp == other.totalXp &&
          accuracyRatio == other.accuracyRatio;

  @override
  int get hashCode => Object.hash(totalXp, accuracyRatio);
}
