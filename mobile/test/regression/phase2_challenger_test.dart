import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/app.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_local_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_remote_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_cubit.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_state.dart';
import 'package:yazykoved_mobile/features/placement/data/placement_remote_data_source.dart';
import 'package:yazykoved_mobile/features/placement/data/placement_repository_impl.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';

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

final class _FakeSpeechSynthesizer() implements SpeechSynthesizer {
  final List<String> spokenTexts = <String>[];

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {
    spokenTexts.add(text);
  }

  @override
  Future<void> stop() async {}
}

final class _FakeSpeechRecognizer() implements SpeechRecognizer {
  bool available = false;

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => available;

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

final class _FakeAuthSessionCoordinator() implements AuthSessionCoordinator {
  final List<String> events = <String>[];

  @override
  void clearOpenPlacement() {
    events.add('clearOpenPlacement');
  }

  @override
  void markAuthenticated({bool openPlacement = false}) {
    events.add('markAuthenticated:$openPlacement');
  }

  @override
  void markLoggedOut() {
    events.add('markLoggedOut');
  }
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

Map<String, Object?> _openApiUser({
  required String id,
  required String email,
  required String displayName,
  int eloRating = 1654,
}) => <String, Object?>{
  'id': id,
  'email': email,
  'display_name': displayName,
  'native_language': 'ru',
  'target_language': 'en',
  'current_level': 'B1',
  'elo_rating': eloRating,
  'calibration_exercises_completed': 15,
  'hearts': 5,
  'last_heart_regen_at': null,
  'gems': 50,
  'total_xp': 120,
  'daily_xp_earned': 20,
  'daily_goal_xp': 50,
  'current_streak': 1,
  'longest_streak': 3,
  'last_activity_date': null,
  'streak_freezes': 0,
  'subscription_tier': 'free',
  'interests': const <Object?>['daily', 'travel'],
  'created_at': '2026-05-01T10:00:00Z',
  'updated_at': '2026-05-01T10:00:00Z',
};

Map<String, Object?> _openApiExerciseSummaryOnly({
  required String id,
  required String exerciseType,
  required String topic,
  required String question,
  required List<String> distractors,
  int difficultyElo = 1789,
}) => <String, Object?>{
  'id': id,
  'exercise_type': exerciseType,
  'topic': topic,
  'question': question,
  'distractors': distractors,
  'difficulty_elo': difficultyElo,
  'cefr_level': 'B1',
};

Map<String, Object?> _openApiPlacementSession({
  required String id,
  required String userId,
  required int questionsCompleted,
  required int totalQuestions,
  required bool isFinished,
  Map<String, Object?>? nextExercise,
  int currentEstimatedElo = 1654,
  int currentTargetDifficulty = 1789,
  List<Map<String, Object?>> answersHistory = const [],
}) => <String, Object?>{
  'id': id,
  'user_id': userId,
  'questions_completed': questionsCompleted,
  'total_questions': totalQuestions,
  'current_estimated_elo': currentEstimatedElo,
  'current_target_difficulty': currentTargetDifficulty,
  'estimated_cefr_level': 'B1',
  'is_finished': isFinished,
  'answers_history': answersHistory,
  'next_exercise': nextExercise,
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

final List<RegExp> _bannedPatterns = <RegExp>[
  RegExp(r'\bFSRS\b', caseSensitive: false),
  RegExp(r'\bSM-2\b', caseSensitive: false),
  RegExp(r'R\(\s*t\s*,\s*S\s*\)', caseSensitive: false),
  RegExp(r'\bElo\b', caseSensitive: false),
  RegExp('эло', caseSensitive: false),
  RegExp(r'\bDAG\b', caseSensitive: false),
  RegExp('пререквизит', caseSensitive: false),
  RegExp('пиявк', caseSensitive: false),
  RegExp(r'\bleech\b', caseSensitive: false),
  RegExp('CAT-тест', caseSensitive: false),
  RegExp(r'Каскад\s*1', caseSensitive: false),
  RegExp(r'\bCRDT\b', caseSensitive: false),
  RegExp(r'\boutbox\b', caseSensitive: false),
  RegExp('economy_ledger', caseSensitive: false),
  RegExp(r'\bFSM\b', caseSensitive: false),
  RegExp(r'автомат\s+Мили', caseSensitive: false),
  RegExp(r'\b(?:1654|1789|1543)\b'),
];

void _assertNoBannedTextOrErrors(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.byType(SnackBar), findsNothing);
  for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
    final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedPatterns) {
      expect(
        pattern.hasMatch(data),
        isFalse,
        reason: 'Forbidden text ($pattern) in: $data',
      );
    }
  }
}

