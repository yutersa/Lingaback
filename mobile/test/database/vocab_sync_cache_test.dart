import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_local_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/connectivity_monitor.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_local_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_remote_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_repository_impl.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_local_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_remote_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_repository_impl.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';

import 'sqlite_test_bootstrap.dart';

typedef _HttpHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Map<String, Object?>? bodyMap,
);

final class _FakeHttpAdapter(final _HttpHandler _handler)
    implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Map<String, Object?>? bodyMap;
    if (options.data case final Map<Object?, Object?> rawMap) {
      bodyMap = {
        for (final entry in rawMap.entries)
          if (entry.key case final String k) k: entry.value,
      };
    } else if (requestStream != null) {
      final bytes = await requestStream.expand((chunk) => chunk).toList();
      if (bytes.isNotEmpty) {
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is Map<Object?, Object?>) {
          bodyMap = {
            for (final entry in decoded.entries)
              if (entry.key case final String k) k: entry.value,
          };
        }
      }
    }
    return await _handler(options, bodyMap);
  }

  @override
  void close({bool force = false}) {}
}

final class _FakeConnectivityMonitor({bool initialOnline = true})
    implements ConnectivityMonitor {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online = initialOnline;

  void emitOnline(bool online) {
    _online = online;
    _controller.add(online);
  }

  @override
  Future<bool> checkOnline() async => _online;

  @override
  Future<void> dispose() async {
    await _controller.close();
  }

  @override
  Stream<bool> get onOnlineChanged => _controller.stream;
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

ErrorCatalogRegistry _testCatalog() => ErrorCatalogRegistry.fromJsonString(
  jsonEncode({
    'errors': {
      'DATABASE_UNAVAILABLE': {
        'code': 'DATABASE_UNAVAILABLE',
        'http_status': 503,
        'domain': 'system',
        'retryable': true,
        'client_action': 'queue_retry',
        'description_en': 'db down',
        'ui_message_ru': 'База временно недоступна',
      },
      'VOCAB_ALREADY_EXISTS': {
        'code': 'VOCAB_ALREADY_EXISTS',
        'http_status': 409,
        'domain': 'vocab',
        'retryable': false,
        'client_action': 'show_inline',
        'description_en': 'exists',
        'ui_message_ru': 'Такое слово уже есть в вашем словаре.',
      },
      'CRDT_SYNC_CONFLICT': {
        'code': 'CRDT_SYNC_CONFLICT',
        'http_status': 409,
        'domain': 'sync',
        'retryable': false,
        'client_action': 'show_banner',
        'description_en': 'conflict',
        'ui_message_ru': 'Конфликт синхронизации — данные обновлены с сервера.',
      },
    },
  }),
);

UserDomainModel _makeUser({
  String id = 'user-1',
  int hearts = 2,
  int gems = 100,
  int totalXp = 250,
  int dailyXpEarned = 20,
  DateTime? lastHeartRegenTimeUtc,
}) =>
    UserDomainModel.createNew(
      id: id,
      email: 'user@example.com',
      displayName: 'Анна',
      nativeLanguage: 'ru',
      targetLanguage: 'en',
      eloRating: 1150,
    ).copyWith(
      hearts: hearts,
      gems: gems,
      totalXp: totalXp,
      dailyXpEarned: dailyXpEarned,
      lastHeartRegenTimeUtc:
          lastHeartRegenTimeUtc ?? DateTime.utc(2026, 5, 1, 8, 30),
    );

Map<String, Object?> _vocabJson({
  required String id,
  required String word,
  required String translation,
  int repetition = 0,
  int intervalDays = 0,
  double stability = 0.4,
  double difficultyFsrs = 5.0,
  double easinessFactor = 2.5,
  int lapseCount = 0,
  int consecutiveFailures = 0,
  bool isLeech = false,
  String? lastReviewedAt,
  String nextReviewAt = '2026-05-01T10:00:00Z',
  String updatedAt = '2026-05-01T10:00:00Z',
}) => {
  'id': id,
  'user_id': 'user-1',
  'word': word,
  'translation': translation,
  'stability': stability,
  'difficulty_fsrs': difficultyFsrs,
  'easiness_factor': easinessFactor,
  'interval_days': intervalDays,
  'repetition': repetition,
  'lapse_count': lapseCount,
  'consecutive_failures': consecutiveFailures,
  'is_leech': isLeech,
  'last_reviewed_at': lastReviewedAt,
  'next_review_at': nextReviewAt,
  'updated_at': updatedAt,
};

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('Vocab & CRDT Sync Drift Cache', () {
    late AppDatabase db;
    late InMemoryTokenStore tokenStore;
    late OutboxDispatcher dispatcher;
    late _FakeConnectivityMonitor connectivity;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tokenStore = InMemoryTokenStore(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'device-abc-1234',
      );
      connectivity = _FakeConnectivityMonitor();
      await LearnLocalDataSource(db).upsertProfile(_makeUser());
    });

    tearDown(() async {
      await dispatcher.dispose();
      await connectivity.dispose();
      await db.close();
    });

    test('stages offline word add and offline SRS review in SQLite + outbox and resolves server UUID collision', () async {
      final nowUtc = DateTime.utc(2026, 5, 1, 12);
      var isServerOffline = true;

      final apiClient = ApiClient(
        tokenStore: tokenStore,
        errorCatalogRegistry: _testCatalog(),
        onForceLogout: () async {},
        baseUrl: 'https://api.example.com',
        enforceReleaseUrlCheck: false,
        httpClientAdapter: _FakeHttpAdapter((options, body) async {
          if (isServerOffline) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'offline',
            );
          }
          if (options.path == '/api/v1/vocab' && options.method == 'GET') {
            return _jsonResponse(200, {
              'items': [
                _vocabJson(
                  id: 'server-uuid-999',
                  word: 'journey',
                  translation: 'путешествие',
                ),
              ],
              'total': 1,
            });
          }
          return _jsonResponse(200, {});
        }),
      );

      dispatcher = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
        initialOnline: false,
      );
      final vocabRepo = VocabRepositoryImpl(
        VocabRemoteDataSource(apiClient),
        VocabLocalDataSource(
          db,
          nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        ),
        outboxDispatcher: dispatcher,
        tokenStore: tokenStore,
        uuidV7: UuidV7(),
        nowUtcProvider: () => nowUtc,
      );

      final addResult = await vocabRepo.addWord(
        word: 'journey',
        translation: 'путешествие',
        idempotencyKey: UuidV7().generate(),
      );
      final created = switch (addResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected Ok, got $failure'),
      };
      expect(created.stagedOffline, isTrue);
      expect(created.item.word, 'journey');
      expect(created.item.stability, greaterThan(0.0));

      final dupResult = await vocabRepo.addWord(
        word: 'Journey',
        translation: 'путешествие',
        idempotencyKey: UuidV7().generate(),
      );
      expect(dupResult.failureOrNull?.errorCode, 'VOCAB_ALREADY_EXISTS');
      expect(dupResult.failureOrNull?.clientAction, ClientAction.showInline);

      final reviewResult = await vocabRepo.submitReview(
        item: created.item,
        rating: VocabReviewRating.good,
        idempotencyKey: UuidV7().generate(),
      );
      final reviewed = switch (reviewResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected Ok, got $failure'),
      };
      expect(reviewed.stagedOffline, isTrue);
      expect(reviewed.item.repetition, 1);
      expect(reviewed.item.interval, greaterThanOrEqualTo(1));
      expect(reviewed.item.stability, greaterThan(0.0));

      final outboxRows = await db
          .customSelect(
            'SELECT operation_type, idempotency_key, payload_json FROM offline_mutation_outbox ORDER BY outbox_id ASC;',
          )
          .get();
      expect(outboxRows.length, 2);
      expect(outboxRows[0].read<String>('operation_type'), 'vocab_create');
      expect(outboxRows[1].read<String>('operation_type'), 'crdt_sync');
      expect(
        UuidV7.isValid(outboxRows[0].read<String>('idempotency_key')),
        isTrue,
      );
      expect(
        UuidV7.isValid(outboxRows[1].read<String>('idempotency_key')),
        isTrue,
      );

      final crdtPayload = jsonDecode(
        outboxRows[1].read<String>('payload_json'),
      ) as Map<String, Object?>;
      expect(crdtPayload.containsKey('hearts'), isFalse);
      expect(crdtPayload['xp_g_counter'], isEmpty);
      expect(crdtPayload['gems_g_counter'], isEmpty);

      isServerOffline = false;
      final syncedList = await vocabRepo.loadVocab();
      final snapshot = switch (syncedList) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected Ok, got $failure'),
      };
      expect(snapshot.items.length, 1);
      expect(snapshot.items.first.id, 'server-uuid-999');
      expect(snapshot.items.first.repetition, 1);

      final dbRows = await db
          .customSelect('SELECT id, sync_status FROM local_vocab_items;')
          .get();
      expect(dbRows.length, 1);
      expect(dbRows.first.read<String>('id'), 'server-uuid-999');
      expect(dbRows.first.read<String>('sync_status'), 'pending');

      apiClient.dio.close();
    });

    test('syncNow stages non-negative CRDT G-counters, reuses Idempotency-Key across retry, clears pending flags, and NEVER mutates hearts', () async {
      final nowUtc = DateTime.utc(2026, 5, 1, 13);
      final regenBefore = DateTime.utc(2026, 5, 1, 8, 30);
      final seenSyncKeys = <String>[];
      var failNextSync = true;
      Map<String, Object?>? lastSyncBody;

      final apiClient = ApiClient(
        tokenStore: tokenStore,
        errorCatalogRegistry: _testCatalog(),
        onForceLogout: () async {},
        baseUrl: 'https://api.example.com',
        enforceReleaseUrlCheck: false,
        httpClientAdapter: _FakeHttpAdapter((options, body) async {
          if (options.path == '/api/v1/sync/crdt') {
            seenSyncKeys.add(options.headers['Idempotency-Key'].toString());
            lastSyncBody = body;
            if (failNextSync) {
              return _jsonResponse(503, {
                'error_code': 'DATABASE_UNAVAILABLE',
                'message': 'transient outage',
              });
            }
            return _jsonResponse(200, {
              'merged_xp_delta': 45,
              'merged_gems_delta': 10,
              'merged_vocab_count': 1,
              'balance': {
                'gems': 110,
                'total_xp': 295,
                'daily_xp_earned': 65,
                'daily_goal_xp': 50,
                'hearts': 5,
                'last_heart_regen_at': '2026-05-01T12:45:00Z',
                'current_streak': 4,
                'longest_streak': 7,
                'streak_freezes': 1,
                'subscription_tier': 'free',
              },
            });
          }
          return _jsonResponse(200, {});
        }),
      );

      dispatcher = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
      );
      final syncLocal = SyncLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      );
      final vocabLocal = VocabLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      );
      await vocabLocal.upsertItem(
        VocabItemDomainModel(
          id: 'v-1',
          userId: 'user-1',
          word: 'harbor',
          translation: 'гавань',
          repetition: 2,
          interval: 6,
          easinessFactor: 2.5,
          nextReviewDateUtc: nowUtc.add(const Duration(days: 6)),
          lapseCount: 0,
          stability: 6.2,
          difficultyFsrs: 4.3,
          consecutiveFailures: 0,
          isLeech: false,
          lastReviewedAtUtc: nowUtc,
        ),
        syncStatus: 'pending',
        updatedAtMs: nowUtc.millisecondsSinceEpoch,
      );

      final syncRepo = SyncRepositoryImpl(
        remoteDataSource: SyncRemoteDataSource(apiClient),
        localDataSource: syncLocal,
        outboxDispatcher: dispatcher,
        connectivityMonitor: connectivity,
        tokenStore: tokenStore,
      );

      await expectLater(
        syncRepo.stageOfflineDeltas(xpDelta: -5, gemsDelta: 0),
        throwsArgumentError,
      );

      await syncRepo.stageOfflineDeltas(xpDelta: 45, gemsDelta: 10);

      final firstTry = await syncRepo.syncNow();
      expect(firstTry.failureOrNull?.errorCode, 'DATABASE_UNAVAILABLE');

      failNextSync = false;
      final secondTry = await syncRepo.syncNow();
      final outcome = switch (secondTry) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected Ok, got $failure'),
      };
      expect(outcome.didSync, isTrue);
      expect(outcome.mergedXpDelta, 45);
      expect(outcome.mergedGemsDelta, 10);
      expect(outcome.mergedVocabCount, 1);

      expect(seenSyncKeys.length, 2);
      expect(seenSyncKeys[0], seenSyncKeys[1]);
      expect(UuidV7.isValid(seenSyncKeys.first), isTrue);

      expect(lastSyncBody, isNotNull);
      expect(lastSyncBody?.containsKey('hearts'), isFalse);
      expect(lastSyncBody?['device_id'], 'device-abc-1234');
      expect(lastSyncBody?['xp_g_counter'], isEmpty);
      expect(lastSyncBody?['gems_g_counter'], isEmpty);

      final profileRow = await db
          .customSelect(
            'SELECT hearts, last_heart_regen_at_ms, gems, total_xp, current_streak FROM local_user_profile WHERE user_id = ?;',
            variables: [Variable.withString('user-1')],
          )
          .getSingle();
      expect(profileRow.read<int>('hearts'), 2);
      expect(
        profileRow.read<int>('last_heart_regen_at_ms'),
        regenBefore.millisecondsSinceEpoch,
      );
      expect(profileRow.read<int>('gems'), 110);
      expect(profileRow.read<int>('total_xp'), 295);
      expect(profileRow.read<int>('current_streak'), 4);

      final vocabRow = await db
          .customSelect(
            "SELECT sync_status FROM local_vocab_items WHERE id = 'v-1';",
          )
          .getSingle();
      expect(vocabRow.read<String>('sync_status'), 'synced');

      await syncRepo.dispose();
      apiClient.dio.close();
    });

    test('409 CRDT_SYNC_CONFLICT clears stale counters, reloads server balance & vocab, and preserves hearts', () async {
      final nowUtc = DateTime.utc(2026, 5, 1, 14);
      final apiClient = ApiClient(
        tokenStore: tokenStore,
        errorCatalogRegistry: _testCatalog(),
        onForceLogout: () async {},
        baseUrl: 'https://api.example.com',
        enforceReleaseUrlCheck: false,
        httpClientAdapter: _FakeHttpAdapter((options, body) async {
          if (options.path == '/api/v1/sync/crdt') {
            return _jsonResponse(409, {
              'error_code': 'CRDT_SYNC_CONFLICT',
              'message': 'conflict',
            });
          }
          if (options.path == '/api/v1/economy/balance') {
            return _jsonResponse(200, {
              'gems': 333,
              'total_xp': 555,
              'daily_xp_earned': 55,
              'daily_goal_xp': 50,
              'hearts': 5,
              'last_heart_regen_at': '2026-05-01T14:00:00Z',
              'current_streak': 9,
              'longest_streak': 9,
              'streak_freezes': 2,
              'subscription_tier': 'free',
            });
          }
          if (options.path == '/api/v1/vocab') {
            return _jsonResponse(200, {
              'items': [
                _vocabJson(
                  id: 'srv-1',
                  word: 'anchor',
                  translation: 'якорь',
                  repetition: 3,
                  intervalDays: 14,
                  stability: 14.5,
                ),
              ],
              'total': 1,
            });
          }
          return _jsonResponse(404, {});
        }),
      );

      dispatcher = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
      );
      final syncRepo = SyncRepositoryImpl(
        remoteDataSource: SyncRemoteDataSource(apiClient),
        localDataSource: SyncLocalDataSource(
          db,
          nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        ),
        outboxDispatcher: dispatcher,
        connectivityMonitor: connectivity,
        tokenStore: tokenStore,
      );

      await db.customStatement(
        '''
        INSERT INTO local_vocab_items (
          id, user_id, word, translation, stability, difficulty_fsrs, easiness_factor,
          interval_days, repetition, lapse_count, consecutive_failures, is_leech,
          last_reviewed_at_ms, next_review_at_ms, updated_at_ms, sync_status
        ) VALUES ('local-pending-1', 'user-1', 'serene', 'безмятежный', 0.4, 5.0, 2.5, 0, 0, 0, 0, 0, NULL, ?, ?, 'pending');
        ''',
        [nowUtc.millisecondsSinceEpoch, nowUtc.millisecondsSinceEpoch],
      );
      final result = await syncRepo.syncNow();
      expect(result.failureOrNull?.errorCode, 'CRDT_SYNC_CONFLICT');
      expect(result.failureOrNull?.clientAction, ClientAction.showBanner);

      final profileRow = await db
          .customSelect(
            'SELECT hearts, gems, total_xp FROM local_user_profile WHERE user_id = ?;',
            variables: [Variable.withString('user-1')],
          )
          .getSingle();
      expect(profileRow.read<int>('hearts'), 2);
      expect(profileRow.read<int>('gems'), 333);
      expect(profileRow.read<int>('total_xp'), 555);

      final vocabRows = await db
          .customSelect(
            'SELECT id, word, sync_status FROM local_vocab_items ORDER BY word ASC;',
          )
          .get();
      expect(vocabRows.length, 2);
      expect(vocabRows[0].read<String>('id'), 'srv-1');
      expect(vocabRows[0].read<String>('word'), 'anchor');
      expect(vocabRows[0].read<String>('sync_status'), 'synced');
      expect(vocabRows[1].read<String>('id'), 'local-pending-1');
      expect(vocabRows[1].read<String>('word'), 'serene');
      expect(vocabRows[1].read<String>('sync_status'), 'pending');

      await syncRepo.dispose();
      apiClient.dio.close();
    });

    test('outbox drain reconciles server UUID on vocab_create and clears grammar mastery pending flag', () async {
      final nowMs = DateTime.utc(2026, 5, 1, 15).millisecondsSinceEpoch;
      await db.customStatement(
        '''
        INSERT INTO local_vocab_items (
          id, user_id, word, translation, stability, difficulty_fsrs, easiness_factor,
          interval_days, repetition, lapse_count, consecutive_failures, is_leech,
          last_reviewed_at_ms, next_review_at_ms, updated_at_ms, sync_status
        ) VALUES ('local-temp-uuid', 'user-1', 'lucid', 'ясный', 0.4, 5.0, 2.5, 0, 0, 0, 0, 0, NULL, ?, ?, 'pending');
        ''',
        [nowMs, nowMs],
      );
      await db.customStatement(
        "INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms) VALUES ('node-1', 'present_simple', 'Present Simple', 'A1', ?);",
        [nowMs],
      );
      await db.customStatement(
        "INSERT INTO local_knowledge_mastery (user_id, node_id, mastery, updated_at_ms, sync_status) VALUES ('user-1', 'node-1', 0.8, ?, 'pending');",
        [nowMs],
      );

      final apiClient = ApiClient(
        tokenStore: tokenStore,
        errorCatalogRegistry: _testCatalog(),
        onForceLogout: () async {},
        baseUrl: 'https://api.example.com',
        enforceReleaseUrlCheck: false,
        httpClientAdapter: _FakeHttpAdapter((options, body) async {
          if (options.path == '/api/v1/vocab') {
            return _jsonResponse(201, {
              'id': 'server-canonical-uuid',
              'user_id': 'user-1',
              'word': 'lucid',
              'translation': 'ясный',
            });
          }
          if (options.path == '/api/v1/lessons/grammar/present_simple') {
            return _jsonResponse(200, {'ok': true});
          }
          return _jsonResponse(404, {});
        }),
      );

      dispatcher = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
      );
      await dispatcher.enqueue(
        operationType: OutboxOperationType.vocabCreate,
        httpMethod: 'POST',
        endpointPath: '/api/v1/vocab',
        payload: const <String, Object?>{
          'word': 'lucid',
          'translation': 'ясный',
        },
      );
      await dispatcher.enqueue(
        operationType: OutboxOperationType.grammarMasteryUpdate,
        httpMethod: 'PUT',
        endpointPath: '/api/v1/lessons/grammar/present_simple',
        payload: const <String, Object?>{'mastery': 0.8},
      );
      await dispatcher.drain();

      final vocabRow = await db
          .customSelect(
            "SELECT id, sync_status FROM local_vocab_items WHERE word = 'lucid';",
          )
          .getSingle();
      expect(vocabRow.read<String>('id'), 'server-canonical-uuid');
      expect(vocabRow.read<String>('sync_status'), 'synced');

      final masteryRow = await db
          .customSelect(
            "SELECT sync_status FROM local_knowledge_mastery WHERE node_id = 'node-1';",
          )
          .getSingle();
      expect(masteryRow.read<String>('sync_status'), 'synced');

      apiClient.dio.close();
    });
  });
}
