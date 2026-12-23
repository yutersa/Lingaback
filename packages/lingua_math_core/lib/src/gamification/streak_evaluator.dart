import 'dart:math' as math;

import 'package:lingua_math_core/src/models/local_date.dart';
import 'package:lingua_math_core/src/models/user_domain_model.dart';
import 'package:meta/meta.dart';

@immutable
final class const StreakEvaluationResult({
  required final UserDomainModel updatedUser,
  required final bool isStreakPreservedByFreeze,
  required final int freezesUsed,
  required final bool isStreakBroken,
  required final int previousStreak,
  required final int newStreak,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StreakEvaluationResult &&
          runtimeType == other.runtimeType &&
          updatedUser == other.updatedUser &&
          isStreakPreservedByFreeze == other.isStreakPreservedByFreeze &&
          freezesUsed == other.freezesUsed &&
          isStreakBroken == other.isStreakBroken &&
          previousStreak == other.previousStreak &&
          newStreak == other.newStreak;

  @override
  int get hashCode => Object.hash(
    updatedUser,
    isStreakPreservedByFreeze,
    freezesUsed,
    isStreakBroken,
    previousStreak,
    newStreak,
  );
}

final class const StreakEvaluator() {
  StreakEvaluationResult evaluateOnLessonComplete({
    required UserDomainModel user,
    required LocalDate lessonDate,
  }) {
    final lastPlayed = user.lastPlayedDate;
    if (lastPlayed == null) {
      final updated = user.copyWith(
        currentStreak: 1,
        longestStreak: math.max(user.longestStreak, 1),
        lastPlayedDate: lessonDate,
      );
      return StreakEvaluationResult(
        updatedUser: updated,
        isStreakPreservedByFreeze: false,
        freezesUsed: 0,
        isStreakBroken: false,
        previousStreak: 0,
        newStreak: 1,
      );
    }

    final daysDiff = lessonDate.differenceInDays(lastPlayed);

    if (daysDiff <= 0) {
      return StreakEvaluationResult(
        updatedUser: user,
        isStreakPreservedByFreeze: false,
        freezesUsed: 0,
        isStreakBroken: false,
        previousStreak: user.currentStreak,
        newStreak: user.currentStreak,
      );
    }

    if (daysDiff == 1) {
      final nextStreak = user.currentStreak + 1;
      final updated = user.copyWith(
        currentStreak: nextStreak,
        longestStreak: math.max(user.longestStreak, nextStreak),
        lastPlayedDate: lessonDate,
      );
      return StreakEvaluationResult(
        updatedUser: updated,
        isStreakPreservedByFreeze: false,
        freezesUsed: 0,
        isStreakBroken: false,
        previousStreak: user.currentStreak,
        newStreak: nextStreak,
      );
    }

    final missedDays = daysDiff - 1;
    if (user.streakFreezes >= missedDays) {
      final nextStreak = user.currentStreak + 1;
      final remainingFreezes = user.streakFreezes - missedDays;
      final updated = user.copyWith(
        currentStreak: nextStreak,
        longestStreak: math.max(user.longestStreak, nextStreak),
        streakFreezes: remainingFreezes,
        lastPlayedDate: lessonDate,
      );
      return StreakEvaluationResult(
        updatedUser: updated,
        isStreakPreservedByFreeze: true,
        freezesUsed: missedDays,
        isStreakBroken: false,
        previousStreak: user.currentStreak,
        newStreak: nextStreak,
      );
    }

    final updated = user.copyWith(
      currentStreak: 1,
      longestStreak: math.max(user.longestStreak, 1),
      lastPlayedDate: lessonDate,
    );
    return StreakEvaluationResult(
      updatedUser: updated,
      isStreakPreservedByFreeze: false,
      freezesUsed: 0,
      isStreakBroken: true,
      previousStreak: user.currentStreak,
      newStreak: 1,
    );
  }
}
