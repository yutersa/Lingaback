import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

final class LessonRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) {
    final normalizedGrammar = grammarTopicCode?.trim();
    final effectiveGrammar =
        normalizedGrammar != null && normalizedGrammar.isNotEmpty
        ? normalizedGrammar
        : null;
    return _apiClient.post<LessonSessionSnapshot>(
      '/api/v1/lessons/generate',
      data: <String, Object?>{
        'corridor_margin': corridorMargin.clamp(20, 500),
        'preset_id': ?presetId,
        'focus_interest': ?focusInterest,
        'grammar_topic_code': ?effectiveGrammar,
      },
      extra: <String, Object?>{
        IdempotencyKeyInterceptor.extraKey: idempotencyKey,
      },
      decoder: _decodeSession,
    );
  }

  Future<Result<LessonSessionSnapshot, AppFailure>> getLesson(
    String lessonId,
  ) => _apiClient.get<LessonSessionSnapshot>(
    '/api/v1/lessons/${Uri.encodeComponent(lessonId)}',
    decoder: _decodeSession,
  );

  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  }) => _apiClient.post<LessonEvaluationSnapshot>(
    '/api/v1/lessons/${Uri.encodeComponent(lessonId)}/answer',
    data: <String, Object?>{
      'user_answer': userAnswer,
      'response_time_seconds': responseTimeSeconds.clamp(0.0, 600.0),
    },
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _decodeEvaluation,
  );

  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitPronunciation({
    required String lessonId,
    required int accuracyScore,
    String? transcript,
    List<String> mispronouncedPhonemes = const [],
    bool? isSilentOrNoise,
    required String idempotencyKey,
  }) => _apiClient.post<LessonEvaluationSnapshot>(
    '/api/v1/lessons/${Uri.encodeComponent(lessonId)}/pronunciation',
    data: <String, Object?>{
      'accuracy_score': accuracyScore.clamp(0, 100),
      'transcript': ?transcript,
      'mispronounced_phonemes': mispronouncedPhonemes,
      'is_silent_or_noise': ?isSilentOrNoise,
    },
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _decodeEvaluation,
  );

  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) => _apiClient.post<LessonSessionSnapshot>(
    '/api/v1/lessons/${Uri.encodeComponent(lessonId)}/next',
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _decodeSession,
  );

  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) => _apiClient.post<LessonSessionSnapshot>(
    '/api/v1/lessons/${Uri.encodeComponent(lessonId)}/refill',
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _decodeSession,
  );

  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) => _apiClient.post<LessonSessionSnapshot>(
    '/api/v1/lessons/${Uri.encodeComponent(lessonId)}/skip-type',
    data: <String, Object?>{'excluded_types': excludedTypes},
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _decodeSession,
  );

  static Result<LessonSessionSnapshot, AppFailure> _decodeSession(
    Object? data,
  ) {
    final map = _asStringMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return LessonSessionSnapshot.fromJson(map);
  }

  static Result<LessonEvaluationSnapshot, AppFailure> _decodeEvaluation(
    Object? data,
  ) {
    final map = _asStringMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return LessonEvaluationSnapshot.fromJson(map);
  }

  static Map<String, Object?>? _asStringMap(Object? data) {
    if (data case final Map<String, Object?> map) {
      return map;
    }
    if (data case final Map<Object?, Object?> map) {
      return {
        for (final entry in map.entries)
          if (entry.key case final String key) key: entry.value,
      };
    }
    return null;
  }
}
