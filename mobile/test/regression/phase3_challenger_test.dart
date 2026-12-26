import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/app.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_local_data_source.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_remote_data_source.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_repository_impl.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_cubit.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_state.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_cubit.dart';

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
  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {}

  @override
  Future<void> stop() async {}
}

final class _FakeSpeechRecognizer() implements SpeechRecognizer {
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

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

final List<RegExp> _bannedPatterns = <RegExp>[
  RegExp(r'\bFSRS(?:-6)?\b', caseSensitive: false),
  RegExp(r'\bSM-2\b', caseSensitive: false),
  RegExp(r'\bstability\b', caseSensitive: false),
  RegExp('difficulty_fsrs', caseSensitive: false),
  RegExp(r'R\(\s*t\s*,\s*S\s*\)', caseSensitive: false),
  RegExp(r'\bElo\b', caseSensitive: false),
  RegExp('эло', caseSensitive: false),
  RegExp('CAT-тест', caseSensitive: false),
  RegExp(r'\bIRT\b', caseSensitive: false),
  RegExp(r'\bDAG\b', caseSensitive: false),
  RegExp(r'граф\s+знаний', caseSensitive: false),
  RegExp('пререквизит', caseSensitive: false),
  RegExp(r'<\s*0\.75'),
  RegExp(r'mastery\s+0\.\d+', caseSensitive: false),
  RegExp('пиявк', caseSensitive: false),
  RegExp(r'\bleech\b', caseSensitive: false),
  RegExp(r'Каскад\s*1', caseSensitive: false),
  RegExp('Дамерау', caseSensitive: false),
  RegExp(r'\bFSM\b', caseSensitive: false),
  RegExp(r'автомат\s+Мили', caseSensitive: false),
  RegExp('game_over', caseSensitive: false),
  RegExp('feedback_good', caseSensitive: false),
  RegExp('in_progress', caseSensitive: false),
  RegExp(r'\bCRDT\b', caseSensitive: false),
  RegExp('G-Counter', caseSensitive: false),
  RegExp(r'\bLWW\b', caseSensitive: false),
  RegExp(r'\boutbox\b', caseSensitive: false),
  RegExp('economy_ledger', caseSensitive: false),
  RegExp('idempotency_key', caseSensitive: false),
  RegExp(r'\b(?:1654|1789|1543|1425|1380)\b'),
];

void _collectArbStringValues(Object? node, List<String> out) {
  switch (node) {
    case final String text:
      out.add(text);
    case final List<Object?> items:
      for (final item in items) {
        _collectArbStringValues(item, out);
      }
    case final Map<Object?, Object?> map:
      for (final entry in map.entries) {
        if (entry.key case final String key when key.startsWith('@')) {
          continue;
        }
        _collectArbStringValues(entry.value, out);
      }
  }
}

void _assertCleanFlatRenderedTree(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.byType(SnackBar), findsNothing);

  for (final widget in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration) {
      expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);
    }
  }

  for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
    final iconData = icon.icon;
    if (iconData != null) {
      expect(iconData.fontFamily, isNot('MaterialIcons'));
    }
  }

  for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
    final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedPatterns) {
      expect(
        pattern.hasMatch(data),
        isFalse,
        reason: 'Forbidden rendered text ($pattern) in: $data',
      );
    }
  }
}