void _setSmallViewport(WidgetTester tester, {double keyboardHeight = 0}) {
  tester.platformDispatcher.localeTestValue = const Locale('ru');
  tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ru')];
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1.0;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
}

Future<AppDependencies> _bootstrapWithAdapter({
  required ErrorCatalogRegistry catalog,
  required _AdapterHandler handler,
  TokenStore? tokenStore,
  _FakeSpeechSynthesizer? synthesizer,
  _FakeSpeechRecognizer? recognizer,
  List<_FakeHttpClientAdapter>? adapterOut,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  final resolvedTokenStore = tokenStore ?? InMemoryTokenStore();
  final adapter = _FakeHttpClientAdapter(handler);
  adapterOut?.add(adapter);

  late final AppDependencies deps;
  Future<void>? forceLogoutInFlight;

  Future<void> handleForceLogout() {
    final existing = forceLogoutInFlight;
    if (existing != null) {
      return existing;
    }
    final future = () async {
      try {
        await deps.localWipeService.wipeAll();
        deps.authSessionNotifier.markLoggedOut();
      } finally {
        forceLogoutInFlight = null;
      }
    }();
    forceLogoutInFlight = future;
    return future;
  }

  final apiClient = ApiClient(
    baseUrl: 'https://api.yazykoved.ru',
    tokenStore: resolvedTokenStore,
    errorCatalogRegistry: catalog,
    httpClientAdapter: adapter,
    onForceLogout: handleForceLogout,
    onForceLogoutFailure: (failure, {wipeAlreadyPerformed = false}) => deps
        .errorBannerController
        .presentForeground(failure, triggerForceLogout: !wipeAlreadyPerformed),
  );

  return deps = await AppDependencies.bootstrap(
    database: db,
    tokenStore: resolvedTokenStore,
    errorCatalogRegistry: catalog,
    apiClient: apiClient,
    speechSynthesizer: synthesizer ?? _FakeSpeechSynthesizer(),
    speechRecognizer: recognizer ?? _FakeSpeechRecognizer(),
    startOutbox: false,
  );
}

Future<void> _disposeApp(WidgetTester tester, AppDependencies deps) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  await tester.runAsync(deps.dispose);
}

