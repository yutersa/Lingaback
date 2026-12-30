import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/push/push_notification_service.dart';
import 'package:yazykoved_mobile/core/router/app_bottom_nav_bar.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/onboarding_store.dart';
import 'package:yazykoved_mobile/core/security/vocab_guide_store.dart';
import 'package:yazykoved_mobile/core/security/voice_preference_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_cubit.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_page.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_cubit.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_page.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_cubit.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_page.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_cubit.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_page.dart';
import 'package:yazykoved_mobile/features/onboarding/presentation/onboarding_page.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_repository.dart';
import 'package:yazykoved_mobile/features/placement/presentation/placement_cubit.dart';
import 'package:yazykoved_mobile/features/placement/presentation/placement_page.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_page.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_page.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_page.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_page.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_page.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_page.dart';

final class AuthSessionNotifier({
  bool initialAuthenticated = false,
  bool initialOnboardingCompleted = true,
}) extends ChangeNotifier {
  bool _isAuthenticated = initialAuthenticated;
  bool _onboardingCompleted = initialOnboardingCompleted;
  bool _openPlacement = false;

  bool get isAuthenticated => _isAuthenticated;
  bool get onboardingCompleted => _onboardingCompleted;
  bool get openPlacement => _openPlacement;

  void markOnboardingCompleted() {
    if (_onboardingCompleted) {
      return;
    }
    _onboardingCompleted = true;
    notifyListeners();
  }

  void markAuthenticated({bool openPlacement = false}) {
    if (_isAuthenticated && _openPlacement == openPlacement) {
      return;
    }
    _isAuthenticated = true;
    _openPlacement = openPlacement;
    notifyListeners();
  }

  void clearOpenPlacement() {
    if (!_openPlacement) {
      return;
    }
    _openPlacement = false;
  }

  void markLoggedOut() {
    if (!_isAuthenticated && !_openPlacement) {
      return;
    }
    _isAuthenticated = false;
    _openPlacement = false;
    notifyListeners();
  }
}

