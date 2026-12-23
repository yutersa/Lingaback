import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class const PlacementAnswerRecord({
  required final String exerciseId,
  required final bool isCorrect,
  required final double responseTimeSeconds,
  required final int estimatedEloAfter,
}) {
  static Result<PlacementAnswerRecord, AppFailure> fromJson(
    Map<Object?, Object?> json,
  ) {
    if (json case {
      'exercise_id': final String exerciseId,
      'is_correct': final bool isCorrect,
      'response_time_seconds': final num rawResponseTime,
      'estimated_elo_after': final int estimatedEloAfter,
    }) {
      final responseTimeSeconds = rawResponseTime.toDouble();
      if (exerciseId.trim().isEmpty ||
          !responseTimeSeconds.isFinite ||
          responseTimeSeconds < 0.0) {
        return Err(AppFailure.validation());
      }
      return Ok(
        PlacementAnswerRecord(
          exerciseId: exerciseId,
          isCorrect: isCorrect,
          responseTimeSeconds: responseTimeSeconds,
          estimatedEloAfter: estimatedEloAfter.clamp(100, 3000),
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  bool sameValues(PlacementAnswerRecord other) =>
      identical(this, other) ||
      exerciseId == other.exerciseId &&
          isCorrect == other.isCorrect &&
          responseTimeSeconds == other.responseTimeSeconds &&
          estimatedEloAfter == other.estimatedEloAfter;

  int get valueHashCode => Object.hash(
    exerciseId,
    isCorrect,
    responseTimeSeconds,
    estimatedEloAfter,
  );
}

final class const PlacementSession({
  required final String id,
  required final String userId,
  required final int questionsCompleted,
  required final int totalQuestions,
  required final int currentEstimatedElo,
  required final int currentTargetDifficulty,
  required final CefrLevel estimatedCefrLevel,
  required final bool isFinished,
  required final List<PlacementAnswerRecord> answersHistory,
  required final ExerciseDomainModel? nextExercise,
  required final DateTime startedAtUtc,
  required final DateTime? completedAtUtc,
}) {
  static Result<PlacementSession, AppFailure> fromJson(
    Map<Object?, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'user_id': final String userId,
      'questions_completed': final int questionsCompleted,
      'total_questions': final int totalQuestions,
      'current_estimated_elo': final int currentEstimatedElo,
      'current_target_difficulty': final int currentTargetDifficulty,
      'estimated_cefr_level': final String rawLevel,
      'is_finished': final bool isFinished,
      'answers_history': final List<Object?> rawHistory,
      'started_at': final String rawStartedAt,
    }) {
      final level = cefrFromWire(rawLevel);
      final parsedStartedAt = DateTime.tryParse(rawStartedAt);
      if (id.trim().isEmpty ||
          userId.trim().isEmpty ||
          questionsCompleted < 0 ||
          questionsCompleted > 30 ||
          totalQuestions < 1 ||
          totalQuestions > 30 ||
          level == null ||
          parsedStartedAt == null) {
        return Err(AppFailure.validation());
      }

      final DateTime? completedAtUtc;
      switch (json['completed_at']) {
        case null:
          completedAtUtc = null;
        case final String rawCompletedAt:
          final parsed = DateTime.tryParse(rawCompletedAt);
          if (parsed == null) {
            return Err(AppFailure.validation());
          }
          completedAtUtc = parsed.toUtc();
        default:
          return Err(AppFailure.validation());
      }

      final history = <PlacementAnswerRecord>[];
      for (final item in rawHistory) {
        if (item case final Map<Object?, Object?> recordMap) {
          switch (PlacementAnswerRecord.fromJson(recordMap)) {
            case Ok(:final value):
              history.add(value);
            case Err(:final failure):
              return Err(failure);
          }
        } else {
          return Err(AppFailure.validation());
        }
      }

      final ExerciseDomainModel? nextExercise;
      switch (json['next_exercise']) {
        case null:
          nextExercise = null;
        case final Map<Object?, Object?> rawExercise:
          final stringMap = _toStringKeyMap(rawExercise);
          if (stringMap == null) {
            return Err(AppFailure.validation());
          }
          switch (exerciseFromJson(stringMap)) {
            case Ok(:final value):
              nextExercise = value;
            case Err(:final failure):
              return Err(failure);
          }
        default:
          return Err(AppFailure.validation());
      }

      if (!isFinished && nextExercise == null) {
        return Err(AppFailure.validation());
      }

      return Ok(
        PlacementSession(
          id: id,
          userId: userId,
          questionsCompleted: questionsCompleted,
          totalQuestions: totalQuestions,
          currentEstimatedElo: currentEstimatedElo.clamp(100, 3000),
          currentTargetDifficulty: currentTargetDifficulty.clamp(100, 3000),
          estimatedCefrLevel: level,
          isFinished: isFinished,
          answersHistory: List<PlacementAnswerRecord>.unmodifiable(history),
          nextExercise: nextExercise,
          startedAtUtc: parsedStartedAt.toUtc(),
          completedAtUtc: completedAtUtc,
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  static Map<String, Object?>? _toStringKeyMap(Map<Object?, Object?> raw) {
    final mapped = <String, Object?>{};
    for (final entry in raw.entries) {
      if (entry.key case final String key) {
        mapped[key] = entry.value;
      } else {
        return null;
      }
    }
    return mapped;
  }

  static bool _historyEquals(
    List<PlacementAnswerRecord> a,
    List<PlacementAnswerRecord> b,
  ) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!a[i].sameValues(b[i])) {
        return false;
      }
    }
    return true;
  }

  bool sameValues(PlacementSession other) =>
      identical(this, other) ||
      id == other.id &&
          userId == other.userId &&
          questionsCompleted == other.questionsCompleted &&
          totalQuestions == other.totalQuestions &&
          currentEstimatedElo == other.currentEstimatedElo &&
          currentTargetDifficulty == other.currentTargetDifficulty &&
          estimatedCefrLevel == other.estimatedCefrLevel &&
          isFinished == other.isFinished &&
          _historyEquals(answersHistory, other.answersHistory) &&
          nextExercise == other.nextExercise &&
          startedAtUtc == other.startedAtUtc &&
          completedAtUtc == other.completedAtUtc;

  int get valueHashCode => Object.hash(
    id,
    userId,
    questionsCompleted,
    totalQuestions,
    currentEstimatedElo,
    currentTargetDifficulty,
    estimatedCefrLevel,
    isFinished,
    Object.hashAll([for (final item in answersHistory) item.valueHashCode]),
    nextExercise,
    startedAtUtc,
    completedAtUtc,
  );
}
