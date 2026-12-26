import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_state.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_state.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_state.dart';

VocabItemDomainModel _makeWord({
  required String id,
  required String word,
  required String translation,
  required DateTime nextReviewAtUtc,
  int repetition = 0,
  int interval = 0,
  bool isLeech = false,
}) => VocabItemDomainModel(
  id: id,
  userId: 'user-1',
  word: word,
  translation: translation,
  repetition: repetition,
  interval: interval,
  easinessFactor: 2.5,
  nextReviewDateUtc: nextReviewAtUtc,
  lapseCount: isLeech ? 5 : 0,
  stability: 2.0,
  difficultyFsrs: 5.0,
  consecutiveFailures: isLeech ? 5 : 0,
  isLeech: isLeech,
);

final class _RecordingVocabRepository() implements VocabRepository {
  Result<VocabListSnapshot, AppFailure> nextLoadResult = const Ok(
    VocabListSnapshot(items: [], total: 0),
  );
  Result<VocabCreateOutcome, AppFailure> nextAddResult = Err(
    AppFailure.unexpected(),
  );
  Result<VocabReviewOutcome, AppFailure> nextReviewResult = Err(
    AppFailure.unexpected(),
  );

  final List<String> addKeys = <String>[];
  final List<(VocabReviewRating, String)> reviewCalls =
      <(VocabReviewRating, String)>[];

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) async => nextLoadResult;

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) async {
    addKeys.add(idempotencyKey);
    return nextAddResult;
  }

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) async {
    reviewCalls.add((rating, idempotencyKey));
    return nextReviewResult;
  }
}

final class _FakeSyncRepository() implements SyncRepository {
  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();

  SyncStatusSnapshot _current = const SyncStatusSnapshot(
    status: SyncActivityStatus.idle,
  );
  Result<SyncOutcome, AppFailure> nextSyncResult = const Ok(
    SyncOutcome(didSync: false),
  );

  void emitStatus(SyncStatusSnapshot next) {
    _current = next;
    _controller.add(next);
  }

  @override
  SyncStatusSnapshot get currentStatus => _current;

  @override
  Future<void> dispose() async {
    await _controller.close();
  }

  @override
  Future<void> setOnline(bool online) async {
    emitStatus(
      SyncStatusSnapshot(
        status: online ? SyncActivityStatus.idle : SyncActivityStatus.offline,
      ),
    );
  }

  @override
  Future<void> stageOfflineDeltas({
    required int xpDelta,
    required int gemsDelta,
  }) async {}

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<Result<SyncOutcome, AppFailure>> syncNow({
    String? idempotencyKey,
  }) async => nextSyncResult;

  @override
  Stream<SyncStatusSnapshot> watchStatus() => _controller.stream;
}

