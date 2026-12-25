import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';

final class PlacementRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<PlacementSession, AppFailure>> startPlacement({
    int totalQuestions = 15,
    String? idempotencyKey,
  }) => _apiClient.post<PlacementSession>(
    '/api/v1/placement/start',
    data: <String, Object?>{'total_questions': totalQuestions},
    extra: idempotencyKey == null
        ? null
        : <String, Object?>{IdempotencyKeyInterceptor.extraKey: idempotencyKey},
    decoder: _decodeSession,
  );

  Future<Result<PlacementSession, AppFailure>> getPlacementState(
    String sessionId,
  ) => _apiClient.get<PlacementSession>(
    '/api/v1/placement/$sessionId',
    decoder: _decodeSession,
  );

  Future<Result<PlacementSession, AppFailure>> submitAnswer({
    required String sessionId,
    required String exerciseId,
    required String userAnswer,
    required double responseTimeSeconds,
    String? idempotencyKey,
  }) => _apiClient.post<PlacementSession>(
    '/api/v1/placement/$sessionId/answer',
    data: <String, Object?>{
      'exercise_id': exerciseId,
      'user_answer': userAnswer,
      'response_time_seconds': responseTimeSeconds,
    },
    extra: idempotencyKey == null
        ? null
        : <String, Object?>{IdempotencyKeyInterceptor.extraKey: idempotencyKey},
    decoder: _decodeSession,
  );

  Future<Result<PlacementSession, AppFailure>> skipExerciseType({
    required String sessionId,
    required String exerciseType,
    String? idempotencyKey,
  }) => _apiClient.post<PlacementSession>(
    '/api/v1/placement/$sessionId/skip-type',
    data: <String, Object?>{'exercise_type': exerciseType},
    extra: idempotencyKey == null
        ? null
        : <String, Object?>{IdempotencyKeyInterceptor.extraKey: idempotencyKey},
    decoder: _decodeSession,
  );

  static Result<PlacementSession, AppFailure> _decodeSession(Object? data) {
    if (data case final Map<Object?, Object?> map) {
      return PlacementSession.fromJson(map);
    }
    return Err(AppFailure.validation());
  }
}
