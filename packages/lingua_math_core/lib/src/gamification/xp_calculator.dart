import 'dart:math' as math;

import 'package:lingua_math_core/src/models/cefr_level.dart';

final class const XpCalculator() {
  static const int kBaseXp = 10;
  static const int kLessonCompletionBonus = 25;
  static const int kSpeedThresholdSeconds = 10;
  static const int kSpeedBonus = 3;
  static const int kHintPenalty = 5;
  static const int kMinCorrectWithHintXp = 5;

  int calculateExerciseXp({
    required bool isCorrect,
    required CefrLevel level,
    int comboStreak = 0,
    double responseSeconds = 0.0,
    bool usedHint = false,
  }) {
    if (!isCorrect) return 0;

    final difficultyBonus = 2 * level.difficultyTier;

    final int streakBonus;
    if (comboStreak >= 7) {
      streakBonus = 5;
    } else if (comboStreak >= 3) {
      streakBonus = 2;
    } else {
      streakBonus = 0;
    }

    final speedBonus =
        responseSeconds > 0 && responseSeconds < kSpeedThresholdSeconds
        ? kSpeedBonus
        : 0;

    var total = kBaseXp + difficultyBonus + streakBonus + speedBonus;

    if (usedHint) {
      total = math.max(kMinCorrectWithHintXp, total - kHintPenalty);
    }

    return total;
  }

  int calculateLessonCompletionXp({
    required int exercisesCount,
    required int correctCount,
    required int accumulatedExerciseXp,
  }) {
    if (correctCount == 0) return 0;
    return accumulatedExerciseXp + kLessonCompletionBonus;
  }
}
