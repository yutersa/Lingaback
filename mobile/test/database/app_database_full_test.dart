import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';

import 'sqlite_test_bootstrap.dart';

final class const _RecordedCall({
  required final String method,
  required final String path,
  required final String idempotencyKey,
  required final Map<String, Object?> payload,
});

final class _FakeOutboxTransport(final List<OutboxSendResult> _queuedResults)
    implements OutboxTransport {
  final List<_RecordedCall> calls = <_RecordedCall>[];

  @override
  Future<OutboxSendResult> send({
    required String method,
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> payload,
  }) async {
    calls.add(
      _RecordedCall(
        method: method,
        path: path,
        idempotencyKey: idempotencyKey,
        payload: payload,
      ),
    );
    if (_queuedResults.isEmpty) {
      return const OutboxSendSuccess();
    }
    return _queuedResults.removeAt(0);
  }
}

final class _FixedRandom(final double _fraction) implements Random {
  @override
  bool nextBool() => _fraction >= 0.5;

  @override
  double nextDouble() => _fraction;

  @override
  int nextInt(int max) => (_fraction * max).floor().clamp(0, max - 1);
}

final class _ThrowingClearTokenStore() implements TokenStore {
  @override
  Future<void> clearTokens({bool clearDeviceFingerprint = false}) =>
      Future<void>.error(
        PlatformException(code: 'keystore_unavailable', message: 'KeyStore'),
      );

  @override
  Future<String> getOrCreateDeviceFingerprint() async => 'fp-test-1234';

  @override
  Future<String?> readAccessToken() async => 'access-1';

  @override
  Future<String?> readRefreshToken() async => 'refresh-1';

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}
}

const List<String> _allTwelveTables = <String>[
  'local_user_profile',
  'local_vocab_items',
  'cached_knowledge_nodes',
  'cached_knowledge_prerequisites',
  'local_knowledge_mastery',
  'cached_exercises',
  'local_lesson_sessions',
  'local_lesson_session_items',
  'cached_quests',
  'cached_league_snapshot',
  'local_crdt_counters',
  'offline_mutation_outbox',
];