void main() {
  late ErrorCatalogRegistry catalog;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  group('Probe 1: OpenAPI contracts and Idempotency-Key compliance', () {
    test('decodes OpenAPI PlacementSession with minimal ExerciseSummary across all 7 types, int/double response_time_seconds, and AuthSession boundaries', () {
      const types = <String>[
        'matching_pairs',
        'multiple_choice',
        'word_order',
        'fill_blank',
        'listening',
        'translation',
        'speaking',
      ];
      for (final type in types) {
        final payload = _openApiPlacementSession(
          id: '018f0000-0000-7000-8000-000000000100',
          userId: '018f0000-0000-7000-8000-000000000001',
          questionsCompleted: 1,
          totalQuestions: 15,
          isFinished: false,
          answersHistory: <Map<String, Object?>>[
            <String, Object?>{
              'exercise_id': '018f0000-0000-7000-8000-000000000200',
              'is_correct': true,
              'response_time_seconds': 0,
              'estimated_elo_after': 1543,
            },
            <String, Object?>{
              'exercise_id': '018f0000-0000-7000-8000-000000000201',
              'is_correct': false,
              'response_time_seconds': 12.75,
              'estimated_elo_after': 1500,
            },
          ],
          nextExercise: _openApiExerciseSummaryOnly(
            id: '018f0000-0000-7000-8000-000000000300',
            exerciseType: type,
            topic: 'basics',
            question: 'Prompt for $type',
            distractors: const ['opt1', 'opt2'],
          ),
        );
        final decoded = PlacementSession.fromJson(payload);
        expect(decoded.isOk, isTrue, reason: 'Failed for $type');
        if (decoded case Ok(:final value)) {
          expect(value.answersHistory[0].responseTimeSeconds, 0.0);
          expect(value.answersHistory[1].responseTimeSeconds, 12.75);
          expect(value.nextExercise?.options, const ['opt1', 'opt2']);
          expect(value.nextExercise?.pairs, isNull);
          expect(value.nextExercise?.shuffledWords, isNull);
        }
      }

      final edgeAuth = AuthSession.fromJson(<String, Object?>{
        'access_token': 'a',
        'refresh_token': 'r',
        'token_type': 'bearer',
        'expires_in_seconds': 60,
        'user': _openApiUser(
          id: '018f0000-0000-7000-8000-000000000001',
          email: 'edge@example.com',
          displayName: 'Иван',
        ),
      });
      expect(edgeAuth.isOk, isTrue);

      final shortExpiryAuth = AuthSession.fromJson(<String, Object?>{
        'access_token': 'a',
        'refresh_token': 'r',
        'token_type': 'bearer',
        'expires_in_seconds': 59,
        'user': _openApiUser(
          id: '018f0000-0000-7000-8000-000000000001',
          email: 'edge@example.com',
          displayName: 'Иван',
        ),
      });
      expect(shortExpiryAuth.isErr, isTrue);
    });

    test('enforces Idempotency-Key on register/deleteMe/placementStart/placementAnswer and omits it on login/refresh/logout', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-jwt',
        refreshToken: 'refresh-long-token-1234',
        deviceFingerprint: 'fp-1234',
      );
      final wipeService = LocalWipeService(db: db, tokenStore: tokenStore);
      var refreshReturned = false;

      final adapter = _FakeHttpClientAdapter((options, _) async {
        switch ((options.method, options.uri.path)) {
          case ('POST', '/api/v1/auth/register'):
            return _jsonResponse(201, <String, Object?>{
              'access_token': 'acc-1',
              'refresh_token': 'refresh-long-token-1234',
              'token_type': 'bearer',
              'expires_in_seconds': 3600,
              'user': _openApiUser(
                id: 'u-1',
                email: 'u@example.com',
                displayName: 'Анна',
              ),
            });
          case ('POST', '/api/v1/auth/login'):
            return _jsonResponse(200, <String, Object?>{
              'access_token': 'acc-2',
              'refresh_token': 'refresh-long-token-5678',
              'token_type': 'bearer',
              'expires_in_seconds': 3600,
              'user': _openApiUser(
                id: 'u-1',
                email: 'u@example.com',
                displayName: 'Анна',
              ),
            });
          case ('POST', '/api/v1/auth/refresh'):
            refreshReturned = true;
            return _jsonResponse(200, <String, Object?>{
              'access_token': 'acc-3',
              'refresh_token': 'refresh-long-token-9999',
            });
          case ('POST', '/api/v1/placement/start'):
            if (!refreshReturned &&
                options.headers['Authorization'] == 'Bearer acc-2') {
              return _jsonResponse(401, <String, Object?>{
                'error_code': 'AUTH_TOKEN_EXPIRED',
              });
            }
            return _jsonResponse(
              201,
              _openApiPlacementSession(
                id: 'sess-1',
                userId: 'u-1',
                questionsCompleted: 0,
                totalQuestions: 15,
                isFinished: false,
                nextExercise: _openApiExerciseSummaryOnly(
                  id: 'ex-1',
                  exerciseType: 'translation',
                  topic: 'basics',
                  question: 'Translate',
                  distractors: const [],
                ),
              ),
            );
          case ('POST', '/api/v1/placement/sess-1/answer'):
            return _jsonResponse(
              200,
              _openApiPlacementSession(
                id: 'sess-1',
                userId: 'u-1',
                questionsCompleted: 1,
                totalQuestions: 15,
                isFinished: true,
              ),
            );
          case ('POST', '/api/v1/auth/logout'):
            return _emptyResponse(204);
          case ('DELETE', '/api/v1/auth/me'):
            return _emptyResponse(204);
          default:
            return _emptyResponse(404);
        }
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(client.dio.close);

      final authRepo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(client),
        localDataSource: AuthLocalDataSource(db),
        tokenStore: tokenStore,
        localWipeService: wipeService,
      );
      final placementRepo = PlacementRepositoryImpl(
        PlacementRemoteDataSource(client),
        db,
      );

      await authRepo.register(
        email: 'u@example.com',
        password: 'password123',
        displayName: 'Анна',
        interests: const [AuthInterest.daily],
      );
      await authRepo.login(email: 'u@example.com', password: 'password123');
      await placementRepo.startPlacement();
      await placementRepo.submitAnswer(
        sessionId: 'sess-1',
        exerciseId: 'ex-1',
        userAnswer: 'привет',
        responseTimeSeconds: 1.5,
      );
      await authRepo.logout();
      await tokenStore.saveTokens(
        accessToken: 'acc-3',
        refreshToken: 'refresh-long-token-9999',
      );
      await authRepo.deleteAccount();

      for (final req in adapter.requests) {
        final hasHeader = req.headers.containsKey(
          IdempotencyKeyInterceptor.headerName,
        );
        switch (req.uri.path) {
          case '/api/v1/auth/register':
          case '/api/v1/placement/start':
          case '/api/v1/placement/sess-1/answer':
          case '/api/v1/auth/me':
            expect(
              hasHeader,
              isTrue,
              reason: 'Missing key for ${req.uri.path}',
            );
            expect(
              UuidV7.isValid(
                req.headers[IdempotencyKeyInterceptor.headerName] as String,
              ),
              isTrue,
            );
          case '/api/v1/auth/login':
          case '/api/v1/auth/refresh':
          case '/api/v1/auth/logout':
            expect(
              hasHeader,
              isFalse,
              reason: 'Unexpected key for ${req.uri.path}',
            );
        }
      }
    });

    test('maps VALIDATION_ERROR nested body.* details and falls back cleanly on unknown non-form field', () async {
      final coordinator = _FakeAuthSessionCoordinator();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final tokenStore = InMemoryTokenStore();
      final adapter = _FakeHttpClientAdapter(
        (options, _) async => _jsonResponse(422, <String, Object?>{
          'error_code': 'VALIDATION_ERROR',
          'message': 'Validation failed',
          'details': const <Object?>[
            <String, Object?>{
              'field': 'body.device_fingerprint',
              'issue': 'Слишком короткий идентификатор устройства',
            },
          ],
        }),
      );
      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(client.dio.close);

      final cubit = AuthCubit(
        authRepository: AuthRepositoryImpl(
          remoteDataSource: AuthRemoteDataSource(client),
          localDataSource: AuthLocalDataSource(db),
          tokenStore: tokenStore,
          localWipeService: LocalWipeService(db: db, tokenStore: tokenStore),
        ),
        sessionCoordinator: coordinator,
      );
      addTearDown(cubit.close);

      cubit
        ..updateEmail('user@example.com')
        ..updatePassword('password123');
      await cubit.submit();
      final form = cubit.state as AuthFormState;
      expect(
        form.fieldErrors['_form'],
        'Слишком короткий идентификатор устройства',
      );
    });

    testWidgets(
      'AuthPage displays visible error when VALIDATION_ERROR targets non-form field like body.device_fingerprint',
      (WidgetTester tester) async {
        _setSmallViewport(tester);
        final deps = await _bootstrapWithAdapter(
          catalog: catalog,
          handler: (options, _) async => _jsonResponse(422, <String, Object?>{
            'error_code': 'VALIDATION_ERROR',
            'message': 'Validation failed',
            'details': const <Object?>[
              <String, Object?>{
                'field': 'body.device_fingerprint',
                'issue': 'Слишком короткий идентификатор устройства',
              },
            ],
          }),
        );

        await tester.pumpWidget(YazykovedApp(dependencies: deps));
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'user@example.com');
        await tester.enterText(fields.at(1), 'password123');
        await tester.pump();
        await tester.ensureVisible(find.text('Войти'));
        await tester.tap(find.text('Войти'));
        await tester.pumpAndSettle();

        expect(
          find.text('Слишком короткий идентификатор устройства'),
          findsOneWidget,
        );
        await _disposeApp(tester, deps);
      },
    );
  });

  group('Probe 2: Concurrency, refresh reuse race, multi-account wipe', () {
    test('concurrent 401 AUTH_TOKEN_EXPIRED colliding on AUTH_REFRESH_REUSE_DETECTED completes wipe before returning and triggers wipeAll once', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-jwt',
        refreshToken: 'replayed-refresh',
        deviceFingerprint: 'fp-race',
      );
      var wipeCount = 0;
      var wipeCompleted = false;
      final forceLogoutFlags = <bool>[];
      final completedOrder = <String>[];

      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return _jsonResponse(401, <String, Object?>{
            'error_code': 'AUTH_REFRESH_REUSE_DETECTED',
            'message': 'Reuse detected',
            'trace_id': 'tr-race',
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
        onForceLogout: () async {
          wipeCount += 1;
          await Future<void>.delayed(const Duration(milliseconds: 25));
          await tokenStore.clearTokens();
          wipeCompleted = true;
        },
        onForceLogoutFailure: (failure, {wipeAlreadyPerformed = false}) {
          forceLogoutFlags.add(wipeAlreadyPerformed);
          if (!wipeAlreadyPerformed) {
            wipeCount += 1;
          }
        },
      );
      addTearDown(client.dio.close);

      final reqA = client
          .get<void>(
            '/api/v1/auth/me',
            decoder: (_) => const Ok<void, AppFailure>(null),
          )
          .then((res) {
            completedOrder.add('A:$wipeCompleted');
            return res;
          });
      final reqB = client
          .post<void>(
            '/api/v1/placement/sess-1/answer',
            data: const <String, Object?>{
              'exercise_id': 'ex-1',
              'user_answer': 'a',
              'response_time_seconds': 1.0,
            },
            decoder: (_) => const Ok<void, AppFailure>(null),
          )
          .then((res) {
            completedOrder.add('B:$wipeCompleted');
            return res;
          });

      final results = await Future.wait([reqA, reqB]);
      expect(results.every((r) => r.isErr), isTrue);
      expect(wipeCount, 1);
      expect(forceLogoutFlags, everyElement(isTrue));
      expect(completedOrder, everyElement(endsWith(':true')));
    });

    test('multi-account register after User A wipes all 12 tables before persisting User B', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedAllTwelveTables(db, 'user-a');

      final tokenStore = InMemoryTokenStore(
        accessToken: 'token-a',
        refreshToken: 'refresh-a',
        deviceFingerprint: 'fp-shared',
      );
      final wipeService = LocalWipeService(db: db, tokenStore: tokenStore);
      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/register') {
          return _jsonResponse(201, <String, Object?>{
            'access_token': 'token-b',
            'refresh_token': 'refresh-b',
            'token_type': 'bearer',
            'expires_in_seconds': 3600,
            'user': _openApiUser(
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
      final result = await repo.register(
        email: 'b@example.com',
        password: 'password123',
        displayName: 'Борис',
        interests: const [AuthInterest.science],
      );
      expect(result.isOk, isTrue);

      for (final table in _allTwelveTables) {
        final count = await _countRows(db, table);
        if (table == 'local_user_profile') {
          expect(count, 1);
        } else {
          expect(count, 0, reason: 'Stale rows remained in $table');
        }
      }
      final cached = await repo.readCachedUser();
      expect((cached as Ok<UserDomainModel?, AppFailure>).value?.id, 'user-b');
    });
  });

  group('Probe 3: Small 320x568 viewport, long topic, all 7 OpenAPI types, zero jargon', () {
    test('ARB files contain zero banned jargon or raw Elo labels', () {
      final ruArb = File('lib/l10n/app_ru.arb').readAsStringSync();
      final enArb = File('lib/l10n/app_en.arb').readAsStringSync();
      for (final content in [ruArb, enArb]) {
        for (final pattern in _bannedPatterns) {
          expect(
            pattern.hasMatch(content),
            isFalse,
            reason: 'ARB matched $pattern',
          );
        }
      }
    });

    testWidgets(
      'AuthPage and PlacementPage render cleanly at 320x568 with keyboard open and minimal OpenAPI ExerciseSummary across all 7 types',
      (WidgetTester tester) async {
        _setSmallViewport(tester, keyboardHeight: 260);
        final synthesizer = _FakeSpeechSynthesizer();
        final recognizer = _FakeSpeechRecognizer()..available = false;
        var step = 0;

        final deps = await _bootstrapWithAdapter(
          catalog: catalog,
          synthesizer: synthesizer,
          recognizer: recognizer,
          handler: (options, _) async {
            if (options.uri.path == '/api/v1/auth/register') {
              return _jsonResponse(201, <String, Object?>{
                'access_token': 'acc-1',
                'refresh_token': 'ref-long-token-1234',
                'token_type': 'bearer',
                'expires_in_seconds': 3600,
                'user': _openApiUser(
                  id: 'u-1',
                  email: 'anna@example.com',
                  displayName: 'Анна',
                ),
              });
            }
            if (options.uri.path == '/api/v1/placement/start') {
              return _jsonResponse(
                201,
                _openApiPlacementSession(
                  id: 'sess-1',
                  userId: 'u-1',
                  questionsCompleted: 0,
                  totalQuestions: 7,
                  isFinished: false,
                  nextExercise: _openApiExerciseSummaryOnly(
                    id: 'ex-1',
                    exerciseType: 'multiple_choice',
                    topic: 'basics',
                    question: 'Choose translation',
                    distractors: const ['один', 'два'],
                  ),
                ),
              );
            }
            if (options.uri.path == '/api/v1/placement/sess-1/answer') {
              step += 1;
              return switch (step) {
                1 => _jsonResponse(
                  200,
                  _openApiPlacementSession(
                    id: 'sess-1',
                    userId: 'u-1',
                    questionsCompleted: 1,
                    totalQuestions: 7,
                    isFinished: false,
                    nextExercise: _openApiExerciseSummaryOnly(
                      id: 'ex-2',
                      exerciseType: 'word_order',
                      topic: 'syntax',
                      question: 'Order words',
                      distractors: const ['I', 'am', 'here'],
                    ),
                  ),
                ),
                2 => _jsonResponse(
                  200,
                  _openApiPlacementSession(
                    id: 'sess-1',
                    userId: 'u-1',
                    questionsCompleted: 2,
                    totalQuestions: 7,
                    isFinished: false,
                    nextExercise: _openApiExerciseSummaryOnly(
                      id: 'ex-3',
                      exerciseType: 'matching_pairs',
                      topic: 'pairs',
                      question: 'Match pairs',
                      distractors: const [],
                    ),
                  ),
                ),
                3 => _jsonResponse(
                  200,
                  _openApiPlacementSession(
                    id: 'sess-1',
                    userId: 'u-1',
                    questionsCompleted: 3,
                    totalQuestions: 7,
                    isFinished: false,
                    nextExercise: _openApiExerciseSummaryOnly(
                      id: 'ex-4',
                      exerciseType: 'fill_blank',
                      topic: 'grammar',
                      question: 'She ___ home',
                      distractors: const ['goes', 'go'],
                    ),
                  ),
                ),
                4 => _jsonResponse(
                  200,
                  _openApiPlacementSession(
                    id: 'sess-1',
                    userId: 'u-1',
                    questionsCompleted: 4,
                    totalQuestions: 7,
                    isFinished: false,
                    nextExercise: _openApiExerciseSummaryOnly(
                      id: 'ex-5',
                      exerciseType: 'listening',
                      topic: 'listening',
                      question: 'Listen carefully',
                      distractors: const [],
                    ),
                  ),
                ),
                5 => _jsonResponse(
                  200,
                  _openApiPlacementSession(
                    id: 'sess-1',
                    userId: 'u-1',
                    questionsCompleted: 5,
                    totalQuestions: 7,
                    isFinished: false,
                    nextExercise: _openApiExerciseSummaryOnly(
                      id: 'ex-6',
                      exerciseType: 'translation',
                      topic: 'translation',
                      question: 'Translate phrase',
                      distractors: const [],
                    ),
                  ),
                ),
                6 => _jsonResponse(
                  200,
                  _openApiPlacementSession(
                    id: 'sess-1',
                    userId: 'u-1',
                    questionsCompleted: 6,
                    totalQuestions: 7,
                    isFinished: false,
                    nextExercise: _openApiExerciseSummaryOnly(
                      id: 'ex-7',
                      exerciseType: 'speaking',
                      topic: 'speaking',
                      question: 'Speak phrase',
                      distractors: const [],
                    ),
                  ),
                ),
                _ => _jsonResponse(
                  200,
                  _openApiPlacementSession(
                    id: 'sess-1',
                    userId: 'u-1',
                    questionsCompleted: 7,
                    totalQuestions: 7,
                    isFinished: true,
                  ),
                ),
              };
            }
            return _emptyResponse(404);
          },
        );

        await tester.pumpWidget(YazykovedApp(dependencies: deps));
        await tester.pumpAndSettle();
        _assertNoBannedTextOrErrors(tester);

        await tester.ensureVisible(find.text('Регистрация'));
        await tester.tap(find.text('Регистрация'));
        await tester.pumpAndSettle();
        _assertNoBannedTextOrErrors(tester);

        final regFields = find.byType(TextField);
        await tester.enterText(regFields.at(0), 'Анна');
        await tester.enterText(regFields.at(1), 'anna@example.com');
        await tester.enterText(regFields.at(2), 'password123');
        await tester.pump();
        await tester.ensureVisible(find.text('Создать аккаунт'));
        await tester.tap(find.text('Создать аккаунт'));
        await tester.pumpAndSettle();
        _assertNoBannedTextOrErrors(tester);

        await tester.ensureVisible(find.text('Определить уровень'));
        await tester.tap(find.text('Определить уровень'));
        await tester.pumpAndSettle();
        _assertNoBannedTextOrErrors(tester);

        await tester.ensureVisible(find.text('Начать тест'));
        await tester.ensureVisible(find.text('Начать тест'));
        await tester.tap(find.text('Начать тест'));
        await tester.pumpAndSettle();
        _assertNoBannedTextOrErrors(tester);

        await tester.ensureVisible(find.text('один'));
        await tester.tap(find.text('один'));
        await tester.pump();
        await tester.tap(find.text('Ответить'));
        await tester.pumpAndSettle();
        _assertNoBannedTextOrErrors(tester);

        await tester.ensureVisible(find.text('I'));
        await tester.tap(find.text('I'));
        await tester.pump();
        await tester.tap(find.text('Ответить'));
        await tester.pumpAndSettle();
        _assertNoBannedTextOrErrors(tester);

        for (var i = 0; i < 5; i++) {
          final textFieldFinder = find.byType(TextField);
          if (textFieldFinder.evaluate().isNotEmpty) {
            await tester.enterText(textFieldFinder, 'answer $i');
            await tester.pump();
            await tester.tap(find.bySemanticsLabel('Ответить'));
          } else {
            await tester.tap(find.text('goes'));
            await tester.pump();
            await tester.tap(find.text('Ответить'));
          }
          await tester.pumpAndSettle();
          _assertNoBannedTextOrErrors(tester);
        }

        expect(find.text('B1 · Уверенный базовый'), findsOneWidget);
        _assertNoBannedTextOrErrors(tester);
        await _disposeApp(tester, deps);
      },
    );

    testWidgets(
      'PlacementPage handles long exercise topic at 320x568 without RenderFlex overflow',
      (WidgetTester tester) async {
        _setSmallViewport(tester);
        final deps = await _bootstrapWithAdapter(
          catalog: catalog,
          handler: (options, _) async {
            if (options.uri.path == '/api/v1/placement/start') {
              return _jsonResponse(
                201,
                _openApiPlacementSession(
                  id: 'sess-1',
                  userId: 'u-1',
                  questionsCompleted: 0,
                  totalQuestions: 5,
                  isFinished: false,
                  nextExercise: _openApiExerciseSummaryOnly(
                    id: 'ex-1',
                    exerciseType: 'multiple_choice',
                    topic: 'everyday_business_communication_and_negotiations_module',
                    question: 'Choose translation',
                    distractors: const ['один', 'два'],
                  ),
                ),
              );
            }
            return _emptyResponse(404);
          },
        );

        await tester.pumpWidget(YazykovedApp(dependencies: deps));
        await tester.pumpAndSettle();
        deps.authSessionNotifier.markAuthenticated(openPlacement: true);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Начать тест'));
        await tester.tap(find.text('Начать тест'));
        await tester.pumpAndSettle();

        _assertNoBannedTextOrErrors(tester);
        await _disposeApp(tester, deps);
      },
    );
  });
}