void main() {
  late ErrorCatalogRegistry catalog;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  group('ARB and rendered UI zero-jargon challenger', () {
    test(
      'app_ru.arb and app_en.arb values contain zero banned algorithmic jargon',
      () {
        for (final path in <String>[
          'lib/l10n/app_ru.arb',
          'lib/l10n/app_en.arb',
        ]) {
          final decoded = jsonDecode(File(path).readAsStringSync());
          final values = <String>[];
          _collectArbStringValues(decoded, values);
          expect(values, isNotEmpty);
          for (final value in values) {
            for (final pattern in _bannedPatterns) {
              expect(
                pattern.hasMatch(value),
                isFalse,
                reason: '$path matched banned pattern $pattern in "$value"',
              );
            }
          }
        }
      },
    );

    testWidgets(
      'full /learn -> /lesson -> completed -> /learn refresh flow works over ApiClient with Idempotency-Key and zero jargon at 320x568',
      (WidgetTester tester) async {
        tester.platformDispatcher.localeTestValue = const Locale('ru');
        tester.platformDispatcher.localesTestValue = const <Locale>[
          Locale('ru'),
        ];
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.platformDispatcher.clearLocaleTestValue);
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase(NativeDatabase.memory());
        final tokenStore = InMemoryTokenStore(
          accessToken: 'jwt-valid',
          refreshToken: 'refresh-valid',
          deviceFingerprint: 'fp-phase3',
        );
        var completed = false;
        final adapter = _FakeHttpClientAdapter((options, _) async {
          switch ((options.method, options.uri.path)) {
            case ('GET', '/api/v1/auth/me'):
              return _jsonResponse(200, <String, Object?>{
                'id': 'u-1',
                'email': 'anna@example.com',
                'display_name': 'Анна',
                'native_language': 'ru',
                'target_language': 'en',
                'current_level': 'B1',
                'elo_rating': 1425,
                'calibration_exercises_completed': 15,
                'hearts': 4,
                'last_heart_regen_at': '2026-05-01T10:00:00Z',
                'gems': completed ? 165 : 140,
                'total_xp': completed ? 255 : 240,
                'daily_xp_earned': completed ? 35 : 20,
                'daily_goal_xp': 50,
                'current_streak': 5,
                'longest_streak': 8,
                'last_activity_date': '2026-05-01',
                'streak_freezes': 0,
                'subscription_tier': 'free',
                'interests': const <Object?>['daily'],
              });
            case ('GET', '/api/v1/lessons/grammar'):
              return _jsonResponse(200, const <String, Object?>{
                'nodes': <Object?>[
                  <String, Object?>{
                    'id': 'n-1',
                    'code': 'present_simple',
                    'title': 'Present Simple',
                    'cefr_level': 'A1',
                    'mastery': 0.55,
                    'prerequisite_codes': <Object?>[],
                    'weak_prerequisite_codes': <Object?>[],
                  },
                  <String, Object?>{
                    'id': 'n-2',
                    'code': 'past_simple',
                    'title': 'Past Simple',
                    'cefr_level': 'A2',
                    'mastery': 0.80,
                    'prerequisite_codes': <Object?>['present_simple'],
                    'weak_prerequisite_codes': <Object?>['present_simple'],
                  },
                ],
                'edges': <Object?>[
                  <String, Object?>{
                    'prerequisite_code': 'present_simple',
                    'target_code': 'past_simple',
                  },
                ],
              });
            case ('POST', '/api/v1/economy/hearts/regen'):
              return _jsonResponse(200, const <String, Object?>{
                'hearts': 4,
                'hearts_restored': 0,
                'last_heart_regen_at': '2026-05-01T10:00:00Z',
                'next_heart_in_seconds': 3600,
              });
            case ('POST', '/api/v1/lessons/generate'):
              return _jsonResponse(201, const <String, Object?>{
                'id': 'lesson-p3',
                'user_id': 'u-1',
                'state': 'in_progress',
                'current_index': 0,
                'remaining_hearts': 4,
                'combo_streak': 0,
                'correct_count': 0,
                'has_used_silence_forgiveness': false,
                'freeze_expires_at': null,
                'accuracy_ratio': 0.0,
                'xp_earned': 0,
                'hearts_lost': 0,
                'exercises': <Object?>[
                  <String, Object?>{
                    'id': 'ex-1',
                    'exercise_type': 'multiple_choice',
                    'topic': 'basics',
                    'question': 'Choose translation',
                    'distractors': <Object?>['книга', 'окно'],
                    'difficulty_elo': 1380,
                    'cefr_level': 'B1',
                  },
                ],
                'started_at': '2026-05-01T10:05:00Z',
                'completed_at': null,
              });
            case ('GET', '/api/v1/lessons/lesson-p3'):
              return _jsonResponse(200, const <String, Object?>{
                'id': 'lesson-p3',
                'user_id': 'u-1',
                'state': 'in_progress',
                'current_index': 0,
                'remaining_hearts': 4,
                'combo_streak': 0,
                'correct_count': 0,
                'has_used_silence_forgiveness': false,
                'freeze_expires_at': null,
                'accuracy_ratio': 0.0,
                'xp_earned': 0,
                'hearts_lost': 0,
                'exercises': <Object?>[
                  <String, Object?>{
                    'id': 'ex-1',
                    'exercise_type': 'multiple_choice',
                    'topic': 'basics',
                    'question': 'Choose translation',
                    'distractors': <Object?>['книга', 'окно'],
                    'difficulty_elo': 1380,
                    'cefr_level': 'B1',
                  },
                ],
                'started_at': '2026-05-01T10:05:00Z',
                'completed_at': null,
              });
            case ('POST', '/api/v1/lessons/lesson-p3/answer'):
              return _jsonResponse(200, const <String, Object?>{
                'is_correct': true,
                'is_typo_accepted': false,
                'feedback': '',
                'xp_awarded': 15,
                'elo_delta': 6,
                'session': <String, Object?>{
                  'id': 'lesson-p3',
                  'user_id': 'u-1',
                  'state': 'feedback_good',
                  'current_index': 0,
                  'remaining_hearts': 4,
                  'combo_streak': 1,
                  'correct_count': 1,
                  'has_used_silence_forgiveness': false,
                  'freeze_expires_at': null,
                  'accuracy_ratio': 1.0,
                  'xp_earned': 15,
                  'hearts_lost': 0,
                  'exercises': <Object?>[
                    <String, Object?>{
                      'id': 'ex-1',
                      'exercise_type': 'multiple_choice',
                      'topic': 'basics',
                      'question': 'Choose translation',
                      'distractors': <Object?>['книга', 'окно'],
                      'difficulty_elo': 1380,
                      'cefr_level': 'B1',
                    },
                  ],
                  'started_at': '2026-05-01T10:05:00Z',
                  'completed_at': null,
                },
              });
            case ('POST', '/api/v1/lessons/lesson-p3/next'):
              completed = true;
              return _jsonResponse(200, const <String, Object?>{
                'id': 'lesson-p3',
                'user_id': 'u-1',
                'state': 'completed',
                'current_index': 1,
                'remaining_hearts': 4,
                'combo_streak': 1,
                'correct_count': 1,
                'has_used_silence_forgiveness': false,
                'freeze_expires_at': null,
                'accuracy_ratio': 1.0,
                'xp_earned': 15,
                'hearts_lost': 0,
                'exercises': <Object?>[
                  <String, Object?>{
                    'id': 'ex-1',
                    'exercise_type': 'multiple_choice',
                    'topic': 'basics',
                    'question': 'Choose translation',
                    'distractors': <Object?>['книга', 'окно'],
                    'difficulty_elo': 1380,
                    'cefr_level': 'B1',
                  },
                ],
                'started_at': '2026-05-01T10:05:00Z',
                'completed_at': '2026-05-01T10:06:00Z',
              });
            default:
              return _jsonResponse(404, const <String, Object?>{
                'error_code': 'ROUTE_NOT_FOUND',
              });
          }
        });

        final apiClient = ApiClient(
          baseUrl: 'https://api.yazykoved.ru',
          tokenStore: tokenStore,
          errorCatalogRegistry: catalog,
          httpClientAdapter: adapter,
          onForceLogout: () async {},
        );

        final deps = await AppDependencies.bootstrap(
          database: db,
          tokenStore: tokenStore,
          errorCatalogRegistry: catalog,
          apiClient: apiClient,
          speechSynthesizer: _FakeSpeechSynthesizer(),
          speechRecognizer: _FakeSpeechRecognizer(),
          startOutbox: false,
        );

        await tester.pumpWidget(YazykovedApp(dependencies: deps));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Начать урок'), findsOneWidget);
        _assertCleanFlatRenderedTree(tester);

        await tester.drag(find.byType(ListView), const Offset(0, -250));
        await tester.pump();
        expect(
          find.text('Сначала лучше освежить: Present Simple'),
          findsOneWidget,
        );
        _assertCleanFlatRenderedTree(tester);

        await tester.drag(find.byType(ListView), const Offset(0, 250));
        await tester.pump();
        await tester.tap(find.text('Начать урок'));
        await tester.pumpAndSettle();

        expect(find.text('Choose translation'), findsOneWidget);
        _assertCleanFlatRenderedTree(tester);

        await tester.tap(find.text('книга'));
        await tester.pump();
        await tester.tap(find.text('Проверить'));
        await tester.pumpAndSettle();

        expect(find.text('Верно!'), findsOneWidget);
        _assertCleanFlatRenderedTree(tester);

        await tester.tap(find.text('Дальше'));
        await tester.pumpAndSettle();

        expect(find.text('Урок завершён'), findsOneWidget);
        expect(find.text('+25'), findsOneWidget);
        _assertCleanFlatRenderedTree(tester);

        await tester.tap(find.text('Продолжить'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('165'), findsOneWidget);
        _assertCleanFlatRenderedTree(tester);

        for (final req in adapter.requests) {
          if (req.method == 'POST') {
            expect(
              UuidV7.isValid(
                req.headers[IdempotencyKeyInterceptor.headerName] as String,
              ),
              isTrue,
              reason: 'Missing UUIDv7 Idempotency-Key on ${req.uri.path}',
            );
          }
        }

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.runAsync(deps.dispose);
      },
    );

    test('offline grammar mastery update queues grammar_mastery_update in OutboxDispatcher and marks local mastery pending', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final tokenStore = InMemoryTokenStore(accessToken: 'jwt-1');
      final adapter = _FakeHttpClientAdapter(
        (options, _) => Future<ResponseBody>.error(
          DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          ),
        ),
      );
      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(client.dio.close);

      final outbox = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(client),
        initialOnline: false,
      );
      addTearDown(outbox.dispose);

      final local = LearnLocalDataSource(db);
      final repo = LearnRepositoryImpl(
        LearnRemoteDataSource(client),
        local,
        outboxDispatcher: outbox,
      );

      await db.customStatement(
        'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
        ['u-1', 'anna@example.com', 'Анна', 1750000000000, 1750000000000],
      );
      await local.saveGrammarGraph(
        'u-1',
        const GrammarGraphSnapshot(
          nodes: <GrammarNode>[
            GrammarNode(
              id: 'n-1',
              code: 'present_simple',
              title: 'Present Simple',
              cefrLevel: CefrLevel.a1,
              mastery: 0.4,
            ),
          ],
        ),
      );

      final result = await repo.updateGrammarMastery(
        topicCode: 'present_simple',
        mastery: 0.85,
        idempotencyKey: UuidV7().generate(),
      );
      expect(result.isOk, isTrue);
      expect(result.valueOrNull?.mastery, 0.85);

      final masteryRow = await db
          .customSelect(
            'SELECT mastery, sync_status FROM local_knowledge_mastery WHERE user_id = ? AND node_id = ?;',
            variables: [
              const Variable<String>('u-1'),
              const Variable<String>('n-1'),
            ],
          )
          .getSingle();
      expect(masteryRow.read<double>('mastery'), 0.85);
      expect(masteryRow.read<String>('sync_status'), 'pending');

      final outboxRow = await db
          .customSelect(
            'SELECT operation_type, http_method, endpoint_path FROM offline_mutation_outbox;',
          )
          .getSingle();
      expect(
        outboxRow.read<String>('operation_type'),
        'grammar_mastery_update',
      );
      expect(outboxRow.read<String>('http_method'), 'PUT');
      expect(
        outboxRow.read<String>('endpoint_path'),
        '/api/v1/lessons/grammar/present_simple',
      );
    });
  });

  group('Phase 3 challenger regression tests', () {
    test('LessonCubit preserves responseTimeSeconds across same-key retry and resets key on answer edit or changed speech capture', () async {
      final repo = _ProbeLessonRepository();
      var nowUtc = DateTime.utc(2026, 5, 1, 10);
      var clockMs = 1750000000000;
      final cubit = LessonCubit(
        repo,
        UuidV7(nowMsProvider: () => clockMs++),
        nowUtcProvider: () => nowUtc,
      );
      addTearDown(cubit.close);

      repo.configure(
        onLoad: (_) => Future<Result<LessonSessionSnapshot, AppFailure>>.value(
          Ok(_probeSession()),
        ),
        onSubmitAnswer: (_, _, _, _) =>
            Future<Result<LessonEvaluationSnapshot, AppFailure>>.value(
              Err(
                AppFailure.networkOffline(
                  clientAction: ClientAction.showBanner,
                ),
              ),
            ),
        onSubmitPron: (_, _, _, _) =>
            Future<Result<LessonEvaluationSnapshot, AppFailure>>.value(
              Err(
                AppFailure.networkOffline(
                  clientAction: ClientAction.showBanner,
                ),
              ),
            ),
      );

      await cubit.load('lesson-probe');
      nowUtc = nowUtc.add(const Duration(seconds: 2));
      cubit.updateAnswer('first answer');
      await cubit.submitTextAnswer();

      nowUtc = nowUtc.add(const Duration(seconds: 3));
      await cubit.submitTextAnswer();

      expect(repo.submitAnswerCalls.length, 2);
      expect(
        repo.submitAnswerCalls[0].idempotencyKey,
        repo.submitAnswerCalls[1].idempotencyKey,
      );
      expect(
        repo.submitAnswerCalls[0].responseTimeSeconds,
        repo.submitAnswerCalls[1].responseTimeSeconds,
      );

      cubit.updateAnswer('edited answer');
      await cubit.submitTextAnswer();
      expect(
        repo.submitAnswerCalls[2].idempotencyKey,
        isNot(repo.submitAnswerCalls[1].idempotencyKey),
      );

      repo.configure(
        onLoad: (_) => Future<Result<LessonSessionSnapshot, AppFailure>>.value(
          Ok(
            _probeSession(
              exercises: const <ExerciseDomainModel>[
                ExerciseDomainModel(
                  id: 'ex-speak',
                  type: ExerciseType.speaking,
                  question: 'Read aloud: Hello world',
                  correctAnswer: 'Hello world',
                  acceptableAnswers: <String>[],
                  expectedText: 'Hello world',
                  topic: 'basics',
                  level: CefrLevel.a1,
                  difficulty: 900,
                ),
              ],
            ),
          ),
        ),
      );
      await cubit.load('lesson-speaking');
      await cubit.submitPronunciationCapture(
        const SpeechCaptureResult(transcript: '', isSilentOrNoise: true),
      );
      await cubit.submitPronunciationCapture(
        const SpeechCaptureResult(
          transcript: 'Hello world',
          isSilentOrNoise: false,
        ),
      );

      expect(repo.submitPronCalls.length, 2);
      expect(
        repo.submitPronCalls[1].idempotencyKey,
        isNot(repo.submitPronCalls[0].idempotencyKey),
      );
    });

    testWidgets(
      'LearnCubit stale in-flight auto-regen does not overwrite refillHearts() or kill timer after load()',
      (WidgetTester tester) async {
        final learnRepo = _ProbeLearnRepository();
        final lessonRepo = _ProbeLessonRepository();
        var nowUtc = DateTime.utc(2026, 5, 1, 12);
        var clockMs = 1750000000000;

        final regenCompleter =
            Completer<Result<HeartRegenStatus, AppFailure>>();
        learnRepo.configure(
          onLoadDashboard: (_) =>
              Future<Result<LearnDashboardData, AppFailure>>.value(
                Ok(
                  LearnDashboardData(
                    user: _probeUser(hearts: 0),
                    grammar: const GrammarGraphSnapshot(),
                    nextHeartTargetUtc: nowUtc.add(const Duration(seconds: 1)),
                  ),
                ),
              ),
          onRefreshRegen: (_) => regenCompleter.future,
          onRefillShop: (_) =>
              Future<Result<EconomyBalanceSnapshot, AppFailure>>.value(
                const Ok(
                  EconomyBalanceSnapshot(
                    gems: 50,
                    totalXp: 100,
                    dailyXpEarned: 10,
                    dailyGoalXp: 50,
                    hearts: 5,
                    currentStreak: 5,
                    longestStreak: 5,
                    streakFreezes: 0,
                    subscriptionTier: SubscriptionTier.free,
                  ),
                ),
              ),
        );

        final cubit = LearnCubit(
          learnRepo,
          lessonRepo,
          UuidV7(nowMsProvider: () => clockMs++),
          nowUtcProvider: () => nowUtc,
        );
        await cubit.load();

        nowUtc = nowUtc.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));

        await cubit.refillHearts();
        expect((cubit.state as LearnReady).user.hearts, 5);

        regenCompleter.complete(
          const Ok(
            HeartRegenStatus(
              hearts: 1,
              heartsRestored: 1,
              nextHeartInSeconds: 14400,
            ),
          ),
        );
        await tester.pump();

        expect((cubit.state as LearnReady).user.hearts, 5);
        await cubit.close();
      },
    );

    testWidgets(
      'LessonCompletedView renders without overflow at 320x568 and 1.3x / 1.5x textScaleFactor',
      (WidgetTester tester) async {
        for (final scale in <double>[1.3, 1.5]) {
          tester.platformDispatcher
            ..localeTestValue = const Locale('ru')
            ..localesTestValue = const <Locale>[Locale('ru')]
            ..textScaleFactorTestValue = scale;
          tester.view
            ..physicalSize = const Size(320, 568)
            ..devicePixelRatio = 1.0;

          final learnRepo = _ProbeLearnRepository()
            ..onLoadDashboard = (_) =>
                Future<Result<LearnDashboardData, AppFailure>>.value(
                  Ok(
                    LearnDashboardData(
                      user: _probeUser(hearts: 4),
                      grammar: const GrammarGraphSnapshot(),
                    ),
                  ),
                );
          final lessonRepo = _ProbeLessonRepository()
            ..onLoad = (_) =>
                Future<Result<LessonSessionSnapshot, AppFailure>>.value(
                  Ok(
                    _probeSession(
                      status: LessonSessionStatus.completed,
                      currentIndex: 7,
                      correctCount: 6,
                    ),
                  ),
                );

          final db = AppDatabase(NativeDatabase.memory());
          final deps = await AppDependencies.bootstrap(
            database: db,
            tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
            errorCatalogRegistry: catalog,
            speechSynthesizer: _FakeSpeechSynthesizer(),
            speechRecognizer: _FakeSpeechRecognizer(),
            learnRepository: learnRepo,
            lessonRepository: lessonRepo,
            startOutbox: false,
          );

          await tester.pumpWidget(YazykovedApp(dependencies: deps));
          await tester.pumpAndSettle();

          unawaited(
            deps.appRouter.router.push(AppRoutes.lessonPath('lesson-probe')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          await tester.runAsync(deps.dispose);

          tester.platformDispatcher.clearLocaleTestValue();
          tester.platformDispatcher.clearLocalesTestValue();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      },
    );
  });
}

