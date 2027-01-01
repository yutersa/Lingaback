import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_local_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_remote_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_repository_impl.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/sync/data/connectivity_monitor.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_local_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_remote_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_repository_impl.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

final class _FakeHttpAdapter(final _AdapterHandler _handler)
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

final class _FakeConnectivityMonitor({bool initialOnline = true})
    implements ConnectivityMonitor {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online = initialOnline;

  @override
  Future<bool> checkOnline() async => _online;

  @override
  Stream<bool> get onOnlineChanged => _controller.stream;

  void emitOnline(bool value) {
    _online = value;
    if (!_controller.isClosed) {
      _controller.add(value);
    }
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

final class _FakeBannerSyncRepository() implements SyncRepository {
  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();
  SyncStatusSnapshot _current = const SyncStatusSnapshot(
    status: SyncActivityStatus.idle,
  );

  void emitStatus(SyncStatusSnapshot next) {
    _current = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  @override
  SyncStatusSnapshot get currentStatus => _current;

  @override
  Future<void> dispose() => _controller.close();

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

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

OfflineSyncPackWire _buildSampleOfflinePack({
  required DateTime generatedAtUtc,
}) => OfflineSyncPackWire(
  generatedAtUtc: generatedAtUtc,
  exercises: const <OfflineExerciseWire>[
    OfflineExerciseWire(
      exercise: ExerciseDomainModel(
        id: 'ex-mc-1',
        type: ExerciseType.multipleChoice,
        question: 'Choose the translation of "library"',
        correctAnswer: 'библиотека',
        acceptableAnswers: <String>[],
        options: <String>['библиотека', 'вокзал', 'площадь'],
        explanation: 'Library translates to библиотека.',
        topic: 'daily',
        level: CefrLevel.a2,
        difficulty: 1000,
      ),
      correctAnswer: 'библиотека',
      acceptableAnswers: <String>[],
    ),
    OfflineExerciseWire(
      exercise: ExerciseDomainModel(
        id: 'ex-tr-2',
        type: ExerciseType.translation,
        question: 'Translate: Доброе утро',
        correctAnswer: 'Good morning',
        acceptableAnswers: <String>['A good morning'],
        explanation: 'Standard morning greeting.',
        topic: 'daily',
        level: CefrLevel.a2,
        difficulty: 1010,
      ),
      correctAnswer: 'Good morning',
      acceptableAnswers: <String>['A good morning'],
    ),
    OfflineExerciseWire(
      exercise: ExerciseDomainModel(
        id: 'ex-fb-3',
        type: ExerciseType.fillBlank,
        question: 'She ___ to school every day.',
        correctAnswer: 'walks',
        acceptableAnswers: <String>[],
        options: <String>['walks', 'walk', 'walking'],
        explanation: 'Third-person singular takes -s.',
        topic: 'present_simple',
        level: CefrLevel.a2,
        difficulty: 1020,
      ),
      correctAnswer: 'walks',
      acceptableAnswers: <String>[],
    ),
    OfflineExerciseWire(
      exercise: ExerciseDomainModel(
        id: 'ex-mp-4',
        type: ExerciseType.matchingPairs,
        question: 'Match the pairs',
        correctAnswer: 'cat:кошка,dog:собака',
        acceptableAnswers: <String>[],
        pairs: <String, String>{'cat': 'кошка', 'dog': 'собака'},
        topic: 'past_simple',
        level: CefrLevel.a2,
        difficulty: 1030,
      ),
      correctAnswer: 'cat:кошка,dog:собака',
      acceptableAnswers: <String>[],
    ),
  ],
  readingPassages: const <OfflineReadingPackWire>[
    OfflineReadingPackWire(
      passage: ReadingPassage(
        id: 'passage-off-1',
        title: 'City Parks',
        subtitle: 'Urban green spaces',
        paragraphs: <ReadingParagraph>[
          ReadingParagraph(
            id: 'p1',
            text: 'City parks provide calm spaces for walking and reading.',
          ),
        ],
        wordCount: 120,
        estimatedMinutes: 3,
        primaryInterest: 'daily',
        interestCodes: <String>['daily'],
        cefrLevel: CefrLevel.b1,
        difficultyElo: 1200,
        groups: <ReadingQuestionGroup>[
          ReadingQuestionGroup(
            id: 'grp-1',
            sortOrder: 0,
            questionType: 'multiple_choice',
            selectionMode: 'single',
            instruction: 'Choose the best answer.',
            hasWordBank: false,
            options: <String>['Calm spaces', 'Busy highways'],
            questions: <ReadingQuestion>[
              ReadingQuestion(
                id: 'q-1',
                questionNumber: 1,
                text: 'What do city parks provide?',
                options: <String>['Calm spaces', 'Busy highways'],
                cefrLevel: CefrLevel.b1,
                difficultyElo: 1200,
              ),
            ],
          ),
        ],
      ),
      answerKeys: <String, List<String>>{
        'q-1': <String>['Calm spaces'],
      },
      explanations: <String, String?>{
        'q-1': 'The paragraph explicitly mentions calm spaces.',
      },
    ),
  ],
);

Future<void> _seedUserProfile(
  AppDatabase db, {
  String userId = 'user-off-1',
  int eloRating = 1020,
  int hearts = 5,
  int totalXp = 100,
  int gems = 40,
  int nowMs = 1750000000000,
}) => db.customStatement(
  '''
  INSERT INTO local_user_profile (
    user_id,
    email,
    display_name,
    native_language,
    target_language,
    current_level,
    elo_rating,
    calibration_exercises_completed,
    hearts,
    last_heart_regen_at_ms,
    gems,
    total_xp,
    daily_xp_earned,
    daily_goal_xp,
    current_streak,
    longest_streak,
    streak_freezes,
    subscription_tier,
    interests_json,
    updated_at_ms
  ) VALUES (?, ?, ?, 'ru', 'en', 'A2', ?, 10, ?, ?, ?, ?, 0, 50, 3, 5, 0, 'free', '["daily"]', ?);
  ''',
  [
    userId,
    'off@example.com',
    'Анна',
    eloRating,
    hearts,
    nowMs,
    gems,
    totalXp,
    nowMs,
  ],
);

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('Offline pack storage, stats, and banner', () {
    test('SyncLocalDataSource.saveOfflinePack stores exercises + reading keys, preserves drafts, and counts stats', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final nowUtc = DateTime.utc(2026, 6, 1, 10);
      final syncLocal = SyncLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      );

      final fkRows = await db.customSelect('PRAGMA foreign_keys;').get();
      expect(fkRows.single.data.values.first, 1);

      final pack = _buildSampleOfflinePack(generatedAtUtc: nowUtc);
      await syncLocal.saveOfflinePack(pack);

      final stats = await syncLocal.countOfflinePackStats();
      expect(stats.cachedExerciseCount, 4);
      expect(stats.cachedPassageCount, 1);

      await db.customStatement('''
          UPDATE cached_reading_passages
          SET local_status = 'in_progress',
              local_answers_json = '{"q-1":["Calm spaces"]}',
              local_elapsed_seconds = 75
          WHERE id = 'passage-off-1';
          ''');

      await syncLocal.saveOfflinePack(pack);

      final passageRow = await db
          .customSelect(
            'SELECT local_status, local_answers_json, local_elapsed_seconds FROM cached_reading_passages WHERE id = ?;',
            variables: [const Variable<String>('passage-off-1')],
          )
          .getSingle();
      expect(passageRow.read<String>('local_status'), 'in_progress');
      expect(
        passageRow.read<String>('local_answers_json'),
        '{"q-1":["Calm spaces"]}',
      );
      expect(passageRow.read<int>('local_elapsed_seconds'), 75);

      final qRow = await db
          .customSelect(
            'SELECT answer_key_json, explanation FROM cached_reading_questions WHERE id = ?;',
            variables: [const Variable<String>('q-1')],
          )
          .getSingle();
      expect(qRow.read<String>('answer_key_json'), '["Calm spaces"]');
      expect(
        qRow.readNullable<String>('explanation'),
        'The paragraph explicitly mentions calm spaces.',
      );
    });

    test('SyncRepositoryImpl.downloadOfflinePack persists pack and updates snapshot counts', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final nowUtc = DateTime.utc(2026, 6, 1, 10);
      await _seedUserProfile(db, nowMs: nowUtc.millisecondsSinceEpoch);

      final adapter = _FakeHttpAdapter((options, _) async {
        if (options.path == '/api/v1/sync/offline-pack') {
          return _jsonResponse(200, <String, Object?>{
            'generated_at': nowUtc.toIso8601String(),
            'exercises': <Object?>[
              <String, Object?>{
                'id': 'pack-ex-1',
                'exercise_type': 'multiple_choice',
                'topic': 'daily',
                'question': 'Choose translation',
                'correct_answer': 'книга',
                'acceptable_answers': const <Object?>[],
                'distractors': const <Object?>['книга', 'стол'],
                'difficulty_elo': 1000,
                'cefr_level': 'A1',
              },
              <String, Object?>{
                'id': 'pack-ex-2',
                'exercise_type': 'translation',
                'topic': 'daily',
                'question': 'Translate: Привет',
                'correct_answer': 'Hello',
                'acceptable_answers': const <Object?>['Hi'],
                'distractors': const <Object?>[],
                'difficulty_elo': 1010,
                'cefr_level': 'A1',
              },
            ],
            'reading_passages': <Object?>[
              <String, Object?>{
                'passage': <String, Object?>{
                  'id': 'pack-p-1',
                  'title': 'Morning Tea',
                  'subtitle': 'Daily habits',
                  'paragraphs': const <Object?>[
                    <String, Object?>{'id': 'p1', 'text': 'Tea is popular.'},
                  ],
                  'word_count': 45,
                  'estimated_minutes': 2,
                  'primary_interest': 'daily',
                  'interest_codes': const <Object?>['daily'],
                  'cefr_level': 'A2',
                  'difficulty_elo': 1050,
                  'groups': const <Object?>[
                    <String, Object?>{
                      'id': 'pack-g-1',
                      'sort_order': 0,
                      'question_type': 'multiple_choice',
                      'selection_mode': 'single',
                      'instruction': 'Answer',
                      'has_word_bank': false,
                      'options': <Object?>['Tea', 'Coffee'],
                      'questions': <Object?>[
                        <String, Object?>{
                          'id': 'pack-q-1',
                          'question_number': 1,
                          'text': 'What is popular?',
                          'options': <Object?>['Tea', 'Coffee'],
                          'cefr_level': 'A2',
                          'difficulty_elo': 1050,
                        },
                      ],
                    },
                  ],
                },
                'answer_keys': const <String, Object?>{
                  'pack-q-1': <Object?>['Tea'],
                },
                'explanations': const <String, Object?>{
                  'pack-q-1': 'Text says tea is popular.',
                },
              },
            ],
          });
        }
        return _jsonResponse(404, const <String, Object?>{});
      });

      final tokenStore = InMemoryTokenStore(
        accessToken: 'jwt-1',
        deviceFingerprint: 'dev-offline-pack-1',
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(apiClient.dio.close);

      final connectivity = _FakeConnectivityMonitor();
      addTearDown(connectivity.dispose);
      final outbox = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
      );
      addTearDown(outbox.dispose);

      final syncRepo = SyncRepositoryImpl(
        remoteDataSource: SyncRemoteDataSource(apiClient),
        localDataSource: SyncLocalDataSource(
          db,
          nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        ),
        outboxDispatcher: outbox,
        connectivityMonitor: connectivity,
        tokenStore: tokenStore,
      );
      addTearDown(syncRepo.dispose);

      await syncRepo.start();
      final downloadResult = await syncRepo.downloadOfflinePack();
      final stats = switch (downloadResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected Ok, got $failure'),
      };
      expect(stats.cachedExerciseCount, 2);
      expect(stats.cachedPassageCount, 1);
      expect(syncRepo.currentStatus.cachedExerciseCount, 2);
      expect(syncRepo.currentStatus.cachedPassageCount, 1);

      await syncRepo.setOnline(false);
      expect(syncRepo.currentStatus.isOffline, isTrue);
      expect(syncRepo.currentStatus.cachedExerciseCount, 2);
      expect(syncRepo.currentStatus.cachedPassageCount, 1);
    });

    test('SyncRepositoryImpl.downloadOfflinePack avoids permanent offline latch on transient timeout', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final nowUtc = DateTime.utc(2026, 6, 1, 10);
      await _seedUserProfile(db, nowMs: nowUtc.millisecondsSinceEpoch);

      var attempt = 0;
      final adapter = _FakeHttpAdapter((options, _) async {
        if (options.path == '/api/v1/sync/offline-pack') {
          attempt += 1;
          if (attempt == 1) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.receiveTimeout,
            );
          }
          return _jsonResponse(200, <String, Object?>{
            'generated_at': nowUtc.toIso8601String(),
            'exercises': <Object?>[
              <String, Object?>{
                'id': 'pack-retry-ex-1',
                'exercise_type': 'multiple_choice',
                'topic': 'daily',
                'question': 'Choose translation',
                'correct_answer': 'книга',
                'acceptable_answers': const <Object?>[],
                'distractors': const <Object?>['книга', 'стол'],
                'difficulty_elo': 1000,
                'cefr_level': 'A1',
              },
            ],
            'reading_passages': const <Object?>[],
          });
        }
        return _jsonResponse(404, const <String, Object?>{});
      });

      final tokenStore = InMemoryTokenStore(
        accessToken: 'jwt-1',
        deviceFingerprint: 'dev-offline-pack-retry',
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(apiClient.dio.close);

      final connectivity = _FakeConnectivityMonitor();
      addTearDown(connectivity.dispose);
      final outbox = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
      );
      addTearDown(outbox.dispose);

      final syncRepo = SyncRepositoryImpl(
        remoteDataSource: SyncRemoteDataSource(apiClient),
        localDataSource: SyncLocalDataSource(
          db,
          nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        ),
        outboxDispatcher: outbox,
        connectivityMonitor: connectivity,
        tokenStore: tokenStore,
      );
      addTearDown(syncRepo.dispose);

      await syncRepo.start();
      final first = await syncRepo.downloadOfflinePack();
      expect(first, isA<Err<OfflinePackStats, AppFailure>>());
      expect(syncRepo.currentStatus.isOffline, isFalse);

      final second = await syncRepo.downloadOfflinePack();
      final stats = switch (second) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected retry Ok, got $failure'),
      };
      expect(stats.cachedExerciseCount, 1);
      expect(attempt, 2);
    });

    testWidgets(
      'SyncStatusBanner displays offline pack counts when offline with cached pack',
      (WidgetTester tester) async {
        final fakeSync = _FakeBannerSyncRepository();
        addTearDown(fakeSync.dispose);
        final cubit = SyncCubit(fakeSync);
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<SyncCubit>.value(
            value: cubit,
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.dark,
              home: const Scaffold(body: SyncStatusBanner()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        fakeSync.emitStatus(
          const SyncStatusSnapshot(
            status: SyncActivityStatus.offline,
            cachedExerciseCount: 2,
            cachedPassageCount: 1,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Без сети · доступно 2 заданий и 1 текстов'),
          findsOneWidget,
        );
      },
    );
  });

  group('True offline lesson engine', () {
    test('falls back on network error, grades exact/typo/strict-MCQ/wrong answers locally, completes lesson, and enqueues offline_lesson_submissions', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var nowUtc = DateTime.utc(2026, 6, 1, 12);
      var uuidClockMs = 1750000000000;
      final uuidV7 = UuidV7(nowMsProvider: () => uuidClockMs++);

      await _seedUserProfile(db, nowMs: nowUtc.millisecondsSinceEpoch);

      final syncLocal = SyncLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      );
      await syncLocal.saveOfflinePack(
        _buildSampleOfflinePack(generatedAtUtc: nowUtc),
      );

      final offlineAdapter = _FakeHttpAdapter(
        (options, _) => Future<ResponseBody>.error(
          DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          ),
        ),
      );
      final tokenStore = InMemoryTokenStore(
        accessToken: 'jwt-1',
        deviceFingerprint: 'device-offline-lesson-01',
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: offlineAdapter,
        onForceLogout: () async {},
      );
      addTearDown(apiClient.dio.close);

      final lessonLocal = LessonLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        uuidV7: uuidV7,
      );
      final repo = LessonRepositoryImpl(
        LessonRemoteDataSource(apiClient),
        lessonLocal,
        tokenStore: tokenStore,
        uuidV7: uuidV7,
        nowUtcProvider: () => nowUtc,
      );

      final genResult = await repo.generateLesson(
        idempotencyKey: uuidV7.generate(),
      );
      final session = switch (genResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected offline lesson, got $failure'),
      };

      expect(session.isOffline, isTrue);
      expect(session.status, LessonSessionStatus.inProgress);
      expect(session.exercises.length, 4);

      final loaded = await repo.loadLesson(session.id);
      expect(loaded.isOk, isTrue);
      expect(loaded.valueOrNull?.isOffline, isTrue);
      expect(loaded.valueOrNull?.exercises.length, 4);

      LessonSessionSnapshot currentSession = session;
      var sawTypoAccepted = false;
      var sawStrictMcqRejected = false;
      var sawExactAccepted = false;

      for (var i = 0; i < session.exercises.length; i++) {
        final exercise = currentSession.currentExercise;
        expect(exercise, isNotNull);
        nowUtc = nowUtc.add(const Duration(seconds: 4));

        final String answer;
        switch (exercise!.id) {
          case 'ex-mc-1':
            answer = 'библиотеко';
          case 'ex-tr-2':
            answer = 'Good mornnig';
          case 'ex-fb-3':
            answer = 'walks';
          case 'ex-mp-4':
            answer = 'dog:собака,cat:кошка';
          default:
            answer = exercise.correctAnswer;
        }

        final evalResult = await repo.submitAnswer(
          lessonId: session.id,
          userAnswer: answer,
          responseTimeSeconds: 4.0,
          idempotencyKey: uuidV7.generate(),
        );
        final eval = switch (evalResult) {
          Ok(:final value) => value,
          Err(:final failure) => fail('Expected evaluation, got $failure'),
        };

        switch (exercise.id) {
          case 'ex-mc-1':
            expect(eval.isCorrect, isFalse);
            expect(eval.isTypoAccepted, isFalse);
            expect(eval.session.remainingHearts, 4);
            expect(eval.messageKey, 'lesson.feedback.incorrect');
            sawStrictMcqRejected = true;
          case 'ex-tr-2':
            expect(eval.isCorrect, isTrue);
            expect(eval.isTypoAccepted, isTrue);
            expect(eval.messageKey, 'lesson.feedback.correct_typo');
            expect(eval.xpAwarded, greaterThan(0));
            sawTypoAccepted = true;
          case 'ex-fb-3':
          case 'ex-mp-4':
            expect(eval.isCorrect, isTrue);
            expect(eval.isTypoAccepted, isFalse);
            expect(eval.xpAwarded, greaterThan(0));
            sawExactAccepted = true;
        }

        final nextResult = await repo.advanceNext(
          lessonId: session.id,
          idempotencyKey: uuidV7.generate(),
        );
        currentSession = switch (nextResult) {
          Ok(:final value) => value,
          Err(:final failure) => fail('Expected advanceNext Ok, got $failure'),
        };
      }

      expect(sawStrictMcqRejected, isTrue);
      expect(sawTypoAccepted, isTrue);
      expect(sawExactAccepted, isTrue);

      expect(currentSession.status, LessonSessionStatus.completed);
      expect(currentSession.isOffline, isTrue);
      expect(currentSession.correctCount, 3);
      expect(currentSession.remainingHearts, 4);
      expect(currentSession.xpEarned, greaterThan(25));

      final profileAfter = await lessonLocal.loadLocalUserProfile();
      expect(profileAfter, isNotNull);
      expect(profileAfter!.hearts, 4);
      expect(profileAfter.totalXp, 100 + currentSession.xpEarned);
      expect(profileAfter.gems, 40);

      final outboxRows = await db.customSelect('''
          SELECT operation_type, http_method, endpoint_path, payload_json, status
          FROM offline_mutation_outbox;
          ''').get();
      expect(outboxRows.length, 1);
      final outbox = outboxRows.single;
      expect(outbox.read<String>('operation_type'), 'crdt_sync');
      expect(outbox.read<String>('http_method'), 'POST');
      expect(outbox.read<String>('endpoint_path'), '/api/v1/sync/crdt');
      expect(outbox.read<String>('status'), 'pending');

      final decoded = jsonDecode(
        outbox.read<String>('payload_json'),
      ) as Map<String, Object?>;
      expect(decoded['device_id'], 'device-offline-lesson-01');
      expect(decoded['xp_g_counter'], isEmpty);
      expect(decoded['gems_g_counter'], isEmpty);
      expect(decoded['vocab_updates'], isEmpty);
      expect(decoded['offline_reading_submissions'], isEmpty);

      final submissions = decoded['offline_lesson_submissions'];
      expect(submissions, isA<List<Object?>>());
      if (submissions case final List<Object?> subList) {
        expect(subList.length, 1);
        expect(subList.single, isA<Map<String, Object?>>());
        if (subList.single case final Map<String, Object?> sub) {
          expect(sub['lesson_id'], session.id);
          expect(sub['answers'], isA<List<Object?>>());
          if (sub['answers'] case final List<Object?> answers) {
            expect(answers.length, 4);
          }
        }
      }
    });

    test('returns network failure when no cached exercises exist and filters grammarTopicCode offline when cached', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final nowUtc = DateTime.utc(2026, 6, 1, 12);
      var uuidClockMs = 1750000100000;
      final uuidV7 = UuidV7(nowMsProvider: () => uuidClockMs++);

      await _seedUserProfile(db, nowMs: nowUtc.millisecondsSinceEpoch);

      final offlineAdapter = _FakeHttpAdapter(
        (options, _) => Future<ResponseBody>.error(
          DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          ),
        ),
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: offlineAdapter,
        onForceLogout: () async {},
      );
      addTearDown(apiClient.dio.close);

      final lessonLocal = LessonLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        uuidV7: uuidV7,
      );
      final repo = LessonRepositoryImpl(
        LessonRemoteDataSource(apiClient),
        lessonLocal,
        uuidV7: uuidV7,
        nowUtcProvider: () => nowUtc,
      );

      final emptyResult = await repo.generateLesson(
        idempotencyKey: uuidV7.generate(),
      );
      expect(emptyResult.isErr, isTrue);
      expect(emptyResult.failureOrNull?.errorCode, 'NETWORK_OFFLINE');

      final syncLocal = SyncLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      );
      await syncLocal.saveOfflinePack(
        _buildSampleOfflinePack(generatedAtUtc: nowUtc),
      );

      final grammarResult = await repo.generateLesson(
        idempotencyKey: uuidV7.generate(),
        grammarTopicCode: 'past_simple',
      );
      final grammarSession = switch (grammarResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail(
          'Expected offline grammar lesson: $failure',
        ),
      };
      expect(grammarSession.isOffline, isTrue);
      expect(grammarSession.exercises.first.topic, 'past_simple');
    });

    test('returns LESSON_HEARTS_EXHAUSTED when starting offline lesson with 0 hearts', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final nowUtc = DateTime.utc(2026, 6, 1, 12);
      final uuidV7 = UuidV7();

      await _seedUserProfile(
        db,
        hearts: 0,
        nowMs: nowUtc.millisecondsSinceEpoch,
      );
      await SyncLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      ).saveOfflinePack(_buildSampleOfflinePack(generatedAtUtc: nowUtc));

      final offlineAdapter = _FakeHttpAdapter(
        (options, _) => Future<ResponseBody>.error(
          DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          ),
        ),
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: offlineAdapter,
        onForceLogout: () async {},
      );
      addTearDown(apiClient.dio.close);

      final repo = LessonRepositoryImpl(
        LessonRemoteDataSource(apiClient),
        LessonLocalDataSource(
          db,
          nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
          uuidV7: uuidV7,
        ),
        uuidV7: uuidV7,
        nowUtcProvider: () => nowUtc,
      );

      final result = await repo.generateLesson(
        idempotencyKey: uuidV7.generate(),
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull?.errorCode, 'LESSON_HEARTS_EXHAUSTED');
      expect(result.failureOrNull?.httpStatus, 409);
      expect(result.failureOrNull?.clientAction, ClientAction.showBanner);
    });

    test('OutboxDispatcher enqueues offline lesson, updates pendingMutationCount, drains on reconnect, marks session synced, and reconciles balance', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var nowUtc = DateTime.utc(2026, 6, 1, 12);
      var uuidClockMs = 1750000200000;
      final uuidV7 = UuidV7(nowMsProvider: () => uuidClockMs++);

      await _seedUserProfile(db, nowMs: nowUtc.millisecondsSinceEpoch);
      final syncLocal = SyncLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      );
      await syncLocal.saveOfflinePack(
        _buildSampleOfflinePack(generatedAtUtc: nowUtc),
      );

      var offline = true;
      var crdtPosts = 0;
      final adapter = _FakeHttpAdapter((options, _) async {
        if (offline) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          );
        }
        if (options.path == '/api/v1/sync/crdt' && options.method == 'POST') {
          crdtPosts++;
          return _jsonResponse(200, const <String, Object?>{
            'merged_xp_delta': 85,
            'merged_gems_delta': 0,
            'merged_vocab_count': 0,
            'balance': <String, Object?>{
              'gems': 42,
              'total_xp': 185,
              'daily_xp_earned': 85,
              'daily_goal_xp': 50,
              'hearts': 4,
              'current_streak': 6,
              'longest_streak': 9,
              'streak_freezes': 1,
              'subscription_tier': 'free',
            },
          });
        }
        return _jsonResponse(404, const <String, Object?>{});
      });

      final tokenStore = InMemoryTokenStore(
        accessToken: 'jwt-1',
        deviceFingerprint: 'device-outbox-sync-01',
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(apiClient.dio.close);

      final connectivity = _FakeConnectivityMonitor(initialOnline: false);
      addTearDown(connectivity.dispose);
      final outbox = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
        uuidV7: uuidV7,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        initialOnline: false,
      );
      addTearDown(outbox.dispose);

      final syncRepo = SyncRepositoryImpl(
        remoteDataSource: SyncRemoteDataSource(apiClient),
        localDataSource: syncLocal,
        outboxDispatcher: outbox,
        connectivityMonitor: connectivity,
        tokenStore: tokenStore,
        uuidV7: uuidV7,
      );
      addTearDown(syncRepo.dispose);
      await syncRepo.start();

      final lessonLocal = LessonLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
        uuidV7: uuidV7,
        outboxDispatcher: outbox,
      );
      final lessonRepo = LessonRepositoryImpl(
        LessonRemoteDataSource(apiClient),
        lessonLocal,
        tokenStore: tokenStore,
        uuidV7: uuidV7,
        nowUtcProvider: () => nowUtc,
      );

      final genResult = await lessonRepo.generateLesson(
        idempotencyKey: uuidV7.generate(),
      );
      var currentSession = switch (genResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected offline lesson: $failure'),
      };

      for (var i = 0; i < currentSession.exercises.length; i++) {
        final exercise = currentSession.currentExercise;
        expect(exercise, isNotNull);
        nowUtc = nowUtc.add(const Duration(seconds: 3));
        final evalResult = await lessonRepo.submitAnswer(
          lessonId: currentSession.id,
          userAnswer: exercise?.correctAnswer ?? '',
          responseTimeSeconds: 3.0,
          idempotencyKey: uuidV7.generate(),
        );
        expect(evalResult.isOk, isTrue);
        final nextResult = await lessonRepo.advanceNext(
          lessonId: currentSession.id,
          idempotencyKey: uuidV7.generate(),
        );
        currentSession = switch (nextResult) {
          Ok(:final value) => value,
          Err(:final failure) => fail('Expected advanceNext Ok: $failure'),
        };
      }

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(syncRepo.currentStatus.pendingMutationCount, 1);

      final beforeSyncRow = await db
          .customSelect(
            'SELECT sync_status FROM local_lesson_sessions WHERE id = ?;',
            variables: [Variable<String>(currentSession.id)],
          )
          .getSingle();
      expect(beforeSyncRow.read<String>('sync_status'), 'pending');

      offline = false;
      outbox.setOnline(true);
      await outbox.drain();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(crdtPosts, 1);
      expect(syncRepo.currentStatus.pendingMutationCount, 0);

      final afterSyncRow = await db
          .customSelect(
            'SELECT sync_status FROM local_lesson_sessions WHERE id = ?;',
            variables: [Variable<String>(currentSession.id)],
          )
          .getSingle();
      expect(afterSyncRow.read<String>('sync_status'), 'synced');

      final profileRow = await db.customSelect('''
            SELECT
              gems,
              total_xp,
              daily_xp_earned,
              hearts,
              streak_freezes,
              current_streak,
              longest_streak
            FROM local_user_profile
            WHERE user_id = 'user-off-1';
            ''').getSingle();
      expect(profileRow.read<int>('gems'), 42);
      expect(profileRow.read<int>('total_xp'), 185);
      expect(profileRow.read<int>('daily_xp_earned'), 85);
      expect(profileRow.read<int>('hearts'), 4);
      expect(profileRow.read<int>('streak_freezes'), 1);
      expect(profileRow.read<int>('current_streak'), 6);
      expect(profileRow.read<int>('longest_streak'), 9);
    });

    test('SyncRemoteDataSource.fetchOfflinePack clamps exerciseLimit to 1..60 and readingLimit to 0..10', () async {
      final nowUtc = DateTime.utc(2026, 6, 1, 10);
      final recordedParams = <Map<String, Object?>>[];
      final adapter = _FakeHttpAdapter((options, _) async {
        recordedParams.add(Map<String, Object?>.from(options.queryParameters));
        return _jsonResponse(200, <String, Object?>{
          'generated_at': nowUtc.toIso8601String(),
          'exercises': const <Object?>[],
          'reading_passages': const <Object?>[],
        });
      });
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(apiClient.dio.close);

      final remote = SyncRemoteDataSource(apiClient);
      await remote.fetchOfflinePack(exerciseLimit: 0, readingLimit: -5);
      await remote.fetchOfflinePack(exerciseLimit: 200, readingLimit: 20);
      await remote.fetchOfflinePack(exerciseLimit: 25, readingLimit: 0);

      expect(recordedParams, const <Map<String, Object?>>[
        <String, Object?>{'exercise_limit': 1, 'reading_limit': 0},
        <String, Object?>{'exercise_limit': 60, 'reading_limit': 10},
        <String, Object?>{'exercise_limit': 25, 'reading_limit': 0},
      ]);
    });

    test('AppDependencies.bootstrap wires persistent deviceFingerprint and outboxDispatcher into lesson and reading repositories', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final nowUtc = DateTime.utc(2026, 6, 1, 12);
      await _seedUserProfile(db, nowMs: nowUtc.millisecondsSinceEpoch);
      await SyncLocalDataSource(
        db,
        nowMsProvider: () => nowUtc.millisecondsSinceEpoch,
      ).saveOfflinePack(_buildSampleOfflinePack(generatedAtUtc: nowUtc));

      final tokenStore = InMemoryTokenStore(
        accessToken: 'jwt-bootstrap-1',
        deviceFingerprint: 'device-bootstrap-persistent-01',
      );
      final offlineAdapter = _FakeHttpAdapter(
        (options, _) => Future<ResponseBody>.error(
          DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          ),
        ),
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: offlineAdapter,
        onForceLogout: () async {},
      );

      final deps = await AppDependencies.bootstrap(
        database: db,
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        apiClient: apiClient,
        connectivityMonitor: _FakeConnectivityMonitor(initialOnline: false),
        startOutbox: false,
      );
      addTearDown(deps.dispose);
      deps.outboxDispatcher.setOnline(false);

      final uuid = deps.uuidV7;
      final lessonGen = await deps.lessonRepository.generateLesson(
        idempotencyKey: uuid.generate(),
      );
      var lessonSession = switch (lessonGen) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected offline lesson: $failure'),
      };
      for (var i = 0; i < lessonSession.exercises.length; i++) {
        final exercise = lessonSession.currentExercise;
        await deps.lessonRepository.submitAnswer(
          lessonId: lessonSession.id,
          userAnswer: exercise?.correctAnswer ?? '',
          responseTimeSeconds: 2.0,
          idempotencyKey: uuid.generate(),
        );
        final next = await deps.lessonRepository.advanceNext(
          lessonId: lessonSession.id,
          idempotencyKey: uuid.generate(),
        );
        lessonSession = switch (next) {
          Ok(:final value) => value,
          Err(:final failure) => fail('Expected advanceNext Ok: $failure'),
        };
      }

      final readingStart = await deps.readingRepository.startSession(
        passageId: 'passage-off-1',
        idempotencyKey: uuid.generate(),
      );
      final readingSession = switch (readingStart) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected offline reading: $failure'),
      };
      final readingSubmit = await deps.readingRepository.submitAnswers(
        sessionId: readingSession.id,
        durationSeconds: 30,
        answers: const [
          ReadingAnswerSubmission(
            questionId: 'q-1',
            answer: 'Calm spaces',
            answers: ['Calm spaces'],
          ),
        ],
        idempotencyKey: uuid.generate(),
      );
      expect(readingSubmit.isOk, isTrue);

      final outboxRows = await db
          .customSelect(
            'SELECT payload_json FROM offline_mutation_outbox ORDER BY outbox_id ASC;',
          )
          .get();
      expect(outboxRows.length, 2);
      for (final row in outboxRows) {
        final payload = jsonDecode(
          row.read<String>('payload_json'),
        ) as Map<String, Object?>;
        expect(payload['device_id'], 'device-bootstrap-persistent-01');
      }
    });
  });
}
