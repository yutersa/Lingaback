import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';

final class ReadingRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<List<ReadingPassageSummary>, AppFailure>> listPassages({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) => _apiClient.get<List<ReadingPassageSummary>>(
    '/api/v1/reading/passages',
    queryParameters: <String, Object?>{
      if (interest != null && interest.isNotEmpty) 'interest': interest,
      if (cefrLevel != null) 'cefr_level': cefrToWire(cefrLevel),
      'exclude_missing_media': excludeMissingMedia,
    },
    decoder: _decodePassages,
  );

  Future<Result<ReadingSessionSnapshot, AppFailure>> startSession({
    required String passageId,
    required String idempotencyKey,
  }) => _apiClient.post<ReadingSessionSnapshot>(
    '/api/v1/reading/sessions',
    data: <String, Object?>{'passage_id': passageId},
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _decodeSession,
  );

  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) => _apiClient.get<ReadingSessionSnapshot>(
    '/api/v1/reading/sessions/${Uri.encodeComponent(sessionId)}',
    decoder: _decodeSession,
  );

  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) => _apiClient.post<ReadingSessionSnapshot>(
    '/api/v1/reading/sessions/${Uri.encodeComponent(sessionId)}/answers',
    data: <String, Object?>{
      'duration_seconds': durationSeconds < 0 ? 0 : durationSeconds,
      'answers': [for (final item in answers) item.toJson()],
    },
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _decodeSession,
  );

  static Result<List<ReadingPassageSummary>, AppFailure> _decodePassages(
    Object? data,
  ) {
    final map = _asJsonMap(data);
    if (map case {'passages': final List<Object?> rawPassages}) {
      final result = <ReadingPassageSummary>[];
      for (final raw in rawPassages) {
        final itemMap = _asJsonMap(raw);
        if (itemMap == null) {
          return Err(AppFailure.validation());
        }
        switch (ReadingPassageSummary.fromJson(itemMap)) {
          case Ok(:final value):
            result.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }
      return Ok(List<ReadingPassageSummary>.unmodifiable(result));
    }
    return Err(AppFailure.validation());
  }

  static Result<ReadingSessionSnapshot, AppFailure> _decodeSession(
    Object? data,
  ) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return ReadingSessionSnapshot.fromJson(map);
  }

  static Map<String, Object?>? _asJsonMap(Object? raw) {
    if (raw is Map<Object?, Object?>) {
      return {
        for (final entry in raw.entries)
          if (entry.key case final String k) k: entry.value,
      };
    }
    return null;
  }
}
