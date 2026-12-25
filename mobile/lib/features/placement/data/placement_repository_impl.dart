import 'package:drift/drift.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/placement/data/placement_remote_data_source.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_repository.dart';

final class PlacementRepositoryImpl(
  final PlacementRemoteDataSource _remoteDataSource,
  final AppDatabase _database, [
  final int Function()? _nowMsProvider,
]) implements PlacementRepository {
  int _nowMs() =>
      _nowMsProvider?.call() ?? DateTime.timestamp().millisecondsSinceEpoch;

  @override
  Future<String?> loadActivePlacementSessionId() async {
    final rows = await _database.customSelect('''
      SELECT active_placement_session_id
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return null;
    }
    final raw = rows.first.readNullable<String>('active_placement_session_id');
    return raw != null && raw.isNotEmpty ? raw : null;
  }

  @override
  Future<Result<PlacementSession, AppFailure>> startPlacement({
    int totalQuestions = 15,
    String? idempotencyKey,
  }) async {
    final result = await _remoteDataSource.startPlacement(
      totalQuestions: totalQuestions,
      idempotencyKey: idempotencyKey,
    );
    if (result case Ok(:final value)) {
      if (value.isFinished) {
        await _persistFinishedLevel(value);
      } else {
        await _setActivePlacementId(value.userId, value.id);
      }
    }
    return result;
  }

  @override
  Future<Result<PlacementSession, AppFailure>> getPlacementState(
    String sessionId,
  ) async {
    final result = await _remoteDataSource.getPlacementState(sessionId);
    switch (result) {
      case Ok(:final value):
        if (value.isFinished) {
          await _persistFinishedLevel(value);
        } else {
          await _setActivePlacementId(value.userId, value.id);
        }
      case Err(:final failure):
        if (failure.errorCode == 'PLACEMENT_NOT_FOUND') {
          await _database.customUpdate(
            'UPDATE local_user_profile SET active_placement_session_id = NULL, updated_at_ms = ? WHERE active_placement_session_id = ?',
            variables: [
              Variable.withInt(_nowMs()),
              Variable.withString(sessionId),
            ],
            updates: {_database.localUserProfile},
          );
        }
    }
    return result;
  }

  @override
  Future<Result<PlacementSession, AppFailure>> submitAnswer({
    required String sessionId,
    required String exerciseId,
    required String userAnswer,
    required double responseTimeSeconds,
    String? idempotencyKey,
  }) async {
    final result = await _remoteDataSource.submitAnswer(
      sessionId: sessionId,
      exerciseId: exerciseId,
      userAnswer: userAnswer,
      responseTimeSeconds: responseTimeSeconds,
      idempotencyKey: idempotencyKey,
    );
    if (result case Ok(:final value) when value.isFinished) {
      await _persistFinishedLevel(value);
    }
    return result;
  }

  @override
  Future<Result<PlacementSession, AppFailure>> skipExerciseType({
    required String sessionId,
    required String exerciseType,
    String? idempotencyKey,
  }) => _remoteDataSource.skipExerciseType(
    sessionId: sessionId,
    exerciseType: exerciseType,
    idempotencyKey: idempotencyKey,
  );

  Future<void> _setActivePlacementId(String userId, String? sessionId) async {
    await _database.customUpdate(
      'UPDATE local_user_profile SET active_placement_session_id = ?, updated_at_ms = ? WHERE user_id = ?',
      variables: [
        if (sessionId == null)
          const Variable<String>(null)
        else
          Variable.withString(sessionId),
        Variable.withInt(_nowMs()),
        Variable.withString(userId),
      ],
      updates: {_database.localUserProfile},
    );
  }

  Future<void> _persistFinishedLevel(PlacementSession session) async {
    await _database.customUpdate(
      'UPDATE local_user_profile SET current_level = ?, elo_rating = ?, active_placement_session_id = NULL, updated_at_ms = ? WHERE user_id = ?',
      variables: [
        Variable.withString(cefrToWire(session.estimatedCefrLevel)),
        Variable.withInt(session.currentEstimatedElo.clamp(100, 3000)),
        Variable.withInt(_nowMs()),
        Variable.withString(session.userId),
      ],
      updates: {_database.localUserProfile},
    );
  }
}
