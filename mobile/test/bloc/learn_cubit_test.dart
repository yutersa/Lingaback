import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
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

import '../database/sqlite_test_bootstrap.dart';

UserDomainModel _makeUser({
  int hearts = 5,
  int gems = 150,
  DateTime? lastHeartRegenTimeUtc,
}) =>
    UserDomainModel.createNew(
      id: 'user-1',
      email: 'anna@example.com',
      displayName: 'Анна',
      nativeLanguage: 'ru',
      targetLanguage: 'en',
      eloRating: 1180,
    ).copyWith(
      hearts: hearts,
      gems: gems,
      currentStreak: 4,
      totalXp: 240,
      dailyXpEarned: 20,
      lastHeartRegenTimeUtc: lastHeartRegenTimeUtc,
    );

GrammarGraphSnapshot _makeGrammar() => const GrammarGraphSnapshot(
  nodes: <GrammarNode>[
    GrammarNode(
      id: 'node-1',
      code: 'present_simple',
      title: 'Present Simple',
      cefrLevel: CefrLevel.a1,
      mastery: 0.45,
    ),
    GrammarNode(
      id: 'node-2',
      code: 'past_simple',
      title: 'Past Simple',
      cefrLevel: CefrLevel.a2,
      mastery: 0.6,
      prerequisiteCodes: <String>['present_simple'],
      weakPrerequisiteCodes: <String>['present_simple'],
    ),
  ],
  edges: <GrammarEdge>[
    GrammarEdge(prerequisiteCode: 'present_simple', targetCode: 'past_simple'),
  ],
);

LessonSessionSnapshot _makeLessonSession({String id = 'lesson-99'}) =>
    LessonSessionSnapshot(
      id: id,
      userId: 'user-1',
      status: LessonSessionStatus.inProgress,
      currentIndex: 0,
      remainingHearts: 5,
      comboStreak: 0,
      correctCount: 0,
      hasUsedSilenceForgiveness: false,
      accuracyRatio: 0,
      xpEarned: 0,
      heartsLost: 0,
      exercises: const <ExerciseDomainModel>[],
      startedAtUtc: DateTime.utc(2026, 5, 1, 10),
    );

final class _FakeLearnRepository() implements LearnRepository {
  final List<String> loadKeys = <String>[];
  final List<String> regenKeys = <String>[];
  final List<String> refillKeys = <String>[];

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
  }) {
    loadKeys.add(regenIdempotencyKey);
    final handler = onLoadDashboard;
    if (handler != null) {
      return handler(regenIdempotencyKey);
    }
    return Future<Result<LearnDashboardData, AppFailure>>.value(
      Ok(LearnDashboardData(user: _makeUser(), grammar: _makeGrammar())),
    );
  }

  @override
  Future<Result<HeartRegenStatus, AppFailure>> refreshHeartRegen({
    required String idempotencyKey,
  }) {
    regenKeys.add(idempotencyKey);
    final handler = onRefreshRegen;
    if (handler != null) {
      return handler(idempotencyKey);
    }
    return Future<Result<HeartRegenStatus, AppFailure>>.value(
      const Ok(HeartRegenStatus(hearts: 5, heartsRestored: 1)),
    );
  }

  @override
  Future<Result<EconomyBalanceSnapshot, AppFailure>> refillHeartsFromShop({
    required String idempotencyKey,
  }) {
    refillKeys.add(idempotencyKey);
    final handler = onRefillShop;
    if (handler != null) {
      return handler(idempotencyKey);
    }
    return Future<Result<EconomyBalanceSnapshot, AppFailure>>.value(
      const Ok(
        EconomyBalanceSnapshot(
          gems: 50,
          totalXp: 240,
          dailyXpEarned: 20,
          dailyGoalXp: 50,
          hearts: 5,
          currentStreak: 4,
          longestStreak: 6,
          streakFreezes: 0,
          subscriptionTier: SubscriptionTier.free,
        ),
      ),
    );
  }

  @override
  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery({
    required String topicCode,
    required double mastery,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

final class _FakeLessonRepository() implements LessonRepository {
  final List<String> generateKeys = <String>[];
  final List<String?> generateGrammarTopics = <String?>[];
  Future<Result<LessonSessionSnapshot, AppFailure>> Function(String key)?
  onGenerate;

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) {
    generateKeys.add(idempotencyKey);
    generateGrammarTopics.add(grammarTopicCode);
    final handler = onGenerate;
    if (handler != null) {
      return handler(idempotencyKey);
    }
    return Future<Result<LessonSessionSnapshot, AppFailure>>.value(
      Ok(_makeLessonSession()),
    );
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) async => Ok(_makeLessonSession(id: lessonId));

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitPronunciation({
    required String lessonId,
    required int accuracyScore,
    List<String> mispronouncedPhonemes = const [],
    bool? isSilentOrNoise,
    String? transcript,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) async => Ok(_makeLessonSession(id: lessonId));

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) async => Ok(_makeLessonSession(id: lessonId));

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) async => Ok(_makeLessonSession(id: lessonId));

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) async =>
      const LessonCompletionContext();
}

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

