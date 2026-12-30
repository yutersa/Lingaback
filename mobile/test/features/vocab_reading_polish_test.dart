import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_page.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_page.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_state.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_local_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_remote_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_repository_impl.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_page.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_state.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _FakeHttpAdapter(
  final Future<ResponseBody> Function(RequestOptions options) _handler,
) implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);
}

ResponseBody _jsonResponse(int statusCode, Object? payload) =>
    ResponseBody.fromString(
      payload == null ? '' : jsonEncode(payload),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

final class _NoopOutboxTransport() implements OutboxTransport {
  @override
  Future<OutboxSendResult> send({
    required String method,
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> payload,
  }) async => const OutboxSendSuccess();
}

final class _FakeSyncRepository() implements SyncRepository {
  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();

  @override
  SyncStatusSnapshot get currentStatus =>
      const SyncStatusSnapshot(status: SyncActivityStatus.idle);

  @override
  Future<void> dispose() async {
    await _controller.close();
  }

  @override
  Future<void> setOnline(bool online) async {}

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
  }) async => const Ok(SyncOutcome(didSync: false));

  @override
  Stream<SyncStatusSnapshot> watchStatus() => _controller.stream;
}

final class _FakeCrudVocabRepository(final List<VocabItemDomainModel> items)
    implements VocabRepository, VocabCrudPort {
  final List<
    ({
      String vocabId,
      String? word,
      String? translation,
      String? contextSentence,
      bool clearContextSentence,
      String idempotencyKey,
    })
  >
  updateCalls = [];
  final List<({String vocabId, String idempotencyKey})> deleteCalls = [];
  AppFailure? nextUpdateFailure;
  AppFailure? nextDeleteFailure;

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) async => Ok(VocabListSnapshot(items: List.of(items), total: items.length));

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) async {
    final created = VocabItemDomainModel(
      id: 'w-${items.length + 1}',
      userId: 'user-1',
      word: word,
      translation: translation,
      contextSentence: contextSentence,
      repetition: 0,
      interval: 0,
      easinessFactor: 2.5,
      nextReviewDateUtc: DateTime.utc(2026, 6, 1, 12),
      lapseCount: 0,
      stability: 0.4,
      difficultyFsrs: 5.0,
      consecutiveFailures: 0,
      isLeech: false,
    );
    items.add(created);
    return Ok(VocabCreateOutcome(item: created, stagedOffline: false));
  }

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) async => Ok(VocabReviewOutcome(item: item, stagedOffline: false));

  @override
  Future<Result<VocabItemDomainModel, AppFailure>> updateWord({
    required String vocabId,
    String? word,
    String? translation,
    String? contextSentence,
    bool clearContextSentence = false,
    required String idempotencyKey,
  }) async {
    updateCalls.add((
      vocabId: vocabId,
      word: word,
      translation: translation,
      contextSentence: contextSentence,
      clearContextSentence: clearContextSentence,
      idempotencyKey: idempotencyKey,
    ));
    if (nextUpdateFailure case final failure?) {
      return Err(failure);
    }
    final index = items.indexWhere((e) => e.id == vocabId);
    if (index < 0) {
      return Err(AppFailure.unexpected(errorCode: 'VOCAB_NOT_FOUND'));
    }
    final existing = items[index];
    final updated = VocabItemDomainModel(
      id: existing.id,
      userId: existing.userId,
      word: word ?? existing.word,
      translation: translation ?? existing.translation,
      contextSentence: clearContextSentence
          ? null
          : (contextSentence ?? existing.contextSentence),
      repetition: existing.repetition,
      interval: existing.interval,
      easinessFactor: existing.easinessFactor,
      nextReviewDateUtc: existing.nextReviewDateUtc,
      lapseCount: existing.lapseCount,
      stability: existing.stability,
      difficultyFsrs: existing.difficultyFsrs,
      consecutiveFailures: existing.consecutiveFailures,
      isLeech: existing.isLeech,
      lastReviewedAtUtc: existing.lastReviewedAtUtc,
      updatedAtUtc: DateTime.utc(2026, 6, 1, 13),
    );
    items[index] = updated;
    return Ok(updated);
  }

  @override
  Future<Result<void, AppFailure>> deleteWord({
    required String vocabId,
    required String idempotencyKey,
  }) async {
    deleteCalls.add((vocabId: vocabId, idempotencyKey: idempotencyKey));
    if (nextDeleteFailure case final failure?) {
      return Err(failure);
    }
    items.removeWhere((e) => e.id == vocabId);
    return const Ok<void, AppFailure>(null);
  }
}

