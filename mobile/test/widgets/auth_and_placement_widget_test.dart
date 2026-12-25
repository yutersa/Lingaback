import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/app.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';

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
  int stopCalls = 0;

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
  Future<void> stop() async {
    stopCalls += 1;
  }
}

final class _FakeSpeechRecognizer() implements SpeechRecognizer {
  bool available = false;
  int stopCalls = 0;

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
  Future<void> stop() async {
    stopCalls += 1;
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

Map<String, Object?> _userJson({
  String id = 'user-1',
  String email = 'anna@example.com',
  String displayName = 'Анна',
  List<String> interests = const ['daily'],
}) => <String, Object?>{
  'id': id,
  'email': email,
  'display_name': displayName,
  'native_language': 'ru',
  'target_language': 'en',
  'current_level': 'A1',
  'elo_rating': 1425,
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
  'interests': interests,
};

Map<String, Object?> _authSessionJson({
  String id = 'user-1',
  String email = 'anna@example.com',
  String displayName = 'Анна',
  List<String> interests = const ['daily'],
}) => <String, Object?>{
  'access_token': 'access-jwt-1',
  'refresh_token': 'refresh-jwt-1',
  'token_type': 'bearer',
  'expires_in_seconds': 3600,
  'user': _userJson(
    id: id,
    email: email,
    displayName: displayName,
    interests: interests,
  ),
};

Map<String, Object?> _exerciseJson({
  required String id,
  required String exerciseType,
  required String question,
  List<String> distractors = const [],
  List<String>? shuffledWords,
  String? sentence,
  String? expectedText,
}) => <String, Object?>{
  'id': id,
  'exercise_type': exerciseType,
  'topic': 'everyday_phrases',
  'question': question,
  'distractors': distractors,
  'shuffled_words': ?shuffledWords,
  'sentence': ?sentence,
  'expected_text': ?expectedText,
  'difficulty_elo': 1380,
  'cefr_level': 'B1',
};

Map<String, Object?> _placementJson({
  required int questionsCompleted,
  required int totalQuestions,
  required bool isFinished,
  String cefrLevel = 'B1',
  Map<String, Object?>? nextExercise,
}) => <String, Object?>{
  'id': 'placement-sess-1',
  'user_id': 'user-1',
  'questions_completed': questionsCompleted,
  'total_questions': totalQuestions,
  'current_estimated_elo': 1425,
  'current_target_difficulty': 1380,
  'estimated_cefr_level': cefrLevel,
  'is_finished': isFinished,
  'answers_history': questionsCompleted == 0
      ? const <Object?>[]
      : const <Object?>[
          <String, Object?>{
            'exercise_id': 'ex-prev',
            'is_correct': true,
            'response_time_seconds': 3.2,
            'estimated_elo_after': 1175,
          },
        ],
  'next_exercise': nextExercise,
  'started_at': '2026-05-01T10:00:00Z',
  'completed_at': isFinished ? '2026-05-01T10:05:00Z' : null,
};

final List<RegExp> _bannedJargonAndRawEloPatterns = <RegExp>[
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
  RegExp('current_estimated_elo', caseSensitive: false),
  RegExp('estimated_elo_after', caseSensitive: false),
  RegExp('difficulty_elo', caseSensitive: false),
  RegExp('current_target_difficulty', caseSensitive: false),
  RegExp(r'\b(?:1425|1380|1175)\b'),
];

void _assertFlatZeroJargonZeroEloScreen(WidgetTester tester) {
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

  for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
    final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedJargonAndRawEloPatterns) {
      expect(
        pattern.hasMatch(data),
        isFalse,
        reason: 'Found banned text ($pattern) in: $data',
      );
    }
  }
}

