import 'package:lingua_math_core/src/elo/elo_irt_calculator.dart';
import 'package:lingua_math_core/src/models/cefr_level.dart';
import 'package:lingua_math_core/src/models/user_domain_model.dart';
import 'package:meta/meta.dart';

@immutable
final class const PlacementTestAnswer({
  required final int questionNumber,
  required final int targetDifficulty,
  required final bool isCorrect,
  required final int resultingElo,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementTestAnswer &&
          runtimeType == other.runtimeType &&
          questionNumber == other.questionNumber &&
          targetDifficulty == other.targetDifficulty &&
          isCorrect == other.isCorrect &&
          resultingElo == other.resultingElo;

  @override
  int get hashCode =>
      Object.hash(questionNumber, targetDifficulty, isCorrect, resultingElo);
}

@immutable
final class const PlacementTestState({
  required final int questionsCompleted,
  required final int currentTargetDifficulty,
  required final int currentEstimatedElo,
  required final List<PlacementTestAnswer> answersHistory,
  required final bool isFinished,
  required final CefrLevel estimatedLevel,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementTestState &&
          runtimeType == other.runtimeType &&
          questionsCompleted == other.questionsCompleted &&
          currentTargetDifficulty == other.currentTargetDifficulty &&
          currentEstimatedElo == other.currentEstimatedElo &&
          isFinished == other.isFinished &&
          estimatedLevel == other.estimatedLevel;

  @override
  int get hashCode => Object.hash(
    questionsCompleted,
    currentTargetDifficulty,
    currentEstimatedElo,
    isFinished,
    estimatedLevel,
  );
}

final class PlacementTestEngine({
  final int totalQuestions = 15,
  final int initialDifficulty = 1300,
  final int stepSize = 150,
  EloIrtCalculator? eloCalculator,
}) {
  final EloIrtCalculator _eloCalculator =
      eloCalculator ?? const EloIrtCalculator();

  PlacementTestState startTest({bool isBeginnerOnboarding = false}) {
    if (isBeginnerOnboarding) {
      const beginnerElo = 900;
      return const PlacementTestState(
        questionsCompleted: 15,
        currentTargetDifficulty: beginnerElo,
        currentEstimatedElo: beginnerElo,
        answersHistory: [],
        isFinished: true,
        estimatedLevel: CefrLevel.a1,
      );
    }

    return PlacementTestState(
      questionsCompleted: 0,
      currentTargetDifficulty: initialDifficulty,
      currentEstimatedElo: initialDifficulty,
      answersHistory: const [],
      isFinished: false,
      estimatedLevel: CefrLevel.fromElo(initialDifficulty),
    );
  }

  PlacementTestState processAnswer({
    required PlacementTestState currentState,
    required bool isCorrect,
  }) {
    if (currentState.isFinished) return currentState;

    final nextCompleted = currentState.questionsCompleted + 1;
    final newElo = _eloCalculator.calculateNewElo(
      currentUserElo: currentState.currentEstimatedElo,
      exerciseDifficulty: currentState.currentTargetDifficulty,
      isCorrect: isCorrect,
      calibrationExercisesCompleted: currentState.questionsCompleted,
    );

    final nextTarget = isCorrect
        ? (currentState.currentTargetDifficulty + stepSize).clamp(100, 3000)
        : (currentState.currentTargetDifficulty - stepSize).clamp(100, 3000);

    final answer = PlacementTestAnswer(
      questionNumber: nextCompleted,
      targetDifficulty: currentState.currentTargetDifficulty,
      isCorrect: isCorrect,
      resultingElo: newElo,
    );

    final newHistory = [...currentState.answersHistory, answer];
    final isDone = nextCompleted >= totalQuestions;

    return PlacementTestState(
      questionsCompleted: nextCompleted,
      currentTargetDifficulty: nextTarget,
      currentEstimatedElo: newElo,
      answersHistory: List<PlacementTestAnswer>.unmodifiable(newHistory),
      isFinished: isDone,
      estimatedLevel: CefrLevel.fromElo(newElo),
    );
  }

  UserDomainModel applyTestResultToUser({
    required UserDomainModel user,
    required PlacementTestState state,
  }) {
    final finalElo = state.currentEstimatedElo;
    return user.copyWith(
      eloRating: finalElo,
      currentLevel: CefrLevel.fromElo(finalElo),
      calibrationExercisesCompleted:
          user.calibrationExercisesCompleted + state.questionsCompleted,
    );
  }
}
