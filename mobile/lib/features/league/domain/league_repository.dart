import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';

abstract interface class LeagueRepository() {
  Future<Result<LeagueDashboardSnapshot, AppFailure>> loadDashboard();

  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  });

  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHeartRefill({
    required String idempotencyKey,
  });

  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  });
}