final class AppRouter({
  required final AuthSessionNotifier authSessionNotifier,
  final OnboardingStore? onboardingStore,
  final VocabGuideStore? vocabGuideStore,
  final String initialLocation = AppRoutes.learn,
  GlobalKey<NavigatorState>? rootNavigatorKey,
  final SpeechSynthesizer? speechSynthesizer,
  final SpeechRecognizer? speechRecognizer,
}) {
  final GlobalKey<NavigatorState> _rootNavigatorKey =
      rootNavigatorKey ?? GlobalKey<NavigatorState>(debugLabel: 'root');
  final OnboardingStore _onboardingStore =
      onboardingStore ?? InMemoryOnboardingStore();
  final VocabGuideStore _vocabGuideStore =
      vocabGuideStore ?? InMemoryVocabGuideStore();
  final SpeechSynthesizer? _speechSynthesizer = speechSynthesizer;
  final SpeechRecognizer? _speechRecognizer = speechRecognizer;

  late final GoRouter _router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: authSessionNotifier,
    redirect: (context, state) {
      final isOnboardingRoute = state.matchedLocation == AppRoutes.onboarding;
      final isAuthRoute = state.matchedLocation == AppRoutes.auth;
      if (!authSessionNotifier.isAuthenticated) {
        if (!authSessionNotifier.onboardingCompleted) {
          return isOnboardingRoute ? null : AppRoutes.onboarding;
        }
        if (!isAuthRoute) {
          return AppRoutes.auth;
        }
        return null;
      }
      if (isAuthRoute || isOnboardingRoute) {
        return authSessionNotifier.openPlacement
            ? AppRoutes.placement
            : AppRoutes.learn;
      }
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _MainShellScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.learn,
                builder: (context, state) => BlocProvider<LearnCubit>(
                  create: (context) {
                    final cubit = LearnCubit(
                      context.read<LearnRepository>(),
                      context.read<LessonRepository>(),
                      context.read<UuidV7>(),
                    );
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: const LearnPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.vocab,
                builder: (context, state) => BlocProvider<VocabCubit>(
                  create: (context) {
                    final cubit = VocabCubit(
                      context.read<VocabRepository>(),
                      context.read<UuidV7>(),
                    );
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: VocabPage(
                    speechSynthesizer:
                        _speechSynthesizer ?? context.read<SpeechSynthesizer>(),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.league,
                builder: (context, state) => BlocProvider<LeagueCubit>(
                  create: (context) {
                    final cubit = LeagueCubit(
                      context.read<LeagueRepository>(),
                      context.read<UuidV7>(),
                    );
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: const LeaguePage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => BlocProvider<ProfileCubit>(
                  create: (context) {
                    final resolvedSynthesizer =
                        _speechSynthesizer ?? context.read<SpeechSynthesizer>();
                    final Object syncRepository = context
                        .read<SyncRepository>();
                    final cubit = ProfileCubit(
                      context.read<ProfileRepository>(),
                      context.read<AuthSessionCoordinator>(),
                      speechSynthesizer: switch (resolvedSynthesizer) {
                        final MultiEngineSpeechSynthesizer multiEngine =>
                          multiEngine,
                        _ => null,
                      },
                      voicePreferenceStore: context
                          .read<VoicePreferenceStore>(),
                      pushNotificationService: context
                          .read<PushNotificationService>(),
                      offlinePackPort: switch (syncRepository) {
                        final OfflinePackSyncPort port => port,
                        _ => null,
                      },
                    );
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: const ProfilePage(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.onboarding,
        builder: (context, state) => OnboardingPage(
          onboardingStore: _onboardingStore,
          onFinished: authSessionNotifier.markOnboardingCompleted,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.auth,
        builder: (context, state) => BlocProvider<AuthCubit>(
          create: (context) => AuthCubit(
            authRepository: context.read<AuthRepository>(),
            sessionCoordinator: context.read<AuthSessionCoordinator>(),
            uuidV7: context.read<UuidV7>(),
          ),
          child: const AuthPage(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.placement,
        builder: (context, state) => BlocProvider<PlacementCubit>(
          create: (context) {
            final cubit = PlacementCubit(
              context.read<PlacementRepository>(),
              uuidV7: context.read<UuidV7>(),
            );
            unawaited(cubit.restoreActivePlacement());
            return cubit;
          },
          child: PlacementPage(
            speechSynthesizer:
                _speechSynthesizer ?? context.read<SpeechSynthesizer>(),
            speechRecognizer:
                _speechRecognizer ?? context.read<SpeechRecognizer>(),
            onClearOpenPlacement: authSessionNotifier.clearOpenPlacement,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.lesson,
        builder: (context, state) => BlocProvider<LessonCubit>(
          create: (context) {
            final cubit = LessonCubit(
              context.read<LessonRepository>(),
              context.read<UuidV7>(),
            );
            unawaited(cubit.load(state.pathParameters['lessonId'] ?? ''));
            return cubit;
          },
          child: LessonPage(
            speechSynthesizer:
                _speechSynthesizer ?? context.read<SpeechSynthesizer>(),
            speechRecognizer:
                _speechRecognizer ?? context.read<SpeechRecognizer>(),
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.vocabReview,
        builder: (context, state) => BlocProvider<VocabReviewCubit>(
          create: (context) {
            final cubit = VocabReviewCubit(
              context.read<VocabRepository>(),
              context.read<UuidV7>(),
            );
            unawaited(cubit.load());
            return cubit;
          },
          child: VocabReviewPage(
            guideStore: _vocabGuideStore,
            speechSynthesizer:
                _speechSynthesizer ?? context.read<SpeechSynthesizer>(),
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.profileLedger,
        builder: (context, state) => BlocProvider<LedgerCubit>(
          create: (context) {
            final cubit = LedgerCubit(context.read<ProfileRepository>());
            unawaited(cubit.load());
            return cubit;
          },
          child: const LedgerPage(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.reading,
        builder: (context, state) => BlocProvider<ReadingListCubit>(
          create: (context) {
            final cubit = ReadingListCubit(context.read<ReadingRepository>());
            unawaited(cubit.load());
            return cubit;
          },
          child: const ReadingListPage(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.readingSession,
        builder: (context, state) {
          final passageId = state.pathParameters['passageId'] ?? '';
          return BlocProvider<ReadingSessionCubit>(
            create: (context) {
              final cubit = ReadingSessionCubit(
                context.read<ReadingRepository>(),
                context.read<UuidV7>(),
              );
              unawaited(cubit.load(passageId));
              return cubit;
            },
            child: ReadingSessionPage(passageId: passageId),
          );
        },
      ),
    ],
  );

  GoRouter get router => _router;

  bool handlePushRoute(String? route) {
    final sanitized = FirebasePushNotificationService.sanitizeRoute(route);
    if (sanitized == null || !authSessionNotifier.isAuthenticated) {
      return false;
    }
    switch (sanitized) {
      case AppRoutes.vocabReview || AppRoutes.reading:
        unawaited(_router.push(sanitized));
      case AppRoutes.learn ||
          AppRoutes.vocab ||
          AppRoutes.league ||
          AppRoutes.profile:
        _router.go(sanitized);
      default:
        return false;
    }
    return true;
  }
}

final class const ShellTabScope({
  required final int activeIndex,
  required super.child,
  super.key,
}) extends InheritedWidget {
  static int? maybeActiveIndexOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellTabScope>()?.activeIndex;

  static bool isTabActive(BuildContext context, int branchIndex) {
    final activeIndex = maybeActiveIndexOf(context);
    return activeIndex == null || activeIndex == branchIndex;
  }

  @override
  bool updateShouldNotify(covariant ShellTabScope oldWidget) =>
      oldWidget.activeIndex != activeIndex;
}

final class const _MainShellScaffold({
  required final StatefulNavigationShell navigationShell,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    body: ShellTabScope(
      activeIndex: navigationShell.currentIndex,
      child: navigationShell,
    ),
    bottomNavigationBar: AppBottomNavBar(
      currentIndex: navigationShell.currentIndex,
      onTap: (index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      ),
    ),
  );
}
