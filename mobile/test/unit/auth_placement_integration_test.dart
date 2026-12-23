import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/router/app_router.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_local_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_remote_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:yazykoved_mobile/features/placement/data/placement_remote_data_source.dart';
import 'package:yazykoved_mobile/features/placement/data/placement_repository_impl.dart';

import '../database/sqlite_test_bootstrap.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

final class _FakeHttpClientAdapter(final _AdapterHandler _handler)
    implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return _handler(options, requestStream);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

ResponseBody _emptyResponse(int statusCode) =>
    ResponseBody.fromString('', statusCode);

Map<String, Object?> _userJson({
  required String id,
  required String email,
  required String displayName,
  String currentLevel = 'A1',
  int eloRating = 950,
}) => <String, Object?>{
  'id': id,
  'email': email,
  'display_name': displayName,
  'native_language': 'ru',
  'target_language': 'en',
  'current_level': currentLevel,
  'elo_rating': eloRating,
  'calibration_exercises_completed': 0,
  'hearts': 5,
  'last_heart_regen_at': null,
  'gems': 0,
  'total_xp': 0,
  'daily_xp_earned': 0,
  'daily_goal_xp': 50,
  'current_streak': 0,
  'longest_streak': 0,
  'last_activity_date': null,
  'streak_freezes': 0,
  'subscription_tier': 'free',
  'interests': const <Object?>['daily'],
};

Map<String, Object?> _placementJson({
  required String sessionId,
  required String userId,
  required bool isFinished,
  String estimatedCefrLevel = 'A1',
  int currentEstimatedElo = 950,
  int questionsCompleted = 1,
}) => <String, Object?>{
  'id': sessionId,
  'user_id': userId,
  'questions_completed': questionsCompleted,
  'total_questions': 15,
  'current_estimated_elo': currentEstimatedElo,
  'current_target_difficulty': 1000,
  'estimated_cefr_level': estimatedCefrLevel,
  'is_finished': isFinished,
  'answers_history': const <Object?>[],
  'next_exercise': isFinished
      ? null
      : <String, Object?>{
          'id': 'ex-next-1',
          'exercise_type': 'multiple_choice',
          'topic': 'basics',
          'question': 'Translate "apple"',
          'distractors': const <Object?>['яблоко', 'груша'],
          'difficulty_elo': 950,
          'cefr_level': 'A1',
        },
  'started_at': '2026-05-01T10:00:00Z',
  'completed_at': isFinished ? '2026-05-01T10:05:00Z' : null,
};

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

