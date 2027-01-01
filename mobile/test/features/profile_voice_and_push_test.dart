import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/app.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/push/push_notification_service.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/security/vocab_guide_store.dart';
import 'package:yazykoved_mobile/core/security/voice_preference_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_page.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _FakeSessionCoordinator() implements AuthSessionCoordinator {
  @override
  void clearOpenPlacement() {}

  @override
  void markAuthenticated({bool openPlacement = false}) {}

  @override
  void markLoggedOut() {}
}

final class _FakeProfileRepository({
  List<String> initialInterests = const <String>['daily', 'science'],
}) implements ProfileRepository {
  UserDomainModel _user = UserDomainModel.createNew(
    id: 'user-1',
    email: 'anna@example.com',
    displayName: 'Анна Смирнова',
    nativeLanguage: 'ru',
    targetLanguage: 'en',
    eloRating: 1300,
  ).copyWith(interests: initialInterests);

  int updateCalls = 0;

  @override
  Future<Result<void, AppFailure>> deleteAccount() async =>
      const Ok<void, AppFailure>(null);

  @override
  Future<Result<EconomyLedgerPage, AppFailure>> loadLedger({
    int limit = 50,
    int offset = 0,
  }) async => const Ok(
    EconomyLedgerPage(
      entries: <EconomyLedgerEntry>[],
      total: 0,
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
  ) async {
    _user = _user.copyWith(dailyGoalXp: dailyGoalXp);
    return Ok(dailyGoalXp);
  }

  @override
  Future<Result<ProfileSnapshot, AppFailure>> updateProfile({
    String? displayName,
    List<String>? interests,
    int? dailyGoalXp,
    UserSessionMode? preferredSessionMode,
    required String idempotencyKey,
  }) async {
    updateCalls += 1;
    _user = _user.copyWith(
      displayName: displayName ?? _user.displayName,
      interests: interests ?? _user.interests,
      dailyGoalXp: dailyGoalXp ?? _user.dailyGoalXp,
    );
    return Ok(
      ProfileSnapshot(
        user: _user,
        preferredSessionMode:
            preferredSessionMode ?? UserSessionMode.microLesson,
      ),
    );
  }
}

final class _FakeMultiEngineSpeechSynthesizer()
    implements MultiEngineSpeechSynthesizer {
  bool ready = false;
  int sizeBytes = 0;
  bool throwOnDownload = false;
  int downloadCalls = 0;
  int deleteCalls = 0;
  Completer<void>? downloadGate;
  void Function(double progress)? lastProgressCallback;

  @override
  String describeEngine(TtsEngineKind engine) => 'Phonon 31M';

  @override
  Future<bool> isNeuralModelReady() async => ready;

  @override
  Future<int> getNeuralModelSizeBytes() async => ready ? sizeBytes : 0;

  @override
  Future<void> downloadNeuralModel({
    void Function(double progress)? onProgress,
  }) async {
    downloadCalls += 1;
    lastProgressCallback = onProgress;
    onProgress?.call(0.25);
    final gate = downloadGate;
    if (gate != null) {
      await gate.future;
    }
    if (throwOnDownload) {
      throw StateError('download failed');
    }
    onProgress?.call(0.8);
    ready = true;
    sizeBytes = 64 * 1024 * 1024;
    onProgress?.call(1.0);
  }

  @override
  Future<void> deleteNeuralModel() async {
    deleteCalls += 1;
    ready = false;
    sizeBytes = 0;
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {}

  @override
  Future<void> speakWithEngine(
    String text, {
    required TtsEngineKind engine,
    String locale = 'en-US',
    double rate = 1.0,
    void Function(double progress)? onDownloadProgress,
  }) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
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

final class _FakePushNotificationService() implements PushNotificationService {
  final StreamController<IncomingPushNotification> _foregroundController =
      StreamController<IncomingPushNotification>.broadcast();
  void Function(String route)? tapHandler;
  final List<bool> enabledCalls = <bool>[];
  int setTapHandlerCalls = 0;

  @override
  Stream<IncomingPushNotification> get foregroundMessages =>
      _foregroundController.stream;

  void emitForeground(IncomingPushNotification notification) {
    _foregroundController.add(notification);
  }

  void triggerTap(String route) {
    tapHandler?.call(route);
  }

  @override
  void setOnNotificationTap(void Function(String route)? handler) {
    setTapHandlerCalls += 1;
    tapHandler = handler;
  }

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {
    enabledCalls.add(enabled);
  }

  @override
  Future<void> initializeAndSync() async {}

  @override
  Future<void> unregisterCurrentDevice() async {}

  @override
  Future<void> dispose() async {
    tapHandler = null;
    await _foregroundController.close();
  }
}

final class _FakeOfflineSyncRepository()
    implements SyncRepository, OfflinePackSyncPort {
  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();
  OfflinePackStats stats = const OfflinePackStats(
    cachedExerciseCount: 12,
    cachedPassageCount: 2,
  );
  Result<OfflinePackStats, AppFailure> nextDownloadResult = const Ok(
    OfflinePackStats(cachedExerciseCount: 40, cachedPassageCount: 5),
  );
  Completer<void>? downloadGate;
  int downloadCalls = 0;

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

  @override
  Future<OfflinePackStats> loadOfflinePackStats() async => stats;

  @override
  Future<Result<OfflinePackStats, AppFailure>> downloadOfflinePack({
    int exerciseLimit = 40,
    int readingLimit = 5,
  }) async {
    downloadCalls += 1;
    final gate = downloadGate;
    if (gate != null) {
      await gate.future;
    }
    final result = nextDownloadResult;
    if (result case Ok(:final value)) {
      stats = value;
    }
    return result;
  }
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
      ),
      grammar: const GrammarGraphSnapshot(),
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
  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) async =>
      const LessonCompletionContext();

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) async => Err(AppFailure.unexpected());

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
    String? transcript,
    List<String> mispronouncedPhonemes = const <String>[],
    bool? isSilentOrNoise,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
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
  }) async => Ok(
    VocabListSnapshot(items: <VocabItemDomainModel>[_sampleWord], total: 1),
  );

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) async => Ok(VocabReviewOutcome(item: _sampleWord, stagedOffline: false));
}

