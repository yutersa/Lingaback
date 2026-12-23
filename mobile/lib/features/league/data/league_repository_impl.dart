import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/league/data/league_local_data_source.dart';
import 'package:yazykoved_mobile/features/league/data/league_remote_data_source.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';

final class LeagueRepositoryImpl(
  final LeagueRemoteDataSource _remoteDataSource,
  final LeagueLocalDataSource _localDataSource, {
  OutboxDispatcher? outboxDispatcher,
}) implements LeagueRepository {
  final OutboxDispatcher? _outboxDispatcher = outboxDispatcher;
  @override
  Future<Result<LeagueDashboardSnapshot, AppFailure>> loadDashboard() async {
    final userId = await _localDataSource.readActiveUserId();
    final (balanceResult, questsResult, leagueResult) = await (
      _remoteDataSource.fetchBalance(),
      _remoteDataSource.fetchQuests(),
      _remoteDataSource.fetchLeague(),
    ).wait;

    final forceLogoutFailure = _firstForceLogout([
      balanceResult,
      questsResult,
      leagueResult,
    ]);
    if (forceLogoutFailure != null) {
      return Err(forceLogoutFailure);
    }

    if (balanceResult case Ok(:final value)) {
      if (userId != null) {
        await _localDataSource.applyBalance(value, userId: userId);
      }

      final List<LeagueQuestItem> quests;
      switch (questsResult) {
        case Ok(value: final remoteQuests):
          quests = remoteQuests;
          if (userId != null) {
            await _localDataSource.saveQuests(userId, remoteQuests);
          }
        case Err():
          quests = userId != null
              ? await _localDataSource.readCachedQuests(userId)
              : const <LeagueQuestItem>[];
      }

      LeagueStandingsSnapshot? standings;
      var leagueUnavailable = false;
      switch (leagueResult) {
        case Ok(value: final remoteStandings):
          standings = remoteStandings;
          await _localDataSource.saveStandings(remoteStandings);
        case Err(failure: final leagueFailure):
          if (leagueFailure.errorCode == 'LEAGUE_NOT_FOUND') {
            leagueUnavailable = true;
            await _localDataSource.clearCachedStandings();
          } else {
            standings = await _localDataSource.readCachedStandings();
          }
      }

      return Ok(
        LeagueDashboardSnapshot(
          quests: quests,
          standings: standings,
          balance: value,
          currentUserId: userId,
          leagueUnavailable: leagueUnavailable,
        ),
      );
    }

    final cachedBalance = await _localDataSource.readCachedBalance();
    if (cachedBalance != null) {
      final cachedQuests = userId != null
          ? await _localDataSource.readCachedQuests(userId)
          : const <LeagueQuestItem>[];
      final cachedStandings = await _localDataSource.readCachedStandings();
      return Ok(
        LeagueDashboardSnapshot(
          quests: cachedQuests,
          standings: cachedStandings,
          balance: cachedBalance,
          currentUserId: userId,
          leagueUnavailable: cachedStandings == null,
          isFromCache: true,
        ),
      );
    }

    return Err(balanceResult.failureOrNull ?? AppFailure.unexpected());
  }

  @override
  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  }) async {
    final result = await _remoteDataSource.claimQuest(
      questId: questId,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        await _localDataSource.applyBalance(value.balance);
        await _localDataSource.markQuestClaimed(questId);
        return Ok(value);
      case Err(:final failure):
        final dispatcher = _outboxDispatcher;
        if (dispatcher != null &&
            (failure.clientAction == ClientAction.queueRetry ||
                failure.errorCode == 'NETWORK_OFFLINE')) {
          await dispatcher.enqueue(
            operationType: OutboxOperationType.questClaim,
            httpMethod: 'POST',
            endpointPath:
                '/api/v1/economy/quests/${Uri.encodeComponent(questId)}/claim',
            payload: const <String, Object?>{},
            idempotencyKey: idempotencyKey,
          );
          await _localDataSource.markQuestClaimed(questId);
          final userId = await _localDataSource.readActiveUserId();
          final balance = await _localDataSource.readCachedBalance();
          final quests = userId != null
              ? await _localDataSource.readCachedQuests(userId)
              : const <LeagueQuestItem>[];
          final claimedQuest = quests
              .where((item) => item.id == questId)
              .firstOrNull;
          if (balance != null && claimedQuest != null) {
            return Ok(
              LeagueQuestClaimResult(
                quest: claimedQuest.copyWith(rewardClaimed: true),
                balance: balance,
              ),
            );
          }
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHeartRefill({
    required String idempotencyKey,
  }) async {
    final result = await _remoteDataSource.purchaseHearts(
      idempotencyKey: idempotencyKey,
    );
    if (result case Ok(:final value)) {
      await _localDataSource.applyBalance(value);
    }
    return result;
  }

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  }) async {
    final result = await _remoteDataSource.purchaseStreakFreeze(
      idempotencyKey: idempotencyKey,
    );
    if (result case Ok(:final value)) {
      await _localDataSource.applyBalance(value);
    }
    return result;
  }

  static AppFailure? _firstForceLogout(
    List<Result<Object?, AppFailure>> results,
  ) {
    for (final result in results) {
      if (result case Err(:final failure)) {
        if (failure.clientAction == ClientAction.forceLogout) {
          return failure;
        }
      }
    }
    return null;
  }
}
