import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/app.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/router/app_bottom_nav_bar.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/security/vocab_guide_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _FakeSpeechSynthesizer() implements SpeechSynthesizer {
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

final class _FakeLearnRepository() implements LearnRepository {
  @override
  Future<Result<LearnDashboardData, AppFailure>> loadDashboard({
    required String regenIdempotencyKey,
  }) async => Ok(
    LearnDashboardData(
      user: UserDomainModel.createNew(
        id: 'user-1',
        email: 'user@example.com',
        displayName: 'Анна',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
        eloRating: 1150,
      ).copyWith(hearts: 5, gems: 120, currentStreak: 3),
      grammar: const GrammarGraphSnapshot(
        nodes: <GrammarNode>[
          GrammarNode(
            id: 'node-1',
            code: 'present_simple',
            title: 'Present Simple',
            cefrLevel: CefrLevel.a1,
            mastery: 0.85,
          ),
        ],
      ),
    ),
  );

  @override
  Future<Result<EconomyBalanceSnapshot, AppFailure>> refillHeartsFromShop({
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<HeartRegenStatus, AppFailure>> refreshHeartRegen({
    required String idempotencyKey,
  }) async => const Ok(HeartRegenStatus(hearts: 5, heartsRestored: 0));

  @override
  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery({
    required String topicCode,
    required double mastery,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

final class _FakeLessonRepository() implements LessonRepository {
  static LessonSessionSnapshot _sampleSession(String lessonId) =>
      LessonSessionSnapshot(
        id: lessonId,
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
        exercises: const <ExerciseDomainModel>[
          ExerciseDomainModel(
            id: 'ex-1',
            type: ExerciseType.multipleChoice,
            question: 'Choose the translation',
            correctAnswer: 'дом',
            acceptableAnswers: <String>[],
            options: <String>['дом', 'лес'],
            topic: 'basics',
            level: CefrLevel.a1,
            difficulty: 900,
          ),
        ],
        startedAtUtc: DateTime.utc(2026, 5, 1, 10),
      );

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) async => Ok(_sampleSession(lessonId));

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) async => Ok(_sampleSession('42'));

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) async => Ok(_sampleSession(lessonId));

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) async => Ok(_sampleSession(lessonId));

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
  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) async =>
      const LessonCompletionContext();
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

final class _FakeVocabRepository() implements VocabRepository {
  static final VocabItemDomainModel _sampleWord = VocabItemDomainModel(
    id: 'vocab-1',
    userId: 'user-1',
    word: 'journey',
    translation: 'путешествие',
    repetition: 0,
    interval: 0,
    easinessFactor: 2.5,
    nextReviewDateUtc: DateTime.utc(2026, 5, 1, 9),
    lapseCount: 0,
    stability: 0.4,
    difficultyFsrs: 5.0,
    consecutiveFailures: 0,
    isLeech: false,
  );

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) async => Ok(VocabListSnapshot(items: [_sampleWord], total: 1));

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) async => Ok(VocabReviewOutcome(item: _sampleWord, stagedOffline: false));
}

final class _FakeLeagueRepository() implements LeagueRepository {
  static const LeagueBalanceSnapshot _balance = LeagueBalanceSnapshot(
    gems: 120,
    totalXp: 350,
    dailyXpEarned: 30,
    dailyGoalXp: 50,
    hearts: 5,
    currentStreak: 3,
    longestStreak: 5,
    streakFreezes: 1,
    subscriptionTier: SubscriptionTier.free,
  );

  @override
  Future<Result<LeagueDashboardSnapshot, AppFailure>> loadDashboard() async =>
      Ok(
        LeagueDashboardSnapshot(
          quests: [
            LeagueQuestItem(
              id: 'q-1',
              actionType: QuestActionType.earnXp,
              targetAmount: 50,
              currentAmount: 30,
              rewardGems: 25,
              isCompleted: false,
              rewardClaimed: false,
              expiresAtUtc: DateTime.utc(2026, 5, 2),
            ),
          ],
          standings: LeagueStandingsSnapshot(
            leagueId: 'league-1',
            tier: ContractLeagueTier.bronze,
            promotionXpThreshold: 120,
            relegationXpThreshold: 20,
            cycleEndsAtUtc: DateTime.utc(2026, 5, 5, 18),
            participants: [
              LeagueParticipant(
                userId: 'user-1',
                displayName: 'Анна',
                weeklyXp: 150,
                rank: 1,
                zone: LeagueZone.promotion,
                lastActivityAtUtc: DateTime.utc(2026, 5, 1, 10),
              ),
            ],
          ),
          balance: _balance,
          currentUserId: 'user-1',
        ),
      );