final class _FakeLookupRepository() implements VocabLookupRepository {
  final List<String> queries = <String>[];

  @override
  Future<VocabLookupResult> lookup({
    required String query,
    String? contextSentence,
    bool includeOnline = false,
  }) async {
    queries.add(query);
    return VocabLookupResult(
      query: query,
      lemma: query.toLowerCase(),
      transcription: '/ˈhɑːrbər/',
      source: VocabLookupSource.offline,
      suggestions: const <VocabTranslationSuggestion>[
        VocabTranslationSuggestion(translation: 'гавань', partOfSpeech: 'n'),
        VocabTranslationSuggestion(translation: 'пристань', partOfSpeech: 'n'),
      ],
    );
  }
}

final class _RecordingReadingRepository({
  required final ReadingSessionSnapshot startSessionSnapshot,
  required final ReadingSessionSnapshot submitSessionSnapshot,
}) implements ReadingRepository {
  final List<
    ({
      String passageId,
      String sessionId,
      Map<String, List<String>> answers,
      int elapsedSeconds,
    })
  >
  draftSaves = [];
  int submitCount = 0;

  @override
  Future<Result<List<ReadingPassageSummary>, AppFailure>> listPassages({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async => const Ok(<ReadingPassageSummary>[]);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> startSession({
    required String passageId,
    required String idempotencyKey,
  }) async => Ok(startSessionSnapshot);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) async => Ok(startSessionSnapshot);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async {
    submitCount++;
    return Ok(submitSessionSnapshot);
  }

  @override
  Future<ReadingLocalDraft?> loadLocalDraft(String passageId) async => null;

  @override
  Future<void> saveLocalDraft({
    required String passageId,
    required String sessionId,
    required Map<String, List<String>> answersByQuestionId,
    required int elapsedSeconds,
  }) async {
    draftSaves.add((
      passageId: passageId,
      sessionId: sessionId,
      answers: {
        for (final entry in answersByQuestionId.entries)
          entry.key: List<String>.of(entry.value),
      },
      elapsedSeconds: elapsedSeconds,
    ));
  }

  @override
  Future<void> markPassageCompleted({
    required String passageId,
    required double accuracyRatio,
    required DateTime completedAtUtc,
  }) async {}
}

Future<void> _seedUserProfile(AppDatabase db) async {
  final nowMs = DateTime.utc(2026, 6, 1, 12).millisecondsSinceEpoch;
  await db.customStatement(
    '''
    INSERT INTO local_user_profile (
      user_id, email, display_name, native_language, target_language,
      current_level, elo_rating, calibration_exercises_completed, hearts,
      last_heart_regen_at_ms, gems, total_xp, daily_xp_earned, daily_goal_xp,
      current_streak, longest_streak, streak_freezes, subscription_tier,
      preferred_srs_mode, preferred_session_mode, interests_json, updated_at_ms
    ) VALUES (
      'user-1', 'user@example.com', 'Анна', 'ru', 'en',
      'B2', 1400, 10, 5,
      ?, 50, 200, 10, 50,
      4, 7, 1, 'free',
      'fsrs6', 'auto', '["travel"]', ?
    );
    ''',
    [nowMs, nowMs],
  );
}

VocabItemDomainModel _word({
  required String id,
  required String word,
  required String translation,
  String? contextSentence,
  DateTime? nextReviewDateUtc,
  DateTime? lastReviewedAtUtc,
  DateTime? updatedAtUtc,
  int repetition = 0,
  int interval = 0,
  bool isLeech = false,
}) => VocabItemDomainModel(
  id: id,
  userId: 'user-1',
  word: word,
  translation: translation,
  contextSentence: contextSentence,
  repetition: repetition,
  interval: interval,
  easinessFactor: 2.5,
  nextReviewDateUtc: nextReviewDateUtc ?? DateTime.utc(2026, 6, 1, 10),
  lapseCount: isLeech ? 5 : 0,
  stability: 2.0,
  difficultyFsrs: 5.0,
  consecutiveFailures: isLeech ? 5 : 0,
  isLeech: isLeech,
  lastReviewedAtUtc: lastReviewedAtUtc,
  updatedAtUtc: updatedAtUtc,
);

ReadingPassage _sampleReadingPassage() => const ReadingPassage(
  id: 'p-polish-1',
  title: 'Solar Observatories',
  subtitle: 'Tracking solar storms from high peaks',
  paragraphs: <ReadingParagraph>[
    ReadingParagraph(
      id: 'A',
      text: 'Astronomers built high-altitude stations to watch flares.',
    ),
    ReadingParagraph(
      id: 'B',
      text: 'Clear dry air improves optical sharpness across the horizon.',
    ),
  ],
  wordCount: 180,
  estimatedMinutes: 10,
  primaryInterest: 'science',
  interestCodes: <String>['science'],
  cefrLevel: CefrLevel.b2,
  difficultyElo: 1450,
  groups: <ReadingQuestionGroup>[
    ReadingQuestionGroup(
      id: 'g-1',
      sortOrder: 0,
      questionType: 'short_answer',
      selectionMode: 'single',
      instruction: 'Answer briefly.',
      hasWordBank: false,
      options: <String>[],
      questions: <ReadingQuestion>[
        ReadingQuestion(
          id: 'q-1',
          questionNumber: 1,
          text: 'What kind of air improves optical sharpness?',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1400,
        ),
        ReadingQuestion(
          id: 'q-2',
          questionNumber: 2,
          text: 'What phenomena did astronomers watch?',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1420,
        ),
      ],
    ),
  ],
);

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('Vocab CRDT fixes & case-insensitive SQLite matching', () {
    test('mergeAndSaveServerItems preserves server updated_at_ms, clears pending when server is newer/equal, and lets OutboxDispatcher clear pending local review', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedUserProfile(db);

      final serverUpdated = DateTime.utc(2026, 6, 1, 8, 30);
      final localReviewTime = DateTime.utc(2026, 6, 1, 10);
      final mergeNow = DateTime.utc(2026, 6, 1, 12);

      final local = VocabLocalDataSource(
        db,
        nowMsProvider: () => mergeNow.millisecondsSinceEpoch,
      );

      await local.upsertItem(
        _word(
          id: 'srv-1',
          word: 'Compass',
          translation: 'компас',
          repetition: 1,
          lastReviewedAtUtc: localReviewTime,
          updatedAtUtc: localReviewTime,
        ),
        syncStatus: 'pending',
        updatedAtMs: localReviewTime.millisecondsSinceEpoch,
      );

      await local.upsertItem(
        _word(
          id: 'srv-2',
          word: 'Anchor',
          translation: 'якорь',
          updatedAtUtc: DateTime.utc(2026, 6, 1, 8),
        ),
        syncStatus: 'pending',
        updatedAtMs: DateTime.utc(2026, 6, 1, 8).millisecondsSinceEpoch,
      );

      await local.mergeAndSaveServerItems(
        userId: 'user-1',
        serverItems: [
          _word(
            id: 'srv-1',
            word: 'compass',
            translation: 'компас',
            updatedAtUtc: serverUpdated,
          ),
          _word(
            id: 'srv-2',
            word: 'anchor',
            translation: 'якорь',
            updatedAtUtc: serverUpdated,
          ),
          _word(
            id: 'srv-3',
            word: 'lantern',
            translation: 'фонарь',
            repetition: 2,
            updatedAtUtc: serverUpdated,
          ),
          _word(
            id: 'srv-4',
            word: 'beacon',
            translation: 'маяк',
            repetition: 1,
          ),
        ],
      );

      final rows = await db
          .customSelect(
            'SELECT id, updated_at_ms, sync_status FROM local_vocab_items ORDER BY id ASC;',
          )
          .get();
      final byId = {
        for (final row in rows)
          row.read<String>('id'): (
            updatedAtMs: row.read<int>('updated_at_ms'),
            syncStatus: row.read<String>('sync_status'),
          ),
      };

      expect(byId['srv-3']?.updatedAtMs, serverUpdated.millisecondsSinceEpoch);
      expect(byId['srv-3']?.syncStatus, 'synced');
      expect(byId['srv-4']?.updatedAtMs, mergeNow.millisecondsSinceEpoch);
      expect(byId['srv-4']?.syncStatus, 'synced');
      expect(byId['srv-2']?.updatedAtMs, serverUpdated.millisecondsSinceEpoch);
      expect(byId['srv-2']?.syncStatus, 'synced');
      expect(
        byId['srv-1']?.updatedAtMs,
        localReviewTime.millisecondsSinceEpoch,
      );
      expect(byId['srv-1']?.syncStatus, 'pending');

      final dispatcher = OutboxDispatcher(
        db: db,
        transport: _NoopOutboxTransport(),
        uuidV7: UuidV7(),
      );
      addTearDown(dispatcher.dispose);
      await dispatcher.enqueue(
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: <String, Object?>{
          'vocab_updates': <Map<String, Object?>>[
            <String, Object?>{
              'word': 'compass',
              'updated_at': localReviewTime.toIso8601String(),
            },
          ],
        },
      );
      await dispatcher.drain();

      expect(await local.isItemPending('user-1', 'srv-1'), isFalse);
    });

    test('case-insensitive LOWER(word) matching prevents Apple/apple duplicates across upsert, lookup, update, and delete', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedUserProfile(db);

      final nowMs = DateTime.utc(2026, 6, 1, 12).millisecondsSinceEpoch;
      final local = VocabLocalDataSource(db, nowMsProvider: () => nowMs);

      await local.upsertItem(
        _word(
          id: 'w-upper',
          word: 'Apple',
          translation: 'яблоко',
          contextSentence: 'An Apple a day.',
        ),
        syncStatus: 'synced',
        updatedAtMs: nowMs,
      );
      expect(await local.hasWord('user-1', 'apple'), isTrue);
      expect(
        await local.hasWord('user-1', 'APPLE', excludeId: 'w-upper'),
        isFalse,
      );

      await local.upsertItem(
        _word(id: 'w-lower', word: 'apple', translation: 'яблочко'),
        syncStatus: 'synced',
        updatedAtMs: nowMs + 1000,
      );
      final afterUpsert = await local.readAllItems('user-1');
      expect(afterUpsert.length, 1);
      expect(afterUpsert.single.id, 'w-lower');
      expect(afterUpsert.single.word, 'apple');

      await local.updateLocalWord(
        _word(id: 'w-lower', word: 'Apple', translation: 'свежее яблоко'),
        syncStatus: 'synced',
        updatedAtMs: nowMs + 2000,
      );
      final afterUpdate = await local.readAllItems('user-1');
      expect(afterUpdate.length, 1);
      expect(afterUpdate.single.translation, 'свежее яблоко');
      expect(afterUpdate.single.contextSentence, isNull);

      await local.deleteLocalWord(
        userId: 'user-1',
        vocabId: 'nonexistent',
        word: 'APPLE',
      );
      expect(await local.readAllItems('user-1'), isEmpty);
    });

    test('loadVocab(dueOnly: true) merges local pending due cards, excludes pending future-reviewed cards, and supports PATCH/DELETE CRUD', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedUserProfile(db);

      final nowUtc = DateTime.utc(2026, 6, 1, 12);
      Map<String, Object?>? capturedPatchBody;
      String? capturedPatchKey;
      String? capturedDeleteKey;

      final tokenStore = InMemoryTokenStore(
        accessToken: 'jwt-1',
        deviceFingerprint: 'device-vocab-polish-1',
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        enforceReleaseUrlCheck: false,
        onForceLogout: () async {},
        httpClientAdapter: _FakeHttpAdapter((options) async {
          if (options.path == '/api/v1/vocab' && options.method == 'GET') {
            return _jsonResponse(200, <String, Object?>{
              'items': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'srv-due-1',
                  'user_id': 'user-1',
                  'word': 'glacier',
                  'translation': 'ледник',
                  'stability': 1.2,
                  'difficulty_fsrs': 5.0,
                  'easiness_factor': 2.5,
                  'interval_days': 1,
                  'repetition': 1,
                  'lapse_count': 0,
                  'consecutive_failures': 0,
                  'is_leech': false,
                  'next_review_at': '2026-06-01T11:00:00Z',
                  'updated_at': '2026-06-01T09:00:00Z',
                },
                <String, Object?>{
                  'id': 'srv-due-reviewed',
                  'user_id': 'user-1',
                  'word': 'harbor',
                  'translation': 'гавань',
                  'stability': 1.0,
                  'difficulty_fsrs': 5.0,
                  'easiness_factor': 2.5,
                  'interval_days': 1,
                  'repetition': 0,
                  'lapse_count': 0,
                  'consecutive_failures': 0,
                  'is_leech': false,
                  'next_review_at': '2026-06-01T10:00:00Z',
                  'updated_at': '2026-06-01T08:00:00Z',
                },
              ],
              'total': 2,
            });
          }
          if (options.path == '/api/v1/vocab/srv-due-1' &&
              options.method == 'PATCH') {
            capturedPatchBody = options.data as Map<String, Object?>;
            capturedPatchKey = options.headers['Idempotency-Key']?.toString();
            return _jsonResponse(200, <String, Object?>{
              'id': 'srv-due-1',
              'user_id': 'user-1',
              'word': 'Glacier',
              'translation': 'горный ледник',
              'context_sentence': null,
              'stability': 1.2,
              'difficulty_fsrs': 5.0,
              'easiness_factor': 2.5,
              'interval_days': 1,
              'repetition': 1,
              'lapse_count': 0,
              'consecutive_failures': 0,
              'is_leech': false,
              'next_review_at': '2026-06-01T11:00:00Z',
              'updated_at': '2026-06-01T12:05:00Z',
            });
          }
          if (options.path == '/api/v1/vocab/srv-due-1' &&
              options.method == 'DELETE') {
            capturedDeleteKey = options.headers['Idempotency-Key']?.toString();
            return _jsonResponse(204, null);
          }
          return _jsonResponse(404, const <String, Object?>{});
        }),
      );
      addTearDown(apiClient.dio.close);

      final dispatcher = OutboxDispatcher(
        db: db,
        transport: _NoopOutboxTransport(),
        uuidV7: UuidV7(),
        initialOnline: false,
      );
      addTearDown(dispatcher.dispose);

      final local = VocabLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      );
      await local.upsertItem(
        _word(
          id: 'local-due-pending',
          word: 'aurora',
          translation: 'сияние',
          nextReviewDateUtc: nowUtc.subtract(const Duration(minutes: 5)),
          updatedAtUtc: nowUtc,
        ),
        syncStatus: 'pending',
        updatedAtMs: nowUtc.millisecondsSinceEpoch,
      );
      await local.upsertItem(
        _word(
          id: 'srv-due-reviewed',
          word: 'harbor',
          translation: 'гавань',
          repetition: 2,
          nextReviewDateUtc: nowUtc.add(const Duration(days: 5)),
          lastReviewedAtUtc: nowUtc,
          updatedAtUtc: nowUtc,
        ),
        syncStatus: 'pending',
        updatedAtMs: nowUtc.millisecondsSinceEpoch,
      );
      await local.upsertItem(
        _word(
          id: 'cached-synced-future',
          word: 'meadow',
          translation: 'луг',
          nextReviewDateUtc: nowUtc.add(const Duration(days: 10)),
          updatedAtUtc: nowUtc,
        ),
        syncStatus: 'synced',
        updatedAtMs: nowUtc.millisecondsSinceEpoch,
      );

      final repo = VocabRepositoryImpl(
        VocabRemoteDataSource(apiClient),
        local,
        outboxDispatcher: dispatcher,
        tokenStore: tokenStore,
        nowUtcProvider: () => nowUtc,
      );

      final dueResult = await repo.loadVocab(dueOnly: true);
      final dueSnapshot = dueResult.valueOrNull;
      expect(dueSnapshot, isNotNull);
      expect(dueSnapshot?.items.map((item) => item.word).toList(), <String>[
        'glacier',
        'aurora',
      ]);

      final allCached = await local.readAllItems('user-1');
      expect(
        allCached.any((item) => item.id == 'cached-synced-future'),
        isTrue,
      );

      final patchKey = UuidV7().generate();
      final patchResult = await repo.updateWord(
        vocabId: 'srv-due-1',
        word: 'Glacier',
        translation: 'горный ледник',
        clearContextSentence: true,
        idempotencyKey: patchKey,
      );
      expect(patchResult.valueOrNull?.translation, 'горный ледник');
      expect(capturedPatchKey, patchKey);
      expect(capturedPatchBody, const <String, Object?>{
        'word': 'Glacier',
        'translation': 'горный ледник',
        'clear_context_sentence': true,
      });

      final deleteKey = UuidV7().generate();
      final deleteResult = await repo.deleteWord(
        vocabId: 'srv-due-1',
        idempotencyKey: deleteKey,
      );
      expect(deleteResult.isOk, isTrue);
      expect(capturedDeleteKey, deleteKey);
      expect(await local.hasWord('user-1', 'glacier'), isFalse);
    });
  });

  group('VocabCubit & VocabPage search, edit, delete, and lazy SliverList', () {
    final nowUtc = DateTime.utc(2026, 6, 1, 12);

    test('VocabCubit filters case-insensitively across word/translation/context and edits/deletes via VocabCrudPort', () async {
      final repo = _FakeCrudVocabRepository([
        _word(
          id: 'w-1',
          word: 'Harbor',
          translation: 'гавань',
          contextSentence: 'Boats anchored in the quiet bay.',
          nextReviewDateUtc: nowUtc,
        ),
        _word(
          id: 'w-2',
          word: 'Compass',
          translation: 'компас',
          contextSentence: 'Always carry a magnetic needle.',
          nextReviewDateUtc: nowUtc,
        ),
      ]);
      final cubit = VocabCubit(repo, UuidV7(), nowUtcProvider: () => nowUtc);
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.supportsWordCrud, isTrue);

      cubit.setSearchQuery('гав');
      expect(
        (cubit.state as VocabLoaded).visibleItems.map((e) => e.id).toList(),
        <String>['w-1'],
      );

      cubit.setSearchQuery('MAGNETIC');
      expect(
        (cubit.state as VocabLoaded).visibleItems.map((e) => e.id).toList(),
        <String>['w-2'],
      );

      cubit.setSearchQuery('');
      final edited = await cubit.editWord(
        original: repo.items.first,
        word: 'Harbor',
        translation: 'бухта',
        contextSentence: '',
        emptyWordMessage: 'empty',
        wordTooLongMessage: 'long',
        emptyTranslationMessage: 'empty',
        translationTooLongMessage: 'long',
      );
      expect(edited, isTrue);
      expect(repo.updateCalls.single.word, isNull);
      expect(repo.updateCalls.single.translation, 'бухта');
      expect(repo.updateCalls.single.clearContextSentence, isTrue);
      expect(
        (cubit.state as VocabLoaded).snapshot.items.first.translation,
        'бухта',
      );

      repo.nextDeleteFailure = const AppFailure(
        errorCode: 'INTERNAL_SERVER_ERROR',
        clientAction: ClientAction.showBanner,
        uiMessageRu: 'Ошибка удаления',
        httpStatus: 500,
      );
      final failedDelete = await cubit.deleteWord('w-2');
      expect(failedDelete, isFalse);
      expect(
        (cubit.state as VocabLoaded).bannerFailure?.errorCode,
        'INTERNAL_SERVER_ERROR',
      );

      repo.nextDeleteFailure = null;
      final deleted = await cubit.deleteWord('w-2');
      expect(deleted, isTrue);
      expect(repo.deleteCalls.length, 2);
      expect(
        repo.deleteCalls[0].idempotencyKey,
        repo.deleteCalls[1].idempotencyKey,
      );
      expect(
        (cubit.state as VocabLoaded).snapshot.items.map((e) => e.id).toList(),
        <String>['w-1'],
      );
    });

    testWidgets(
      'VocabPage uses SliverList, filters via matte search bar, opens edit sheet with suggestions, and confirms delete',
      (WidgetTester tester) async {
        final syncRepo = _FakeSyncRepository();
        addTearDown(syncRepo.dispose);
        final lookupRepo = _FakeLookupRepository();
        final vocabRepo = _FakeCrudVocabRepository([
          _word(
            id: 'w-1',
            word: 'harbor',
            translation: 'гавань',
            contextSentence: 'Calm harbor waters.',
            nextReviewDateUtc: nowUtc,
          ),
          _word(
            id: 'w-2',
            word: 'glacier',
            translation: 'ледник',
            nextReviewDateUtc: nowUtc,
          ),
        ]);

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<VocabLookupRepository>.value(
                value: lookupRepo,
              ),
            ],
            child: BlocProvider<SyncCubit>(
              create: (_) => SyncCubit(syncRepo),
              child: MaterialApp(
                locale: const Locale('ru'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: AppTheme.dark,
                home: BlocProvider<VocabCubit>(
                  create: (_) {
                    final cubit = VocabCubit(
                      vocabRepo,
                      UuidV7(),
                      nowUtcProvider: () => nowUtc,
                    );
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: const VocabPage(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CustomScrollView), findsOneWidget);
        expect(find.byType(SliverList), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, 'nonexistent');
        await tester.pumpAndSettle();
        expect(find.text('По запросу ничего не найдено'), findsOneWidget);

        await tester.tap(find.byTooltip('Закрыть'));
        await tester.pumpAndSettle();
        expect(find.text('harbor'), findsOneWidget);
        expect(find.text('glacier'), findsOneWidget);

        await tester.tap(find.text('harbor'));
        await tester.pumpAndSettle();
        expect(find.text('Изменить'), findsOneWidget);
        expect(find.text('Удалить'), findsOneWidget);

        await tester.tap(find.text('Изменить'));
        await tester.pumpAndSettle();
        expect(find.text('Редактировать слово'), findsOneWidget);
        expect(find.text('пристань'), findsOneWidget);

        await tester.tap(find.text('пристань'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(vocabRepo.updateCalls.length, 1);
        expect(find.text('гавань, пристань'), findsOneWidget);

        await tester.tap(find.text('Удалить'));
        await tester.pumpAndSettle();
        expect(find.text('Удалить слово?'), findsOneWidget);
        expect(
          find.text('Слово «harbor» и его история повторений будут удалены.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Удалить').last);
        await tester.pumpAndSettle();
        expect(vocabRepo.deleteCalls.length, 1);
        expect(find.text('harbor'), findsNothing);
        expect(find.text('glacier'), findsOneWidget);
      },
    );
  });

  group('Reading polish, debounce, timer isolation, empty submit & review', () {
    testWidgets('ReadingListPage omits ghost technology filter chip', (
      WidgetTester tester,
    ) async {
      final syncRepo = _FakeSyncRepository();
      addTearDown(syncRepo.dispose);
      final passage = _sampleReadingPassage();
      final repo = _RecordingReadingRepository(
        startSessionSnapshot: ReadingSessionSnapshot(
          id: 'rs-0',
          userId: 'user-1',
          status: ReadingSessionStatus.inProgress,
          totalQuestions: 2,
          correctCount: 0,
          accuracyRatio: 0,
          xpEarned: 0,
          gemsAwarded: 0,
          durationSeconds: 0,
          passage: passage,
          evaluations: const <ReadingAnswerEvaluation>[],
          startedAtUtc: DateTime.utc(2026, 6, 1, 10),
        ),
        submitSessionSnapshot: ReadingSessionSnapshot(
          id: 'rs-0',
          userId: 'user-1',
          status: ReadingSessionStatus.completed,
          totalQuestions: 2,
          correctCount: 0,
          accuracyRatio: 0,
          xpEarned: 0,
          gemsAwarded: 0,
          durationSeconds: 0,
          passage: passage,
          evaluations: const <ReadingAnswerEvaluation>[],
          startedAtUtc: DateTime.utc(2026, 6, 1, 10),
        ),
      );

      await tester.pumpWidget(
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(syncRepo),
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: BlocProvider<ReadingListCubit>(
              create: (_) {
                final cubit = ReadingListCubit(repo);
                unawaited(cubit.load());
                return cubit;
              },
              child: const ReadingListPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Наука и технологии'), findsOneWidget);
      expect(find.text('Технологии'), findsNothing);
    });

    testWidgets(
      'ReadingSessionCubit debounces draft saves by 600ms, flushes on submit, and isolates 1s timer ticks from BLoC state emissions',
      (WidgetTester tester) async {
        final passage = _sampleReadingPassage();
        final repo = _RecordingReadingRepository(
          startSessionSnapshot: ReadingSessionSnapshot(
            id: 'rs-1',
            userId: 'user-1',
            status: ReadingSessionStatus.inProgress,
            totalQuestions: 2,
            correctCount: 0,
            accuracyRatio: 0,
            xpEarned: 0,
            gemsAwarded: 0,
            durationSeconds: 0,
            passage: passage,
            evaluations: const <ReadingAnswerEvaluation>[],
            startedAtUtc: DateTime.utc(2026, 6, 1, 10),
          ),
          submitSessionSnapshot: ReadingSessionSnapshot(
            id: 'rs-1',
            userId: 'user-1',
            status: ReadingSessionStatus.completed,
            totalQuestions: 2,
            correctCount: 1,
            accuracyRatio: 0.5,
            xpEarned: 25,
            gemsAwarded: 5,
            durationSeconds: 5,
            passage: passage,
            evaluations: const <ReadingAnswerEvaluation>[],
            startedAtUtc: DateTime.utc(2026, 6, 1, 10),
            completedAtUtc: DateTime.utc(2026, 6, 1, 10, 5),
          ),
        );

        final cubit = ReadingSessionCubit(repo, UuidV7());
        addTearDown(cubit.close);

        await cubit.load(passage.id);
        expect(repo.draftSaves.length, 1);

        final emittedAfterLoad = <ReadingSessionState>[];
        final sub = cubit.stream.listen(emittedAfterLoad.add);
        addTearDown(sub.cancel);

        await tester.pump(const Duration(seconds: 4));
        expect(cubit.elapsedSecondsListenable.value, 4);
        expect(emittedAfterLoad, isEmpty);

        cubit.setTimerPaused(true);
        await tester.pump(const Duration(seconds: 3));
        expect(cubit.elapsedSecondsListenable.value, 4);

        cubit.setTimerPaused(false);
        await tester.pump(const Duration(seconds: 1));
        expect(cubit.elapsedSecondsListenable.value, 5);

        final savesBeforeTyping = repo.draftSaves.length;
        cubit
          ..setTextAnswer('q-1', 'c')
          ..setTextAnswer('q-1', 'cl')
          ..setTextAnswer('q-1', 'cle')
          ..setTextAnswer('q-1', 'clear');
        await tester.pump(const Duration(milliseconds: 500));
        expect(repo.draftSaves.length, savesBeforeTyping);

        await tester.pump(const Duration(milliseconds: 150));
        expect(repo.draftSaves.length, savesBeforeTyping + 1);
        expect(repo.draftSaves.last.answers['q-1'], const <String>['clear']);

        cubit.setTextAnswer('q-2', 'flares');
        await tester.pump(const Duration(milliseconds: 100));
        expect(repo.draftSaves.length, savesBeforeTyping + 1);

        await cubit.submit();
        expect(repo.draftSaves.length, savesBeforeTyping + 2);
        expect(repo.draftSaves.last.answers['q-2'], const <String>['flares']);

        await tester.pump(const Duration(seconds: 2));
        expect(repo.draftSaves.length, savesBeforeTyping + 2);
      },
    );

    testWidgets(
      'ReadingSessionPage confirms empty submit via EditorialConfirmDialog and shows user and expected answers in review',
      (WidgetTester tester) async {
        final passage = _sampleReadingPassage();
        final repo = _RecordingReadingRepository(
          startSessionSnapshot: ReadingSessionSnapshot(
            id: 'rs-review',
            userId: 'user-1',
            status: ReadingSessionStatus.inProgress,
            totalQuestions: 2,
            correctCount: 0,
            accuracyRatio: 0,
            xpEarned: 0,
            gemsAwarded: 0,
            durationSeconds: 0,
            passage: passage,
            evaluations: const <ReadingAnswerEvaluation>[],
            startedAtUtc: DateTime.utc(2026, 6, 1, 10),
          ),
          submitSessionSnapshot: ReadingSessionSnapshot(
            id: 'rs-review',
            userId: 'user-1',
            status: ReadingSessionStatus.completed,
            totalQuestions: 2,
            correctCount: 1,
            accuracyRatio: 0.5,
            xpEarned: 25,
            gemsAwarded: 5,
            durationSeconds: 10,
            passage: passage,
            evaluations: const <ReadingAnswerEvaluation>[
              ReadingAnswerEvaluation(
                questionId: 'q-1',
                userAnswers: <String>['dry air'],
                correctAnswer: 'clear dry air',
                correctAnswers: <String>['clear dry air'],
                isCorrect: false,
                explanation: 'Paragraph B specifies clear dry air.',
              ),
              ReadingAnswerEvaluation(
                questionId: 'q-2',
                userAnswers: <String>[],
                correctAnswer: 'flares',
                correctAnswers: <String>['flares'],
                isCorrect: false,
                explanation: 'Paragraph A mentions flares.',
              ),
            ],
            startedAtUtc: DateTime.utc(2026, 6, 1, 10),
            completedAtUtc: DateTime.utc(2026, 6, 1, 10, 10),
          ),
        );

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: BlocProvider<ReadingSessionCubit>(
              create: (_) {
                final cubit = ReadingSessionCubit(repo, UuidV7());
                unawaited(cubit.load(passage.id));
                return cubit;
              },
              child: ReadingSessionPage(passageId: passage.id),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('10:00'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('09:58'), findsOneWidget);

        await tester.tap(find.text('Проверить ответы'));
        await tester.pumpAndSettle();
        expect(find.text('Отправить без ответов?'), findsOneWidget);
        expect(
          find.text(
            'Вы пока не ответили ни на один вопрос. Всё равно завершить проверку?',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Отмена'));
        await tester.pumpAndSettle();
        expect(repo.submitCount, 0);

        await tester.tap(find.text('Проверить ответы'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Отправить'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(repo.submitCount, 1);
        expect(find.text('Ваш ответ: dry air'), findsOneWidget);
        expect(find.text('Правильный ответ: clear dry air'), findsOneWidget);
        expect(find.text('Ваш ответ: Нет ответа'), findsOneWidget);
        expect(find.text('Правильный ответ: flares'), findsOneWidget);
      },
    );
  });
}
