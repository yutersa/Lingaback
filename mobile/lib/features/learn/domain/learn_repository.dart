import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';

abstract interface class LearnRepository() {
  Future<Result<LearnDashboardData, AppFailure>> loadDashboard({
    required String regenIdempotencyKey,
  });

  Future<Result<HeartRegenStatus, AppFailure>> refreshHeartRegen({
    required String idempotencyKey,
  });

  Future<Result<EconomyBalanceSnapshot, AppFailure>> refillHeartsFromShop({
    required String idempotencyKey,
  });

  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery({
    required String topicCode,
    required double mastery,
    required String idempotencyKey,
  });
}
