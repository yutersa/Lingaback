import 'dart:async';

import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/sync/data/connectivity_monitor.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_local_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_remote_data_source.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';

final class SyncRepositoryImpl({
  required final SyncRemoteDataSource remoteDataSource,
  required final SyncLocalDataSource localDataSource,
  required final OutboxDispatcher outboxDispatcher,
  required final ConnectivityMonitor connectivityMonitor,
  required final TokenStore tokenStore,
  UuidV7? uuidV7,
}) implements SyncRepository, OfflinePackSyncPort {
  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();

  final StreamController<SyncStatusSnapshot> _statusController =
      StreamController<SyncStatusSnapshot>.broadcast();

  SyncStatusSnapshot _currentStatus = const SyncStatusSnapshot(
    status: SyncActivityStatus.idle,
  );
  bool _isOnline = true;
  bool _isSyncing = false;
  bool _started = false;
  String? _pendingBatchIdempotencyKey;
  Future<Result<SyncOutcome, AppFailure>>? _syncInFlight;
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<OutboxFsmState>? _outboxSub;

  @override
  Stream<SyncStatusSnapshot> watchStatus() => _statusController.stream;

  @override
  SyncStatusSnapshot get currentStatus => _currentStatus;

  @override
  Future<void> start() async {
    _started = true;
    await _connectivitySub?.cancel();
    await _outboxSub?.cancel();

    _isOnline = await connectivityMonitor.checkOnline();
    outboxDispatcher.setOnline(_isOnline);

    _connectivitySub = connectivityMonitor.onOnlineChanged.listen((online) {
      unawaited(setOnline(online));
    });
    _outboxSub = outboxDispatcher.stateStream.listen((_) {
      unawaited(_refreshStatus());
    });

    await _refreshStatus();

    if (_isOnline) {
      final userId = await localDataSource.readActiveUserId();
      if (userId != null && await localDataSource.hasPendingCrdt(userId)) {
        unawaited(syncNow());
      }
    }
  }

  @override
  Future<void> stop() async {
    _started = false;
    _pendingBatchIdempotencyKey = null;
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    await _outboxSub?.cancel();
    _outboxSub = null;
  }

  @override
  Future<void> dispose() async {
    await stop();
    if (!_statusController.isClosed) {
      await _statusController.close();
    }
  }

  @override
  Future<void> setOnline(bool online) async {
    final wasOffline = !_isOnline;
    _isOnline = online;
    outboxDispatcher.setOnline(online);
    await _refreshStatus();
    if (_started && wasOffline && online) {
      await syncNow();
    }
  }

  @override
  Future<void> stageOfflineDeltas({
    required int xpDelta,
    required int gemsDelta,
  }) async {
    if (xpDelta < 0) {
      throw ArgumentError.value(xpDelta, 'xpDelta', 'Must be non-negative');
    }
    if (gemsDelta < 0) {
      throw ArgumentError.value(gemsDelta, 'gemsDelta', 'Must be non-negative');
    }
    await _refreshStatus();
  }

  @override
  Future<OfflinePackStats> loadOfflinePackStats() =>
      localDataSource.countOfflinePackStats();

  @override
  Future<Result<OfflinePackStats, AppFailure>> downloadOfflinePack({
    int exerciseLimit = 40,
    int readingLimit = 5,
  }) async {
    if (!_isOnline) {
      final probeOnline = await connectivityMonitor.checkOnline();
      if (!probeOnline) {
        await _refreshStatus();
        return Err(AppFailure.networkOffline());
      }
      _isOnline = true;
      outboxDispatcher.setOnline(true);
    }
    final result = await remoteDataSource.fetchOfflinePack(
      exerciseLimit: exerciseLimit,
      readingLimit: readingLimit,
    );
    switch (result) {
      case Ok(:final value):
        await localDataSource.saveOfflinePack(value);
        final stats = await localDataSource.countOfflinePackStats();
        await _refreshStatus();
        return Ok(stats);
      case Err(:final failure):
        if (failure.errorCode == 'NETWORK_OFFLINE') {
          final stillOnline = await connectivityMonitor.checkOnline();
          if (!stillOnline) {
            _isOnline = false;
            outboxDispatcher.setOnline(false);
          }
          await _refreshStatus();
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<SyncOutcome, AppFailure>> syncNow({String? idempotencyKey}) {
    final inFlight = _syncInFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performSync(idempotencyKey: idempotencyKey)
        .whenComplete(() {
          _syncInFlight = null;
        });
    _syncInFlight = future;
    return future;
  }

  Future<Result<SyncOutcome, AppFailure>> _performSync({
    String? idempotencyKey,
  }) async {
    if (!_isOnline) {
      final probeOnline = await connectivityMonitor.checkOnline();
      if (!probeOnline) {
        await _refreshStatus();
        return Err(AppFailure.networkOffline());
      }
      _isOnline = true;
      outboxDispatcher.setOnline(true);
    }

    _isSyncing = true;
    await _refreshStatus();

    try {
      await outboxDispatcher.drain();

      if (!_isOnline) {
        return Err(AppFailure.networkOffline());
      }

      final userId = await localDataSource.readActiveUserId();
      if (userId == null) {
        return const Ok(SyncOutcome(didSync: false));
      }

      final vocabUpdates = await localDataSource.readPendingVocabUpdates(
        userId,
      );

      if (vocabUpdates.isEmpty) {
        _pendingBatchIdempotencyKey = null;
        return const Ok(SyncOutcome(didSync: false));
      }

      final deviceId = await tokenStore.getOrCreateDeviceFingerprint();
      final payload = CrdtSyncPayload(
        deviceId: deviceId,
        vocabUpdates: vocabUpdates,
      );

      final resolvedKey =
          idempotencyKey ??
          (_pendingBatchIdempotencyKey ??= _uuidV7.generate());

      final result = await remoteDataSource.syncCrdt(
        payload: payload,
        idempotencyKey: resolvedKey,
      );

      switch (result) {
        case Ok(:final value):
          _pendingBatchIdempotencyKey = null;
          await localDataSource.reconcileCrdtSuccess(
            userId: userId,
            result: value,
            flushedXpByDevice: const <String, int>{},
            flushedGemsByDevice: const <String, int>{},
            flushedVocabUpdatedAtMsById: {
              for (final record in vocabUpdates)
                record.item.id: record.updatedAtUtc.millisecondsSinceEpoch,
            },
          );
          return Ok(
            SyncOutcome(
              didSync: true,
              mergedXpDelta: value.mergedXpDelta,
              mergedGemsDelta: value.mergedGemsDelta,
              mergedVocabCount: value.mergedVocabCount,
            ),
          );
        case Err(:final failure):
          if (failure.errorCode == 'CRDT_SYNC_CONFLICT') {
            _pendingBatchIdempotencyKey = null;
            final balanceResult = await remoteDataSource.fetchBalance();
            final vocabResult = await remoteDataSource.fetchAllVocab();
            if (balanceResult case Ok(:final value)) {
              if (vocabResult case Ok(value: final vocabItems)) {
                await localDataSource.reconcileConflictFromServer(
                  userId: userId,
                  balance: value,
                  serverVocabItems: vocabItems,
                );
              }
            }
            return Err(failure);
          }

          if (failure.errorCode == 'NETWORK_OFFLINE') {
            final stillOnline = await connectivityMonitor.checkOnline();
            if (!stillOnline) {
              _isOnline = false;
              outboxDispatcher.setOnline(false);
            }
          } else if (failure.clientAction != ClientAction.queueRetry &&
              !failure.retryable) {
            _pendingBatchIdempotencyKey = null;
          }
          return Err(failure);
      }
    } finally {
      _isSyncing = false;
      await _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    final pendingOutbox = await localDataSource.countPendingOutbox();
    final userId = await localDataSource.readActiveUserId();
    final hasCrdt =
        userId != null && await localDataSource.hasPendingCrdt(userId);
    final packStats = await localDataSource.countOfflinePackStats();

    final outboxState = outboxDispatcher.currentState;
    final SyncActivityStatus status;
    if (!_isOnline || outboxState == OutboxFsmState.offlinePaused) {
      status = SyncActivityStatus.offline;
    } else if (_isSyncing || outboxState == OutboxFsmState.draining) {
      status = SyncActivityStatus.syncing;
    } else if (outboxState == OutboxFsmState.authPaused) {
      status = SyncActivityStatus.authPaused;
    } else if (outboxState == OutboxFsmState.backingOff) {
      status = SyncActivityStatus.backingOff;
    } else {
      status = SyncActivityStatus.idle;
    }

    final next = SyncStatusSnapshot(
      status: status,
      pendingMutationCount: pendingOutbox,
      hasPendingCrdt: hasCrdt,
      cachedExerciseCount: packStats.cachedExerciseCount,
      cachedPassageCount: packStats.cachedPassageCount,
    );
    if (!_sameStatus(next, _currentStatus)) {
      _currentStatus = next;
      if (!_statusController.isClosed) {
        _statusController.add(next);
      }
    }
  }

  static bool _sameStatus(SyncStatusSnapshot a, SyncStatusSnapshot b) =>
      a.status == b.status &&
      a.pendingMutationCount == b.pendingMutationCount &&
      a.hasPendingCrdt == b.hasPendingCrdt &&
      a.cachedExerciseCount == b.cachedExerciseCount &&
      a.cachedPassageCount == b.cachedPassageCount;
}
