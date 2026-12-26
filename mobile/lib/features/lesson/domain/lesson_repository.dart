import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

abstract interface class LessonRepository() {
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  });

  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(String lessonId);

  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  });

  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitPronunciation({
    required String lessonId,
    required int accuracyScore,
    String? transcript,
    List<String> mispronouncedPhonemes = const [],
    bool? isSilentOrNoise,
    required String idempotencyKey,
  });

  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  });

  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  });

  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  });

  Future<LessonCompletionContext> loadCompletionContext(String userId);
}