Future<void> _seedAllTwelveTables(AppDatabase db, String userId) async {
  const nowMs = 1700000000000;
  await db.customStatement(
    'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    [userId, 'old@example.com', 'Старый', nowMs, nowMs],
  );
  await db.customStatement(
    'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
    ['vocab-1', userId, 'apple', 'яблоко', nowMs + 60000, nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    ['node-1', 'present_simple', 'Present Simple', 'A1', nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    ['node-2', 'past_simple', 'Past Simple', 'A2', nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_knowledge_prerequisites (node_id, prerequisite_id) VALUES (?, ?);',
    ['node-2', 'node-1'],
  );
  await db.customStatement(
    'INSERT INTO local_knowledge_mastery (user_id, node_id, mastery, updated_at_ms) VALUES (?, ?, ?, ?);',
    [userId, 'node-1', 0.5, nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_exercises (id, exercise_type, topic, question, difficulty_elo, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
    ['ex-1', 'multiple_choice', 'basics', 'Question', 1000, 'A1', nowMs],
  );
  await db.customStatement(
    'INSERT INTO local_lesson_sessions (id, user_id, state, started_at_ms) VALUES (?, ?, ?, ?);',
    ['lesson-1', userId, 'in_progress', nowMs],
  );
  await db.customStatement(
    'INSERT INTO local_lesson_session_items (lesson_id, slot_index, exercise_id, exercise_type, topic, question, difficulty_elo, cefr_level) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
    ['lesson-1', 0, 'ex-1', 'multiple_choice', 'basics', 'Q', 1000, 'A1'],
  );
  await db.customStatement(
    'INSERT INTO cached_quests (id, user_id, action_type, target_amount, reward_gems, expires_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
    ['quest-1', userId, 'earn_xp', 50, 10, nowMs + 86400000, nowMs],
  );
  await db.customStatement(
    'INSERT INTO cached_league_snapshot (league_id, user_id, display_name, tier, weekly_xp, rank, zone, promotion_xp_threshold, relegation_xp_threshold, cycle_ends_at_ms, fetched_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
    [
      'league-1',
      userId,
      'Старый',
      'bronze',
      10,
      1,
      'safe',
      50,
      0,
      nowMs + 86400000,
      nowMs,
    ],
  );
  await db.customStatement(
    'INSERT INTO local_crdt_counters (device_id, user_id, xp_delta_pending, gems_delta_pending, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
    ['dev-1', userId, 5, 1, nowMs],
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
  late ErrorCatalogRegistry catalog;
  late AppDatabase db;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'multi-account login wipes stale User A data before saving User B',
    () async {
      await _seedAllTwelveTables(db, 'user-a');
      final tokenStore = InMemoryTokenStore(
        accessToken: 'token-a',
        refreshToken: 'refresh-a',
        deviceFingerprint: 'fp-shared-1234',
      );
      final wipeService = LocalWipeService(db: db, tokenStore: tokenStore);
      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/login') {
          return _jsonResponse(200, <String, Object?>{
            'access_token': 'token-b',
            'refresh_token': 'refresh-b',
            'token_type': 'bearer',
            'expires_in_seconds': 3600,
            'user': _userJson(
              id: 'user-b',
              email: 'b@example.com',
              displayName: 'Борис',
            ),
          });
        }
        return _emptyResponse(404);
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(client.dio.close);

      final repo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(client),
        localDataSource: AuthLocalDataSource(db),
        tokenStore: tokenStore,
        localWipeService: wipeService,
      );

      final result = await repo.login(
        email: 'b@example.com',
        password: 'password123',
      );
      expect(result.isOk, isTrue);

      expect(await tokenStore.readAccessToken(), 'token-b');
      expect(await tokenStore.readRefreshToken(), 'refresh-b');
      expect(await _countRows(db, 'local_vocab_items'), 0);
      expect(await _countRows(db, 'offline_mutation_outbox'), 0);
      expect(await _countRows(db, 'local_user_profile'), 1);

      final cached = await repo.readCachedUser();
      switch (cached) {
        case Ok(value: final user?):
          expect(user.id, 'user-b');
          expect(user.displayName, 'Борис');
        case _:
          fail('Expected cached User B');
      }
    },
  );

  test('logout wipes tokens and SQLite on 401/offline and deleteAccount clears fingerprint with Idempotency-Key', () async {
    await _seedAllTwelveTables(db, 'user-a');
    final tokenStore = InMemoryTokenStore(
      accessToken: 'token-a',
      refreshToken: 'refresh-token-long-1234',
      deviceFingerprint: 'fp-before-delete',
    );
    final wipeService = LocalWipeService(db: db, tokenStore: tokenStore);
    var return401OnLogout = true;

    final adapter = _FakeHttpClientAdapter((options, _) {
      if (options.uri.path == '/api/v1/auth/logout') {
        if (return401OnLogout) {
          return Future<ResponseBody>.value(
            _jsonResponse(401, <String, Object?>{
              'error_code': 'AUTH_TOKEN_INVALID',
              'message': 'Invalid',
            }),
          );
        }
        return Future<ResponseBody>.error(
          DioException.connectionTimeout(
            timeout: const Duration(seconds: 5),
            requestOptions: options,
          ),
        );
      }
      if (options.uri.path == '/api/v1/auth/me' && options.method == 'DELETE') {
        return Future<ResponseBody>.value(_emptyResponse(204));
      }
      return Future<ResponseBody>.value(_emptyResponse(404));
    });

    final client = ApiClient(
      baseUrl: 'https://api.yazykoved.ru',
      tokenStore: tokenStore,
      errorCatalogRegistry: catalog,
      httpClientAdapter: adapter,
      onForceLogout: () async {},
    );
    addTearDown(client.dio.close);

    final repo = AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSource(client),
      localDataSource: AuthLocalDataSource(db),
      tokenStore: tokenStore,
      localWipeService: wipeService,
    );

    final logout401 = await repo.logout();
    expect(logout401.isOk, isTrue);
    expect(adapter.requests.last.uri.path, '/api/v1/auth/logout');
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
    expect(await tokenStore.getOrCreateDeviceFingerprint(), 'fp-before-delete');
    for (final table in _allTwelveTables) {
      expect(await _countRows(db, table), 0);
    }

    return401OnLogout = false;
    await _seedAllTwelveTables(db, 'user-a');
    await tokenStore.saveTokens(
      accessToken: 'token-a2',
      refreshToken: 'refresh-token-long-5678',
    );
    final logoutOffline = await repo.logout();
    expect(logoutOffline.isOk, isTrue);
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await _countRows(db, 'local_user_profile'), 0);

    await _seedAllTwelveTables(db, 'user-a');
    await tokenStore.saveTokens(
      accessToken: 'token-a3',
      refreshToken: 'refresh-token-long-9012',
    );
    final deleteRes = await repo.deleteAccount();
    expect(deleteRes.isOk, isTrue);
    final deleteRequest = adapter.requests.last;
    expect(deleteRequest.method, 'DELETE');
    expect(deleteRequest.uri.path, '/api/v1/auth/me');
    final idempotencyHeader =
        deleteRequest.headers[IdempotencyKeyInterceptor.headerName] as String?;
    expect(UuidV7.isValid(idempotencyHeader ?? ''), isTrue);
    expect(await tokenStore.readAccessToken(), isNull);
    expect(
      await tokenStore.getOrCreateDeviceFingerprint(),
      isNot('fp-before-delete'),
    );
    for (final table in _allTwelveTables) {
      expect(await _countRows(db, table), 0);
    }
  });

  test('PlacementRepositoryImpl updates local_user_profile only when isFinished is true', () async {
    const userId = 'user-placement-1';
    await db.customStatement(
      'INSERT INTO local_user_profile (user_id, email, display_name, current_level, elo_rating, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
      [
        userId,
        'p@example.com',
        'Петр',
        'A1',
        950,
        1700000000000,
        1700000000000,
      ],
    );

    final tokenStore = InMemoryTokenStore(accessToken: 'valid-jwt');
    var answerStep = 0;
    final adapter = _FakeHttpClientAdapter((options, _) async {
      if (options.uri.path == '/api/v1/placement/start') {
        return _jsonResponse(
          201,
          _placementJson(
            sessionId: 'sess-1',
            userId: userId,
            isFinished: false,
            estimatedCefrLevel: 'A2',
            currentEstimatedElo: 1180,
            questionsCompleted: 0,
          ),
        );
      }
      if (options.uri.path == '/api/v1/placement/sess-1/answer') {
        answerStep += 1;
        if (answerStep == 1) {
          return _jsonResponse(
            200,
            _placementJson(
              sessionId: 'sess-1',
              userId: userId,
              isFinished: false,
              estimatedCefrLevel: 'B1',
              currentEstimatedElo: 1350,
            ),
          );
        }
        return _jsonResponse(
          200,
          _placementJson(
            sessionId: 'sess-1',
            userId: userId,
            isFinished: true,
            estimatedCefrLevel: 'B2',
            currentEstimatedElo: 1580,
            questionsCompleted: 2,
          ),
        );
      }
      return _emptyResponse(404);
    });

    final client = ApiClient(
      baseUrl: 'https://api.yazykoved.ru',
      tokenStore: tokenStore,
      errorCatalogRegistry: catalog,
      httpClientAdapter: adapter,
      onForceLogout: () async {},
    );
    addTearDown(client.dio.close);

    final repo = PlacementRepositoryImpl(
      PlacementRemoteDataSource(client),
      db,
      () => 1700000005000,
    );

    final startRes = await repo.startPlacement();
    expect(startRes.isOk, isTrue);

    final afterStart = await AuthLocalDataSource(db).readCachedUser();
    expect(afterStart?.currentLevel, CefrLevel.a1);
    expect(afterStart?.eloRating, 950);

    final midRes = await repo.submitAnswer(
      sessionId: 'sess-1',
      exerciseId: 'ex-next-1',
      userAnswer: 'яблоко',
      responseTimeSeconds: 2.0,
    );
    expect(midRes.isOk, isTrue);

    final afterMid = await AuthLocalDataSource(db).readCachedUser();
    expect(afterMid?.currentLevel, CefrLevel.a1);
    expect(afterMid?.eloRating, 950);

    final finishRes = await repo.submitAnswer(
      sessionId: 'sess-1',
      exerciseId: 'ex-next-1',
      userAnswer: 'яблоко',
      responseTimeSeconds: 2.5,
    );
    expect(finishRes.isOk, isTrue);

    final afterFinish = await AuthLocalDataSource(db).readCachedUser();
    expect(afterFinish?.currentLevel, CefrLevel.b2);
    expect(afterFinish?.eloRating, 1580);
  });

  test('AUTH_REFRESH_REUSE_DETECTED runs wipeAll once, clears tokens and 12 tables, logs out, and shows banner', () async {
    await _seedAllTwelveTables(db, 'user-reuse');
    final tokenStore = InMemoryTokenStore(
      accessToken: 'expired-jwt',
      refreshToken: 'replayed-refresh-token',
      deviceFingerprint: 'fp-reuse-1234',
    );
    final authSessionNotifier = AuthSessionNotifier(initialAuthenticated: true)
      ..markAuthenticated(openPlacement: true);
    addTearDown(authSessionNotifier.dispose);

    var wipeCount = 0;
    Future<void>? forceLogoutInFlight;
    late final LocalWipeService wipeService;

    Future<void> handleForceLogout() {
      final existing = forceLogoutInFlight;
      if (existing != null) {
        return existing;
      }
      final future = () async {
        try {
          await wipeService.wipeAll();
          authSessionNotifier.markLoggedOut();
        } finally {
          forceLogoutInFlight = null;
        }
      }();
      forceLogoutInFlight = future;
      return future;
    }

    wipeService = LocalWipeService(
      db: db,
      tokenStore: tokenStore,
      onHaltWorkers: () async {
        wipeCount += 1;
      },
    );

    final errorBannerController = ErrorBannerController(
      onForceLogout: () => unawaited(handleForceLogout()),
    );
    addTearDown(errorBannerController.dispose);

    final adapter = _FakeHttpClientAdapter((options, _) async {
      if (options.uri.path == '/api/v1/auth/refresh') {
        return _jsonResponse(401, <String, Object?>{
          'error_code': 'AUTH_REFRESH_REUSE_DETECTED',
          'message': 'Reuse detected',
          'trace_id': 'trace-reuse-int',
        });
      }
      return _jsonResponse(401, <String, Object?>{
        'error_code': 'AUTH_TOKEN_EXPIRED',
        'message': 'Expired',
      });
    });

    final client = ApiClient(
      baseUrl: 'https://api.yazykoved.ru',
      tokenStore: tokenStore,
      errorCatalogRegistry: catalog,
      httpClientAdapter: adapter,
      onForceLogout: handleForceLogout,
      onForceLogoutFailure: (failure, {wipeAlreadyPerformed = false}) =>
          errorBannerController.presentForeground(
            failure,
            triggerForceLogout: !wipeAlreadyPerformed,
          ),
    );
    addTearDown(client.dio.close);

    final placementRepo = PlacementRepositoryImpl(
      PlacementRemoteDataSource(client),
      db,
    );

    final result = await placementRepo.submitAnswer(
      sessionId: 'sess-1',
      exerciseId: 'ex-1',
      userAnswer: 'ответ',
      responseTimeSeconds: 1.5,
    );

    switch (result) {
      case Ok():
        fail('Expected Err(AUTH_REFRESH_REUSE_DETECTED)');
      case Err(:final failure):
        expect(failure.errorCode, 'AUTH_REFRESH_REUSE_DETECTED');
        expect(failure.clientAction, ClientAction.forceLogout);
        errorBannerController.presentForeground(failure);
    }

    expect(wipeCount, 1);
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
    for (final table in _allTwelveTables) {
      expect(await _countRows(db, table), 0);
    }
    expect(authSessionNotifier.isAuthenticated, isFalse);
    expect(authSessionNotifier.openPlacement, isFalse);
    expect(
      errorBannerController.state.activeBanner?.errorCode,
      'AUTH_REFRESH_REUSE_DETECTED',
    );
    expect(
      errorBannerController.state.activeBanner?.uiMessageRu,
      'Обнаружено повторное использование токена. Все сессии устройства закрыты.',
    );
  });
}