void _configureRussianLocaleAndCompactViewport(WidgetTester tester) {
  tester.platformDispatcher.localeTestValue = const Locale('ru');
  tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ru')];
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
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

  testWidgets(
    '/auth renders on mount, validates, shows inline and foreground queueRetry banners, and onboards to /placement',
    (WidgetTester tester) async {
      _configureRussianLocaleAndCompactViewport(tester);

      final adapters = <_FakeHttpClientAdapter>[];
      var loginMode = 'invalid_creds';
      var registerMode = 'email_exists';

      final deps = await _bootstrapWithAdapter(
        catalog: catalog,
        adapterOut: adapters,
        handler: (options, _) async {
          if (options.uri.path == '/api/v1/auth/login') {
            if (loginMode == 'invalid_creds') {
              return _jsonResponse(401, <String, Object?>{
                'error_code': 'AUTH_INVALID_CREDENTIALS',
                'message': 'Bad creds',
              });
            }
            if (loginMode == 'db_unavailable') {
              return _jsonResponse(503, <String, Object?>{
                'error_code': 'DATABASE_UNAVAILABLE',
                'message': 'DB down',
              });
            }
            return _jsonResponse(409, <String, Object?>{
              'error_code': 'IDEMPOTENCY_IN_FLIGHT',
              'message': 'In flight',
            });
          }
          if (options.uri.path == '/api/v1/auth/register') {
            if (registerMode == 'email_exists') {
              return _jsonResponse(409, <String, Object?>{
                'error_code': 'AUTH_EMAIL_ALREADY_EXISTS',
                'message': 'Exists',
              });
            }
            if (registerMode == 'in_flight') {
              return _jsonResponse(409, <String, Object?>{
                'error_code': 'IDEMPOTENCY_IN_FLIGHT',
                'message': 'In flight',
              });
            }
            return _jsonResponse(201, _authSessionJson());
          }
          return _jsonResponse(404, <String, Object?>{
            'error_code': 'ROUTE_NOT_FOUND',
          });
        },
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pumpAndSettle();

      expect(find.text('Вход и регистрация'), findsOneWidget);
      expect(
        tester
            .widget<PrimaryPillButton>(find.byType(PrimaryPillButton))
            .onPressed,
        isNull,
      );
      expect(adapters.first.requests, isEmpty);
      _assertFlatZeroJargonZeroEloScreen(tester);

      final textFieldsLogin = find.byType(TextField);
      await tester.enterText(textFieldsLogin.at(0), 'user@example.com');
      await tester.enterText(textFieldsLogin.at(1), 'password123');
      await tester.pump();
      await tester.ensureVisible(find.text('Войти'));
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();

      expect(
        find.text('Неверная электронная почта или пароль.'),
        findsOneWidget,
      );
      _assertFlatZeroJargonZeroEloScreen(tester);

      loginMode = 'db_unavailable';
      await tester.ensureVisible(find.text('Войти'));
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'База данных временно недоступна. Повторите запрос чуть позже.',
        ),
        findsOneWidget,
      );
      _assertFlatZeroJargonZeroEloScreen(tester);
      await tester.pump(const Duration(seconds: 4));

      await tester.ensureVisible(find.text('Регистрация'));
      await tester.tap(find.text('Регистрация'));
      await tester.pumpAndSettle();

      final chips = tester
          .widgetList<EditorialFilterChip>(find.byType(EditorialFilterChip))
          .toList();
      expect(chips.length, 5);
      for (final chip in chips) {
        expect(chip.selected, isFalse);
      }

      await tester.ensureVisible(find.text('Путешествия'));
      await tester.tap(find.text('Путешествия'));
      await tester.pump();

      final regFields = find.byType(TextField);
      await tester.enterText(regFields.at(0), 'Анна');
      await tester.enterText(regFields.at(1), 'anna@example.com');
      await tester.enterText(regFields.at(2), 'password123');
      await tester.pump();

      await tester.ensureVisible(find.text('Создать аккаунт'));
      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();

      expect(
        find.text('Аккаунт с такой электронной почтой уже существует.'),
        findsOneWidget,
      );

      registerMode = 'in_flight';
      await tester.ensureVisible(find.text('Создать аккаунт'));
      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Запрос уже обрабатывается сервером. Подождите несколько секунд.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 4));

      registerMode = 'ok';
      await tester.ensureVisible(find.text('Создать аккаунт'));
      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();

      expect(find.text('Аккаунт создан'), findsOneWidget);
      await tester.ensureVisible(find.text('Определить уровень'));
      await tester.tap(find.text('Определить уровень'));
      await tester.pumpAndSettle();

      expect(
        deps.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.placement,
      );
      expect(find.text('Тест на определение уровня'), findsOneWidget);
      _assertFlatZeroJargonZeroEloScreen(tester);

      await _disposeApp(tester, deps);
    },
  );

  testWidgets(
    '/placement renders exercise types cleanly at 800x600 with keyboard, completes CEFR flow, and handles PopScope exit when canPop is false',
    (WidgetTester tester) async {
      _configureRussianLocaleAndCompactViewport(tester);

      final synthesizer = _FakeSpeechSynthesizer();
      final recognizer = _FakeSpeechRecognizer()..available = false;
      var step = 0;

      final deps = await _bootstrapWithAdapter(
        catalog: catalog,
        synthesizer: synthesizer,
        recognizer: recognizer,
        handler: (options, _) async {
          if (options.uri.path == '/api/v1/placement/start') {
            return _jsonResponse(
              201,
              _placementJson(
                questionsCompleted: 0,
                totalQuestions: 5,
                isFinished: false,
                nextExercise: _exerciseJson(
                  id: 'ex-mc',
                  exerciseType: 'multiple_choice',
                  question: 'Choose translation for "book"',
                  distractors: const ['книга', 'стол', 'окно'],
                ),
              ),
            );
          }
          if (options.uri.path == '/api/v1/placement/placement-sess-1/answer') {
            step += 1;
            return switch (step) {
              1 => _jsonResponse(
                200,
                _placementJson(
                  questionsCompleted: 1,
                  totalQuestions: 5,
                  isFinished: false,
                  nextExercise: _exerciseJson(
                    id: 'ex-wo',
                    exerciseType: 'word_order',
                    question: 'Assemble the sentence',
                    shuffledWords: const ['I', 'read', 'books'],
                  ),
                ),
              ),
              2 => _jsonResponse(
                200,
                _placementJson(
                  questionsCompleted: 2,
                  totalQuestions: 5,
                  isFinished: false,
                  nextExercise: _exerciseJson(
                    id: 'ex-fb',
                    exerciseType: 'fill_blank',
                    question: 'She ___ to school every day',
                    distractors: const ['goes', 'go'],
                  ),
                ),
              ),
              3 => _jsonResponse(
                200,
                _placementJson(
                  questionsCompleted: 3,
                  totalQuestions: 5,
                  isFinished: false,
                  nextExercise: _exerciseJson(
                    id: 'ex-ls',
                    exerciseType: 'listening',
                    question: 'Type what you hear',
                    expectedText: 'Good morning',
                  ),
                ),
              ),
              4 => _jsonResponse(
                200,
                _placementJson(
                  questionsCompleted: 4,
                  totalQuestions: 5,
                  isFinished: false,
                  nextExercise: _exerciseJson(
                    id: 'ex-sp',
                    exerciseType: 'speaking',
                    question: 'Say: Hello world',
                  ),
                ),
              ),
              _ => _jsonResponse(
                200,
                _placementJson(
                  questionsCompleted: 5,
                  totalQuestions: 5,
                  isFinished: true,
                ),
              ),
            };
          }
          return _jsonResponse(404, <String, Object?>{
            'error_code': 'ROUTE_NOT_FOUND',
          });
        },
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pumpAndSettle();

      deps.authSessionNotifier.markAuthenticated(openPlacement: true);
      await tester.pumpAndSettle();

      expect(
        deps.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.placement,
      );
      expect(find.text('Тест на определение уровня'), findsOneWidget);
      expect(deps.appRouter.router.canPop(), isFalse);
      _assertFlatZeroJargonZeroEloScreen(tester);

      await tester.tap(find.text('Начать тест'));
      await tester.pumpAndSettle();

      expect(find.text('ВОПРОС 1 ИЗ 5'), findsOneWidget);
      await tester.tap(find.text('книга'));
      await tester.pump();
      await tester.tap(find.text('Ответить'));
      await tester.pumpAndSettle();

      expect(find.text('ВОПРОС 2 ИЗ 5'), findsOneWidget);
      await tester.tap(find.text('I'));
      await tester.tap(find.text('read'));
      await tester.pump();
      await tester.tap(find.text('Ответить'));
      await tester.pumpAndSettle();

      expect(find.text('ВОПРОС 3 ИЗ 5'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('goes'));
      await tester.pump();
      expect(find.byType(FillBlankPromptText), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FillBlankPromptText),
          matching: find.text('goes'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Ответить'));
      await tester.pumpAndSettle();

      expect(find.text('ВОПРОС 4 ИЗ 5'), findsOneWidget);
      expect(synthesizer.spokenTexts, contains('Good morning'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Good morning');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Ответить'));
      await tester.pumpAndSettle();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(find.text('ВОПРОС 5 ИЗ 5'), findsOneWidget);
      await tester.tap(find.text('Нажмите и произнесите'));
      await tester.pumpAndSettle();
      expect(
        find.text('Микрофон недоступен — введите ответ текстом'),
        findsOneWidget,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Выйти из теста?'), findsOneWidget);
      await tester.tap(find.text('Остаться'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Hello world');
      await tester.pump();
      await tester.tap(find.text('Ответить'));
      await tester.pumpAndSettle();

      expect(find.text('B1 · Уверенный базовый'), findsOneWidget);
      expect(find.text('Отвечено на 5 из 5'), findsOneWidget);
      _assertFlatZeroJargonZeroEloScreen(tester);

      await tester.tap(find.text('Перейти к обучению'));
      await tester.pumpAndSettle();

      expect(
        deps.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.learn,
      );

      await _disposeApp(tester, deps);
    },
  );

  testWidgets(
    '/placement X exit confirmation when canPop is false navigates safely to /learn',
    (WidgetTester tester) async {
      _configureRussianLocaleAndCompactViewport(tester);

      final deps = await _bootstrapWithAdapter(
        catalog: catalog,
        handler: (options, _) async {
          if (options.uri.path == '/api/v1/placement/start') {
            return _jsonResponse(
              201,
              _placementJson(
                questionsCompleted: 0,
                totalQuestions: 15,
                isFinished: false,
                nextExercise: _exerciseJson(
                  id: 'ex-1',
                  exerciseType: 'translation',
                  question: 'Translate: Hello',
                ),
              ),
            );
          }
          return _jsonResponse(404, <String, Object?>{
            'error_code': 'ROUTE_NOT_FOUND',
          });
        },
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pumpAndSettle();

      deps.authSessionNotifier.markAuthenticated(openPlacement: true);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Начать тест'));
      await tester.pumpAndSettle();

      expect(deps.appRouter.router.canPop(), isFalse);
      await tester.tap(find.byTooltip('Выйти из теста'));
      await tester.pumpAndSettle();

      expect(find.text('Выйти из теста?'), findsOneWidget);
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();

      expect(
        deps.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.learn,
      );
      _assertFlatZeroJargonZeroEloScreen(tester);

      await _disposeApp(tester, deps);
    },
  );

  testWidgets(
    'AUTH_REFRESH_REUSE_DETECTED during /placement wipes data, redirects to /auth, and shows visible ErrorBannerHost banner',
    (WidgetTester tester) async {
      _configureRussianLocaleAndCompactViewport(tester);

      final tokenStore = InMemoryTokenStore(
        deviceFingerprint: 'fp-widget-reuse',
      );
      var refreshCalls = 0;

      final deps = await _bootstrapWithAdapter(
        catalog: catalog,
        tokenStore: tokenStore,
        handler: (options, _) async {
          if (options.uri.path == '/api/v1/placement/start') {
            return _jsonResponse(
              201,
              _placementJson(
                questionsCompleted: 0,
                totalQuestions: 15,
                isFinished: false,
                nextExercise: _exerciseJson(
                  id: 'ex-1',
                  exerciseType: 'multiple_choice',
                  question: 'Choose translation',
                  distractors: const ['один', 'два'],
                ),
              ),
            );
          }
          if (options.uri.path == '/api/v1/placement/placement-sess-1/answer') {
            return _jsonResponse(401, <String, Object?>{
              'error_code': 'AUTH_TOKEN_EXPIRED',
              'message': 'Expired',
            });
          }
          if (options.uri.path == '/api/v1/auth/refresh') {
            refreshCalls += 1;
            return _jsonResponse(401, <String, Object?>{
              'error_code': 'AUTH_REFRESH_REUSE_DETECTED',
              'message': 'Reuse detected',
              'trace_id': 'trace-widget-reuse',
            });
          }
          return _jsonResponse(404, <String, Object?>{
            'error_code': 'ROUTE_NOT_FOUND',
          });
        },
      );

      await deps.database.customStatement(
        'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
        ['user-1', 'u@example.com', 'Анна', 1700000000000, 1700000000000],
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pumpAndSettle();

      deps.authSessionNotifier.markAuthenticated(openPlacement: true);
      await tester.pumpAndSettle();

      await tokenStore.saveTokens(
        accessToken: 'expired-jwt',
        refreshToken: 'replayed-refresh-token-1234',
      );

      await tester.tap(find.text('Начать тест'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('один'));
      await tester.pump();
      await tester.tap(find.text('Ответить'));
      await tester.pumpAndSettle();

      expect(refreshCalls, 1);
      expect(deps.authSessionNotifier.isAuthenticated, isFalse);
      expect(
        deps.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.auth,
      );
      expect(find.text('Вход и регистрация'), findsOneWidget);
      expect(
        find.text(
          'Обнаружено повторное использование токена. Все сессии устройства закрыты.',
        ),
        findsOneWidget,
      );
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);
      final userRows = await deps.database
          .customSelect('SELECT COUNT(*) AS cnt FROM local_user_profile;')
          .getSingle();
      expect(userRows.read<int>('cnt'), 0);
      _assertFlatZeroJargonZeroEloScreen(tester);

      await tester.pump(const Duration(seconds: 4));
      await _disposeApp(tester, deps);
    },
  );

  testWidgets(
    'placement listening shows dual TTS buttons, cant-listen opens 3s delayed confirm dialog, and confirm calls skip-type',
    (WidgetTester tester) async {
      _configureRussianLocaleAndCompactViewport(tester);
      final skippedTypes = <String>[];
      final tokenStore = InMemoryTokenStore(
        deviceFingerprint: 'fp-widget-skip',
      );
      final deps = await _bootstrapWithAdapter(
        catalog: catalog,
        tokenStore: tokenStore,
        handler: (options, _) async {
          final path = options.uri.path;
          if (path == '/api/v1/placement/start') {
            return _jsonResponse(
              201,
              _placementJson(
                questionsCompleted: 0,
                totalQuestions: 15,
                isFinished: false,
                nextExercise: _exerciseJson(
                  id: 'ex-listen-1',
                  exerciseType: 'listening',
                  question: 'Type the sentence you hear',
                  expectedText: 'Good morning',
                ),
              ),
            );
          }
          if (path == '/api/v1/placement/placement-sess-1/skip-type') {
            final body = options.data;
            if (body is Map<Object?, Object?>) {
              final rawType = body['exercise_type'];
              if (rawType is String) {
                skippedTypes.add(rawType);
              }
            }
            return _jsonResponse(
              200,
              _placementJson(
                questionsCompleted: 0,
                totalQuestions: 15,
                isFinished: false,
                nextExercise: _exerciseJson(
                  id: 'ex-trans-1',
                  exerciseType: 'translation',
                  question: 'Translate: Привет',
                ),
              ),
            );
          }
          return _jsonResponse(404, const <String, Object?>{
            'error_code': 'ROUTE_NOT_FOUND',
          });
        },
      );

      await deps.database.customStatement(
        'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
        ['user-1', 'u@example.com', 'Анна', 1700000000000, 1700000000000],
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pumpAndSettle();

      deps.authSessionNotifier.markAuthenticated(openPlacement: true);
      await tester.pumpAndSettle();

      await tokenStore.saveTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
      );

      await tester.tap(find.text('Начать тест'));
      await tester.pumpAndSettle();

      expect(find.text('Android TTS'), findsOneWidget);
      expect(find.text('Piper VITS'), findsOneWidget);
      expect(find.text('Не могу сейчас слушать'), findsOneWidget);

      await tester.tap(find.text('Не могу сейчас слушать'));
      await tester.pumpAndSettle();

      expect(find.text('Лучше пройти тест целиком'), findsOneWidget);
      expect(find.text('Заменить (3 с)'), findsOneWidget);

      await tester.tap(find.text('Заменить (3 с)'));
      await tester.pump();
      expect(skippedTypes, isEmpty);

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Заменить задания'), findsOneWidget);

      await tester.tap(find.text('Заменить задания'));
      await tester.pumpAndSettle();

      expect(skippedTypes, ['listening']);
      expect(find.text('Translate: Привет'), findsOneWidget);

      await _disposeApp(tester, deps);
    },
  );
}
