import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';

abstract interface class PlacementRepository() {
  Future<String?> loadActivePlacementSessionId() async => null;

  Future<Result<PlacementSession, AppFailure>> startPlacement({
    int totalQuestions = 15,
    String? idempotencyKey,
  });

  Future<Result<PlacementSession, AppFailure>> getPlacementState(
    String sessionId,
  );

  Future<Result<PlacementSession, AppFailure>> submitAnswer({
    required String sessionId,
    required String exerciseId,
    required String userAnswer,
    required double responseTimeSeconds,
    String? idempotencyKey,
  });

  Future<Result<PlacementSession, AppFailure>> skipExerciseType({
    required String sessionId,
    required String exerciseType,
    String? idempotencyKey,
  });
}