UserDomainModel _probeUser({int hearts = 3, int gems = 150}) =>
    UserDomainModel.createNew(
      id: 'user-1',
      email: 'anna@example.com',
      displayName: 'Анна',
      nativeLanguage: 'ru',
      targetLanguage: 'en',
      eloRating: 1180,
    ).copyWith(hearts: hearts, gems: gems, currentStreak: 5);

LessonSessionSnapshot _probeSession({
  LessonSessionStatus status = LessonSessionStatus.inProgress,
  int currentIndex = 0,
  int correctCount = 0,
  List<ExerciseDomainModel>? exercises,
}) => LessonSessionSnapshot(
  id: 'lesson-probe',
  userId: 'user-1',
  status: status,
  currentIndex: currentIndex,
  remainingHearts: 4,
  comboStreak: 3,
  correctCount: correctCount,
  hasUsedSilenceForgiveness: false,
  accuracyRatio: 0.86,
  xpEarned: 95,
  heartsLost: 1,
  exercises:
      exercises ??
      const <ExerciseDomainModel>[
        ExerciseDomainModel(
          id: 'ex-1',
          type: ExerciseType.translation,
          question: 'Translate the phrase',
          correctAnswer: 'answer',
          acceptableAnswers: <String>[],
          topic: 'basics',
          level: CefrLevel.a1,
          difficulty: 900,
        ),
      ],
  startedAtUtc: DateTime.utc(2026, 5, 1, 10),
  completedAtUtc: status == LessonSessionStatus.completed
      ? DateTime.utc(2026, 5, 1, 10, 5)
      : null,
);

