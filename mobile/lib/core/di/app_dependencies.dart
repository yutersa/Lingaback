import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:yazykoved_mobile/core/auth/social_auth_service.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/dictionary/offline_dictionary_service.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/platform/android_platform_bridge.dart';
import 'package:yazykoved_mobile/core/push/push_notification_service.dart';
import 'package:yazykoved_mobile/core/router/app_router.dart';
import 'package:yazykoved_mobile/core/security/haptics_preference_store.dart';
import 'package:yazykoved_mobile/core/security/onboarding_store.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/security/vocab_guide_store.dart';
import 'package:yazykoved_mobile/core/security/voice_preference_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_local_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_remote_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';
import 'package:yazykoved_mobile/features/feedback/data/content_feedback_repository_impl.dart';
import 'package:yazykoved_mobile/features/feedback/domain/content_feedback_models.dart';
import 'package:yazykoved_mobile/features/league/data/league_local_data_source.dart';
import 'package:yazykoved_mobile/features/league/data/league_remote_data_source.dart';
import 'package:yazykoved_mobile/features/league/data/league_repository_impl.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_local_data_source.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_remote_data_source.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_repository_impl.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_local_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_remote_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_repository_impl.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/placement/data/placement_remote_data_source.dart';
import 'package:yazykoved_mobile/features/placement/data/placement_repository_impl.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_repository.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_local_data_source.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_remote_data_source.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_repository_impl.dart';
import 'package:yazykoved_mobile/features/profile/data/progress_stats_repository_impl.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_repository.dart';
import 'package:yazykoved_mobile/features/reading/data/custom_reading_store.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_local_data_source.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_remote_data_source.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_repository_impl.dart';
import 'package:yazykoved_mobile/features/reading/domain/custom_reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/sync/data/connectivity_monitor.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_local_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_remote_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_repository_impl.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/trial/data/secure_guest_trial_store.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';
import 'package:yazykoved_mobile/features/vocab/data/hybrid_vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_local_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_remote_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_repository_impl.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';

final class _RouterAuthSessionCoordinator(final AuthSessionNotifier _notifier)
    implements AuthSessionCoordinator {
  @override
  void markAuthenticated({bool openPlacement = false}) =>
      _notifier.markAuthenticated(openPlacement: openPlacement);

  @override
  void clearOpenPlacement() => _notifier.clearOpenPlacement();

  @override
  void markLoggedOut() => _notifier.markLoggedOut();
}