final class _FakeHttpClientAdapter(final _AdapterHandler _handler)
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

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

void main() {
  late _FakeLearnRepository learnRepo;
  late _FakeLessonRepository lessonRepo;
  late DateTime nowUtc;
  late int uuidClockMs;
  late UuidV7 uuidV7;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  setUp(() {
    learnRepo = _FakeLearnRepository();
    lessonRepo = _FakeLessonRepository();
    nowUtc = DateTime.utc(2026, 5, 1, 12);
    uuidClockMs = 1750000000000;
    uuidV7 = UuidV7(nowMsProvider: () => uuidClockMs++);
  });

  LearnCubit buildCubit() =>
      LearnCubit(learnRepo, lessonRepo, uuidV7, nowUtcProvider: () => nowUtc);

  group('LearnCubit dashboard, countdown timer, and loop guards', () {
    testWidgets(
      'loads profile + grammar + ticks countdown every 1s and triggers auto-regen once at zero',
      (WidgetTester tester) async {
        final targetUtc = nowUtc.add(const Duration(seconds: 3));
        learnRepo.onLoadDashboard = (_) async => Ok(
          LearnDashboardData(
            user: _makeUser(
              hearts: 3,
              lastHeartRegenTimeUtc: nowUtc.subtract(
                const Duration(hours: 3, minutes: 59, seconds: 57),
              ),
            ),
            grammar: _makeGrammar(),
            nextHeartTargetUtc: targetUtc,
          ),
        );
        final regenCompleter =
            Completer<Result<HeartRegenStatus, AppFailure>>();
        learnRepo.onRefreshRegen = (_) => regenCompleter.future;

        final cubit = buildCubit();
        await cubit.load();

        final initialState = cubit.state as LearnReady;
        expect(initialState.user.hearts, 3);
        expect(initialState.grammar.nodes.length, 2);
        expect(initialState.nextHeartRemaining, const Duration(seconds: 3));
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 3),
        );

        final emittedDuringTicks = <LearnState>[];
        final subscription = cubit.stream.listen(emittedDuringTicks.add);
        addTearDown(subscription.cancel);

        nowUtc = nowUtc.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 2),
        );
        expect(emittedDuringTicks, isEmpty);

        nowUtc = nowUtc.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(cubit.nextHeartRemainingListenable.value, Duration.zero);
        expect(emittedDuringTicks, isEmpty);
        expect(learnRepo.regenKeys.length, 1);

        nowUtc = nowUtc.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(learnRepo.regenKeys.length, 1);

        regenCompleter.complete(
          const Ok(
            HeartRegenStatus(
              hearts: 4,
              heartsRestored: 1,
              nextHeartInSeconds: 600,
            ),
          ),
        );
        await tester.pump();

        final afterRegen = cubit.state as LearnReady;
        expect(afterRegen.user.hearts, 4);
        expect(afterRegen.nextHeartRemaining, const Duration(seconds: 600));
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 600),
        );

        await cubit.close();
        nowUtc = nowUtc.add(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 10));
        expect(learnRepo.regenKeys.length, 1);
      },
    );

    testWidgets(
      'stops auto-regen loop on error or unchanged target until manual load()',
      (WidgetTester tester) async {
        learnRepo.configure(
          onLoadDashboard: (_) async => Ok(
            LearnDashboardData(
              user: _makeUser(hearts: 2),
              grammar: _makeGrammar(),
              nextHeartTargetUtc: nowUtc.add(const Duration(seconds: 1)),
            ),
          ),
          onRefreshRegen: (_) async => Err(AppFailure.unexpected()),
        );

        final cubit = buildCubit();
        await cubit.load();

        nowUtc = nowUtc.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(learnRepo.regenKeys.length, 1);

        nowUtc = nowUtc.add(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 10));
        expect(learnRepo.regenKeys.length, 1);

        learnRepo.configure(
          onLoadDashboard: (_) async => Ok(
            LearnDashboardData(
              user: _makeUser(hearts: 2),
              grammar: _makeGrammar(),
              nextHeartTargetUtc: nowUtc.add(const Duration(seconds: 1)),
            ),
          ),
          onRefreshRegen: (_) async => const Ok(
            HeartRegenStatus(
              hearts: 2,
              heartsRestored: 0,
              nextHeartInSeconds: 0,
            ),
          ),
        );

        await cubit.load();

        nowUtc = nowUtc.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(learnRepo.regenKeys.length, 2);

        nowUtc = nowUtc.add(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 10));
        expect(learnRepo.regenKeys.length, 2);

        await cubit.close();
      },
    );

    testWidgets('cancels countdown timer on close()', (
      WidgetTester tester,
    ) async {
      learnRepo.onLoadDashboard = (_) async => Ok(
        LearnDashboardData(
          user: _makeUser(hearts: 4),
          grammar: _makeGrammar(),
          nextHeartTargetUtc: nowUtc.add(const Duration(seconds: 2)),
        ),
      );

      final cubit = buildCubit();
      await cubit.load();
      expect(cubit.state, isA<LearnReady>());

      await cubit.close();
      nowUtc = nowUtc.add(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(learnRepo.regenKeys, isEmpty);
    });
  });

  group('LearnCubit shop refill, startLesson, and retry idempotency', () {
    test('handles 0-heart shop refill (100 gems -> 5 hearts) and INSUFFICIENT_GEMS retry idempotency', () async {
      learnRepo.configure(
        onLoadDashboard: (_) async => Ok(
          LearnDashboardData(
            user: _makeUser(hearts: 0, gems: 120),
            grammar: _makeGrammar(),
            nextHeartTargetUtc: nowUtc.add(const Duration(hours: 2)),
          ),
        ),
        onRefillShop: (_) async => const Err(
          AppFailure(
            errorCode: 'INSUFFICIENT_GEMS',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Недостаточно кристаллов.',
            httpStatus: 409,
          ),
        ),
      );

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.load();

      final failResult = await cubit.refillHearts();
      expect(failResult.isErr, isTrue);
      expect(failResult.failureOrNull?.errorCode, 'INSUFFICIENT_GEMS');
      final afterFail = cubit.state as LearnReady;
      expect(afterFail.user.hearts, 0);
      expect(afterFail.isRefillingHearts, isFalse);
      final firstRefillKey = learnRepo.refillKeys.single;
      expect(UuidV7.isValid(firstRefillKey), isTrue);

      learnRepo.onRefillShop = (_) async => const Ok(
        EconomyBalanceSnapshot(
          gems: 20,
          totalXp: 240,
          dailyXpEarned: 20,
          dailyGoalXp: 50,
          hearts: 5,
          currentStreak: 4,
          longestStreak: 6,
          streakFreezes: 0,
          subscriptionTier: SubscriptionTier.free,
        ),
      );
      final okResult = await cubit.refillHearts();
      expect(okResult.isOk, isTrue);
      expect(learnRepo.refillKeys, [firstRefillKey, firstRefillKey]);
      final afterOk = cubit.state as LearnReady;
      expect(afterOk.user.hearts, 5);
      expect(afterOk.user.gems, 20);
      expect(afterOk.nextHeartRemaining, isNull);
    });

    test('startLesson returns lessonId and preserves idempotencyKey across retries', () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.load();

      lessonRepo.onGenerate = (_) async =>
          Err(AppFailure.networkOffline(clientAction: ClientAction.showBanner));
      final errResult = await cubit.startLesson();
      expect(errResult.isErr, isTrue);
      final firstKey = lessonRepo.generateKeys.single;
      expect(UuidV7.isValid(firstKey), isTrue);

      lessonRepo.onGenerate = (_) async =>
          Ok(_makeLessonSession(id: 'lesson-777'));
      final okResult = await cubit.startLesson();
      expect(okResult.valueOrNull, 'lesson-777');
      expect(lessonRepo.generateKeys, [firstKey, firstKey]);

      final nextResult = await cubit.startLesson();
      expect(nextResult.valueOrNull, 'lesson-777');
      expect(lessonRepo.generateKeys.length, 3);
      expect(lessonRepo.generateKeys[2], isNot(firstKey));
    });

    test('startGrammarLesson passes grammarTopicCode and rotates idempotencyKey per topic', () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.load();

      lessonRepo.onGenerate = (_) async =>
          Err(AppFailure.networkOffline(clientAction: ClientAction.showBanner));
      await cubit.startGrammarLesson('present_simple');
      final firstKey = lessonRepo.generateKeys.single;

      await cubit.startGrammarLesson('past_simple');
      expect(lessonRepo.generateGrammarTopics, <String?>[
        'present_simple',
        'past_simple',
      ]);
      expect(lessonRepo.generateKeys[1], isNot(firstKey));
    });

    test(
      'preserves load regenIdempotencyKey across retries until Ok',
      () async {
        learnRepo.onLoadDashboard = (_) async =>
            Err(AppFailure.networkOffline());
        final cubit = buildCubit();
        addTearDown(cubit.close);

        await cubit.load();
        expect(cubit.state, isA<LearnError>());
        final key1 = learnRepo.loadKeys.single;

        learnRepo.onLoadDashboard = (_) async =>
            Ok(LearnDashboardData(user: _makeUser(), grammar: _makeGrammar()));
        await cubit.load();
        expect(cubit.state, isA<LearnReady>());
        expect(learnRepo.loadKeys, [key1, key1]);
      },
    );
  });

  group('LearnRepositoryImpl partial evaluateHeartRegen resilience', () {
    test('partial evaluateHeartRegen failure does not blank dashboard and uses profile fallback timestamp', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final lastRegenUtc = DateTime.utc(2026, 5, 1, 9);
      final adapter = _FakeHttpClientAdapter((options, _) async {
        switch ((options.method, options.uri.path)) {
          case ('GET', '/api/v1/auth/me'):
            return _jsonResponse(200, <String, Object?>{
              'id': 'user-1',
              'email': 'anna@example.com',
              'display_name': 'Анна',
              'native_language': 'ru',
              'target_language': 'en',
              'current_level': 'A2',
              'elo_rating': 1180,
              'calibration_exercises_completed': 15,
              'hearts': 3,
              'last_heart_regen_at': lastRegenUtc.toIso8601String(),
              'gems': 150,
              'total_xp': 240,
              'daily_xp_earned': 20,
              'daily_goal_xp': 50,
              'current_streak': 4,
              'longest_streak': 6,
              'last_activity_date': null,
              'streak_freezes': 0,
              'subscription_tier': 'free',
              'interests': const <Object?>['daily'],
            });
          case ('GET', '/api/v1/lessons/grammar'):
            return _jsonResponse(200, const <String, Object?>{
              'nodes': <Object?>[
                <String, Object?>{
                  'id': 'node-1',
                  'code': 'present_simple',
                  'title': 'Present Simple',
                  'cefr_level': 'A1',
                  'mastery': 0.45,
                },
              ],
              'edges': <Object?>[],
            });
          case ('POST', '/api/v1/economy/hearts/regen'):
            return _jsonResponse(400, const <String, Object?>{
              'error_code': 'CLOCK_TAMPERING_DETECTED',
              'message': 'Clock skewed',
            });
          default:
            return _jsonResponse(404, const <String, Object?>{
              'error_code': 'ROUTE_NOT_FOUND',
            });
        }
      });
      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(client.dio.close);

      final repo = LearnRepositoryImpl(
        LearnRemoteDataSource(client),
        LearnLocalDataSource(db),
        uuidV7: uuidV7,
        nowUtcProvider: () => nowUtc,
      );

      final result = await repo.loadDashboard(
        regenIdempotencyKey: uuidV7.generate(),
      );
      expect(result.isOk, isTrue);
      final dashboard = result.valueOrNull;
      expect(dashboard?.user.hearts, 3);
      expect(dashboard?.grammar.nodes.length, 1);
      expect(
        dashboard?.nextHeartTargetUtc,
        lastRegenUtc.add(const Duration(hours: 4)),
      );
    });
  });
}