  @override
  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHeartRefill({
    required String idempotencyKey,
  }) async => const Ok(_balance);

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  }) async => const Ok(_balance);
}

final class _FakeProfileRepository() implements ProfileRepository {
  static final UserDomainModel _user = UserDomainModel.createNew(
    id: 'user-1',
    email: 'user@example.com',
    displayName: 'Анна',
    nativeLanguage: 'ru',
    targetLanguage: 'en',
    eloRating: 1150,
  ).copyWith(gems: 120, currentStreak: 3, longestStreak: 5, streakFreezes: 1);

  @override
  Future<Result<void, AppFailure>> deleteAccount() async =>
      const Ok<void, AppFailure>(null);

  @override
  Future<Result<EconomyLedgerPage, AppFailure>> loadLedger({
    int limit = 50,
    int offset = 0,
  }) async => Ok(
    EconomyLedgerPage(
      entries: [
        EconomyLedgerEntry(
          id: 'led-1',
          operationType: EconomyOperationType.lessonReward,
          gemsDelta: 25,
          xpDelta: 20,
          streakFreezesDelta: 0,
          createdAtUtc: DateTime.utc(2026, 5, 1, 10),
        ),
      ],
      total: 1,
      offset: 0,
      limit: 50,
    ),
  );

  @override
  Future<Result<ProfileSnapshot, AppFailure>> loadProfile() async =>
      Ok(ProfileSnapshot(user: _user));

  @override
  Future<Result<void, AppFailure>> logout() async =>
      const Ok<void, AppFailure>(null);

  @override
  Future<Result<int, AppFailure>> updateLocalDailyGoalXp(
    int dailyGoalXp,
  ) async => Ok(dailyGoalXp);

  @override
  Future<Result<ProfileSnapshot, AppFailure>> updateProfile({
    String? displayName,
    List<String>? interests,
    int? dailyGoalXp,
    UserSessionMode? preferredSessionMode,
    required String idempotencyKey,
  }) async => Ok(
    ProfileSnapshot(
      user: _user.copyWith(
        displayName: displayName ?? _user.displayName,
        interests: interests ?? _user.interests,
        dailyGoalXp: dailyGoalXp ?? _user.dailyGoalXp,
      ),
      preferredSessionMode: preferredSessionMode ?? UserSessionMode.microLesson,
    ),
  );
}

final List<RegExp> _bannedJargonPatterns = <RegExp>[
  RegExp(r'\bFSRS\b', caseSensitive: false),
  RegExp(r'\bSM-2\b', caseSensitive: false),
  RegExp(r'R\(\s*t\s*,\s*S\s*\)', caseSensitive: false),
  RegExp(r'\bElo\b', caseSensitive: false),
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
];