final class _FakeLeagueRepository() implements LeagueRepository {
  @override
  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LeagueDashboardSnapshot, AppFailure>> loadDashboard() async =>
      Ok(
        LeagueDashboardSnapshot(
          quests: const <LeagueQuestItem>[],
          standings: LeagueStandingsSnapshot(
            leagueId: 'league-1',
            tier: ContractLeagueTier.bronze,
            promotionXpThreshold: 120,
            relegationXpThreshold: 20,
            cycleEndsAtUtc: DateTime.utc(2026, 5, 5, 18),
            participants: const <LeagueParticipant>[],
          ),
          balance: const LeagueBalanceSnapshot(
            gems: 100,
            totalXp: 200,
            dailyXpEarned: 20,
            dailyGoalXp: 50,
            hearts: 5,
            currentStreak: 2,
            longestStreak: 4,
            streakFreezes: 1,
            subscriptionTier: SubscriptionTier.free,
          ),
          currentUserId: 'user-1',
        ),
      );

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHeartRefill({
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

final class _FakeReadingRepository() implements ReadingRepository {
  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) async => Err(AppFailure.unexpected());

  @override
  Future<Result<List<ReadingPassageSummary>, AppFailure>> listPassages({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async => const Ok(<ReadingPassageSummary>[]);

  @override
  Future<ReadingLocalDraft?> loadLocalDraft(String passageId) async => null;

  @override
  Future<void> markPassageCompleted({
    required String passageId,
    required double accuracyRatio,
    required DateTime completedAtUtc,
  }) async {}

  @override
  Future<void> saveLocalDraft({
    required String passageId,
    required String sessionId,
    required Map<String, List<String>> answersByQuestionId,
    required int elapsedSeconds,
  }) async {}

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> startSession({
    required String passageId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

void main() {
  late ErrorCatalogRegistry catalog;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  group('ProfileCubit voice, offline pack, notifications, and interests', () {
    test('voice download reports progress -> ready, guards concurrency, handles error -> missing, and delete -> missing', () async {
      final repo = _FakeProfileRepository();
      final synth = _FakeMultiEngineSpeechSynthesizer();
      final store = InMemoryVoicePreferenceStore();
      final push = _FakePushNotificationService();
      addTearDown(push.dispose);

      final cubit = ProfileCubit(
        repo,
        _FakeSessionCoordinator(),
        speechSynthesizer: synth,
        voicePreferenceStore: store,
        pushNotificationService: push,
      );
      addTearDown(cubit.close);

      await cubit.load();
      final loaded = cubit.state as ProfileLoaded;
      expect(loaded.voiceStatus, ProfileVoiceStatus.missing);
      expect(loaded.voiceSizeBytes, 0);
      expect(loaded.hasVoiceManager, isTrue);

      final gate = Completer<void>();
      synth.downloadGate = gate;

      final firstDownload = cubit.downloadVoice();
      await Future<void>.delayed(Duration.zero);

      final downloading = cubit.state as ProfileLoaded;
      expect(downloading.voiceStatus, ProfileVoiceStatus.downloading);
      expect(downloading.voiceDownloadProgress, closeTo(0.25, 0.001));

      await cubit.downloadVoice();
      expect(synth.downloadCalls, 1);

      synth.lastProgressCallback?.call(0.6);
      expect(
        (cubit.state as ProfileLoaded).voiceDownloadProgress,
        closeTo(0.6, 0.001),
      );

      gate.complete();
      await firstDownload;

      final readyState = cubit.state as ProfileLoaded;
      expect(readyState.voiceStatus, ProfileVoiceStatus.ready);
      expect(readyState.voiceSizeBytes, 64 * 1024 * 1024);
      expect(readyState.voiceDownloadProgress, closeTo(1.0, 0.001));

      await cubit.deleteVoice();
      expect(synth.deleteCalls, 1);
      final afterDelete = cubit.state as ProfileLoaded;
      expect(afterDelete.voiceStatus, ProfileVoiceStatus.missing);
      expect(afterDelete.voiceSizeBytes, 0);

      synth
        ..downloadGate = null
        ..throwOnDownload = true;
      await cubit.downloadVoice();
      final afterError = cubit.state as ProfileLoaded;
      expect(afterError.voiceStatus, ProfileVoiceStatus.missing);
      expect(afterError.voiceSizeBytes, 0);

      synth.throwOnDownload = false;
      await cubit.downloadVoice();
      expect(
        (cubit.state as ProfileLoaded).voiceStatus,
        ProfileVoiceStatus.ready,
      );
    });

    test(
      'wifi-only and notifications persist and delegate to push service',
      () async {
        final repo = _FakeProfileRepository();
        final store = InMemoryVoicePreferenceStore();
        final push = _FakePushNotificationService();
        addTearDown(push.dispose);

        final cubit = ProfileCubit(
          repo,
          _FakeSessionCoordinator(),
          voicePreferenceStore: store,
          pushNotificationService: push,
        );
        addTearDown(cubit.close);

        await cubit.load();
        expect((cubit.state as ProfileLoaded).wifiOnlyVoiceDownload, isTrue);
        expect((cubit.state as ProfileLoaded).notificationsEnabled, isTrue);

        await cubit.setWifiOnly(false);
        expect((cubit.state as ProfileLoaded).wifiOnlyVoiceDownload, isFalse);
        expect(await store.readWifiOnly(), isFalse);

        await cubit.setNotificationsEnabled(false);
        expect((cubit.state as ProfileLoaded).notificationsEnabled, isFalse);
        expect(await store.readNotificationsEnabled(), isFalse);
        expect(push.enabledCalls, <bool>[false]);

        final reloadedCubit = ProfileCubit(
          repo,
          _FakeSessionCoordinator(),
          voicePreferenceStore: store,
          pushNotificationService: push,
        );
        addTearDown(reloadedCubit.close);
        await reloadedCubit.load();
        expect(
          (reloadedCubit.state as ProfileLoaded).wifiOnlyVoiceDownload,
          isFalse,
        );
        expect(
          (reloadedCubit.state as ProfileLoaded).notificationsEnabled,
          isFalse,
        );
      },
    );

    test('offline pack loads stats, refreshes updating -> updated, and surfaces error', () async {
      final repo = _FakeProfileRepository();
      final syncRepo = _FakeOfflineSyncRepository();
      addTearDown(syncRepo.dispose);

      final cubit = ProfileCubit(
        repo,
        _FakeSessionCoordinator(),
        offlinePackPort: syncRepo,
      );
      addTearDown(cubit.close);

      await cubit.load();
      final initial = cubit.state as ProfileLoaded;
      expect(initial.hasOfflinePackPort, isTrue);
      expect(initial.cachedExerciseCount, 12);
      expect(initial.cachedPassageCount, 2);
      expect(initial.offlinePackStatus, ProfileOfflinePackStatus.idle);

      final gate = Completer<void>();
      syncRepo.downloadGate = gate;
      final refreshFuture = cubit.refreshOfflinePack();
      await Future<void>.delayed(Duration.zero);

      expect(
        (cubit.state as ProfileLoaded).offlinePackStatus,
        ProfileOfflinePackStatus.updating,
      );
      await cubit.refreshOfflinePack();
      expect(syncRepo.downloadCalls, 1);

      gate.complete();
      await refreshFuture;

      final updated = cubit.state as ProfileLoaded;
      expect(updated.offlinePackStatus, ProfileOfflinePackStatus.updated);
      expect(updated.cachedExerciseCount, 40);
      expect(updated.cachedPassageCount, 5);

      syncRepo
        ..downloadGate = null
        ..nextDownloadResult = Err(AppFailure.networkOffline());
      await cubit.refreshOfflinePack();
      final failed = cubit.state as ProfileLoaded;
      expect(failed.offlinePackStatus, ProfileOfflinePackStatus.idle);
      expect(failed.bannerFailure?.errorCode, 'NETWORK_OFFLINE');
    });

    test('selecting beyond max 5 interests emits visible feedback instead of silently ignoring', () async {
      final repo = _FakeProfileRepository(
        initialInterests: const <String>[
          'daily',
          'travel',
          'business',
          'culture',
          'legacy_extra',
        ],
      );
      final cubit = ProfileCubit(repo, _FakeSessionCoordinator());
      addTearDown(cubit.close);

      await cubit.load();
      await cubit.toggleInterest('science');

      final afterLimit = cubit.state as ProfileLoaded;
      expect(repo.updateCalls, 0);
      expect(afterLimit.interestsNoticeFailure, isNotNull);
      expect(afterLimit.bannerFailure?.errorCode, 'MAX_INTERESTS_EXCEEDED');
      expect(afterLimit.bannerTick, 1);

      await cubit.toggleInterest('daily');
      final afterRemove = cubit.state as ProfileLoaded;
      expect(repo.updateCalls, 1);
      expect(afterRemove.interestsNoticeFailure, isNull);
    });
  });

  testWidgets(
    'ProfilePage renders voice, offline pack, notifications sections and omits ghost technology chip',
    (WidgetTester tester) async {
      final profileRepo = _FakeProfileRepository(
        initialInterests: const <String>[
          'daily',
          'travel',
          'business',
          'culture',
          'legacy_extra',
        ],
      );
      final synth = _FakeMultiEngineSpeechSynthesizer();
      final store = InMemoryVoicePreferenceStore();
      final push = _FakePushNotificationService();
      final syncRepo = _FakeOfflineSyncRepository();
      addTearDown(push.dispose);
      addTearDown(syncRepo.dispose);

      await tester.pumpWidget(
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(syncRepo),
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: BlocProvider<ProfileCubit>(
              create: (_) {
                final cubit = ProfileCubit(
                  profileRepo,
                  _FakeSessionCoordinator(),
                  speechSynthesizer: synth,
                  voicePreferenceStore: store,
                  pushNotificationService: push,
                  offlinePackPort: syncRepo,
                );
                unawaited(cubit.load());
                return cubit;
              },
              child: const ProfilePage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Наука и технологии'), 200);
      await Scrollable.ensureVisible(
        tester.element(find.text('Наука и технологии')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(find.text('Технологии'), findsNothing);
      expect(find.text('Наука и технологии'), findsOneWidget);

      await tester.tap(find.text('Наука и технологии'));
      await tester.pumpAndSettle();
      expect(
        find.text('Можно выбрать не более 5 тем интересов.'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(find.text('Озвучка и оффлайн'), 200);
      await Scrollable.ensureVisible(
        tester.element(find.text('Озвучка и оффлайн')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(find.text('Озвучка и оффлайн'), findsOneWidget);
      expect(find.text('Скачать голос'), findsNothing);
      expect(find.text('Обновить оффлайн-пак'), findsNothing);

      await tester.scrollUntilVisible(find.text('Напоминания о занятиях'), 200);
      await Scrollable.ensureVisible(
        tester.element(find.text('Напоминания о занятиях')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Уведомления о серии и словах к повторению'),
        findsOneWidget,
      );
      await tester.tap(find.text('Напоминания о занятиях'));
      await tester.pumpAndSettle();
      expect(await store.readNotificationsEnabled(), isFalse);
      expect(push.enabledCalls, <bool>[false]);

      await Scrollable.ensureVisible(
        tester.element(find.text('Озвучка и оффлайн')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Озвучка и оффлайн'));
      await tester.pumpAndSettle();

      expect(find.text('Озвучка и оффлайн-голос'), findsOneWidget);
      expect(
        find.text('Оффлайн-голос не загружен (используется системный)'),
        findsOneWidget,
      );
      expect(find.text('Скачать голос'), findsOneWidget);

      await tester.tap(find.text('Скачать голос'));
      await tester.pumpAndSettle();
      expect(find.text('Оффлайн-голос готов (64,0 МБ)'), findsOneWidget);
      expect(find.text('Удалить кеш голоса'), findsOneWidget);

      await tester.tap(find.text('Удалить кеш голоса'));
      await tester.pumpAndSettle();
      expect(
        find.text('Оффлайн-голос не загружен (используется системный)'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('Загружать голос только по Wi-Fi'),
        200,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Загружать голос только по Wi-Fi')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Загружать голос только по Wi-Fi'));
      await tester.pumpAndSettle();
      expect(await store.readWifiOnly(), isFalse);

      await tester.scrollUntilVisible(find.text('Обновить оффлайн-пак'), 200);
      await Scrollable.ensureVisible(
        tester.element(find.text('Обновить оффлайн-пак')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(find.text('Оффлайн-режим'), findsOneWidget);
      expect(
        find.text('Сохранено локально: 12 заданий, 2 текстов'),
        findsOneWidget,
      );
      await tester.tap(find.text('Обновить оффлайн-пак'));
      await tester.pumpAndSettle();
      expect(
        find.text('Сохранено локально: 40 заданий, 5 текстов'),
        findsOneWidget,
      );
      expect(find.text('Оффлайн-пак обновлён'), findsOneWidget);
    },
  );

  testWidgets(
    'YazykovedApp wires push tap allowlist routing, foreground banner tap + auto-dismiss, and dispose cleanup',
    (WidgetTester tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('ru');
      tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ru')];
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      final db = AppDatabase(NativeDatabase.memory());
      final tokenStore = InMemoryTokenStore();
      final voiceStore = InMemoryVoicePreferenceStore();
      final pushService = _FakePushNotificationService();
      final synth = _FakeMultiEngineSpeechSynthesizer();
      final syncRepo = _FakeOfflineSyncRepository();

      final dependencies = await AppDependencies.bootstrap(
        database: db,
        tokenStore: tokenStore,
        vocabGuideStore: InMemoryVocabGuideStore(seen: true),
        voicePreferenceStore: voiceStore,
        errorCatalogRegistry: catalog,
        speechSynthesizer: synth,
        speechRecognizer: _FakeSpeechRecognizer(),
        pushNotificationService: pushService,
        learnRepository: _FakeLearnRepository(),
        lessonRepository: _FakeLessonRepository(),
        syncRepository: syncRepo,
        vocabRepository: _FakeVocabRepository(),
        leagueRepository: _FakeLeagueRepository(),
        profileRepository: _FakeProfileRepository(),
        readingRepository: _FakeReadingRepository(),
        startOutbox: false,
      );

      await tester.pumpWidget(YazykovedApp(dependencies: dependencies));
      await tester.pumpAndSettle();

      expect(pushService.tapHandler, isNotNull);

      pushService.triggerTap(AppRoutes.profile);
      await tester.pumpAndSettle();
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.auth,
      );

      dependencies.authSessionNotifier.markAuthenticated();
      await tester.pumpAndSettle();
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.learn,
      );

      pushService.triggerTap('/evil/route');
      await tester.pumpAndSettle();
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.learn,
      );

      pushService.triggerTap(AppRoutes.profile);
      await tester.pumpAndSettle();
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.profile,
      );

      pushService.triggerTap(AppRoutes.reading);
      await tester.pumpAndSettle();
      expect(
        dependencies
            .appRouter
            .router
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation,
        AppRoutes.reading,
      );
      expect(dependencies.appRouter.router.canPop(), isTrue);

      dependencies.appRouter.router.pop();
      await tester.pumpAndSettle();
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.profile,
      );

      pushService.emitForeground(
        const IncomingPushNotification(
          title: 'Пора повторить слова',
          body: 'Вас ждут 5 карточек к повторению',
          route: AppRoutes.vocabReview,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Пора повторить слова'), findsOneWidget);
      expect(find.text('Вас ждут 5 карточек к повторению'), findsOneWidget);

      await tester.tap(find.text('Пора повторить слова'));
      await tester.pumpAndSettle();
      expect(find.text('Пора повторить слова'), findsNothing);
      expect(
        dependencies
            .appRouter
            .router
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation,
        AppRoutes.vocabReview,
      );
      expect(dependencies.appRouter.router.canPop(), isTrue);

      dependencies.appRouter.router.pop();
      await tester.pumpAndSettle();

      pushService.emitForeground(
        const IncomingPushNotification(
          title: 'Серия под угрозой',
          body: 'Выполните 1 урок сегодня',
          route: AppRoutes.learn,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Серия под угрозой'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.text('Серия под угрозой'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(pushService.tapHandler, isNull);
      await tester.runAsync(dependencies.dispose);
    },
  );
}
