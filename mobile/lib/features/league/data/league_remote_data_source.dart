import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';

final class LeagueRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<LeagueBalanceSnapshot, AppFailure>> fetchBalance() =>
      _apiClient.get<LeagueBalanceSnapshot>(
        '/api/v1/economy/balance',
        decoder: (data) {
          final map = _asJsonMap(data);
          if (map == null) {
            return Err(AppFailure.validation());
          }
          return LeagueBalanceSnapshot.fromJson(map);
        },
      );

  Future<Result<List<LeagueQuestItem>, AppFailure>> fetchQuests() =>
      _apiClient.get<List<LeagueQuestItem>>(
        '/api/v1/economy/quests',
        decoder: (data) {
          final map = _asJsonMap(data);
          if (map case {'quests': final List<Object?> rawQuests}) {
            final parsed = <LeagueQuestItem>[];
            for (final rawQuest in rawQuests) {
              final questMap = _asJsonMap(rawQuest);
              if (questMap == null) {
                return Err(AppFailure.validation());
              }
              switch (LeagueQuestItem.fromJson(questMap)) {
                case Ok(:final value):
                  parsed.add(value);
                case Err(:final failure):
                  return Err(failure);
              }
            }
            return Ok(List<LeagueQuestItem>.unmodifiable(parsed));
          }
          return Err(AppFailure.validation());
        },
      );

  Future<Result<LeagueStandingsSnapshot, AppFailure>> fetchLeague() =>
      _apiClient.get<LeagueStandingsSnapshot>(
        '/api/v1/economy/league',
        decoder: (data) {
          final map = _asJsonMap(data);
          if (map == null) {
            return Err(AppFailure.validation());
          }
          return LeagueStandingsSnapshot.fromJson(map);
        },
      );

  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHearts({
    required String idempotencyKey,
  }) => _apiClient.post<LeagueBalanceSnapshot>(
    '/api/v1/economy/shop/hearts',
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: (data) {
      final map = _asJsonMap(data);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      return LeagueBalanceSnapshot.fromShopPurchaseJson(map);
    },
  );

  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  }) => _apiClient.post<LeagueQuestClaimResult>(
    '/api/v1/economy/quests/${Uri.encodeComponent(questId)}/claim',
    data: const <String, Object?>{},
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: (data) {
      final map = _asJsonMap(data);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      return LeagueQuestClaimResult.fromJson(map);
    },
  );

  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  }) => _apiClient.post<LeagueBalanceSnapshot>(
    '/api/v1/economy/shop/streak-freeze',
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: (data) {
      final map = _asJsonMap(data);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      return LeagueBalanceSnapshot.fromShopPurchaseJson(map);
    },
  );

  static Map<String, Object?>? _asJsonMap(Object? raw) {
    if (raw is Map<Object?, Object?>) {
      return {
        for (final entry in raw.entries)
          if (entry.key case final String k) k: entry.value,
      };
    }
    return null;
  }
}