void main() {
  final nowUtc = DateTime.utc(2026, 5, 1, 12);

  group('VocabCubit', () {
    late _RecordingVocabRepository repo;

    setUp(() {
      repo = _RecordingVocabRepository()
        ..nextLoadResult = Ok(
          VocabListSnapshot(
            items: [
              _makeWord(
                id: 'w-1',
                word: 'journey',
                translation: 'путешествие',
                nextReviewAtUtc: nowUtc.subtract(const Duration(hours: 1)),
              ),
              _makeWord(
                id: 'w-2',
                word: 'reliable',
                translation: 'надёжный',
                nextReviewAtUtc: nowUtc.add(const Duration(days: 20)),
                repetition: 5,
                interval: 20,
              ),
              _makeWord(
                id: 'w-3',
                word: 'ephemeral',
                translation: 'мимолётный',
                nextReviewAtUtc: nowUtc.add(const Duration(days: 1)),
                repetition: 1,
                interval: 1,
                isLeech: true,
              ),
            ],
            total: 3,
          ),
        );
    });

    blocTest<VocabCubit, VocabState>(
      'loads vocabulary and switches between due, all, and hard filters',
      build: () => VocabCubit(repo, UuidV7(), nowUtcProvider: () => nowUtc),
      act: (cubit) async {
        await cubit.load();
        cubit
          ..selectFilter(VocabFilter.all)
          ..selectFilter(VocabFilter.hard);
      },
      verify: (cubit) {
        final state = cubit.state as VocabLoaded;
        expect(state.dueCount, 1);
        expect(state.selectedFilter, VocabFilter.hard);
        expect(state.visibleItems.map((e) => e.word).toList(), ['ephemeral']);
        expect(
          state.snapshot.itemsForFilter(VocabFilter.due, nowUtc).length,
          1,
        );
        expect(
          state.snapshot.itemsForFilter(VocabFilter.all, nowUtc).length,
          3,
        );
      },
    );

    blocTest<VocabCubit, VocabState>(
      'validates word length locally, shows inline VOCAB_ALREADY_EXISTS, and reuses Idempotency-Key across retry',
      build: () => VocabCubit(repo, UuidV7(), nowUtcProvider: () => nowUtc),
      act: (cubit) async {
        await cubit.load();
        final invalidOk = await cubit.addWord(
          word: ' ',
          translation: 'тест',
          emptyWordMessage: 'Введите слово.',
          wordTooLongMessage: 'Слишком длинное слово.',
          emptyTranslationMessage: 'Введите перевод.',
          translationTooLongMessage: 'Слишком длинный перевод.',
        );
        expect(invalidOk, isFalse);

        repo.nextAddResult = Err(
          AppFailure.unexpected(
            errorCode: 'DATABASE_UNAVAILABLE',
            retryable: true,
          ),
        );
        await cubit.addWord(
          word: 'harbor',
          translation: 'гавань',
          emptyWordMessage: 'Введите слово.',
          wordTooLongMessage: 'Слишком длинное слово.',
          emptyTranslationMessage: 'Введите перевод.',
          translationTooLongMessage: 'Слишком длинный перевод.',
        );

        repo.nextAddResult = const Err(
          AppFailure(
            errorCode: 'VOCAB_ALREADY_EXISTS',
            clientAction: ClientAction.showInline,
            uiMessageRu: 'Такое слово уже есть в вашем словаре.',
            httpStatus: 409,
          ),
        );
        final dupOk = await cubit.addWord(
          word: 'harbor',
          translation: 'гавань',
          emptyWordMessage: 'Введите слово.',
          wordTooLongMessage: 'Слишком длинное слово.',
          emptyTranslationMessage: 'Введите перевод.',
          translationTooLongMessage: 'Слишком длинный перевод.',
        );
        expect(dupOk, isFalse);
      },
      verify: (cubit) {
        expect(repo.addKeys.length, 2);
        expect(repo.addKeys[0], repo.addKeys[1]);
        final state = cubit.state as VocabLoaded;
        expect(state.wordError, 'Такое слово уже есть в вашем словаре.');
      },
    );
  });

  group('VocabReviewCubit', () {
    late _RecordingVocabRepository repo;
    final dueItems = [
      _makeWord(
        id: 'w-1',
        word: 'anchor',
        translation: 'якорь',
        nextReviewAtUtc: nowUtc,
      ),
      _makeWord(
        id: 'w-2',
        word: 'beacon',
        translation: 'маяк',
        nextReviewAtUtc: nowUtc,
      ),
    ];

    setUp(() {
      repo = _RecordingVocabRepository()
        ..nextLoadResult = Ok(VocabListSnapshot(items: dueItems, total: 2));
    });

    blocTest<VocabReviewCubit, VocabReviewState>(
      'progresses through all ratings, reuses Idempotency-Key on same-rating retry, rotates on rating change, and completes',
      build: () => VocabReviewCubit(repo, UuidV7()),
      act: (cubit) async {
        await cubit.load();
        cubit.revealTranslation();
        repo.nextReviewResult = Err(AppFailure.unexpected(retryable: true));
        await cubit.rateCurrent(VocabReviewRating.again);

        repo.nextReviewResult = Err(AppFailure.unexpected(retryable: true));
        await cubit.rateCurrent(VocabReviewRating.again);

        repo.nextReviewResult = Ok(
          VocabReviewOutcome(item: dueItems[0], stagedOffline: true),
        );
        await cubit.rateCurrent(VocabReviewRating.hard);

        cubit.revealTranslation();
        repo.nextReviewResult = Ok(
          VocabReviewOutcome(item: dueItems[1], stagedOffline: false),
        );
        await cubit.rateCurrent(VocabReviewRating.easy);
      },
      verify: (cubit) {
        expect(repo.reviewCalls.length, 4);
        expect(repo.reviewCalls[0].$2, repo.reviewCalls[1].$2);
        expect(repo.reviewCalls[1].$2, isNot(repo.reviewCalls[2].$2));
        expect(repo.reviewCalls[2].$2, isNot(repo.reviewCalls[3].$2));
        final state = cubit.state as VocabReviewCompleted;
        expect(state.reviewedCount, 2);
        expect(state.anyStagedOffline, isTrue);
      },
    );
  });

  group('SyncCubit', () {
    late _FakeSyncRepository syncRepo;

    setUp(() {
      syncRepo = _FakeSyncRepository();
    });

    tearDown(() async {
      await syncRepo.dispose();
    });

    blocTest<SyncCubit, SyncState>(
      'tracks offline/syncing/idle transitions and surfaces banner-action conflicts',
      build: () => SyncCubit(syncRepo),
      act: (cubit) async {
        syncRepo
          ..emitStatus(
            const SyncStatusSnapshot(
              status: SyncActivityStatus.offline,
              pendingMutationCount: 1,
              hasPendingCrdt: true,
            ),
          )
          ..emitStatus(
            const SyncStatusSnapshot(
              status: SyncActivityStatus.syncing,
              pendingMutationCount: 1,
              hasPendingCrdt: true,
            ),
          )
          ..nextSyncResult = const Err(
            AppFailure(
              errorCode: 'CRDT_SYNC_CONFLICT',
              clientAction: ClientAction.showBanner,
              uiMessageRu: 'Конфликт синхронизации',
              httpStatus: 409,
            ),
          );
        await cubit.triggerSync();
      },
      verify: (cubit) {
        expect(cubit.state.snapshot.isSyncing, isTrue);
        expect(cubit.state.snapshot.shouldShowBanner, isTrue);
        expect(cubit.state.lastFailure?.errorCode, 'CRDT_SYNC_CONFLICT');
        expect(cubit.state.failureTick, 1);
      },
    );
  });
}