final class AppDependencies._({
  required final ErrorCatalogRegistry errorCatalogRegistry,
  required final TokenStore tokenStore,
  required final UuidV7 uuidV7,
  required final AppDatabase database,
  required final LocalWipeService localWipeService,
  required final ErrorBannerController errorBannerController,
  required final AuthSessionNotifier authSessionNotifier,
  required final AuthSessionCoordinator authSessionCoordinator,
  required final ApiClient apiClient,
  required final OutboxTransport outboxTransport,
  required final OutboxDispatcher outboxDispatcher,
  required final SpeechSynthesizer speechSynthesizer,
  required final SpeechRecognizer speechRecognizer,
  required final VoicePreferenceStore voicePreferenceStore,
  required final SocialAuthService socialAuthService,
  required final PushNotificationService pushNotificationService,
  required final AndroidPlatformBridge platformBridge,
  required final ConnectivityMonitor connectivityMonitor,
  required final AuthRepository authRepository,
  required final PlacementRepository placementRepository,
  required final LearnRepository learnRepository,
  required final LessonRepository lessonRepository,
  required final SyncRepository syncRepository,
  required final VocabRepository vocabRepository,
  required final VocabLookupRepository vocabLookupRepository,
  required final LeagueRepository leagueRepository,
  required final ProfileRepository profileRepository,
  required final ProgressStatsRepository progressStatsRepository,
  required final ReadingRepository readingRepository,
  required final CustomReadingStore customReadingStore,
  required final GuestTrialStore guestTrialStore,
  required final ContentFeedbackRepository contentFeedbackRepository,
  required final AppRouter appRouter,
}) {
  Future<void>? _disposeFuture;

  static Future<AppDependencies> bootstrap({
    AppDatabase? database,
    TokenStore? tokenStore,
    OnboardingStore? onboardingStore,
    VocabGuideStore? vocabGuideStore,
    HapticsPreferenceStore? hapticsPreferenceStore,
    VoicePreferenceStore? voicePreferenceStore,
    ErrorCatalogRegistry? errorCatalogRegistry,
    ApiClient? apiClient,
    SpeechSynthesizer? speechSynthesizer,
    SpeechRecognizer? speechRecognizer,
    SocialAuthService? socialAuthService,
    PushNotificationService? pushNotificationService,
    AndroidPlatformBridge? platformBridge,
    ConnectivityMonitor? connectivityMonitor,
    AuthRepository? authRepository,
    PlacementRepository? placementRepository,
    LearnRepository? learnRepository,
    LessonRepository? lessonRepository,
    SyncRepository? syncRepository,
    VocabRepository? vocabRepository,
    VocabLookupRepository? vocabLookupRepository,
    LeagueRepository? leagueRepository,
    ProfileRepository? profileRepository,
    ProgressStatsRepository? progressStatsRepository,
    ReadingRepository? readingRepository,
    CustomReadingStore? customReadingStore,
    GuestTrialStore? guestTrialStore,
    ContentFeedbackRepository? contentFeedbackRepository,
    bool startOutbox = true,
  }) async {
    final resolvedTokenStore = tokenStore ?? SecureTokenStore();
    final resolvedOnboardingStore =
        onboardingStore ??
        (database == null && tokenStore == null
            ? SecureOnboardingStore()
            : InMemoryOnboardingStore());
    final resolvedVocabGuideStore =
        vocabGuideStore ??
        (database == null && tokenStore == null
            ? SecureVocabGuideStore()
            : InMemoryVocabGuideStore());
    final resolvedHapticsStore =
        hapticsPreferenceStore ??
        (database == null && tokenStore == null
            ? SecureHapticsPreferenceStore()
            : InMemoryHapticsPreferenceStore());
    final resolvedVoicePreferenceStore =
        voicePreferenceStore ??
        (database == null && tokenStore == null
            ? SecureVoicePreferenceStore()
            : InMemoryVoicePreferenceStore());
    final registryFuture = errorCatalogRegistry != null
        ? Future<ErrorCatalogRegistry>.value(errorCatalogRegistry)
        : ErrorCatalogRegistry.loadFromAsset();
    final hapticsFuture = AppHaptics.initialize(resolvedHapticsStore);
    final accessTokenFuture = resolvedTokenStore.readAccessToken();
    final onboardingFuture = resolvedOnboardingStore.isCompleted();
    await Future.wait<Object?>([
      registryFuture,
      hapticsFuture,
      accessTokenFuture,
      onboardingFuture,
    ]);
    final resolvedRegistry = await registryFuture;
    final accessToken = await accessTokenFuture;
    final onboardingCompleted = await onboardingFuture;
    final uuidV7 = UuidV7();
    final resolvedDatabase = database ?? AppDatabase.production();
    final isAuthenticated = accessToken != null && accessToken.isNotEmpty;
    final authSessionNotifier = AuthSessionNotifier(
      initialAuthenticated: isAuthenticated,
      initialOnboardingCompleted: onboardingCompleted,
    );

    late final ApiClient resolvedApiClient;
    late final OutboxDispatcher outboxDispatcher;
    late final SyncRepository resolvedSyncRepository;
    late final LocalWipeService localWipeService;
    Future<void>? forceLogoutInFlight;

    Future<void> handleForceLogout() {
      final existing = forceLogoutInFlight;
      if (existing != null) {
        return existing;
      }
      final future = () async {
        try {
          await localWipeService.wipeAll();
        } finally {
          authSessionNotifier.markLoggedOut();
          forceLogoutInFlight = null;
        }
      }();
      forceLogoutInFlight = future;
      return future;
    }

    localWipeService = LocalWipeService(
      db: resolvedDatabase,
      tokenStore: resolvedTokenStore,
      onHaltWorkers: () async {
        resolvedApiClient.invalidateSession();
        await resolvedSyncRepository.stop();
        await outboxDispatcher.stop();
      },
      onClearAuxStores: resolvedVocabGuideStore.clear,
    );

    final errorBannerController = ErrorBannerController(
      onForceLogout: () => unawaited(handleForceLogout()),
    );

    resolvedApiClient =
        apiClient ??
        ApiClient(
          tokenStore: resolvedTokenStore,
          errorCatalogRegistry: resolvedRegistry,
          uuidV7: uuidV7,
          onForceLogout: handleForceLogout,
          onAuthRefreshed: () => outboxDispatcher.resumeAfterAuthRefresh(),
          onForceLogoutFailure: (failure, {wipeAlreadyPerformed = false}) =>
              errorBannerController.presentForeground(
                failure,
                triggerForceLogout: !wipeAlreadyPerformed,
              ),
        );

    final outboxTransport = ApiOutboxTransport(resolvedApiClient);
    outboxDispatcher = OutboxDispatcher(
      db: resolvedDatabase,
      transport: outboxTransport,
      uuidV7: uuidV7,
      onForceLogout: handleForceLogout,
    );

    final resolvedSpeechSynthesizer =
        speechSynthesizer ??
        HybridSpeechSynthesizer(
          canPrefetchNeural: () async {
            try {
              final wifiOnly = await resolvedVoicePreferenceStore
                  .readWifiOnly();
              if (!wifiOnly) {
                return true;
              }
              final results = await Connectivity().checkConnectivity();
              return results.contains(ConnectivityResult.wifi) ||
                  results.contains(ConnectivityResult.ethernet);
            } on Object {
              return false;
            }
          },
        );
    final resolvedSpeechRecognizer =
        speechRecognizer ?? HybridSpeechRecognizer();
    final isProductionDefaults = database == null && tokenStore == null;
    final resolvedSocialAuthService =
        socialAuthService ??
        (isProductionDefaults
            ? DefaultSocialAuthService()
            : const NoopSocialAuthService());
    final resolvedPushNotificationService =
        pushNotificationService ??
        (isProductionDefaults
            ? FirebasePushNotificationService(
                apiClient: resolvedApiClient,
                tokenStore: resolvedTokenStore,
                uuidV7: uuidV7,
                voicePreferenceStore: resolvedVoicePreferenceStore,
              )
            : const NoopPushNotificationService());
    final resolvedPlatformBridge =
        platformBridge ??
        (isProductionDefaults
            ? MethodChannelAndroidPlatformBridge()
            : const NoopAndroidPlatformBridge());
    final resolvedCustomReadingStore =
        customReadingStore ??
        (isProductionDefaults
            ? FileCustomReadingStore()
            : InMemoryCustomReadingStore());
    final resolvedGuestTrialStore =
        guestTrialStore ??
        (isProductionDefaults
            ? SecureGuestTrialStore()
            : InMemoryGuestTrialStore());
    final resolvedProgressStatsRepository =
        progressStatsRepository ??
        ProgressStatsRepositoryImpl(resolvedDatabase);
    final resolvedContentFeedbackRepository =
        contentFeedbackRepository ??
        ContentFeedbackRepositoryImpl(resolvedApiClient);
    final authSessionCoordinator = _RouterAuthSessionCoordinator(
      authSessionNotifier,
    );
    final resolvedAuthRepository =
        authRepository ??
        AuthRepositoryImpl(
          remoteDataSource: AuthRemoteDataSource(resolvedApiClient),
          localDataSource: AuthLocalDataSource(resolvedDatabase),
          tokenStore: resolvedTokenStore,
          localWipeService: localWipeService,
          uuidV7: uuidV7,
          socialAuthService: resolvedSocialAuthService,
          onAuthenticated: () async {
            unawaited(resolvedGuestTrialStore.clear());
            if (startOutbox) {
              unawaited(() async {
                try {
                  await resolvedSyncRepository.start();
                  await outboxDispatcher.start();
                } on Object {
                  return;
                }
              }());
            }
            unawaited(resolvedPushNotificationService.initializeAndSync());
          },
          onBeforeLogout:
              resolvedPushNotificationService.unregisterCurrentDevice,
        );
    final resolvedPlacementRepository =
        placementRepository ??
        PlacementRepositoryImpl(
          PlacementRemoteDataSource(resolvedApiClient),
          resolvedDatabase,
        );
    final resolvedLearnRepository =
        learnRepository ??
        LearnRepositoryImpl(
          LearnRemoteDataSource(resolvedApiClient),
          LearnLocalDataSource(resolvedDatabase),
          outboxDispatcher: outboxDispatcher,
          uuidV7: uuidV7,
        );
    final resolvedLessonRepository =
        lessonRepository ??
        LessonRepositoryImpl(
          LessonRemoteDataSource(resolvedApiClient),
          LessonLocalDataSource(
            resolvedDatabase,
            uuidV7: uuidV7,
            outboxDispatcher: outboxDispatcher,
          ),
          tokenStore: resolvedTokenStore,
          uuidV7: uuidV7,
        );
    final resolvedConnectivityMonitor =
        connectivityMonitor ?? ConnectivityPlusMonitor();
    resolvedSyncRepository =
        syncRepository ??
        SyncRepositoryImpl(
          remoteDataSource: SyncRemoteDataSource(resolvedApiClient),
          localDataSource: SyncLocalDataSource(resolvedDatabase),
          outboxDispatcher: outboxDispatcher,
          connectivityMonitor: resolvedConnectivityMonitor,
          tokenStore: resolvedTokenStore,
          uuidV7: uuidV7,
        );
    final vocabRemoteDataSource = VocabRemoteDataSource(resolvedApiClient);
    final resolvedVocabRepository =
        vocabRepository ??
        VocabRepositoryImpl(
          vocabRemoteDataSource,
          VocabLocalDataSource(resolvedDatabase),
          outboxDispatcher: outboxDispatcher,
          tokenStore: resolvedTokenStore,
          uuidV7: uuidV7,
        );
    final resolvedVocabLookupRepository =
        vocabLookupRepository ??
        HybridVocabLookupRepository(
          offlineDictionary: OfflineDictionaryService(),
          remoteDataSource: isProductionDefaults || apiClient != null
              ? vocabRemoteDataSource
              : null,
        );
    final resolvedLeagueRepository =
        leagueRepository ??
        LeagueRepositoryImpl(
          LeagueRemoteDataSource(resolvedApiClient),
          LeagueLocalDataSource(resolvedDatabase),
          outboxDispatcher: outboxDispatcher,
        );
    final resolvedProfileRepository =
        profileRepository ??
        ProfileRepositoryImpl(
          authRepository: resolvedAuthRepository,
          localDataSource: ProfileLocalDataSource(resolvedDatabase),
          remoteDataSource: ProfileRemoteDataSource(resolvedApiClient),
          outboxDispatcher: outboxDispatcher,
        );
    final resolvedReadingRepository =
        readingRepository ??
        ReadingRepositoryImpl(
          ReadingRemoteDataSource(resolvedApiClient),
          ReadingLocalDataSource(
            resolvedDatabase,
            outboxDispatcher: outboxDispatcher,
          ),
          tokenStore: resolvedTokenStore,
          uuidV7: uuidV7,
        );
    final appRouter = AppRouter(
      authSessionNotifier: authSessionNotifier,
      onboardingStore: resolvedOnboardingStore,
      vocabGuideStore: resolvedVocabGuideStore,
      guestTrialStore: resolvedGuestTrialStore,
      speechSynthesizer: resolvedSpeechSynthesizer,
      speechRecognizer: resolvedSpeechRecognizer,
    );

    if (startOutbox && isAuthenticated) {
      unawaited(() async {
        try {
          await resolvedSyncRepository.start();
          await outboxDispatcher.start();
        } on Object {
          return;
        }
      }());
    }
    if (isAuthenticated) {
      unawaited(resolvedPushNotificationService.initializeAndSync());
    }

    return AppDependencies._(
      errorCatalogRegistry: resolvedRegistry,
      tokenStore: resolvedTokenStore,
      uuidV7: uuidV7,
      database: resolvedDatabase,
      localWipeService: localWipeService,
      errorBannerController: errorBannerController,
      authSessionNotifier: authSessionNotifier,
      authSessionCoordinator: authSessionCoordinator,
      apiClient: resolvedApiClient,
      outboxTransport: outboxTransport,
      outboxDispatcher: outboxDispatcher,
      speechSynthesizer: resolvedSpeechSynthesizer,
      speechRecognizer: resolvedSpeechRecognizer,
      voicePreferenceStore: resolvedVoicePreferenceStore,
      socialAuthService: resolvedSocialAuthService,
      pushNotificationService: resolvedPushNotificationService,
      platformBridge: resolvedPlatformBridge,
      connectivityMonitor: resolvedConnectivityMonitor,
      authRepository: resolvedAuthRepository,
      placementRepository: resolvedPlacementRepository,
      learnRepository: resolvedLearnRepository,
      lessonRepository: resolvedLessonRepository,
      syncRepository: resolvedSyncRepository,
      vocabRepository: resolvedVocabRepository,
      vocabLookupRepository: resolvedVocabLookupRepository,
      leagueRepository: resolvedLeagueRepository,
      profileRepository: resolvedProfileRepository,
      progressStatsRepository: resolvedProgressStatsRepository,
      readingRepository: resolvedReadingRepository,
      customReadingStore: resolvedCustomReadingStore,
      guestTrialStore: resolvedGuestTrialStore,
      contentFeedbackRepository: resolvedContentFeedbackRepository,
      appRouter: appRouter,
    );
  }

  Future<void> syncHomeWidget({String localeCode = 'ru'}) async {
    if (!authSessionNotifier.isAuthenticated) {
      return;
    }
    try {
      final result = await progressStatsRepository.loadStats(
        period: ProgressPeriod.days30,
      );
      if (result case Ok(value: final stats)) {
        await platformBridge.updateHomeWidget(
          HomeWidgetSnapshot(
            cefrLevel: cefrToWire(stats.currentLevel),
            currentStreak: stats.currentStreak,
            dailyXpEarned: stats.dailyXpEarned,
            dailyGoalXp: stats.dailyGoalXp,
            dueVocabCount: stats.vocab.dueNowCount,
            localeCode: localeCode,
          ),
        );
      }
    } on Object {
      return;
    }
  }

  Future<int> drainExternalCapturedWords() async {
    if (!authSessionNotifier.isAuthenticated) {
      return 0;
    }
    try {
      final pending = await platformBridge.drainCapturedWords();
      if (pending.isEmpty) {
        return 0;
      }
      var saved = 0;
      for (final item in pending) {
        final result = await vocabRepository.addWord(
          word: item.word,
          translation: item.translation,
          contextSentence: item.contextSentence,
          idempotencyKey: uuidV7.generate(),
        );
        if (result.isOk) {
          saved++;
        }
      }
      if (saved > 0) {
        unawaited(syncHomeWidget());
      }
      return saved;
    } on Object {
      return 0;
    }
  }

  Future<void> dispose() => _disposeFuture ??= _performDispose();

  Future<void> _performDispose() async {
    await syncRepository.dispose();
    await outboxDispatcher.dispose();
    await connectivityMonitor.dispose();
    await speechSynthesizer.dispose();
    await speechRecognizer.dispose();
    await pushNotificationService.dispose();
    platformBridge.dispose();
    appRouter.router.dispose();
    errorBannerController.dispose();
    authSessionNotifier.dispose();
    apiClient.dio.close();
    await database.close();
  }
}
