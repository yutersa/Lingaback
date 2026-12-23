import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/league/data/league_local_data_source.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_cubit.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_state.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_local_data_source.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_local_data_source.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_page.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_state.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_local_data_source.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_local_data_source.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _NoopOutboxTransport() implements OutboxTransport {
  @override
  Future<OutboxSendResult> send({
    required String method,
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> payload,
  }) async => const OutboxSendSuccess();
}

final class _FakeReadingRepository() implements ReadingRepository {
  final List<String> startKeys = <String>[];
  final List<String> getSessionIds = <String>[];
  final List<
    ({
      String sessionId,
      int durationSeconds,
      List<ReadingAnswerSubmission> answers,
      String key,
    })
  >
  submitCalls = [];
  final Map<String, ReadingLocalDraft> drafts = <String, ReadingLocalDraft>{};
  late ReadingSessionSnapshot nextStartSession;
  ReadingSessionSnapshot? nextGetSession;
  late ReadingSessionSnapshot nextSubmitSession;

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) async {
    getSessionIds.add(sessionId);
    return Ok(nextGetSession ?? nextStartSession);
  }

  @override
  Future<Result<List<ReadingPassageSummary>, AppFailure>> listPassages({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async => const Ok([]);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> startSession({
    required String passageId,
    required String idempotencyKey,
  }) async {
    startKeys.add(idempotencyKey);
    return Ok(nextStartSession);
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async {
    submitCalls.add((
      sessionId: sessionId,
      durationSeconds: durationSeconds,
      answers: answers,
      key: idempotencyKey,
    ));
    return Ok(nextSubmitSession);
  }

  @override
  Future<ReadingLocalDraft?> loadLocalDraft(String passageId) async =>
      drafts[passageId];

  @override
  Future<void> saveLocalDraft({
    required String passageId,
    required String sessionId,
    required Map<String, List<String>> answersByQuestionId,
    required int elapsedSeconds,
  }) async {
    drafts[passageId] = ReadingLocalDraft(
      passageId: passageId,
      status: ReadingPassageLocalStatus.inProgress,
      sessionId: sessionId,
      answersByQuestionId: Map<String, List<String>>.unmodifiable(
        answersByQuestionId,
      ),
      elapsedSeconds: elapsedSeconds,
    );
  }

  @override
  Future<void> markPassageCompleted({
    required String passageId,
    required double accuracyRatio,
    required DateTime completedAtUtc,
  }) async {
    drafts[passageId] = ReadingLocalDraft(
      passageId: passageId,
      status: ReadingPassageLocalStatus.completed,
      lastAccuracyRatio: accuracyRatio,
      completedAtUtc: completedAtUtc,
    );
  }
}

final class _FakeClaimLeagueRepo() implements LeagueRepository {
  final List<String> claimKeys = <String>[];
  Result<LeagueQuestClaimResult, AppFailure> nextClaim = Err(
    AppFailure.unexpected(),
  );
  late LeagueDashboardSnapshot dashboard;

  @override
  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  }) async {
    claimKeys.add(idempotencyKey);
    return nextClaim;
  }

  @override
  Future<Result<LeagueDashboardSnapshot, AppFailure>> loadDashboard() async =>
      Ok(dashboard);

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHeartRefill({
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

final class _FakePatchProfileRepo() implements ProfileRepository {
  late ProfileSnapshot snapshot;
  final List<({List<String>? interests, UserSessionMode? mode})> patchCalls =
      [];

  @override
  Future<Result<void, AppFailure>> deleteAccount() async =>
      const Ok<void, AppFailure>(null);

  @override
  Future<Result<EconomyLedgerPage, AppFailure>> loadLedger({
    int limit = 50,
    int offset = 0,
  }) async =>
      const Ok(EconomyLedgerPage(entries: [], total: 0, offset: 0, limit: 50));

  @override
  Future<Result<ProfileSnapshot, AppFailure>> loadProfile() async =>
      Ok(snapshot);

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
  }) async {
    patchCalls.add((interests: interests, mode: preferredSessionMode));
    snapshot = ProfileSnapshot(
      user: snapshot.user.copyWith(
        displayName: displayName ?? snapshot.user.displayName,
        interests: interests ?? snapshot.user.interests,
        dailyGoalXp: dailyGoalXp ?? snapshot.user.dailyGoalXp,
      ),
      preferredSessionMode:
          preferredSessionMode ?? snapshot.preferredSessionMode,
    );
    return Ok(snapshot);
  }
}

final class _FakeCoordinator() implements AuthSessionCoordinator {
  @override
  void clearOpenPlacement() {}

  @override
  void markAuthenticated({bool openPlacement = false}) {}

  @override
  void markLoggedOut() {}
}

ReadingPassage _samplePassage() => const ReadingPassage(
  id: 'passage-1',
  title: 'The Silk Road',
  subtitle: 'Trade routes across Eurasia',
  paragraphs: [
    ReadingParagraph(
      id: 'A',
      text: 'Merchants crossed deserts with silk and spices.',
    ),
    ReadingParagraph(
      id: 'B',
      text: 'Ideas and paper making traveled alongside goods.',
    ),
  ],
  wordCount: 920,
  estimatedMinutes: 20,
  primaryInterest: 'culture',
  interestCodes: ['culture', 'travel'],
  cefrLevel: CefrLevel.b2,
  difficultyElo: 1450,
  groups: [
    ReadingQuestionGroup(
      id: 'grp-1',
      sortOrder: 0,
      questionType: 'true_false_ng',
      selectionMode: 'single',
      instruction: 'Decide if statements match the passage.',
      hasWordBank: false,
      options: ['TRUE', 'FALSE', 'NOT GIVEN'],
      questions: [
        ReadingQuestion(
          id: 'q-1',
          questionNumber: 1,
          text: 'Paper making traveled along the Silk Road.',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1420,
        ),
      ],
    ),
    ReadingQuestionGroup(
      id: 'grp-2',
      sortOrder: 1,
      questionType: 'multiple_choice',
      selectionMode: 'multiple',
      instruction: 'Choose TWO items carried by merchants.',
      hasWordBank: false,
      options: ['Silk', 'Spices', 'Coal'],
      questions: [
        ReadingQuestion(
          id: 'q-2',
          questionNumber: 2,
          text: 'Select two traded goods.',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1460,
        ),
      ],
    ),
    ReadingQuestionGroup(
      id: 'grp-3',
      sortOrder: 2,
      questionType: 'short_answer',
      selectionMode: 'single',
      instruction: 'Answer with one word.',
      hasWordBank: false,
      options: [],
      questions: [
        ReadingQuestion(
          id: 'q-3',
          questionNumber: 3,
          text: 'What dry landscape did merchants cross?',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1440,
        ),
      ],
    ),
  ],
);

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  test('wire_mappers supports all 10 LeagueTiers, presets, ordered pairs, and audioText priority', () {
    expect(ContractLeagueTier.values.length, 10);
    for (final tier in ContractLeagueTier.values) {
      expect(contractLeagueTierFromWire(contractLeagueTierToWire(tier)), tier);
    }

    expect(
      encodeMatchingPairs({'b': '2', 'a': '1'}, const ['a', 'b']),
      'a:1,b:2',
    );

    const ex = ExerciseDomainModel(
      id: 'ex-1',
      type: ExerciseType.listening,
      question: 'Listen carefully',
      correctAnswer: 'legacy answer',
      acceptableAnswers: [],
      audioText: 'spoken audio text',
      expectedText: 'fallback expected',
      sentence: 'fallback sentence',
      topic: 'listening',
      level: CefrLevel.b1,
      difficulty: 1200,
    );
    expect(resolveSpeakableText(ex), 'spoken audio text');

    final parsedPreset = sessionPresetFromJson(const {
      'id': 'preset-travel',
      'title_ru': 'Путешествия',
      'title_en': 'Travel',
      'session_mode': 'interest_preset',
      'min_cefr_level': 'A2',
      'recommended_for_levels': ['A2', 'B1'],
      'interest_codes': ['travel'],
      'target_duration_minutes': 8,
      'is_recommended': true,
    });
    expect(parsedPreset.valueOrNull?.id, 'preset-travel');
    expect(
      parsedPreset.valueOrNull?.sessionMode,
      PresetSessionMode.interestPreset,
    );
    expect(parsedPreset.valueOrNull?.isRecommended, isTrue);
  });

  test('ErrorCatalogRegistry resolves RU and EN messages cleanly', () {
    final registry = ErrorCatalogRegistry.fromJsonString(
      jsonEncode({
        'errors': {
          'AUTH_INVALID_CREDENTIALS': {
            'code': 'AUTH_INVALID_CREDENTIALS',
            'http_status': 401,
            'domain': 'auth',
            'retryable': false,
            'client_action': 'show_inline',
            'description_en': 'Invalid credentials',
            'ui_message_ru': 'Неверная почта или пароль.',
            'ui_message_en': 'Invalid email or password.',
          },
        },
      }),
    );
    final failure = registry.resolve(errorCode: 'AUTH_INVALID_CREDENTIALS');
    expect(failure.localizedMessage('ru'), 'Неверная почта или пароль.');
    expect(failure.localizedMessage('en'), 'Invalid email or password.');
  });

  test('SessionModeAdvisor applies CEFR and preference rules', () {
    expect(
      SessionModeAdvisor.shouldRecommendLongReading(
        level: CefrLevel.b2,
        preferredMode: UserSessionMode.auto,
      ),
      isTrue,
    );
    expect(
      SessionModeAdvisor.shouldRecommendLongReading(
        level: CefrLevel.a2,
        preferredMode: UserSessionMode.auto,
      ),
      isFalse,
    );
    expect(
      SessionModeAdvisor.shouldRecommendLongReading(
        level: CefrLevel.a1,
        preferredMode: UserSessionMode.longReading,
      ),
      isTrue,
    );
    expect(
      SessionModeAdvisor.shouldRecommendLongReading(
        level: CefrLevel.c2,
        preferredMode: UserSessionMode.microLesson,
      ),
      isFalse,
    );
  });

  test('pending profile_update preserves daily_goal_xp, interests, and session mode across server syncs, and outbox marks crdt vocab synced', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final learnLocal = LearnLocalDataSource(db);
    final syncLocal = SyncLocalDataSource(db);
    final leagueLocal = LeagueLocalDataSource(db);
    final dispatcher = OutboxDispatcher(
      db: db,
      transport: _NoopOutboxTransport(),
      uuidV7: UuidV7(),
    );
    addTearDown(dispatcher.dispose);

    final user = UserDomainModel.createNew(
      id: 'u-1',
      email: 'u@example.com',
      displayName: 'Иван',
      nativeLanguage: 'ru',
      targetLanguage: 'en',
      eloRating: 1200,
      interests: const ['science', 'culture'],
      dailyGoalXp: 100,
    );
    await learnLocal.upsertProfile(
      user,
      preferredSessionMode: UserSessionMode.longReading,
    );

    dispatcher.setOnline(false);
    await dispatcher.enqueue(
      operationType: OutboxOperationType.profileUpdate,
      httpMethod: 'PATCH',
      endpointPath: '/api/v1/auth/me',
      payload: const {'daily_goal_xp': 100},
    );

    await learnLocal.upsertProfile(
      user.copyWith(dailyGoalXp: 50, interests: const ['daily']),
      preferredSessionMode: UserSessionMode.microLesson,
    );
    await leagueLocal.applyBalance(
      const LeagueBalanceSnapshot(
        gems: 10,
        totalXp: 100,
        dailyXpEarned: 10,
        dailyGoalXp: 30,
        hearts: 5,
        currentStreak: 1,
        longestStreak: 1,
        streakFreezes: 0,
        subscriptionTier: SubscriptionTier.free,
      ),
      userId: 'u-1',
    );
    await syncLocal.reconcileCrdtSuccess(
      userId: 'u-1',
      result: const CrdtSyncResult(
        mergedXpDelta: 0,
        mergedGemsDelta: 0,
        mergedVocabCount: 0,
        balance: CrdtBalanceSnapshot(
          gems: 20,
          totalXp: 150,
          dailyXpEarned: 20,
          dailyGoalXp: 30,
          hearts: 5,
          currentStreak: 2,
          longestStreak: 2,
          streakFreezes: 0,
          subscriptionTier: SubscriptionTier.free,
        ),
      ),
      flushedXpByDevice: const {},
      flushedGemsByDevice: const {},
      flushedVocabUpdatedAtMsById: const {},
    );

    final cachedUser = await learnLocal.readCachedProfile();
    final cachedMode = await learnLocal.readPreferredSessionMode(userId: 'u-1');
    expect(cachedUser?.dailyGoalXp, 100);
    expect(cachedUser?.interests, const ['science', 'culture']);
    expect(cachedMode, UserSessionMode.longReading);

    final vocabLocal = VocabLocalDataSource(db);
    final nowMs = DateTime.utc(2026, 5).millisecondsSinceEpoch;
    await db.customStatement(
      '''
        INSERT INTO local_vocab_items (
          id, user_id, word, translation, next_review_at_ms, updated_at_ms, sync_status
        ) VALUES ('v-1', 'u-1', 'Anchor', 'якорь', ?, ?, 'pending');
        ''',
      [nowMs, nowMs],
    );
    await db.customStatement(
      "DELETE FROM offline_mutation_outbox WHERE operation_type = 'profile_update';",
    );
    dispatcher.setOnline(true);
    await dispatcher.enqueue(
      operationType: OutboxOperationType.crdtSync,
      httpMethod: 'POST',
      endpointPath: '/api/v1/sync/crdt',
      payload: {
        'vocab_updates': [
          {'word': '  anchor '},
        ],
      },
    );
    await dispatcher.drain();
    expect(await vocabLocal.isItemPending('u-1', 'v-1'), isFalse);
  });

  test(
    'ReadingLocalDataSource caches passages and excludes unavailable media',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final readingLocal = ReadingLocalDataSource(db);

      await readingLocal.savePassageDetail(_samplePassage());
      await db.customStatement('''
      INSERT INTO cached_reading_passages (
        id, source_test_id, passage_number, title, subtitle, body_text,
        paragraphs_json, word_count, estimated_minutes, primary_interest,
        interest_codes_json, subtopics_json, cefr_level, difficulty_elo, updated_at_ms
      ) VALUES (
        'p-missing', 'p-missing', 2, 'Diagram passage', '', 'Text',
        '[]', 500, 15, 'science', '["science"]', '[]', 'B2', 1400, 1000
      );
      ''');
      await db.customStatement('''
      INSERT INTO cached_reading_groups (
        id, passage_id, sort_order, question_type, selection_mode, instruction,
        has_word_bank, requires_media, media_status, options_json
      ) VALUES (
        'g-missing', 'p-missing', 0, 'diagram_label', 'single', 'Label',
        0, 1, 'missing_image_text_only', '[]'
      );
      ''');

      final filtered = await readingLocal.readCachedSummaries();
      expect(filtered.map((p) => p.id).toList(), ['passage-1']);
      expect(filtered.single.questionCount, 3);

      final unfiltered = await readingLocal.readCachedSummaries(
        excludeMissingMedia: false,
      );
      expect(unfiltered.length, 2);
    },
  );

  test('LeagueCubit claimQuest and ProfileCubit toggleInterest / selectSessionMode work cleanly', () async {
    final quest = LeagueQuestItem(
      id: 'q-claim',
      actionType: QuestActionType.earnXp,
      targetAmount: 50,
      currentAmount: 50,
      rewardGems: 35,
      isCompleted: true,
      rewardClaimed: false,
      expiresAtUtc: DateTime.utc(2026, 5, 2),
    );
    const balance = LeagueBalanceSnapshot(
      gems: 100,
      totalXp: 300,
      dailyXpEarned: 50,
      dailyGoalXp: 50,
      hearts: 5,
      currentStreak: 3,
      longestStreak: 3,
      streakFreezes: 0,
      subscriptionTier: SubscriptionTier.free,
    );
    final leagueRepo = _FakeClaimLeagueRepo()
      ..dashboard = LeagueDashboardSnapshot(quests: [quest], balance: balance);
    final leagueCubit = LeagueCubit(leagueRepo, UuidV7());
    addTearDown(leagueCubit.close);
    await leagueCubit.load();

    leagueRepo.nextClaim = Err(AppFailure.networkOffline());
    await leagueCubit.claimQuest('q-claim');
    leagueRepo.nextClaim = Ok(
      LeagueQuestClaimResult(
        quest: quest.copyWith(rewardClaimed: true),
        balance: const LeagueBalanceSnapshot(
          gems: 135,
          totalXp: 300,
          dailyXpEarned: 50,
          dailyGoalXp: 50,
          hearts: 5,
          currentStreak: 3,
          longestStreak: 3,
          streakFreezes: 0,
          subscriptionTier: SubscriptionTier.free,
        ),
      ),
    );
    await leagueCubit.claimQuest('q-claim');

    expect(leagueRepo.claimKeys.length, 2);
    expect(leagueRepo.claimKeys[0], leagueRepo.claimKeys[1]);
    final loadedLeague = leagueCubit.state as LeagueLoaded;
    expect(loadedLeague.dashboard.balance.gems, 135);
    expect(loadedLeague.dashboard.quests.single.rewardClaimed, isTrue);

    final profileRepo = _FakePatchProfileRepo()
      ..snapshot = ProfileSnapshot(
        user: UserDomainModel.createNew(
          id: 'u-1',
          email: 'u@example.com',
          displayName: 'Анна',
          nativeLanguage: 'ru',
          targetLanguage: 'en',
          eloRating: 1300,
          interests: const ['daily'],
        ),
      );
    final profileCubit = ProfileCubit(profileRepo, _FakeCoordinator());
    addTearDown(profileCubit.close);
    await profileCubit.load();
    await profileCubit.toggleInterest('science');
    await profileCubit.selectSessionMode(UserSessionMode.longReading);

    final loadedProfile = profileCubit.state as ProfileLoaded;
    expect(loadedProfile.profile.user.interests, ['daily', 'science']);
    expect(
      loadedProfile.profile.preferredSessionMode,
      UserSessionMode.longReading,
    );
  });

  testWidgets(
    'ReadingSessionPage renders adaptive panes, submits answers, and shows explanations',
    (WidgetTester tester) async {
      final passage = _samplePassage();
      final repo = _FakeReadingRepository()
        ..nextStartSession = ReadingSessionSnapshot(
          id: 'rs-1',
          userId: 'u-1',
          status: 'in_progress',
          totalQuestions: 3,
          correctCount: 0,
          accuracyRatio: 0,
          xpEarned: 0,
          gemsAwarded: 0,
          durationSeconds: 0,
          passage: passage,
          evaluations: const [],
          startedAtUtc: DateTime.utc(2026, 5, 1, 10),
        )
        ..nextSubmitSession = ReadingSessionSnapshot(
          id: 'rs-1',
          userId: 'u-1',
          status: 'completed',
          totalQuestions: 3,
          correctCount: 3,
          accuracyRatio: 1.0,
          xpEarned: 45,
          gemsAwarded: 15,
          durationSeconds: 12,
          passage: passage,
          evaluations: const [
            ReadingAnswerEvaluation(
              questionId: 'q-1',
              userAnswers: ['TRUE'],
              correctAnswer: 'TRUE',
              correctAnswers: ['TRUE'],
              isCorrect: true,
              explanation:
                  'Paragraph B confirms paper making traveled along routes.',
              locationInText: 'Paragraph B',
            ),
            ReadingAnswerEvaluation(
              questionId: 'q-2',
              userAnswers: ['Silk', 'Spices'],
              correctAnswer: 'Silk, Spices',
              correctAnswers: ['Silk', 'Spices'],
              isCorrect: true,
            ),
            ReadingAnswerEvaluation(
              questionId: 'q-3',
              userAnswers: ['deserts'],
              correctAnswer: 'deserts',
              correctAnswers: ['deserts'],
              isCorrect: true,
            ),
          ],
          startedAtUtc: DateTime.utc(2026, 5, 1, 10),
          completedAtUtc: DateTime.utc(2026, 5, 1, 10, 12),
        );

      await tester.binding.setSurfaceSize(const Size(1000, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final router = GoRouter(
        initialLocation: '/reading/passage-1',
        routes: [
          GoRoute(
            path: '/reading/:passageId',
            builder: (_, state) => BlocProvider<ReadingSessionCubit>(
              create: (_) {
                final cubit = ReadingSessionCubit(repo, UuidV7());
                unawaited(cubit.load(state.pathParameters['passageId'] ?? ''));
                return cubit;
              },
              child: ReadingSessionPage(
                passageId: state.pathParameters['passageId'] ?? '',
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.dark,
          routerConfig: router,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('The Silk Road'), findsWidgets);
      expect(
        find.text('1. Paper making traveled along the Silk Road.'),
        findsOneWidget,
      );

      await tester.tap(find.text('TRUE'));
      await tester.tap(find.text('Silk'));
      await tester.tap(find.text('Spices'));
      await tester.enterText(find.byType(TextField), 'deserts');
      await tester.pump();

      await tester.tap(find.text('Проверить ответы'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Чтение завершено'), findsOneWidget);
      expect(find.text('Верно: 3 из 3'), findsOneWidget);
      expect(find.text('+45 XP · +15 кристаллов'), findsOneWidget);
      expect(
        find.textContaining('Paragraph B confirms paper making'),
        findsOneWidget,
      );
      expect(find.text('Фрагмент: Paragraph B'), findsOneWidget);
      expect(repo.submitCalls.single.answers.length, 3);
    },
  );

  test('ReadingLocalDataSource persists draft progress across summary refreshes and completion', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final readingLocal = ReadingLocalDataSource(db);
    final passage = _samplePassage();

    await readingLocal.savePassageDetail(passage);
    await readingLocal.saveLocalDraft(
      passageId: passage.id,
      sessionId: 'rs-draft-1',
      answersByQuestionId: const {
        'q-1': ['TRUE'],
        'q-2': ['Silk', 'Spices'],
      },
      elapsedSeconds: 47,
    );

    final draft = await readingLocal.readLocalDraft(passage.id);
    expect(draft, isNotNull);
    expect(draft?.status, ReadingPassageLocalStatus.inProgress);
    expect(draft?.sessionId, 'rs-draft-1');
    expect(draft?.elapsedSeconds, 47);
    expect(draft?.answeredCount, 2);
    expect(draft?.answersByQuestionId['q-2'], const ['Silk', 'Spices']);

    await readingLocal.saveSummaries([
      ReadingPassageSummary(
        id: passage.id,
        title: 'The Silk Road Updated',
        subtitle: passage.subtitle,
        wordCount: 950,
        estimatedMinutes: passage.estimatedMinutes,
        primaryInterest: passage.primaryInterest,
        interestCodes: passage.interestCodes,
        cefrLevel: passage.cefrLevel,
        difficultyElo: passage.difficultyElo,
        questionCount: 3,
        hasUnavailableMedia: false,
      ),
    ]);

    final afterSync = await readingLocal.readLocalDraft(passage.id);
    expect(afterSync?.status, ReadingPassageLocalStatus.inProgress);
    expect(afterSync?.sessionId, 'rs-draft-1');
    expect(afterSync?.elapsedSeconds, 47);

    final summariesInProgress = await readingLocal.readCachedSummaries();
    expect(summariesInProgress.single.title, 'The Silk Road Updated');
    expect(
      summariesInProgress.single.localStatus,
      ReadingPassageLocalStatus.inProgress,
    );
    expect(summariesInProgress.single.localElapsedSeconds, 47);
    expect(summariesInProgress.single.localAnsweredCount, 2);

    final completedAt = DateTime.utc(2026, 5, 2, 12);
    await readingLocal.markPassageCompleted(
      passageId: passage.id,
      accuracyRatio: 0.75,
      completedAtUtc: completedAt,
    );

    final completedDraft = await readingLocal.readLocalDraft(passage.id);
    expect(completedDraft?.status, ReadingPassageLocalStatus.completed);
    expect(completedDraft?.sessionId, isNull);
    expect(completedDraft?.answersByQuestionId, isEmpty);
    expect(completedDraft?.elapsedSeconds, 0);
    expect(completedDraft?.lastAccuracyRatio, 0.75);
    expect(completedDraft?.completedAtUtc, completedAt);

    final summariesCompleted = await readingLocal.readCachedSummaries();
    expect(
      summariesCompleted.single.localStatus,
      ReadingPassageLocalStatus.completed,
    );
    expect(summariesCompleted.single.localLastAccuracyRatio, 0.75);
    expect(summariesCompleted.single.localAnsweredCount, 0);
  });

  testWidgets(
    'ReadingSessionCubit pauses timer without counting background time and resumes saved draft',
    (WidgetTester tester) async {
      final passage = _samplePassage();
      final activeSnapshot = ReadingSessionSnapshot(
        id: 'rs-1',
        userId: 'u-1',
        status: 'in_progress',
        totalQuestions: 3,
        correctCount: 0,
        accuracyRatio: 0,
        xpEarned: 0,
        gemsAwarded: 0,
        durationSeconds: 0,
        passage: passage,
        evaluations: const [],
        startedAtUtc: DateTime.utc(2026, 5, 1, 10),
      );
      final repo = _FakeReadingRepository()
        ..nextStartSession = activeSnapshot
        ..nextGetSession = activeSnapshot
        ..nextSubmitSession = ReadingSessionSnapshot(
          id: 'rs-1',
          userId: 'u-1',
          status: 'completed',
          totalQuestions: 3,
          correctCount: 3,
          accuracyRatio: 1.0,
          xpEarned: 45,
          gemsAwarded: 15,
          durationSeconds: 5,
          passage: passage,
          evaluations: const [],
          startedAtUtc: DateTime.utc(2026, 5, 1, 10),
          completedAtUtc: DateTime.utc(2026, 5, 1, 10, 5),
        );

      final cubit1 = ReadingSessionCubit(repo, UuidV7());
      await cubit1.load('passage-1');
      expect(repo.startKeys.length, 1);

      await tester.pump(const Duration(seconds: 3));
      cubit1.selectSingleOption('q-1', 'TRUE');
      await cubit1.pauseSession();

      final pausedState = cubit1.state as ReadingSessionActive;
      expect(
        pausedState.remaining,
        const Duration(minutes: 20) - const Duration(seconds: 3),
      );

      await tester.pump(const Duration(seconds: 10));
      expect(
        (cubit1.state as ReadingSessionActive).remaining,
        const Duration(minutes: 20) - const Duration(seconds: 3),
      );
      await cubit1.close();

      final cubit2 = ReadingSessionCubit(repo, UuidV7());
      addTearDown(cubit2.close);
      await cubit2.load('passage-1');

      expect(repo.startKeys.length, 1);
      expect(repo.getSessionIds, const ['rs-1']);
      final resumedState = cubit2.state as ReadingSessionActive;
      expect(resumedState.answersByQuestionId['q-1'], const ['TRUE']);
      expect(
        resumedState.remaining,
        const Duration(minutes: 20) - const Duration(seconds: 3),
      );

      await tester.pump(const Duration(seconds: 2));
      await cubit2.submit();

      expect(repo.submitCalls.single.durationSeconds, 5);
    },
  );
}
