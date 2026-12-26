import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class const LessonCompletionContext({
  final int currentStreak = 0,
  final List<bool> weeklyActivity = const [],
});

enum LessonSessionStatus(final String wireValue) {
  loading('loading'),
  inProgress('in_progress'),
  feedbackGood('feedback_good'),
  feedbackBad('feedback_bad'),
  gameOver('game_over'),
  completed('completed');

  static LessonSessionStatus? fromWire(String raw) => switch (raw) {
    'loading' => loading,
    'in_progress' => inProgress,
    'feedback_good' => feedbackGood,
    'feedback_bad' => feedbackBad,
    'game_over' => gameOver,
    'completed' => completed,
    _ => null,
  };
}

final class const LessonSessionSnapshot({
  required final String id,
  required final String userId,
  required final LessonSessionStatus status,
  required final int currentIndex,
  required final int remainingHearts,
  required final int comboStreak,
  required final int correctCount,
  required final bool hasUsedSilenceForgiveness,
  final DateTime? freezeExpiresAtUtc,
  required final double accuracyRatio,
  required final int xpEarned,
  required final int heartsLost,
  required final List<ExerciseDomainModel> exercises,
  required final DateTime startedAtUtc,
  final DateTime? completedAtUtc,
  final bool isOffline = false,
}) {
  ExerciseDomainModel? get currentExercise =>
      currentIndex >= 0 && currentIndex < exercises.length
      ? exercises[currentIndex]
      : null;

  int get completionGemReward => correctCount > 0 ? 25 : 0;

  static Result<LessonSessionSnapshot, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'user_id': final String userId,
      'state': final String rawState,
      'current_index': final int currentIndex,
      'remaining_hearts': final int remainingHearts,
      'combo_streak': final int comboStreak,
      'correct_count': final int correctCount,
      'has_used_silence_forgiveness': final bool hasUsedSilenceForgiveness,
      'accuracy_ratio': final num rawAccuracyRatio,
      'xp_earned': final int xpEarned,
      'hearts_lost': final int heartsLost,
      'exercises': final List<Object?> rawExercises,
      'started_at': final String rawStartedAt,
    }) {
      final status = LessonSessionStatus.fromWire(rawState);
      final parsedStartedAt = DateTime.tryParse(rawStartedAt);
      final accuracyRatio = rawAccuracyRatio.toDouble();
      if (id.isEmpty ||
          userId.isEmpty ||
          status == null ||
          parsedStartedAt == null ||
          !accuracyRatio.isFinite) {
        return Err(AppFailure.validation());
      }

      final DateTime? freezeExpiresAtUtc;
      switch (json['freeze_expires_at']) {
        case null:
          freezeExpiresAtUtc = null;
        case final String rawFreeze:
          final parsed = DateTime.tryParse(rawFreeze);
          if (parsed == null) {
            return Err(AppFailure.validation());
          }
          freezeExpiresAtUtc = parsed.toUtc();
        default:
          return Err(AppFailure.validation());
      }

      final DateTime? completedAtUtc;
      switch (json['completed_at']) {
        case null:
          completedAtUtc = null;
        case final String rawCompleted:
          final parsed = DateTime.tryParse(rawCompleted);
          if (parsed == null) {
            return Err(AppFailure.validation());
          }
          completedAtUtc = parsed.toUtc();
        default:
          return Err(AppFailure.validation());
      }

      final exercises = <ExerciseDomainModel>[];
      for (final rawItem in rawExercises) {
        final Map<String, Object?> exerciseMap;
        if (rawItem case final Map<String, Object?> map) {
          exerciseMap = map;
        } else if (rawItem case final Map<Object?, Object?> map) {
          exerciseMap = {
            for (final entry in map.entries)
              if (entry.key case final String k) k: entry.value,
          };
        } else {
          return Err(AppFailure.validation());
        }

        switch (exerciseFromJson(exerciseMap)) {
          case Ok(:final value):
            exercises.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }

      return Ok(
        LessonSessionSnapshot(
          id: id,
          userId: userId,
          status: status,
          currentIndex: currentIndex < 0 ? 0 : currentIndex,
          remainingHearts: remainingHearts.clamp(0, 5),
          comboStreak: comboStreak < 0 ? 0 : comboStreak,
          correctCount: correctCount < 0 ? 0 : correctCount,
          hasUsedSilenceForgiveness: hasUsedSilenceForgiveness,
          freezeExpiresAtUtc: freezeExpiresAtUtc,
          accuracyRatio: accuracyRatio.clamp(0.0, 1.0),
          xpEarned: xpEarned < 0 ? 0 : xpEarned,
          heartsLost: heartsLost < 0 ? 0 : heartsLost,
          exercises: List<ExerciseDomainModel>.unmodifiable(exercises),
          startedAtUtc: parsedStartedAt.toUtc(),
          completedAtUtc: completedAtUtc,
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const LessonEvaluationSnapshot({
  required final bool isCorrect,
  required final bool isTypoAccepted,
  required final String feedback,
  final String? messageKey,
  final String? expectedAnswer,
  final String? matchedAnswer,
  final String? explanation,
  required final int xpAwarded,
  required final int eloDelta,
  required final LessonSessionSnapshot session,
}) {
  static Result<LessonEvaluationSnapshot, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'is_correct': final bool isCorrect,
      'is_typo_accepted': final bool isTypoAccepted,
      'feedback': final String feedback,
      'xp_awarded': final int xpAwarded,
      'elo_delta': final int eloDelta,
      'session': final Object? rawSession,
    }) {
      final Map<String, Object?> sessionMap;
      if (rawSession case final Map<String, Object?> map) {
        sessionMap = map;
      } else if (rawSession case final Map<Object?, Object?> map) {
        sessionMap = {
          for (final entry in map.entries)
            if (entry.key case final String k) k: entry.value,
        };
      } else {
        return Err(AppFailure.validation());
      }

      final messageKey = switch (json['message_key']) {
        final String s when s.isNotEmpty => s,
        _ => null,
      };
      final expectedAnswer = switch (json['expected_answer']) {
        final String s when s.isNotEmpty => s,
        _ => null,
      };
      final matchedAnswer = switch (json['matched_answer']) {
        final String s when s.isNotEmpty => s,
        _ => null,
      };
      final explanation = switch (json['explanation']) {
        final String s when s.trim().isNotEmpty => s.trim(),
        _ => null,
      };

      return switch (LessonSessionSnapshot.fromJson(sessionMap)) {
        Ok(:final value) => Ok(
          LessonEvaluationSnapshot(
            isCorrect: isCorrect,
            isTypoAccepted: isTypoAccepted,
            feedback: feedback,
            messageKey: messageKey,
            expectedAnswer: expectedAnswer,
            matchedAnswer: matchedAnswer,
            explanation: explanation,
            xpAwarded: xpAwarded < 0 ? 0 : xpAwarded,
            eloDelta: eloDelta,
            session: value,
          ),
        ),
        Err(:final failure) => Err(failure),
      };
    }
    return Err(AppFailure.validation());
  }
}
