import 'dart:math' as math;

import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_local_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_remote_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';

final class VocabRepositoryImpl(
  final VocabRemoteDataSource _remoteDataSource,
  final VocabLocalDataSource _localDataSource, {
  required final OutboxDispatcher outboxDispatcher,
  required final TokenStore tokenStore,
  UuidV7? uuidV7,
  DateTime Function()? nowUtcProvider,
}) implements VocabRepository, VocabCrudPort {
  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) async {
    final remoteResult = await _remoteDataSource.fetchVocab(dueOnly: dueOnly);
    final userContext = await _localDataSource.readUserSrsContext();

    switch (remoteResult) {
      case Ok(:final value):
        if (userContext == null) {
          return Ok(value);
        }
        if (dueOnly) {
          final mergedDue = await _mergeDueWithPendingLocal(
            userId: userContext.userId,
            serverDueItems: value.items,
            nowUtc: _nowUtcProvider(),
          );
          return Ok(
            VocabListSnapshot(items: mergedDue, total: mergedDue.length),
          );
        }
        final merged = await _localDataSource.mergeAndSaveServerItems(
          userId: userContext.userId,
          serverItems: value.items,
        );
        return Ok(VocabListSnapshot(items: merged, total: merged.length));
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout ||
            userContext == null) {
          return Err(failure);
        }
        final cached = await _localDataSource.readAllItems(userContext.userId);
        final snapshot = VocabListSnapshot(
          items: cached,
          total: cached.length,
          isFromCache: true,
        );
        if (dueOnly) {
          final due = snapshot.dueItems(_nowUtcProvider());
          return Ok(
            VocabListSnapshot(items: due, total: due.length, isFromCache: true),
          );
        }
        return Ok(snapshot);
    }
  }

  Future<List<VocabItemDomainModel>> _mergeDueWithPendingLocal({
    required String userId,
    required List<VocabItemDomainModel> serverDueItems,
    required DateTime nowUtc,
  }) async {
    final pendingItems = await _localDataSource.readPendingItems(userId);
    if (pendingItems.isEmpty) {
      return serverDueItems;
    }

    final serverByWord = <String, VocabItemDomainModel>{
      for (final item in serverDueItems) item.word.trim().toLowerCase(): item,
    };
    final serverById = <String, VocabItemDomainModel>{
      for (final item in serverDueItems) item.id: item,
    };

    final alignedPendingByWord = <String, VocabItemDomainModel>{};
    for (final local in pendingItems) {
      final lowerWord = local.word.trim().toLowerCase();
      final aligned = switch (serverByWord[lowerWord]) {
        final serverMatch? => local.copyWith(id: serverMatch.id),
        null => local,
      };
      final existing = alignedPendingByWord[lowerWord];
      final alignedUpdated = aligned.updatedAtUtc;
      final existingUpdated = existing?.updatedAtUtc;
      if (existing == null ||
          (alignedUpdated != null &&
              (existingUpdated == null ||
                  alignedUpdated.isAfter(existingUpdated)))) {
        alignedPendingByWord[lowerWord] = aligned;
      }
    }
    final alignedPending = List<VocabItemDomainModel>.unmodifiable(
      alignedPendingByWord.values,
    );
    final pendingById = <String, VocabItemDomainModel>{
      for (final item in alignedPending) item.id: item,
    };

    final merged = const CrdtStateMerger().mergeVocabItems(
      localItems: alignedPending,
      remoteItems: serverDueItems,
    );

    final dueItems = <VocabItemDomainModel>[];
    for (final rawItem in merged) {
      final item =
          rawItem.contextSentence == null &&
              pendingById[rawItem.id]?.contextSentence != null
          ? rawItem.copyWith(
              contextSentence: pendingById[rawItem.id]?.contextSentence,
            )
          : rawItem;
      final localPending = pendingById[item.id];
      final serverMatch = serverById[item.id];
      final localWon =
          localPending != null &&
          VocabLocalDataSource.isLocalPendingWinner(
            local: localPending,
            merged: item,
            server: serverMatch,
          );
      if (localWon) {
        if (VocabListSnapshot.isDue(item, nowUtc)) {
          dueItems.add(item);
        }
      } else {
        dueItems.add(item);
      }
    }

    dueItems.sort((a, b) {
      final aDate = a.nextReviewDateUtc;
      final bDate = b.nextReviewDateUtc;
      if (aDate == null && bDate == null) {
        return a.word.toLowerCase().compareTo(b.word.toLowerCase());
      }
      if (aDate == null) {
        return -1;
      }
      if (bDate == null) {
        return 1;
      }
      final cmp = aDate.compareTo(bDate);
      if (cmp != 0) {
        return cmp;
      }
      return a.word.toLowerCase().compareTo(b.word.toLowerCase());
    });
    return List<VocabItemDomainModel>.unmodifiable(dueItems);
  }

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) async {
    final trimmedWord = word.trim();
    final trimmedTranslation = translation.trim();
    final rawContext = contextSentence?.trim();
    final normalizedContext = rawContext != null && rawContext.isNotEmpty
        ? (rawContext.length > 500 ? rawContext.substring(0, 500) : rawContext)
        : null;
    final remoteResult = await _remoteDataSource.createVocab(
      word: trimmedWord,
      translation: trimmedTranslation,
      contextSentence: normalizedContext,
      idempotencyKey: idempotencyKey,
    );
    final userContext = await _localDataSource.readUserSrsContext();
    final nowUtc = _nowUtcProvider();

    switch (remoteResult) {
      case Ok(:final value):
        final persistedItem =
            value.contextSentence == null && normalizedContext != null
            ? value.copyWith(contextSentence: normalizedContext)
            : value;
        if (userContext != null) {
          await _localDataSource.upsertItem(
            persistedItem,
            syncStatus: 'synced',
            updatedAtMs:
                persistedItem.updatedAtUtc?.toUtc().millisecondsSinceEpoch ??
                nowUtc.millisecondsSinceEpoch,
          );
        }
        return Ok(
          VocabCreateOutcome(item: persistedItem, stagedOffline: false),
        );
      case Err(:final failure):
        final isOffline =
            failure.clientAction == ClientAction.queueRetry ||
            failure.errorCode == 'NETWORK_OFFLINE';
        if (!isOffline || userContext == null) {
          return Err(failure);
        }
        final alreadyExists = await _localDataSource.hasWord(
          userContext.userId,
          trimmedWord,
        );
        if (alreadyExists) {
          return const Err(
            AppFailure(
              errorCode: 'VOCAB_ALREADY_EXISTS',
              clientAction: ClientAction.showInline,
              uiMessageRu: 'Такое слово уже есть в вашем словаре.',
              details: <ErrorDetail>[
                ErrorDetail(
                  field: 'word',
                  issue: 'Такое слово уже есть в вашем словаре.',
                ),
              ],
              httpStatus: 409,
            ),
          );
        }

        final localItem = VocabItemDomainModel(
          id: _uuidV7.generate(),
          userId: userContext.userId,
          word: trimmedWord,
          translation: trimmedTranslation,
          contextSentence: normalizedContext,
          repetition: 0,
          interval: 0,
          easinessFactor: 2.5,
          nextReviewDateUtc: nowUtc,
          lapseCount: 0,
          stability: 0.4,
          difficultyFsrs: 5.0,
          consecutiveFailures: 0,
          isLeech: false,
          updatedAtUtc: nowUtc,
        );

        await _localDataSource.upsertItem(
          localItem,
          syncStatus: 'pending',
          updatedAtMs: nowUtc.millisecondsSinceEpoch,
        );
        await outboxDispatcher.enqueue(
          operationType: OutboxOperationType.vocabCreate,
          httpMethod: 'POST',
          endpointPath: '/api/v1/vocab',
          idempotencyKey: idempotencyKey,
          payload: <String, Object?>{
            'word': trimmedWord,
            'translation': trimmedTranslation,
            'context_sentence': ?normalizedContext,
          },
        );
        return Ok(VocabCreateOutcome(item: localItem, stagedOffline: true));
    }
  }

  @override
  Future<Result<VocabItemDomainModel, AppFailure>> updateWord({
    required String vocabId,
    String? word,
    String? translation,
    String? contextSentence,
    bool clearContextSentence = false,
    required String idempotencyKey,
  }) async {
    final trimmedWord = word?.trim();
    final trimmedTranslation = translation?.trim();
    final rawContext = contextSentence?.trim();
    final normalizedContext = rawContext != null && rawContext.isNotEmpty
        ? (rawContext.length > 500 ? rawContext.substring(0, 500) : rawContext)
        : null;

    final remoteResult = await _remoteDataSource.updateVocab(
      vocabId: vocabId,
      word: trimmedWord,
      translation: trimmedTranslation,
      contextSentence: clearContextSentence ? null : normalizedContext,
      clearContextSentence: clearContextSentence,
      idempotencyKey: idempotencyKey,
    );
    final userContext = await _localDataSource.readUserSrsContext();
    final nowUtc = _nowUtcProvider();

    switch (remoteResult) {
      case Ok(:final value):
        if (userContext != null) {
          await _localDataSource.updateLocalWord(
            value,
            syncStatus: 'synced',
            updatedAtMs:
                value.updatedAtUtc?.toUtc().millisecondsSinceEpoch ??
                nowUtc.millisecondsSinceEpoch,
          );
        }
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<void, AppFailure>> deleteWord({
    required String vocabId,
    required String idempotencyKey,
  }) async {
    final remoteResult = await _remoteDataSource.deleteVocab(
      vocabId: vocabId,
      idempotencyKey: idempotencyKey,
    );
    final userContext = await _localDataSource.readUserSrsContext();

    switch (remoteResult) {
      case Ok():
        if (userContext != null) {
          await _localDataSource.deleteLocalWord(
            userId: userContext.userId,
            vocabId: vocabId,
          );
        }
        return const Ok<void, AppFailure>(null);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) async {
    final userContext = await _localDataSource.readUserSrsContext();
    final srsMode = userContext?.srsMode ?? SrsEngineMode.fsrs6;
    final remoteResult = await _remoteDataSource.reviewVocab(
      vocabId: item.id,
      rating: rating.wireValue,
      algorithm: srsMode,
      idempotencyKey: idempotencyKey,
    );
    final nowUtc = _nowUtcProvider();

    switch (remoteResult) {
      case Ok(:final value):
        final mergedItem =
            value.item.contextSentence == null && item.contextSentence != null
            ? value.item.copyWith(contextSentence: item.contextSentence)
            : value.item;
        if (userContext != null) {
          await _localDataSource.upsertItem(
            mergedItem,
            syncStatus: 'synced',
            updatedAtMs:
                mergedItem.updatedAtUtc?.toUtc().millisecondsSinceEpoch ??
                nowUtc.millisecondsSinceEpoch,
          );
          if (value.xpAwarded > 0 || value.hearts != null) {
            await _localDataSource.applyReviewRewards(
              userId: userContext.userId,
              xpAwarded: value.xpAwarded,
              hearts: value.hearts,
            );
          }
        }
        return Ok(
          VocabReviewOutcome(
            item: mergedItem,
            stagedOffline: false,
            xpAwarded: value.xpAwarded,
            heartRestored: value.heartRestored,
            hearts: value.hearts,
            practiceReviewsToday: value.practiceReviewsToday,
            practiceHeartTarget: value.practiceHeartTarget,
          ),
        );
      case Err(:final failure):
        if (userContext == null) {
          return Err(failure);
        }
        final isOfflineCreatedPending =
            failure.errorCode == 'VOCAB_NOT_FOUND' &&
            await _localDataSource.isItemPending(userContext.userId, item.id);
        final shouldStageOffline =
            failure.clientAction == ClientAction.queueRetry ||
            failure.errorCode == 'NETWORK_OFFLINE' ||
            isOfflineCreatedPending;
        if (!shouldStageOffline) {
          return Err(failure);
        }

        final stagedItem = _scheduleOffline(
          item: item,
          rating: rating,
          srsMode: srsMode,
          reviewTimeUtc: nowUtc,
        );
        await _localDataSource.upsertItem(
          stagedItem,
          syncStatus: 'pending',
          updatedAtMs: nowUtc.millisecondsSinceEpoch,
        );
        final deviceId = await tokenStore.getOrCreateDeviceFingerprint();
        await outboxDispatcher.enqueue(
          operationType: OutboxOperationType.crdtSync,
          httpMethod: 'POST',
          endpointPath: '/api/v1/sync/crdt',
          idempotencyKey: idempotencyKey,
          payload: <String, Object?>{
            'device_id': deviceId,
            'xp_g_counter': const <String, int>{},
            'gems_g_counter': const <String, int>{},
            'vocab_updates': <Map<String, Object?>>[
              vocabItemToCrdtJson(
                stagedItem,
                updatedAtUtc: nowUtc,
                fallbackNextReviewAtUtc: nowUtc,
              ),
            ],
          },
        );
        return Ok(VocabReviewOutcome(item: stagedItem, stagedOffline: true));
    }
  }

  static VocabItemDomainModel _scheduleOffline({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required SrsEngineMode srsMode,
    required DateTime reviewTimeUtc,
  }) {
    final normalized = item.copyWith(
      stability: item.stability.isFinite && item.stability > 0.0
          ? item.stability
          : 0.4,
      difficultyFsrs: item.difficultyFsrs.isFinite
          ? item.difficultyFsrs.clamp(1.0, 10.0)
          : 5.0,
      easinessFactor: item.easinessFactor.isFinite
          ? math.max(1.3, item.easinessFactor)
          : 2.5,
    );
    final engine = Sm2FsrsHybridEngine(mode: srsMode);
    final scheduled = srsMode == SrsEngineMode.fsrs6
        ? engine.scheduleFsrs6(
            item: normalized,
            grade: rating.wireValue,
            reviewTimeUtc: reviewTimeUtc,
          )
        : engine.scheduleReview(
            item: normalized,
            rating: rating.wireValue,
            reviewTimeUtc: reviewTimeUtc,
          );

    return scheduled.copyWith(
      stability: scheduled.stability.isFinite && scheduled.stability > 0.0
          ? scheduled.stability
          : 0.4,
      difficultyFsrs: scheduled.difficultyFsrs.isFinite
          ? scheduled.difficultyFsrs.clamp(1.0, 10.0)
          : 5.0,
      easinessFactor: scheduled.easinessFactor.isFinite
          ? math.max(1.3, scheduled.easinessFactor)
          : 2.5,
      nextReviewDateUtc: (scheduled.nextReviewDateUtc ?? reviewTimeUtc).toUtc(),
      lastReviewedAtUtc: (scheduled.lastReviewedAtUtc ?? reviewTimeUtc).toUtc(),
      updatedAtUtc: reviewTimeUtc.toUtc(),
    );
  }
}
