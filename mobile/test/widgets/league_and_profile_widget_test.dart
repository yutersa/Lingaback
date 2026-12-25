import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/haptics_preference_store.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_buttons.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_cubit.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_page.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_page.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_page.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final List<RegExp> _bannedJargon = <RegExp>[
  RegExp(r'\bFSRS\b', caseSensitive: false),
  RegExp(r'\bSM-2\b', caseSensitive: false),
  RegExp(r'\bElo\b', caseSensitive: false),
  RegExp(r'\bCAT\b', caseSensitive: false),
  RegExp(r'\bIRT\b', caseSensitive: false),
  RegExp(r'\bDAG\b', caseSensitive: false),
  RegExp('пререквизит', caseSensitive: false),
  RegExp('пиявк', caseSensitive: false),
  RegExp(r'\bleech\b', caseSensitive: false),
  RegExp(r'\bCRDT\b', caseSensitive: false),
  RegExp(r'\boutbox\b', caseSensitive: false),
  RegExp('idempotency_key', caseSensitive: false),
  RegExp('economy_ledger', caseSensitive: false),
  RegExp(r'\bledger\b', caseSensitive: false),
];

void _assertFunctionalFlatZeroJargon(WidgetTester tester) {
  expect(find.byType(SnackBar), findsNothing);
  for (final widget in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration) {
      expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);
    }
  }
  for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
    final iconData = icon.icon;
    if (iconData != null) {
      expect(iconData.fontFamily, isNot('MaterialIcons'));
    }
  }
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final value = text.data ?? text.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedJargon) {
      expect(pattern.hasMatch(value), isFalse, reason: 'Found jargon: $value');
    }
  }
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

