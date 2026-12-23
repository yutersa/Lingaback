import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

import '../database/sqlite_test_bootstrap.dart';

typedef _SendCallback = Future<OutboxSendResult> Function(
  String method,
  String path,
  String idempotencyKey,
  Map<String, Object?> payload,
);

final class _CallbackOutboxTransport(final _SendCallback _onSend)
    implements OutboxTransport {
  final List<String> keys = <String>[];

  @override
  Future<OutboxSendResult> send({
    required String method,
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> payload,
  }) {
    keys.add(idempotencyKey);
    return _onSend(method, path, idempotencyKey, payload);
  }
}

typedef _AdapterCallback = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

final class _CallbackHttpClientAdapter(final _AdapterCallback _handler)
    implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options, requestStream);

  @override
  void close({bool force = false}) {}
}

final class _NoopSpeechSynthesizer() implements SpeechSynthesizer {
  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {}

  @override
  Future<void> stop() async {}
}

final class _NoopSpeechRecognizer() implements SpeechRecognizer {
  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<SpeechCaptureResult> listen({
    String locale = 'en-US',
    Duration timeout = const Duration(seconds: 8),
  }) async => simulateSilence();

  @override
  SpeechCaptureResult simulateSilence() =>
      const SpeechCaptureResult(transcript: '', isSilentOrNoise: true);

  @override
  Future<void> stop() async {}
}

final class _ThrowingRefreshTokenStore() implements TokenStore {
  @override
  Future<void> clearTokens({bool clearDeviceFingerprint = false}) async {}

  @override
  Future<String> getOrCreateDeviceFingerprint() async => 'fp-1';

  @override
  Future<String?> readAccessToken() async => 'expired-1';

  @override
  Future<String?> readRefreshToken() =>
      Future<String?>.error(StateError('keystore exploded'));

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}
}

ResponseBody _jsonBody(int statusCode, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  statusCode,
  headers: const <String, List<String>>{
    Headers.contentTypeHeader: <String>[Headers.jsonContentType],
  },
);

Future<int> _tableCount(AppDatabase db, String table) async {
  final row = await db
      .customSelect('SELECT COUNT(*) AS cnt FROM $table;')
      .getSingle();
  return row.read<int>('cnt');
}

