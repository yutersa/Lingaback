import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_repository.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const YazykovedApp({
  required final AppDependencies dependencies,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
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
      RepositoryProvider<LeagueRepository>.value(
        value: dependencies.leagueRepository,
      ),
      RepositoryProvider<ProfileRepository>.value(
        value: dependencies.profileRepository,
      ),
      RepositoryProvider<ReadingRepository>.value(
        value: dependencies.readingRepository,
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
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
}
