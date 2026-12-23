import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_cubit.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_state.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_state.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';

final class _FakeLeagueRepository() implements LeagueRepository {
  Result<LeagueDashboardSnapshot, AppFailure> nextDashboard = Err(
    AppFailure.unexpected(),
  );
  Result<LeagueBalanceSnapshot, AppFailure> nextHeartsResult = Err(
    AppFailure.unexpected(),
  );
  Result<LeagueBalanceSnapshot, AppFailure> nextFreezeResult = Err(
    AppFailure.unexpected(),
  );
  final List<String> heartKeys = <String>[];
  final List<String> freezeKeys = <String>[];

  @override
  Future<Result<LeagueDashboardSnapshot, AppFailure>> loadDashboard() async =>
      nextDashboard;

  @override
  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHeartRefill({
    required String idempotencyKey,
  }) async {
    heartKeys.add(idempotencyKey);
    return nextHeartsResult;
  }

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  }) async {
    freezeKeys.add(idempotencyKey);
    return nextFreezeResult;
  }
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

final class _FakeProfileRepository() implements ProfileRepository {
  Result<ProfileSnapshot, AppFailure> nextProfile = Err(
    AppFailure.unexpected(),
  );
  Result<EconomyLedgerPage, AppFailure> Function(int limit, int offset)?
  onLoadLedger;
  int dailyGoalUpdates = 0;
  Result<void, AppFailure> nextLogout = const Ok<void, AppFailure>(null);
  Result<void, AppFailure> nextDelete = const Ok<void, AppFailure>(null);

  @override
  Future<Result<void, AppFailure>> deleteAccount() async => nextDelete;

  @override
  Future<Result<EconomyLedgerPage, AppFailure>> loadLedger({
    int limit = 50,
    int offset = 0,
  }) async =>
      onLoadLedger?.call(limit, offset) ??
      const Ok(EconomyLedgerPage(entries: [], total: 0, offset: 0, limit: 50));

  @override
  Future<Result<ProfileSnapshot, AppFailure>> loadProfile() async =>
      nextProfile;

  @override
  Future<Result<void, AppFailure>> logout() async => nextLogout;

  @override
  Future<Result<int, AppFailure>> updateLocalDailyGoalXp(
    int dailyGoalXp,
  ) async {
    dailyGoalUpdates++;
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
    if (dailyGoalXp != null) {
      dailyGoalUpdates++;
    }
    if (nextProfile case Ok(:final value)) {
      return Ok(
        ProfileSnapshot(
          user: value.user.copyWith(
            displayName: displayName ?? value.user.displayName,
            interests: interests ?? value.user.interests,
            dailyGoalXp: dailyGoalXp ?? value.user.dailyGoalXp,
          ),
          preferredSessionMode:
              preferredSessionMode ?? value.preferredSessionMode,
        ),
      );
    }
    return nextProfile;
  }
}

void main() {
  final nowUtc = DateTime.utc(2026, 5, 1, 12);

  group('LeagueCubit', () {
    late _FakeLeagueRepository repo;
    const initialBalance = LeagueBalanceSnapshot(
      gems: 400,
      totalXp: 500,
      dailyXpEarned: 30,
      dailyGoalXp: 50,
      hearts: 2,
      currentStreak: 4,
      longestStreak: 10,
      streakFreezes: 1,
      subscriptionTier: SubscriptionTier.free,
    );

    setUp(() {
      repo = _FakeLeagueRepository()
        ..nextDashboard = const Ok(
          LeagueDashboardSnapshot(
            quests: [],
            balance: initialBalance,
            currentUserId: 'user-1',
          ),
        );
    });

    blocTest<LeagueCubit, LeagueState>(
      'reuses Idempotency-Key across retryable shop failures and updates balance on purchase',
      build: () => LeagueCubit(repo, UuidV7(), nowUtcProvider: () => nowUtc),
      act: (cubit) async {
        await cubit.load();
        repo.nextHeartsResult = Err(AppFailure.unexpected(retryable: true));
        await cubit.purchaseHearts();

        repo.nextHeartsResult = const Ok(
          LeagueBalanceSnapshot(
            gems: 300,
            totalXp: 500,
            dailyXpEarned: 30,
            dailyGoalXp: 50,
            hearts: 5,
            currentStreak: 4,
            longestStreak: 10,
            streakFreezes: 1,
            subscriptionTier: SubscriptionTier.free,
          ),
        );
        await cubit.purchaseHearts();

        repo.nextFreezeResult = const Ok(
          LeagueBalanceSnapshot(
            gems: 100,
            totalXp: 500,
            dailyXpEarned: 30,
            dailyGoalXp: 50,
            hearts: 5,
            currentStreak: 4,
            longestStreak: 10,
            streakFreezes: 2,
            subscriptionTier: SubscriptionTier.free,
          ),
        );
        await cubit.purchaseStreakFreeze();
      },
      verify: (cubit) {
        expect(repo.heartKeys.length, 2);
        expect(repo.heartKeys[0], repo.heartKeys[1]);
        expect(repo.freezeKeys.length, 1);
        final state = cubit.state as LeagueLoaded;
        expect(state.dashboard.balance.hearts, 5);
        expect(state.dashboard.balance.streakFreezes, 2);
        expect(state.dashboard.balance.gems, 100);
      },
    );
  });

  group('ProfileCubit & LedgerCubit', () {
    late _FakeProfileRepository profileRepo;
    late _FakeSessionCoordinator coordinator;
    final user = UserDomainModel.createNew(
      id: 'user-1',
      email: 'user@example.com',
      displayName: 'Анна',
      nativeLanguage: 'ru',
      targetLanguage: 'en',
      eloRating: 1150,
    ).copyWith(gems: 250);

    setUp(() {
      coordinator = _FakeSessionCoordinator();
      profileRepo = _FakeProfileRepository()
        ..nextProfile = Ok(ProfileSnapshot(user: user));
    });

    blocTest<ProfileCubit, ProfileState>(
      'updates local daily goal XP and triggers markLoggedOut on deleteAccount',
      build: () => ProfileCubit(profileRepo, coordinator),
      act: (cubit) async {
        await cubit.load();
        await cubit.selectDailyGoalXp(100);
        await cubit.deleteAccount();
      },
      verify: (cubit) {
        expect(profileRepo.dailyGoalUpdates, 1);
        expect(coordinator.loggedOutCount, 1);
        final state = cubit.state as ProfileLoaded;
        expect(state.profile.user.dailyGoalXp, 100);
      },
    );

    blocTest<LedgerCubit, LedgerState>(
      'paginates gem ledger entries via offset and stops at total',
      build: () {
        profileRepo.onLoadLedger = (limit, offset) => Ok(
          EconomyLedgerPage(
            entries: [
              EconomyLedgerEntry(
                id: 'led-$offset',
                operationType: offset == 0
                    ? EconomyOperationType.lessonReward
                    : EconomyOperationType.questReward,
                gemsDelta: offset == 0 ? 25 : 30,
                xpDelta: 20,
                streakFreezesDelta: 0,
                createdAtUtc: nowUtc,
              ),
            ],
            total: 2,
            offset: offset,
            limit: limit,
          ),
        );
        return LedgerCubit(
          profileRepo,
          nowUtcProvider: () => nowUtc,
          pageSize: 1,
        );
      },
      act: (cubit) async {
        await cubit.load();
        await cubit.loadMore();
      },
      verify: (cubit) {
        final state = cubit.state as LedgerLoaded;
        expect(state.currentGems, 250);
        expect(state.entries.length, 2);
        expect(state.hasMore, isFalse);
      },
    );
  });
}