final class _FakeLeagueRepository() implements LeagueRepository {
  static const LeagueBalanceSnapshot _balance = LeagueBalanceSnapshot(
    gems: 350,
    totalXp: 900,
    dailyXpEarned: 40,
    dailyGoalXp: 50,
    hearts: 5,
    currentStreak: 7,
    longestStreak: 14,
    streakFreezes: 2,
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
              currentAmount: 40,
              rewardGems: 25,
              isCompleted: false,
              rewardClaimed: false,
              expiresAtUtc: DateTime.utc(2026, 5, 2),
            ),
            LeagueQuestItem(
              id: 'q-2',
              actionType: QuestActionType.completeLessons,
              targetAmount: 2,
              currentAmount: 2,
              rewardGems: 30,
              isCompleted: true,
              rewardClaimed: true,
              expiresAtUtc: DateTime.utc(2026, 5, 2),
            ),
          ],
          standings: LeagueStandingsSnapshot(
            leagueId: 'league-1',
            tier: ContractLeagueTier.diamond,
            promotionXpThreshold: 200,
            relegationXpThreshold: 40,
            cycleEndsAtUtc: DateTime.utc(2026, 5, 4, 18),
            participants: [
              LeagueParticipant(
                userId: 'user-1',
                displayName: 'Анна',
                weeklyXp: 240,
                rank: 1,
                zone: LeagueZone.promotion,
                lastActivityAtUtc: DateTime.utc(2026, 5, 1, 10),
              ),
              LeagueParticipant(
                userId: 'user-8',
                displayName: 'Иван',
                weeklyXp: 110,
                rank: 8,
                zone: LeagueZone.safe,
                lastActivityAtUtc: DateTime.utc(2026, 5, 1, 10),
              ),
              LeagueParticipant(
                userId: 'user-26',
                displayName: 'Олег',
                weeklyXp: 15,
                rank: 26,
                zone: LeagueZone.relegation,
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

final class _FakeSessionCoordinator() implements AuthSessionCoordinator {
  int loggedOutCount = 0;

  @override
  void clearOpenPlacement() {}

  @override
  void markAuthenticated({bool openPlacement = false}) {}

  @override
  void markLoggedOut() {
    loggedOutCount++;
  }
}

final class _FakeProfileRepository(final DateTime nowUtc)
    implements ProfileRepository {
  UserDomainModel _user =
      UserDomainModel.createNew(
        id: 'user-1',
        email: 'anna@example.com',
        displayName: 'Анна Смирнова',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
        eloRating: 1387,
      ).copyWith(
        gems: 350,
        currentStreak: 7,
        longestStreak: 14,
        streakFreezes: 1,
        interests: const ['daily', 'science'],
      );

  @override
  Future<Result<void, AppFailure>> deleteAccount() async =>
      const Ok<void, AppFailure>(null);

  @override
  Future<Result<EconomyLedgerPage, AppFailure>> loadLedger({
    int limit = 50,
    int offset = 0,
  }) async {
    if (offset == 0) {
      return Ok(
        EconomyLedgerPage(
          entries: [
            EconomyLedgerEntry(
              id: 'l-1',
              operationType: EconomyOperationType.lessonReward,
              gemsDelta: 25,
              xpDelta: 20,
              streakFreezesDelta: 0,
              createdAtUtc: nowUtc,
            ),
            EconomyLedgerEntry(
              id: 'l-2',
              operationType: EconomyOperationType.shopHeartRefill,
              gemsDelta: -100,
              xpDelta: 0,
              streakFreezesDelta: 0,
              createdAtUtc: nowUtc.subtract(const Duration(days: 1)),
            ),
          ],
          total: 3,
          offset: 0,
          limit: limit,
        ),
      );
    }
    return Ok(
      EconomyLedgerPage(
        entries: [
          EconomyLedgerEntry(
            id: 'l-3',
            operationType: EconomyOperationType.crdtOfflineSync,
            gemsDelta: 15,
            xpDelta: 30,
            streakFreezesDelta: 0,
            createdAtUtc: nowUtc.subtract(const Duration(days: 4)),
          ),
        ],
        total: 3,
        offset: offset,
        limit: limit,
      ),
    );
  }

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

void main() {
  final nowUtc = DateTime.utc(2026, 5, 1, 12);

  test('ARB files contain zero forbidden algorithmic jargon', () {
    for (final path in const <String>[
      'lib/l10n/app_ru.arb',
      'lib/l10n/app_en.arb',
    ]) {
      final decoded =
          jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
      for (final entry in decoded.entries) {
        if (entry.key.startsWith('@')) {
          continue;
        }
        final value = entry.value.toString();
        for (final pattern in _bannedJargon) {
          expect(
            pattern.hasMatch(value),
            isFalse,
            reason: 'ARB $path key ${entry.key} contains jargon: $value',
          );
        }
      }
    }
  });

  testWidgets(
    'LeaguePage renders quests, 3-zone leaderboard, and shop disabled states cleanly',
    (WidgetTester tester) async {
      final syncRepo = _FakeSyncRepository();
      final leagueRepo = _FakeLeagueRepository();
      addTearDown(syncRepo.dispose);

      await tester.pumpWidget(
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(syncRepo),
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: BlocProvider<LeagueCubit>(
              create: (_) {
                final cubit = LeagueCubit(
                  leagueRepo,
                  UuidV7(),
                  nowUtcProvider: () => nowUtc,
                );
                unawaited(cubit.load());
                return cubit;
              },
              child: const LeaguePage(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Ежедневные задания'), findsOneWidget);
      expect(find.text('Заработать 50 XP'), findsOneWidget);
      expect(find.text('Получено'), findsOneWidget);
      expect(find.text('Алмазная лига'), findsOneWidget);
      expect(find.text('ЗОНА ПОВЫШЕНИЯ'), findsOneWidget);
      expect(find.text('СОХРАНЕНИЕ ЛИГИ'), findsOneWidget);
      expect(find.text('ЗОНА ПОНИЖЕНИЯ'), findsOneWidget);
      expect(find.text('Запас полон'), findsOneWidget);
      expect(find.text('Максимум 2'), findsOneWidget);
      _assertFunctionalFlatZeroJargon(tester);
    },
  );

  testWidgets(
    'ProfilePage hides raw Elo, opens LedgerPage with pagination, and handles logout confirmation',
    (WidgetTester tester) async {
      final syncRepo = _FakeSyncRepository();
      final profileRepo = _FakeProfileRepository(nowUtc);
      final coordinator = _FakeSessionCoordinator();
      addTearDown(syncRepo.dispose);

      final router = GoRouter(
        initialLocation: AppRoutes.profile,
        routes: [
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, _) => BlocProvider<ProfileCubit>(
              create: (_) {
                final cubit = ProfileCubit(profileRepo, coordinator);
                unawaited(cubit.load());
                return cubit;
              },
              child: const ProfilePage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.profileLedger,
            builder: (_, _) => BlocProvider<LedgerCubit>(
              create: (_) {
                final cubit = LedgerCubit(
                  profileRepo,
                  nowUtcProvider: () => nowUtc,
                );
                unawaited(cubit.load());
                return cubit;
              },
              child: const LedgerPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.placement,
            builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(syncRepo),
          child: MaterialApp.router(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Анна Смирнова'), findsOneWidget);
      expect(find.text('B1'), findsOneWidget);
      expect(find.textContaining('1387'), findsNothing);
      expect(find.text('Повседневное общение'), findsOneWidget);
      expect(find.text('Наука и технологии'), findsOneWidget);
      _assertFunctionalFlatZeroJargon(tester);

      final hapticsStore = InMemoryHapticsPreferenceStore();
      AppHaptics.configureForTest(store: hapticsStore);
      addTearDown(AppHaptics.configureForTest);

      await tester.scrollUntilVisible(find.text('Виброотклик'), 200);
      await Scrollable.ensureVisible(
        tester.element(find.text('Виброотклик')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(AppHaptics.isEnabled, isTrue);
      await tester.tap(find.text('Виброотклик'));
      await tester.pumpAndSettle();
      expect(AppHaptics.isEnabled, isFalse);
      expect(await hapticsStore.isEnabled(), isFalse);

      await tester.scrollUntilVisible(find.text('История кристаллов'), -200);
      await Scrollable.ensureVisible(
        tester.element(find.text('История кристаллов')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('История кристаллов'));
      await tester.pumpAndSettle();

      expect(find.text('Награда за урок'), findsOneWidget);
      expect(find.text('+25'), findsOneWidget);
      expect(find.text('Восстановление сердец'), findsOneWidget);
      expect(find.text('\u2212100'), findsOneWidget);
      expect(find.text('Показать ещё'), findsOneWidget);
      _assertFunctionalFlatZeroJargon(tester);

      await tester.tap(find.text('Показать ещё'));
      await tester.pumpAndSettle();
      expect(find.text('Синхронизация офлайн-прогресса'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Удалить аккаунт'), 200);
      expect(find.byType(DestructiveOutlineButton), findsNothing);
      await tester.scrollUntilVisible(find.text('Выйти из аккаунта'), -200);
      await Scrollable.ensureVisible(
        tester.element(find.text('Выйти из аккаунта')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выйти из аккаунта'));
      await tester.pumpAndSettle();
      expect(find.text('Выйти из аккаунта?'), findsOneWidget);
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      expect(coordinator.loggedOutCount, 1);
    },
  );
}
