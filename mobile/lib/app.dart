import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/platform/android_platform_bridge.dart';
import 'package:yazykoved_mobile/core/push/push_notification_service.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/voice_preference_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';
import 'package:yazykoved_mobile/features/feedback/domain/content_feedback_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_repository.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_repository.dart';
import 'package:yazykoved_mobile/features/reading/domain/custom_reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const YazykovedApp({
  required final AppDependencies dependencies,
  final Duration foregroundBannerDuration = const Duration(seconds: 4),
  super.key,
}) extends StatefulWidget {
  @override
  State<YazykovedApp> createState() => _YazykovedAppState();
}

final class _YazykovedAppState()
    extends State<YazykovedApp>
    with WidgetsBindingObserver {
  final ValueNotifier<IncomingPushNotification?> _activePushBanner =
      ValueNotifier<IncomingPushNotification?>(null);
  StreamSubscription<IncomingPushNotification>? _foregroundPushSub;
  StreamSubscription<ExternalLaunchAction>? _externalActionSub;
  ExternalLaunchAction? _pendingExternalAction;
  Timer? _pushBannerTimer;

  void _bindPush(AppDependencies dependencies) {
    dependencies.pushNotificationService.setOnNotificationTap(
      dependencies.appRouter.handlePushRoute,
    );
    _foregroundPushSub = dependencies.pushNotificationService.foregroundMessages
        .listen(_handleForegroundPush, onError: (Object _) {});
    _externalActionSub = dependencies.platformBridge.actions.listen(
      _handleExternalAction,
      onError: (Object _) {},
    );
    dependencies.authSessionNotifier.addListener(_handleAuthSessionChanged);
  }

  void _unbindPush(AppDependencies dependencies) {
    _pushBannerTimer?.cancel();
    _pushBannerTimer = null;
    unawaited(_foregroundPushSub?.cancel());
    _foregroundPushSub = null;
    unawaited(_externalActionSub?.cancel());
    _externalActionSub = null;
    dependencies.authSessionNotifier.removeListener(_handleAuthSessionChanged);
    dependencies.pushNotificationService.setOnNotificationTap(null);
  }

  void _handleAuthSessionChanged() {
    if (!mounted) {
      return;
    }
    if (widget.dependencies.authSessionNotifier.isAuthenticated) {
      unawaited(_syncPlatformBridge());
    }
  }

  void _handleExternalAction(ExternalLaunchAction action) {
    if (!mounted) {
      return;
    }
    final handled = widget.dependencies.appRouter.handleExternalAction(action);
    if (!handled) {
      _pendingExternalAction = action;
    }
  }

  Future<void> _syncPlatformBridge() async {
    final dependencies = widget.dependencies;
    final pending = _pendingExternalAction;
    if (pending != null && dependencies.authSessionNotifier.isAuthenticated) {
      _pendingExternalAction = null;
      dependencies.appRouter.handleExternalAction(pending);
    }
    final initial = await dependencies.platformBridge.consumeInitialAction();
    if (!mounted) {
      return;
    }
    if (initial != null) {
      _handleExternalAction(initial);
    }
    final savedCount = await dependencies.drainExternalCapturedWords();
    if (!mounted) {
      return;
    }
    if (savedCount > 0) {
      final localeCode =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      final l10n = lookupAppLocalizations(
        Locale(localeCode == 'ru' ? 'ru' : 'en'),
      );
      _handleForegroundPush(
        IncomingPushNotification(
          title: l10n.externalWordsSyncedNotice(savedCount),
          body: '',
          route: AppRoutes.vocab,
        ),
      );
    }
    final localeCode =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    await dependencies.syncHomeWidget(localeCode: localeCode);
  }

  void _handleForegroundPush(IncomingPushNotification notification) {
    if (!mounted) {
      return;
    }
    _pushBannerTimer?.cancel();
    _activePushBanner.value = notification;
    _pushBannerTimer = Timer(
      widget.foregroundBannerDuration,
      _dismissPushBanner,
    );
  }

  void _dismissPushBanner() {
    _pushBannerTimer?.cancel();
    _pushBannerTimer = null;
    if (!mounted || _activePushBanner.value == null) {
      return;
    }
    _activePushBanner.value = null;
  }

  void _handleTapPushBanner(IncomingPushNotification notification) {
    _dismissPushBanner();
    AppHaptics.lightTap();
    widget.dependencies.appRouter.handlePushRoute(notification.route);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bindPush(widget.dependencies);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_syncPlatformBridge());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_syncPlatformBridge());
    }
  }

  @override
  void didUpdateWidget(covariant YazykovedApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.dependencies, widget.dependencies)) {
      _unbindPush(oldWidget.dependencies);
      _activePushBanner.value = null;
      _bindPush(widget.dependencies);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unbindPush(widget.dependencies);
    _activePushBanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(
          value: dependencies.authRepository,
        ),
        RepositoryProvider<PlacementRepository>.value(
          value: dependencies.placementRepository,
        ),
        RepositoryProvider<LearnRepository>.value(
          value: dependencies.learnRepository,
        ),
        RepositoryProvider<LessonRepository>.value(
          value: dependencies.lessonRepository,
        ),
        RepositoryProvider<SyncRepository>.value(
          value: dependencies.syncRepository,
        ),
        RepositoryProvider<VocabRepository>.value(
          value: dependencies.vocabRepository,
        ),
        RepositoryProvider<VocabLookupRepository>.value(
          value: dependencies.vocabLookupRepository,
        ),
        RepositoryProvider<LeagueRepository>.value(
          value: dependencies.leagueRepository,
        ),
        RepositoryProvider<ProfileRepository>.value(
          value: dependencies.profileRepository,
        ),
        RepositoryProvider<ProgressStatsRepository>.value(
          value: dependencies.progressStatsRepository,
        ),
        RepositoryProvider<ReadingRepository>.value(
          value: dependencies.readingRepository,
        ),
        RepositoryProvider<CustomReadingStore>.value(
          value: dependencies.customReadingStore,
        ),
        RepositoryProvider<GuestTrialStore>.value(
          value: dependencies.guestTrialStore,
        ),
        RepositoryProvider<AndroidPlatformBridge>.value(
          value: dependencies.platformBridge,
        ),
        RepositoryProvider<ContentFeedbackRepository>.value(
          value: dependencies.contentFeedbackRepository,
        ),
        RepositoryProvider<AuthSessionCoordinator>.value(
          value: dependencies.authSessionCoordinator,
        ),
        RepositoryProvider<UuidV7>.value(value: dependencies.uuidV7),
        RepositoryProvider<SpeechSynthesizer>.value(
          value: dependencies.speechSynthesizer,
        ),
        RepositoryProvider<SpeechRecognizer>.value(
          value: dependencies.speechRecognizer,
        ),
        RepositoryProvider<VoicePreferenceStore>.value(
          value: dependencies.voicePreferenceStore,
        ),
        RepositoryProvider<PushNotificationService>.value(
          value: dependencies.pushNotificationService,
        ),
      ],
      child: BlocProvider<SyncCubit>(
        create: (_) => SyncCubit(
          dependencies.syncRepository,
          onNetworkStatusChanged:
              dependencies.errorBannerController.setNetworkStatus,
          onBannerFailure: dependencies.errorBannerController.presentForeground,
        ),
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          theme: AppTheme.dark,
          routerConfig: dependencies.appRouter.router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => ErrorBannerHost(
            controller: dependencies.errorBannerController,
            child: _ForegroundPushBannerHost(
              notificationListenable: _activePushBanner,
              onTap: _handleTapPushBanner,
              onDismiss: _dismissPushBanner,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _ForegroundPushBannerHost({
  required final ValueNotifier<IncomingPushNotification?>
  notificationListenable,
  required final ValueChanged<IncomingPushNotification> onTap,
  required final VoidCallback onDismiss,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final closeLabel = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    )?.actionClose;

    return Stack(
      children: [
        child,
        ValueListenableBuilder<IncomingPushNotification?>(
          valueListenable: notificationListenable,
          builder: (context, activeNotification, _) {
            if (activeNotification == null) {
              return const SizedBox.shrink();
            }
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Semantics(
                    liveRegion: true,
                    button: activeNotification.route != null,
                    child: Material(
                      color: AppColors.surfaceElevated,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.borderHairline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onTap(activeNotification),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.bell,
                                size: 20,
                                color: SemanticCluster.sky.accent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (activeNotification.title.isNotEmpty)
                                      Text(
                                        activeNotification.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.rowTitle.copyWith(
                                          fontSize: 14,
                                        ),
                                      ),
                                    if (activeNotification.body.isNotEmpty) ...[
                                      if (activeNotification.title.isNotEmpty)
                                        const SizedBox(height: 2),
                                      Text(
                                        activeNotification.body,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 44,
                                height: 44,
                                child: Semantics(
                                  label: closeLabel,
                                  button: true,
                                  child: IconButton(
                                    onPressed: onDismiss,
                                    icon: const Icon(
                                      AppIcons.x,
                                      size: 18,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
