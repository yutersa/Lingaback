import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';

abstract interface class SyncRepository() {
  Stream<SyncStatusSnapshot> watchStatus();

  SyncStatusSnapshot get currentStatus;

  Future<void> start();

  Future<void> stop();

  Future<void> dispose();

  Future<void> setOnline(bool online);

  Future<void> stageOfflineDeltas({
    required int xpDelta,
    required int gemsDelta,
  });

  Future<Result<SyncOutcome, AppFailure>> syncNow({String? idempotencyKey});
}

abstract interface class OfflinePackSyncPort() {
  Future<Result<OfflinePackStats, AppFailure>> downloadOfflinePack({
    int exerciseLimit = 40,
    int readingLimit = 5,
  });

  Future<OfflinePackStats> loadOfflinePackStats();
}