void main() {
  late ErrorCatalogRegistry catalog;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  group('Probe 1: OutboxDispatcher concurrency and race probes', () {
    test('concurrent enqueue + drain + stop + wipeAll waits for in-flight send without racing SQLite', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final firstSendStarted = Completer<void>();
      final releaseFirstSend = Completer<OutboxSendResult>();
      var sendCount = 0;

      final transport = _CallbackOutboxTransport((method, path, key, payload) {
        sendCount += 1;
        if (sendCount == 1) {
          firstSendStarted.complete();
          return releaseFirstSend.future;
        }
        return Future<OutboxSendResult>.value(const OutboxSendSuccess());
      });

      late OutboxDispatcher dispatcher;
      final tokenStore = InMemoryTokenStore(
        accessToken: 'a1',
        refreshToken: 'r1',
        deviceFingerprint: 'fp-1',
      );
      final wipeService = LocalWipeService(
        db: db,
        tokenStore: tokenStore,
        onHaltWorkers: () => dispatcher.stop(),
      );
      dispatcher = OutboxDispatcher(db: db, transport: transport);
      addTearDown(dispatcher.dispose);

      final states = <OutboxFsmState>[];
      final sub = dispatcher.stateStream.listen(states.add);
      addTearDown(sub.cancel);

      await dispatcher.enqueue(
        operationType: OutboxOperationType.vocabCreate,
        httpMethod: 'POST',
        endpointPath: '/api/v1/vocab',
        payload: <String, Object?>{'word': 'one'},
      );

      await firstSendStarted.future;
      expect(dispatcher.currentState, OutboxFsmState.draining);

      final coalescedDrain = dispatcher.drain();
      await dispatcher.enqueue(
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: <String, Object?>{'xp_delta': 10},
      );

      var wipeCompleted = false;
      final wipeFuture = wipeService.wipeAll().then((_) {
        wipeCompleted = true;
      });

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(wipeCompleted, isFalse);

      releaseFirstSend.complete(const OutboxSendSuccess());
      await Future.wait<void>(<Future<void>>[coalescedDrain, wipeFuture]);

      expect(wipeCompleted, isTrue);
      expect(sendCount, 1);
      expect(await _tableCount(db, 'offline_mutation_outbox'), 0);
      expect(await tokenStore.readAccessToken(), isNull);
    });

    test('stopped dispatcher does not transition to backingOff when in-flight send fails retryably', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final firstSendStarted = Completer<void>();
      final releaseFirstSend = Completer<OutboxSendResult>();
      final transport = _CallbackOutboxTransport((method, path, key, payload) {
        firstSendStarted.complete();
        return releaseFirstSend.future;
      });

      final dispatcher = OutboxDispatcher(db: db, transport: transport);
      addTearDown(dispatcher.dispose);

      final states = <OutboxFsmState>[];
      final sub = dispatcher.stateStream.listen(states.add);
      addTearDown(sub.cancel);

      await dispatcher.enqueue(
        operationType: OutboxOperationType.vocabCreate,
        httpMethod: 'POST',
        endpointPath: '/api/v1/vocab',
        payload: <String, Object?>{'word': 'one'},
      );
      await firstSendStarted.future;

      final stopFuture = dispatcher.stop();
      releaseFirstSend.complete(
        OutboxSendFailure(
          AppFailure.unexpected(
            errorCode: 'INTERNAL_SERVER_ERROR',
            retryable: true,
          ),
        ),
      );
      await stopFuture;

      expect(dispatcher.currentState, isNot(OutboxFsmState.backingOff));
    });

    test('OutboxDispatcher transitions out of draining on forceLogout and start() recovers from authPaused after stop()', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final queue = <OutboxSendResult>[
        const OutboxSendFailure(
          AppFailure(
            errorCode: 'AUTH_TOKEN_EXPIRED',
            clientAction: ClientAction.refreshToken,
            uiMessageRu: 'Expired',
            retryable: true,
          ),
        ),
        const OutboxSendSuccess(),
      ];
      final transport = _CallbackOutboxTransport(
        (method, path, key, payload) async => queue.removeAt(0),
      );

      final dispatcher = OutboxDispatcher(db: db, transport: transport);
      addTearDown(dispatcher.dispose);

      await dispatcher.enqueue(
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: <String, Object?>{'xp_delta': 5},
      );
      await dispatcher.drain();
      expect(dispatcher.currentState, OutboxFsmState.authPaused);

      await dispatcher.stop();
      await dispatcher.start();

      expect(dispatcher.currentState, OutboxFsmState.idle);
      expect(await _tableCount(db, 'offline_mutation_outbox'), 0);
    });

    test(
      'OutboxDispatcher updates stateStream out of draining on forceLogout',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        final transport = _CallbackOutboxTransport(
          (method, path, key, payload) async => const OutboxSendFailure(
            AppFailure(
              errorCode: 'AUTH_REFRESH_INVALID',
              clientAction: ClientAction.forceLogout,
              uiMessageRu: 'Session ended',
            ),
          ),
        );
        final dispatcher = OutboxDispatcher(
          db: db,
          transport: transport,
          onForceLogout: () async {},
        );
        addTearDown(dispatcher.dispose);

        final states = <OutboxFsmState>[];
        final sub = dispatcher.stateStream.listen(states.add);
        addTearDown(sub.cancel);

        await dispatcher.enqueue(
          operationType: OutboxOperationType.crdtSync,
          httpMethod: 'POST',
          endpointPath: '/api/v1/sync/crdt',
          payload: <String, Object?>{'xp_delta': 5},
        );
        await dispatcher.drain();

        expect(dispatcher.currentState, isNot(OutboxFsmState.draining));
      },
    );

    test('AppDependencies does not deadlock when foreground 401 refresh triggers forceLogout while outbox send is awaiting same refresh', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-token',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'fp-1234',
      );

      final refreshStarted = Completer<void>();
      final releaseRefresh = Completer<void>();
      final outboxInFlight = Completer<void>();

      late AppDependencies deps;
      final adapter = _CallbackHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          if (!refreshStarted.isCompleted) {
            refreshStarted.complete();
          }
          await releaseRefresh.future;
          return _jsonBody(401, <String, Object?>{
            'error_code': 'AUTH_REFRESH_REUSE_DETECTED',
            'message': 'Reuse detected',
          });
        }
        if (options.uri.path == '/api/v1/sync/crdt') {
          if (!outboxInFlight.isCompleted) {
            outboxInFlight.complete();
          }
          return _jsonBody(401, <String, Object?>{
            'error_code': 'AUTH_TOKEN_EXPIRED',
          });
        }
        return _jsonBody(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
        });
      });

      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () => deps.localWipeService.wipeAll(),
      );

      deps = await AppDependencies.bootstrap(
        database: db,
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        apiClient: apiClient,
        speechSynthesizer: _NoopSpeechSynthesizer(),
        speechRecognizer: _NoopSpeechRecognizer(),
        startOutbox: false,
      );

      final fgFuture = deps.apiClient.get<void>(
        '/api/v1/users/me',
        decoder: (_) => const Ok<void, AppFailure>(null),
      );
      await refreshStarted.future;

      await deps.outboxDispatcher.enqueue(
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: <String, Object?>{'xp_delta': 10},
      );
      final drainFuture = deps.outboxDispatcher.drain();
      await outboxInFlight.future;
      await Future<void>.delayed(const Duration(milliseconds: 20));

      releaseRefresh.complete();

      await Future.wait<void>(<Future<void>>[
        fgFuture.then((_) {}),
        drainFuture,
      ]).timeout(const Duration(seconds: 2));

      expect(await tokenStore.readAccessToken(), isNull);
      await db.close();
    });
  });

  group('Probe 2: AuthRefreshInterceptor 10+ concurrent requests', () {
    test(
      '12 concurrent 401 AUTH_TOKEN_EXPIRED coalesce on rotated token success',
      () async {
        final tokenStore = InMemoryTokenStore(
          accessToken: 'expired-1',
          refreshToken: 'refresh-1',
          deviceFingerprint: 'fp-1',
        );
        var refreshCalls = 0;

        final adapter = _CallbackHttpClientAdapter((options, _) async {
          if (options.uri.path == '/api/v1/auth/refresh') {
            refreshCalls += 1;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return _jsonBody(200, <String, Object?>{
              'access_token': 'fresh-2',
              'refresh_token': 'refresh-2',
            });
          }
          if (options.headers['Authorization'] == 'Bearer expired-1') {
            return _jsonBody(401, <String, Object?>{
              'error_code': 'AUTH_TOKEN_EXPIRED',
            });
          }
          return _jsonBody(200, <String, Object?>{'ok': true});
        });

        final client = ApiClient(
          baseUrl: 'https://api.yazykoved.ru',
          tokenStore: tokenStore,
          errorCatalogRegistry: catalog,
          httpClientAdapter: adapter,
          onForceLogout: () async {},
        );

        final results = await Future.wait<Result<void, AppFailure>>([
          for (var i = 0; i < 12; i++)
            client.get<void>(
              '/api/v1/items/$i',
              decoder: (_) => const Ok<void, AppFailure>(null),
            ),
        ]).timeout(const Duration(seconds: 5));

        expect(refreshCalls, 1);
        expect(results.every((r) => r.isOk), isTrue);
        expect(await tokenStore.readAccessToken(), 'fresh-2');
        expect(await tokenStore.readRefreshToken(), 'refresh-2');
      },
    );

    test('12 concurrent 401 AUTH_TOKEN_EXPIRED coalesce on AUTH_REFRESH_REUSE_DETECTED', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-1',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'fp-1',
      );
      var refreshCalls = 0;
      var forceLogoutCalls = 0;

      final adapter = _CallbackHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          refreshCalls += 1;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return _jsonBody(401, <String, Object?>{
            'error_code': 'AUTH_REFRESH_REUSE_DETECTED',
            'trace_id': 'tr-reuse-12',
          });
        }
        return _jsonBody(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async => forceLogoutCalls += 1,
      );

      final results = await Future.wait<Result<void, AppFailure>>([
        for (var i = 0; i < 12; i++)
          client.get<void>(
            '/api/v1/items/$i',
            decoder: (_) => const Ok<void, AppFailure>(null),
          ),
      ]).timeout(const Duration(seconds: 5));

      expect(refreshCalls, 1);
      expect(forceLogoutCalls, 1);
      for (final res in results) {
        switch (res) {
          case Ok():
            fail('Expected Err(forceLogout)');
          case Err(:final failure):
            expect(failure.clientAction, ClientAction.forceLogout);
            expect(failure.errorCode, 'AUTH_REFRESH_REUSE_DETECTED');
        }
      }
    });

    test('12 concurrent 401 AUTH_TOKEN_EXPIRED when tokenStore throws unexpected StateError', () async {
      final adapter = _CallbackHttpClientAdapter(
        (options, _) async => _jsonBody(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
        }),
      );

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: _ThrowingRefreshTokenStore(),
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );

      final results = await Future.wait<Result<void, AppFailure>>([
        for (var i = 0; i < 12; i++)
          client.get<void>(
            '/api/v1/items/$i',
            decoder: (_) => const Ok<void, AppFailure>(null),
          ),
      ]).timeout(const Duration(seconds: 5));

      for (final res in results) {
        expect(res.isErr, isTrue);
      }
    });

    test('12 concurrent 401 AUTH_TOKEN_EXPIRED when refresh throws unexpected StateError', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-1',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'fp-1',
      );
      var refreshCalls = 0;

      final adapter = _CallbackHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          refreshCalls += 1;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          throw StateError('unexpected non-dio crash');
        }
        return _jsonBody(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );

      final results = await Future.wait<Result<void, AppFailure>>([
        for (var i = 0; i < 12; i++)
          client.get<void>(
            '/api/v1/items/$i',
            decoder: (_) => const Ok<void, AppFailure>(null),
          ),
      ]).timeout(const Duration(seconds: 5));

      expect(refreshCalls, 1);
      for (final res in results) {
        expect(res.isErr, isTrue);
      }
    });

    test('10 concurrent requests hitting double 401 never enter an infinite retry loop', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-1',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'fp-1',
      );
      var refreshCalls = 0;
      var forceLogoutCalls = 0;

      final adapter = _CallbackHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          refreshCalls += 1;
          return _jsonBody(200, <String, Object?>{
            'access_token': 'still-bad-token',
            'refresh_token': 'refresh-2',
          });
        }
        return _jsonBody(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async => forceLogoutCalls += 1,
      );

      final results = await Future.wait<Result<void, AppFailure>>([
        for (var i = 0; i < 10; i++)
          client.get<void>(
            '/api/v1/items/$i',
            decoder: (_) => const Ok<void, AppFailure>(null),
          ),
      ]).timeout(const Duration(seconds: 5));

      expect(refreshCalls, 1);
      expect(forceLogoutCalls, 10);
      for (final res in results) {
        switch (res) {
          case Ok():
            fail('Expected Err(forceLogout)');
          case Err(:final failure):
            expect(failure.clientAction, ClientAction.forceLogout);
        }
      }
    });
  });

  group('Probe 3: UuidV7 boundary and monotonicity', () {
    test('10000 rapid tight-loop calls across frozen ms overflows and 10s backward clock jump stay strictly monotonic', () {
      var nowMs = 1750000000000;
      final generator = UuidV7(nowMsProvider: () => nowMs);
      String? previous;

      for (var i = 0; i < 10000; i++) {
        if (i == 5000) {
          nowMs -= 10000;
        }
        final current = generator.generate();
        expect(UuidV7.isValid(current), isTrue);
        final ts = UuidV7.extractTimestampMs(current);
        expect(ts, isNotNull);
        if (previous != null) {
          expect(previous.compareTo(current), lessThan(0));
        }
        previous = current;
      }
    });
  });

  group(
    'Probe 4: WireMappers boundary values against SQLite CHECK constraints',
    () {
      test('clamps boundary floats, dates, empty distractors, and inserts cleanly into SQLite with CHECKs', () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        final userResult = userFromJson(<String, Object?>{
          'id': 'u-boundary',
          'email': 'b@example.com',
          'display_name': 'Boundary',
          'native_language': 'ru',
          'target_language': 'en',
          'current_level': 'A1',
          'elo_rating': -999999,
          'calibration_exercises_completed': -5,
          'hearts': -3,
          'last_heart_regen_at': null,
          'gems': -10,
          'total_xp': -100,
          'daily_xp_earned': -1,
          'daily_goal_xp': 50,
          'current_streak': -2,
          'longest_streak': -1,
          'last_activity_date': null,
          'streak_freezes': 99,
          'subscription_tier': 'free',
          'interests': const <Object?>[],
        });

        final UserDomainModel user;
        switch (userResult) {
          case Ok(:final value):
            user = value;
          case Err(:final failure):
            fail('Unexpected user decode failure: ${failure.errorCode}');
        }

        expect(user.eloRating, 100);
        expect(user.hearts, 0);
        expect(user.streakFreezes, 2);

        await db.customStatement(
          'INSERT INTO local_user_profile (user_id, email, display_name, current_level, elo_rating, calibration_exercises_completed, hearts, last_heart_regen_at_ms, gems, total_xp, daily_xp_earned, daily_goal_xp, current_streak, longest_streak, streak_freezes, subscription_tier, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
          [
            user.id,
            user.email,
            user.displayName,
            cefrToWire(user.currentLevel),
            user.eloRating,
            user.calibrationExercisesCompleted,
            user.hearts,
            lastHeartRegenMsForSqlite(user, fallbackUpdatedAtMs: 1700000000000),
            user.gems,
            user.totalXp,
            user.dailyXpEarned,
            user.dailyGoalXp,
            user.currentStreak,
            user.longestStreak,
            user.streakFreezes,
            subscriptionTierToWire(user.subscriptionTier),
            1700000000000,
          ],
        );

        final boundaryVocabPayloads = <Map<String, Object?>>[
          <String, Object?>{
            'id': 'v-zero',
            'user_id': 'u-boundary',
            'word': 'zero',
            'translation': 'ноль',
            'stability': 0.0,
            'difficulty_fsrs': -100.0,
            'easiness_factor': 0.1,
            'interval_days': -4,
            'repetition': -1,
            'lapse_count': -2,
            'consecutive_failures': -3,
            'is_leech': false,
            'next_review_at': '0001-01-01T00:00:00.000Z',
          },
          <String, Object?>{
            'id': 'v-nan',
            'user_id': 'u-boundary',
            'word': 'nan',
            'translation': 'нечисло',
            'stability': double.nan,
            'difficulty_fsrs': double.infinity,
            'easiness_factor': double.negativeInfinity,
            'interval_days': 0,
            'repetition': 0,
            'lapse_count': 0,
            'consecutive_failures': 0,
            'is_leech': true,
            'next_review_at': '9999-12-31T23:59:59.999Z',
          },
          <String, Object?>{
            'id': 'v-huge',
            'user_id': 'u-boundary',
            'word': 'huge',
            'translation': 'огромный',
            'stability': -1e9,
            'difficulty_fsrs': 1e9,
            'easiness_factor': 1.2999,
            'interval_days': 1,
            'repetition': 1,
            'lapse_count': 0,
            'consecutive_failures': 0,
            'is_leech': false,
            'next_review_at': '2026-05-01T00:00:00Z',
          },
        ];

        for (final payload in boundaryVocabPayloads) {
          final decoded = vocabItemFromJson(payload);
          switch (decoded) {
            case Err(:final failure):
              fail('Unexpected vocab decode failure: ${failure.errorCode}');
            case Ok(:final value):
              expect(value.stability, greaterThan(0.0));
              expect(value.difficultyFsrs, inInclusiveRange(1.0, 10.0));
              expect(value.easinessFactor, greaterThanOrEqualTo(1.3));
              final crdt = vocabItemToCrdtJson(
                value,
                updatedAtUtc: DateTime.utc(2026, 5, 2),
              );
              expect(crdt['stability'] as double?, greaterThan(0.0));
              expect(
                crdt['difficulty_fsrs'] as double?,
                inInclusiveRange(1.0, 10.0),
              );
              expect(
                crdt['easiness_factor'] as double?,
                greaterThanOrEqualTo(1.3),
              );

              await db.customStatement(
                'INSERT INTO local_vocab_items (id, user_id, word, translation, stability, difficulty_fsrs, easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
                [
                  value.id,
                  value.userId,
                  value.word,
                  value.translation,
                  value.stability,
                  value.difficultyFsrs,
                  value.easinessFactor,
                  value.interval,
                  value.repetition,
                  value.lapseCount,
                  value.consecutiveFailures,
                  if (value.isLeech) 1 else 0,
                  value.nextReviewDateUtc?.millisecondsSinceEpoch ?? 0,
                  1700000000000,
                ],
              );
          }
        }

        final emptyDistractorEx = exerciseFromJson(<String, Object?>{
          'id': 'ex-empty',
          'exercise_type': 'speaking',
          'topic': 'phonetics',
          'question': 'Say hello',
          'distractors': const <Object?>[],
          'difficulty_elo': 5000,
          'cefr_level': 'C2',
        });
        switch (emptyDistractorEx) {
          case Err(:final failure):
            fail('Unexpected exercise failure: ${failure.errorCode}');
          case Ok(:final value):
            expect(value.options, isEmpty);
            expect(value.difficulty, 3000);
            await db.customStatement(
              'INSERT INTO cached_exercises (id, exercise_type, topic, question, distractors_json, difficulty_elo, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
              [
                value.id,
                exerciseTypeToWire(value.type),
                value.topic,
                value.question,
                jsonEncode(value.options),
                value.difficulty,
                cefrToWire(value.level),
                1700000000000,
              ],
            );
        }

        expect(userFromJson(<String, Object?>{'id': 'only-id'}).isErr, isTrue);
        expect(
          exerciseFromJson(<String, Object?>{
            'id': 'ex-bad',
            'exercise_type': 'unknown_type',
            'topic': 't',
            'question': 'q',
            'distractors': const <Object?>[],
            'difficulty_elo': 1000,
            'cefr_level': 'A1',
          }).isErr,
          isTrue,
        );
      });
    },
  );

  group('Probe 5: ErrorCatalog, ErrorBannerController timers, and AppDependencies dispose', () {
    test('mobile error_catalog.json matches contracts/error_catalog.json 1:1 across all 32 entries', () {
      final mobileRaw = File('assets/errors/error_catalog.json')
          .readAsStringSync();
      final contractRaw = File('../contracts/error_catalog.json')
          .readAsStringSync();
      expect(jsonDecode(mobileRaw), jsonDecode(contractRaw));
    });

    testWidgets(
      'rapid successive showBanner calls do not leak timers or dismiss newer banner early',
      (WidgetTester tester) async {
        final controller = ErrorBannerController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: ErrorBannerHost(
              controller: controller,
              child: const Scaffold(body: SizedBox.expand()),
            ),
          ),
        );

        controller.present(
          const AppFailure(
            errorCode: 'ERR_ONE',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Первый баннер',
          ),
        );
        await tester.pump(const Duration(milliseconds: 3000));
        expect(find.text('Первый баннер'), findsOneWidget);

        controller.present(
          const AppFailure(
            errorCode: 'ERR_TWO',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Второй баннер',
          ),
        );
        await tester.pump(const Duration(milliseconds: 1500));

        expect(find.text('Первый баннер'), findsNothing);
        expect(find.text('Второй баннер'), findsOneWidget);
        expect(controller.state.activeBanner?.errorCode, 'ERR_TWO');

        await tester.pump(const Duration(milliseconds: 2600));
        expect(find.text('Второй баннер'), findsNothing);
        expect(controller.state.activeBanner, isNull);
      },
    );

    test('AppDependencies.bootstrap and double dispose do not throw or leak handles', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final deps = await AppDependencies.bootstrap(
        database: db,
        tokenStore: InMemoryTokenStore(),
        errorCatalogRegistry: catalog,
        speechSynthesizer: _NoopSpeechSynthesizer(),
        speechRecognizer: _NoopSpeechRecognizer(),
      );

      await deps.dispose();
      await deps.dispose();
    });
  });
}