final class _ProbeLearnRepository() implements LearnRepository {
  Future<Result<LearnDashboardData, AppFailure>> Function(String key)?
  onLoadDashboard;
  Future<Result<HeartRegenStatus, AppFailure>> Function(String key)?
  onRefreshRegen;
  Future<Result<EconomyBalanceSnapshot, AppFailure>> Function(String key)?
  onRefillShop;

  void configure({
    Future<Result<LearnDashboardData, AppFailure>> Function(String key)?
    onLoadDashboard,
    Future<Result<HeartRegenStatus, AppFailure>> Function(String key)?
    onRefreshRegen,
    Future<Result<EconomyBalanceSnapshot, AppFailure>> Function(String key)?
    onRefillShop,
  }) {
    if (onLoadDashboard != null) {
      this.onLoadDashboard = onLoadDashboard;
    }
    if (onRefreshRegen != null) {
      this.onRefreshRegen = onRefreshRegen;
    }
    if (onRefillShop != null) {
      this.onRefillShop = onRefillShop;
    }
  }

  @override
  Future<Result<LearnDashboardData, AppFailure>> loadDashboard({
    required String regenIdempotencyKey,
  }) => onLoadDashboard!(regenIdempotencyKey);

  @override
  Future<Result<HeartRegenStatus, AppFailure>> refreshHeartRegen({
    required String idempotencyKey,
  }) => onRefreshRegen!(idempotencyKey);