void _assertFlatZeroJargonScreen(
  WidgetTester tester, {
  bool checkNoMaterialIcons = false,
}) {
  expect(find.byType(SnackBar), findsNothing);

  for (final widget in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration) {
      expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);
    }
  }

  if (checkNoMaterialIcons) {
    for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
      final iconData = icon.icon;
      if (iconData != null) {
        expect(iconData.fontFamily, isNot('MaterialIcons'));
      }
    }
  }

  for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
    final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedJargonPatterns) {
      expect(pattern.hasMatch(data), isFalse, reason: 'Found jargon in: $data');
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

  testWidgets(
    'AppRouter redirects auth transitions, switches 4 tabs preserving state, and navigates full-screen routes',
    (WidgetTester tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('ru');
      tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ru')];
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      final db = AppDatabase(NativeDatabase.memory());
      final tokenStore = InMemoryTokenStore();
      final dependencies = await AppDependencies.bootstrap(
        database: db,
        tokenStore: tokenStore,
        vocabGuideStore: InMemoryVocabGuideStore(seen: true),
        errorCatalogRegistry: catalog,
        speechSynthesizer: _FakeSpeechSynthesizer(),
        speechRecognizer: _FakeSpeechRecognizer(),
        learnRepository: _FakeLearnRepository(),
        lessonRepository: _FakeLessonRepository(),
        syncRepository: _FakeSyncRepository(),
        vocabRepository: _FakeVocabRepository(),
        leagueRepository: _FakeLeagueRepository(),
        profileRepository: _FakeProfileRepository(),
        startOutbox: false,
      );

      await tester.pumpWidget(YazykovedApp(dependencies: dependencies));
      await tester.pumpAndSettle();

      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.auth,
      );
      expect(find.text('Вход и регистрация'), findsWidgets);
      expect(find.byType(AppBottomNavBar), findsNothing);
      _assertFlatZeroJargonScreen(tester);

      dependencies.authSessionNotifier.markAuthenticated();
      await tester.pumpAndSettle();

      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.learn,
      );
      expect(find.text('Начать урок'), findsOneWidget);
      expect(find.text('Темы и грамматика'), findsOneWidget);

      final bottomBarFinder = find.byType(AppBottomNavBar);
      expect(bottomBarFinder, findsOneWidget);
      expect(
        find.descendant(of: bottomBarFinder, matching: find.byType(Text)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Обучение'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Словарь'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Лига и квесты'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Профиль'),
        ),
        findsOneWidget,
      );
      _assertFlatZeroJargonScreen(tester);

      await tester.tap(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Словарь'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.vocab,
      );
      expect(find.text('К повторению'), findsOneWidget);
      expect(find.text('Все'), findsOneWidget);
      expect(find.text('Сложные'), findsOneWidget);
      expect(find.byType(IndexedStack), findsOneWidget);
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).children.length,
        4,
      );
      _assertFlatZeroJargonScreen(tester, checkNoMaterialIcons: true);

      await tester.tap(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Лига и квесты'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.league,
      );
      expect(find.text('Ежедневные задания'), findsOneWidget);
      expect(find.text('Магазин'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester, checkNoMaterialIcons: true);

      await tester.tap(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Профиль'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.profile,
      );
      expect(find.text('Русский → Английский'), findsOneWidget);
      expect(find.text('Уровень владения'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester, checkNoMaterialIcons: true);

      await tester.tap(
        find.descendant(
          of: bottomBarFinder,
          matching: find.bySemanticsLabel('Обучение'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.learn,
      );
      expect(find.text('Начать урок'), findsOneWidget);
      expect(find.text('Темы и грамматика'), findsOneWidget);

      final fullScreenExpectations = <({String route, String title})>[
        (route: AppRoutes.lessonPath('42'), title: 'Choose the translation'),
        (route: AppRoutes.vocabReview, title: 'Повторение слов'),
        (route: AppRoutes.profileLedger, title: 'История кристаллов'),
        (route: AppRoutes.placement, title: 'Тест на определение уровня'),
      ];

      for (final target in fullScreenExpectations) {
        unawaited(dependencies.appRouter.router.push(target.route));
        await tester.pumpAndSettle();

        expect(find.text(target.title), findsWidgets);
        expect(
          GoRouterState.of(tester.element(find.text(target.title).first))
              .uri
              .path,
          target.route,
        );
        expect(find.byType(AppBottomNavBar), findsNothing);
        _assertFlatZeroJargonScreen(tester, checkNoMaterialIcons: true);

        dependencies.appRouter.router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomNavBar), findsOneWidget);
      }

      dependencies.authSessionNotifier.markLoggedOut();
      await tester.pumpAndSettle();

      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.auth,
      );
      expect(find.text('Вход и регистрация'), findsWidgets);
      expect(find.byType(AppBottomNavBar), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.runAsync(dependencies.dispose);
    },
  );
}
