import 'dart:math' as math;

import 'package:lingua_math_core/src/models/cefr_level.dart';
import 'package:lingua_math_core/src/models/user_domain_model.dart';

final class const EloIrtCalculator({
  final bool useDynamicK = true,
  final double kMin = 32.0,
  final double kMax = 240.0,
  final double alpha = 0.5,
}) {
  double calculateExpectedScore(int userElo, int exerciseDifficulty) {
    final exponent = (exerciseDifficulty - userElo) / 400.0;
    return 1.0 / (1.0 + math.pow(10.0, exponent).toDouble());
  }

  double calculateFisherInformation(int userElo, int exerciseDifficulty) {
    final e = calculateExpectedScore(userElo, exerciseDifficulty);
    return 4.0 * e * (1.0 - e);
  }

  double calculateK(int calibrationExercisesCompleted) {
    if (!useDynamicK) return 32.0;
    return kMin + (kMax - kMin) / (1.0 + alpha * calibrationExercisesCompleted);
  }

  int calculateNewElo({
    required int currentUserElo,
    required int exerciseDifficulty,
    required bool isCorrect,
    required int calibrationExercisesCompleted,
  }) {
    final expected = calculateExpectedScore(currentUserElo, exerciseDifficulty);
    final actual = isCorrect ? 1.0 : 0.0;
    final k = calculateK(calibrationExercisesCompleted);
    final rawNewElo = currentUserElo + k * (actual - expected);
    return rawNewElo.round().clamp(100, 3000);
  }

  UserDomainModel updateUserAfterExercise({
    required UserDomainModel user,
    required int exerciseDifficulty,
    required bool isCorrect,
  }) {
    final newElo = calculateNewElo(
      currentUserElo: user.eloRating,
      exerciseDifficulty: exerciseDifficulty,
      isCorrect: isCorrect,
      calibrationExercisesCompleted: user.calibrationExercisesCompleted,
    );

    return user.copyWith(
      eloRating: newElo,
      currentLevel: CefrLevel.fromElo(newElo),
      calibrationExercisesCompleted: user.calibrationExercisesCompleted + 1,
    );
  }

  UserDomainModel updateUserAfterLesson({
    required UserDomainModel user,
    required double averageExerciseDifficulty,
    required double accuracyRatio,
  }) {
    final expected = calculateExpectedScore(
      user.eloRating,
      averageExerciseDifficulty.round(),
    );
    final lessonScore = accuracyRatio >= 0.70 ? 1.0 : 0.0;
    final k = calculateK(user.calibrationExercisesCompleted);
    final rawNewElo = user.eloRating + k * (lessonScore - expected);
    final newElo = rawNewElo.round().clamp(100, 3000);

    return user.copyWith(
      eloRating: newElo,
      currentLevel: CefrLevel.fromElo(newElo),
      calibrationExercisesCompleted: user.calibrationExercisesCompleted + 1,
    );
  }
}