Future<void> _seedAllTwelveTables(AppDatabase db) async {
  const nowMs = 1700000000000;
  await db.customStatement(
    'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    ['user-1', 'ivan@example.com', 'Иван', nowMs, nowMs],
  );
  await db.customStatement(
    'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
    ['vocab-1', 'user-1', 'resilient', 'устойчивый', nowMs + 60000, nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    ['node-1', 'present_simple', 'Present Simple', 'A1', nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    ['node-2', 'present_continuous', 'Present Continuous', 'A2', nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_knowledge_prerequisites (node_id, prerequisite_id) VALUES (?, ?);',
    ['node-2', 'node-1'],
  );
  await db.customStatement(
    'INSERT INTO local_knowledge_mastery (user_id, node_id, mastery, updated_at_ms) VALUES (?, ?, ?, ?);',
    ['user-1', 'node-1', 0.8, nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_exercises (id, exercise_type, topic, question, difficulty_elo, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
    [
      'ex-1',
      'multiple_choice',
      'present_simple',
      'Choose the verb',
      1000,
      'A1',
      nowMs,
    ],
  );
  await db.customStatement(
    'INSERT INTO local_lesson_sessions (id, user_id, state, started_at_ms) VALUES (?, ?, ?, ?);',
    ['lesson-1', 'user-1', 'in_progress', nowMs],
  );
  await db.customStatement(
    'INSERT INTO local_lesson_session_items (lesson_id, slot_index, exercise_id, exercise_type, topic, question, difficulty_elo, cefr_level) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
    [
      'lesson-1',
      0,
      'ex-1',
      'multiple_choice',
      'present_simple',
      'Choose the verb',
      1000,
      'A1',
    ],
  );
  await db.customStatement(
    'INSERT INTO cached_quests (id, user_id, action_type, target_amount, reward_gems, expires_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
    ['quest-1', 'user-1', 'earn_xp', 50, 20, nowMs + 86400000, nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_league_snapshot (league_id, user_id, display_name, tier, weekly_xp, rank, zone, promotion_xp_threshold, relegation_xp_threshold, cycle_ends_at_ms, fetched_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
    [
      'league-1',
      'user-1',
      'Иван',
      'bronze',
      120,
      1,
      'promotion',
      100,
      10,
      nowMs + 86400000,
      nowMs,
    ],
  );
  await db.customStatement(
    'INSERT INTO local_crdt_counters (device_id, user_id, xp_delta_pending, gems_delta_pending, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    ['dev-1', 'user-1', 15, 5, nowMs],
  );
  await db.customStatement(
    'INSERT INTO offline_mutation_outbox (idempotency_key, operation_type, http_method, endpoint_path, payload_json, created_at_ms, next_retry_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
    [
      '018f0000-0000-7000-8000-000000000001',
      'crdt_sync',
      'POST',
      '/api/v1/sync/crdt',
      '{}',
      nowMs,
      nowMs,
    ],
  );
}

Future<int> _countRows(AppDatabase db, String tableName) async {
  final row = await db
      .customSelect('SELECT COUNT(*) AS cnt FROM $tableName;')
      .getSingle();
  return row.read<int>('cnt');
}

void main() {
  late AppDatabase db;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Schema, PRAGMAs, and foreign key cascades', () {
    test(
      'enables foreign_keys and accepts valid inserts across all 12 tables',
      () async {
        final fkRow = await db.customSelect('PRAGMA foreign_keys;').getSingle();
        expect(fkRow.read<int>('foreign_keys'), 1);

        await _seedAllTwelveTables(db);
        for (final table in _allTwelveTables) {
          expect(await _countRows(db, table), greaterThanOrEqualTo(1));
        }
      },
    );

    test('cascades deletes across lesson sessions, knowledge prerequisites, and user profile', () async {
      await _seedAllTwelveTables(db);

      await db.customStatement(
        'DELETE FROM local_lesson_sessions WHERE id = ?;',
        ['lesson-1'],
      );
      expect(await _countRows(db, 'local_lesson_session_items'), 0);

      await db.customStatement(
        'DELETE FROM cached_knowledge_nodes WHERE id = ?;',
        ['node-1'],
      );
      expect(await _countRows(db, 'cached_knowledge_prerequisites'), 0);
      expect(await _countRows(db, 'local_knowledge_mastery'), 0);

      await db.customStatement(
        'DELETE FROM local_user_profile WHERE user_id = ?;',
        ['user-1'],
      );
      expect(await _countRows(db, 'local_vocab_items'), 0);
      expect(await _countRows(db, 'local_lesson_sessions'), 0);
      expect(await _countRows(db, 'cached_quests'), 0);
      expect(await _countRows(db, 'local_crdt_counters'), 0);
    });

    test('rejects inserts with missing foreign key parents', () async {
      await expectLater(
        db.customStatement(
          'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
          ['vocab-orphan', 'missing-user', 'apple', 'яблоко', 1000, 1000],
        ),
        throwsA(isA<SqliteException>()),
      );

      await expectLater(
        db.customStatement(
          'INSERT INTO local_lesson_session_items (lesson_id, slot_index, exercise_id, exercise_type, topic, question, difficulty_elo, cefr_level) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
          [
            'missing-lesson',
            0,
            'missing-ex',
            'multiple_choice',
            'tenses',
            'Q',
            1000,
            'A1',
          ],
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('LocalWipeService', () {
    test(
      'halts workers, preserves or clears fingerprint, and wipes all 12 tables',
      () async {
        await _seedAllTwelveTables(db);
        final tokenStore = InMemoryTokenStore(
          accessToken: 'access-abc',
          refreshToken: 'refresh-xyz',
          deviceFingerprint: 'device-fp-1234',
        );
        var workersHalted = false;
        final wipeService = LocalWipeService(
          db: db,
          tokenStore: tokenStore,
          onHaltWorkers: () async {
            workersHalted = true;
          },
        );

        await wipeService.wipeAll();

        expect(workersHalted, isTrue);
        expect(await tokenStore.readAccessToken(), isNull);
        expect(await tokenStore.readRefreshToken(), isNull);
        expect(
          await tokenStore.getOrCreateDeviceFingerprint(),
          'device-fp-1234',
        );
        for (final table in _allTwelveTables) {
          expect(await _countRows(db, table), 0);
        }

        await _seedAllTwelveTables(db);
        await tokenStore.saveTokens(
          accessToken: 'access-2',
          refreshToken: 'refresh-2',
        );
        await wipeService.wipeAll(clearDeviceFingerprint: true);

        expect(await tokenStore.readAccessToken(), isNull);
        expect(await tokenStore.readRefreshToken(), isNull);
        final newFingerprint = await tokenStore.getOrCreateDeviceFingerprint();
        expect(newFingerprint, isNot('device-fp-1234'));
        for (final table in _allTwelveTables) {
          expect(await _countRows(db, table), 0);
        }
      },
    );

    test('completes full 12-table wipe even when TokenStore throws PlatformException', () async {
      await _seedAllTwelveTables(db);
      final wipeService = LocalWipeService(
        db: db,
        tokenStore: _ThrowingClearTokenStore(),
      );

      await wipeService.wipeAll(clearDeviceFingerprint: true);

      for (final table in _allTwelveTables) {
        expect(await _countRows(db, table), 0);
      }
    });
  });

  group('OutboxDispatcher', () {
    test('dispatches queued mutations in strict causal FIFO order', () async {
      var nowMs = 1700000000000;
      final transport = _FakeOutboxTransport(<OutboxSendResult>[
        const OutboxSendSuccess(),
        const OutboxSendSuccess(),
        const OutboxSendSuccess(),
      ]);
      final dispatcher = OutboxDispatcher(
        db: db,
        transport: transport,
        nowMsProvider: () => nowMs++,
        initialOnline: false,
      );
      addTearDown(dispatcher.dispose);

      final key1 = await dispatcher.enqueue(
        operationType: OutboxOperationType.vocabCreate,
        httpMethod: 'POST',
        endpointPath: '/api/v1/vocab',
        payload: {'word': 'first'},
      );
      final key2 = await dispatcher.enqueue(
        operationType: OutboxOperationType.vocabReview,
        httpMethod: 'POST',
        endpointPath: '/api/v1/vocab/1/review',
        payload: {'rating': 4},
      );
      final key3 = await dispatcher.enqueue(
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: {'xp_delta': 10},
      );

      dispatcher.setOnline(true);
      await dispatcher.drain();

      expect(transport.calls.map((c) => c.idempotencyKey).toList(), [
        key1,
        key2,
        key3,
      ]);
      expect(await _countRows(db, 'offline_mutation_outbox'), 0);
      expect(dispatcher.currentState, OutboxFsmState.idle);
    });

    test('recovers stranded in_flight rows on startup', () async {
      const nowMs = 1700000000000;
      await db.customStatement(
        "INSERT INTO offline_mutation_outbox (idempotency_key, operation_type, http_method, endpoint_path, payload_json, created_at_ms, next_retry_at_ms, status) VALUES (?, ?, ?, ?, ?, ?, ?, 'in_flight');",
        [
          '018f0000-0000-7000-8000-000000000099',
          'crdt_sync',
          'POST',
          '/api/v1/sync/crdt',
          '{"xp_delta":25}',
          nowMs,
          nowMs,
        ],
      );

      final transport = _FakeOutboxTransport(<OutboxSendResult>[
        const OutboxSendSuccess(),
      ]);
      final dispatcher = OutboxDispatcher(
        db: db,
        transport: transport,
        nowMsProvider: () => nowMs,
      );
      addTearDown(dispatcher.dispose);

      await dispatcher.start();

      expect(transport.calls.length, 1);
      expect(
        transport.calls.first.idempotencyKey,
        '018f0000-0000-7000-8000-000000000099',
      );
      expect(await _countRows(db, 'offline_mutation_outbox'), 0);
    });

    test('enforces head-of-line barrier when row 1 is backing off', () async {
      var nowMs = 1700000000000;
      final transport = _FakeOutboxTransport(<OutboxSendResult>[
        OutboxSendFailure(
          AppFailure.unexpected(
            errorCode: 'INTERNAL_SERVER_ERROR',
            retryable: true,
          ),
        ),
        const OutboxSendSuccess(),
        const OutboxSendSuccess(),
      ]);
      final dispatcher = OutboxDispatcher(
        db: db,
        transport: transport,
        nowMsProvider: () => nowMs,
        random: _FixedRandom(0.5),
        initialOnline: false,
      );
      addTearDown(dispatcher.dispose);

      final key1 = await dispatcher.enqueue(
        operationType: OutboxOperationType.vocabCreate,
        httpMethod: 'POST',
        endpointPath: '/api/v1/vocab',
        payload: {'word': 'first'},
      );
      final key2 = await dispatcher.enqueue(
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: {'xp_delta': 10},
      );

      dispatcher.setOnline(true);
      await dispatcher.drain();

      expect(transport.calls.length, 1);
      expect(transport.calls.first.idempotencyKey, key1);
      expect(dispatcher.currentState, OutboxFsmState.backingOff);

      await dispatcher.drain();
      expect(transport.calls.length, 1);

      nowMs += 2000;
      await dispatcher.drain();

      expect(transport.calls.map((c) => c.idempotencyKey).toList(), [
        key1,
        key1,
        key2,
      ]);
      expect(await _countRows(db, 'offline_mutation_outbox'), 0);
      expect(dispatcher.currentState, OutboxFsmState.idle);
    });

    test(
      'marks row failed_permanent after reaching max_retries and advances',
      () async {
        var nowMs = 1700000000000;
        final transport = _FakeOutboxTransport(<OutboxSendResult>[
          OutboxSendFailure(
            AppFailure.unexpected(
              errorCode: 'INTERNAL_SERVER_ERROR',
              retryable: true,
            ),
          ),
          OutboxSendFailure(
            AppFailure.unexpected(
              errorCode: 'INTERNAL_SERVER_ERROR',
              retryable: true,
            ),
          ),
          const OutboxSendSuccess(),
        ]);
        final dispatcher = OutboxDispatcher(
          db: db,
          transport: transport,
          nowMsProvider: () => nowMs,
          random: _FixedRandom(0.5),
          initialOnline: false,
        );
        addTearDown(dispatcher.dispose);

        final key1 = await dispatcher.enqueue(
          operationType: OutboxOperationType.vocabCreate,
          httpMethod: 'POST',
          endpointPath: '/api/v1/vocab',
          payload: {'word': 'flaky'},
          maxRetries: 2,
        );
        final key2 = await dispatcher.enqueue(
          operationType: OutboxOperationType.crdtSync,
          httpMethod: 'POST',
          endpointPath: '/api/v1/sync/crdt',
          payload: {'xp_delta': 10},
        );

        dispatcher.setOnline(true);
        await dispatcher.drain();
        expect(dispatcher.currentState, OutboxFsmState.backingOff);

        nowMs += 5000;
        await dispatcher.drain();

        expect(transport.calls.map((c) => c.idempotencyKey).toList(), [
          key1,
          key1,
          key2,
        ]);
        final rows = await db
            .customSelect(
              'SELECT idempotency_key, status, last_error_code FROM offline_mutation_outbox;',
            )
            .get();
        expect(rows.length, 1);
        expect(rows.first.read<String>('idempotency_key'), key1);
        expect(rows.first.read<String>('status'), 'failed_permanent');
        expect(
          rows.first.read<String>('last_error_code'),
          'INTERNAL_SERVER_ERROR',
        );
        expect(dispatcher.currentState, OutboxFsmState.idle);
      },
    );

    test(
      'pauses on ClientAction.refreshToken and resumes after auth refresh',
      () async {
        const nowMs = 1700000000000;
        final transport = _FakeOutboxTransport(<OutboxSendResult>[
          const OutboxSendFailure(
            AppFailure(
              errorCode: 'AUTH_TOKEN_EXPIRED',
              clientAction: ClientAction.refreshToken,
              uiMessageRu: 'Срок действия сессии истёк.',
              retryable: true,
            ),
          ),
          const OutboxSendSuccess(),
        ]);
        final dispatcher = OutboxDispatcher(
          db: db,
          transport: transport,
          nowMsProvider: () => nowMs,
          initialOnline: false,
        );
        addTearDown(dispatcher.dispose);

        await dispatcher.enqueue(
          operationType: OutboxOperationType.crdtSync,
          httpMethod: 'POST',
          endpointPath: '/api/v1/sync/crdt',
          payload: {'xp_delta': 5},
        );

        dispatcher.setOnline(true);
        await dispatcher.drain();

        expect(dispatcher.currentState, OutboxFsmState.authPaused);
        final row = await db
            .customSelect(
              'SELECT status, last_error_code FROM offline_mutation_outbox;',
            )
            .getSingle();
        expect(row.read<String>('status'), 'pending');
        expect(row.read<String>('last_error_code'), 'AUTH_TOKEN_EXPIRED');

        dispatcher.resumeAfterAuthRefresh();
        await dispatcher.drain();

        expect(transport.calls.length, 2);
        expect(await _countRows(db, 'offline_mutation_outbox'), 0);
        expect(dispatcher.currentState, OutboxFsmState.idle);
      },
    );

    test('triggers forceLogout wipe on ClientAction.forceLogout', () async {
      await _seedAllTwelveTables(db);
      final tokenStore = InMemoryTokenStore(
        accessToken: 'a1',
        refreshToken: 'r1',
        deviceFingerprint: 'fp-1',
      );
      final transport = _FakeOutboxTransport(<OutboxSendResult>[
        const OutboxSendFailure(
          AppFailure(
            errorCode: 'AUTH_REFRESH_INVALID',
            clientAction: ClientAction.forceLogout,
            uiMessageRu: 'Сессия завершена.',
          ),
        ),
      ]);
      late OutboxDispatcher dispatcher;
      final wipeService = LocalWipeService(
        db: db,
        tokenStore: tokenStore,
        onHaltWorkers: () => dispatcher.stop(),
      );
      var forceLogoutCount = 0;
      dispatcher = OutboxDispatcher(
        db: db,
        transport: transport,
        onForceLogout: () async {
          forceLogoutCount += 1;
          await wipeService.wipeAll();
        },
      );
      addTearDown(dispatcher.dispose);

      await dispatcher.drain();

      expect(forceLogoutCount, 1);
      expect(await tokenStore.readAccessToken(), isNull);
      for (final table in _allTwelveTables) {
        expect(await _countRows(db, table), 0);
      }
    });

    test(
      'marks non-retryable failure as failed_permanent and advances queue',
      () async {
        const nowMs = 1700000000000;
        final transport = _FakeOutboxTransport(<OutboxSendResult>[
          const OutboxSendFailure(
            AppFailure(
              errorCode: 'INSUFFICIENT_GEMS',
              clientAction: ClientAction.showBanner,
              uiMessageRu: 'Недостаточно кристаллов.',
            ),
          ),
          const OutboxSendSuccess(),
        ]);
        final dispatcher = OutboxDispatcher(
          db: db,
          transport: transport,
          nowMsProvider: () => nowMs,
          initialOnline: false,
        );
        addTearDown(dispatcher.dispose);

        final key1 = await dispatcher.enqueue(
          operationType: OutboxOperationType.shopHeartRefill,
          httpMethod: 'POST',
          endpointPath: '/api/v1/shop/hearts/refill',
          payload: {'price': 50},
        );
        final key2 = await dispatcher.enqueue(
          operationType: OutboxOperationType.crdtSync,
          httpMethod: 'POST',
          endpointPath: '/api/v1/sync/crdt',
          payload: {'xp_delta': 10},
        );

        dispatcher.setOnline(true);
        await dispatcher.drain();

        expect(transport.calls.map((c) => c.idempotencyKey).toList(), [
          key1,
          key2,
        ]);
        final rows = await db
            .customSelect(
              'SELECT idempotency_key, status, last_error_code FROM offline_mutation_outbox;',
            )
            .get();
        expect(rows.length, 1);
        expect(rows.first.read<String>('idempotency_key'), key1);
        expect(rows.first.read<String>('status'), 'failed_permanent');
        expect(rows.first.read<String>('last_error_code'), 'INSUFFICIENT_GEMS');
        expect(dispatcher.currentState, OutboxFsmState.idle);
      },
    );
  });
}