  @override
  Future<Result<EconomyBalanceSnapshot, AppFailure>> refillHeartsFromShop({
    required String idempotencyKey,
  }) => onRefillShop!(idempotencyKey);

  @override
  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery({
    required String topicCode,
    required double mastery,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

final class _ProbeLessonRepository() implements LessonRepository {
  final List<
    ({String userAnswer, double responseTimeSeconds, String idempotencyKey})
  >
  submitAnswerCalls = [];
  final List<
    ({int accuracyScore, bool? isSilentOrNoise, String idempotencyKey})
  >
  submitPronCalls = [];

  Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
  onLoad;
  Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
    String lessonId,
    String userAnswer,
    double responseTimeSeconds,
    String idempotencyKey,
  )?
  onSubmitAnswer;
  Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
    String lessonId,
    int accuracyScore,
    bool? isSilentOrNoise,
    String idempotencyKey,
  )?
  onSubmitPron;

  void configure({
    Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
    onLoad,
    Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
      String lessonId,
      String userAnswer,
      double responseTimeSeconds,
      String idempotencyKey,
    )?
    onSubmitAnswer,
    Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
      String lessonId,
      int accuracyScore,
      bool? isSilentOrNoise,
      String idempotencyKey,
    )?
    onSubmitPron,
  }) {
    if (onLoad != null) {
      this.onLoad = onLoad;
    }
    if (onSubmitAnswer != null) {
      this.onSubmitAnswer = onSubmitAnswer;
    }
    if (onSubmitPron != null) {
      this.onSubmitPron = onSubmitPron;
    }
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) => onLoad!(lessonId);

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  }) {
    submitAnswerCalls.add((
      userAnswer: userAnswer,
      responseTimeSeconds: responseTimeSeconds,
      idempotencyKey: idempotencyKey,
    ));
    return onSubmitAnswer!(
      lessonId,
      userAnswer,
      responseTimeSeconds,
      idempotencyKey,
    );
  }

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitPronunciation({
    required String lessonId,
    required int accuracyScore,
    List<String> mispronouncedPhonemes = const [],
    bool? isSilentOrNoise,
    String? transcript,
    required String idempotencyKey,
  }) {
    submitPronCalls.add((
      accuracyScore: accuracyScore,
      isSilentOrNoise: isSilentOrNoise,
      idempotencyKey: idempotencyKey,
    ));
    return onSubmitPron!(
      lessonId,
      accuracyScore,
      isSilentOrNoise,
      idempotencyKey,
    );
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) async =>
      const LessonCompletionContext();
}
