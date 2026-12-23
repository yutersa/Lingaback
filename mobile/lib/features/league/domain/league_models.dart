import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class const LeagueQuestItem({
  required final String id,
  required final QuestActionType actionType,
  required final int targetAmount,
  required final int currentAmount,
  required final int rewardGems,
  required final bool isCompleted,
  required final bool rewardClaimed,
  required final DateTime expiresAtUtc,
}) {
  double get progress {
    if (targetAmount <= 0) {
      return 0.0;
    }
    return (currentAmount / targetAmount).clamp(0.0, 1.0);
  }

  LeagueQuestItem copyWith({
    int? currentAmount,
    bool? isCompleted,
    bool? rewardClaimed,
  }) => LeagueQuestItem(
    id: id,
    actionType: actionType,
    targetAmount: targetAmount,
    currentAmount: currentAmount ?? this.currentAmount,
    rewardGems: rewardGems,
    isCompleted: isCompleted ?? this.isCompleted,
    rewardClaimed: rewardClaimed ?? this.rewardClaimed,
    expiresAtUtc: expiresAtUtc,
  );

  static Result<LeagueQuestItem, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'action_type': final String rawActionType,
      'target_amount': final int targetAmount,
      'current_amount': final int currentAmount,
      'reward_gems': final int rewardGems,
      'is_completed': final bool isCompleted,
      'reward_claimed': final bool rewardClaimed,
      'expires_at': final String rawExpiresAt,
    }) {
      final actionType = questActionFromWire(rawActionType);
      final expiresAt = DateTime.tryParse(rawExpiresAt);
      if (actionType == null || expiresAt == null || targetAmount < 1) {
        return Err(AppFailure.validation());
      }
      return Ok(
        LeagueQuestItem(
          id: id,
          actionType: actionType,
          targetAmount: targetAmount,
          currentAmount: currentAmount < 0 ? 0 : currentAmount,
          rewardGems: rewardGems < 0 ? 0 : rewardGems,
          isCompleted: isCompleted,
          rewardClaimed: rewardClaimed,
          expiresAtUtc: expiresAt.toUtc(),
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const LeagueParticipant({
  required final String userId,
  required final String displayName,
  required final int weeklyXp,
  required final int rank,
  required final LeagueZone zone,
  required final DateTime lastActivityAtUtc,
}) {
  static Result<LeagueParticipant, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'user_id': final String userId,
      'display_name': final String displayName,
      'weekly_xp': final int weeklyXp,
      'rank': final int rank,
      'zone': final String rawZone,
      'last_activity_at': final String rawLastActivity,
    }) {
      final zone = leagueZoneFromWire(rawZone);
      final lastActivity = DateTime.tryParse(rawLastActivity);
      if (zone == null || lastActivity == null) {
        return Err(AppFailure.validation());
      }
      return Ok(
        LeagueParticipant(
          userId: userId,
          displayName: displayName,
          weeklyXp: weeklyXp < 0 ? 0 : weeklyXp,
          rank: rank.clamp(1, 30),
          zone: zone,
          lastActivityAtUtc: lastActivity.toUtc(),
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const LeagueStandingsSnapshot({
  required final String leagueId,
  required final ContractLeagueTier tier,
  required final int promotionXpThreshold,
  required final int relegationXpThreshold,
  required final DateTime cycleEndsAtUtc,
  required final List<LeagueParticipant> participants,
}) {
  static Result<LeagueStandingsSnapshot, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'league_id': final String leagueId,
      'tier': final String rawTier,
      'promotion_xp_threshold': final int promotionThreshold,
      'relegation_xp_threshold': final int relegationThreshold,
      'cycle_ends_at': final String rawCycleEndsAt,
      'participants': final List<Object?> rawParticipants,
    }) {
      final tier = contractLeagueTierFromWire(rawTier);
      final cycleEndsAt = DateTime.tryParse(rawCycleEndsAt);
      if (tier == null || cycleEndsAt == null) {
        return Err(AppFailure.validation());
      }

      final participants = <LeagueParticipant>[];
      for (final rawParticipant in rawParticipants) {
        if (rawParticipant is! Map<Object?, Object?>) {
          return Err(AppFailure.validation());
        }
        final participantMap = <String, Object?>{
          for (final entry in rawParticipant.entries)
            if (entry.key case final String k) k: entry.value,
        };
        switch (LeagueParticipant.fromJson(participantMap)) {
          case Ok(:final value):
            participants.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }
      participants.sort((a, b) => a.rank.compareTo(b.rank));

      return Ok(
        LeagueStandingsSnapshot(
          leagueId: leagueId,
          tier: tier,
          promotionXpThreshold: promotionThreshold < 0 ? 0 : promotionThreshold,
          relegationXpThreshold: relegationThreshold < 0
              ? 0
              : relegationThreshold,
          cycleEndsAtUtc: cycleEndsAt.toUtc(),
          participants: List<LeagueParticipant>.unmodifiable(participants),
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const LeagueBalanceSnapshot({
  required final int gems,
  required final int totalXp,
  required final int dailyXpEarned,
  required final int dailyGoalXp,
  required final int hearts,
  final DateTime? lastHeartRegenAtUtc,
  required final int currentStreak,
  required final int longestStreak,
  required final int streakFreezes,
  required final SubscriptionTier subscriptionTier,
}) {
  bool get isPremium => subscriptionTier == SubscriptionTier.premium;

  static Result<LeagueBalanceSnapshot, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'gems': final int gems,
      'total_xp': final int totalXp,
      'daily_xp_earned': final int dailyXpEarned,
      'daily_goal_xp': final int dailyGoalXp,
      'hearts': final int hearts,
      'current_streak': final int currentStreak,
      'longest_streak': final int longestStreak,
      'streak_freezes': final int streakFreezes,
      'subscription_tier': final String rawTier,
    }) {
      final tier = subscriptionTierFromWire(rawTier);
      if (tier == null || dailyGoalXp < 1) {
        return Err(AppFailure.validation());
      }

      final DateTime? lastHeartRegenAtUtc;
      switch (json['last_heart_regen_at']) {
        case null:
          lastHeartRegenAtUtc = null;
        case final String rawRegen:
          final parsed = DateTime.tryParse(rawRegen);
          if (parsed == null) {
            return Err(AppFailure.validation());
          }
          lastHeartRegenAtUtc = parsed.toUtc();
        default:
          return Err(AppFailure.validation());
      }

      return Ok(
        LeagueBalanceSnapshot(
          gems: gems < 0 ? 0 : gems,
          totalXp: totalXp < 0 ? 0 : totalXp,
          dailyXpEarned: dailyXpEarned < 0 ? 0 : dailyXpEarned,
          dailyGoalXp: dailyGoalXp,
          hearts: hearts.clamp(0, 5),
          lastHeartRegenAtUtc: lastHeartRegenAtUtc,
          currentStreak: currentStreak < 0 ? 0 : currentStreak,
          longestStreak: longestStreak < 0 ? 0 : longestStreak,
          streakFreezes: streakFreezes.clamp(0, 2),
          subscriptionTier: tier,
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  static Result<LeagueBalanceSnapshot, AppFailure> fromShopPurchaseJson(
    Map<String, Object?> json,
  ) {
    if (json case {'balance': final Map<Object?, Object?> rawBalance}) {
      final balanceMap = <String, Object?>{
        for (final entry in rawBalance.entries)
          if (entry.key case final String k) k: entry.value,
      };
      return fromJson(balanceMap);
    }
    return Err(AppFailure.validation());
  }
}

final class const LeagueQuestClaimResult({
  required final LeagueQuestItem quest,
  required final LeagueBalanceSnapshot balance,
}) {
  static Result<LeagueQuestClaimResult, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'quest': final Map<Object?, Object?> rawQuest,
      'balance': final Map<Object?, Object?> rawBalance,
    }) {
      final questMap = <String, Object?>{
        for (final entry in rawQuest.entries)
          if (entry.key case final String k) k: entry.value,
      };
      final balanceMap = <String, Object?>{
        for (final entry in rawBalance.entries)
          if (entry.key case final String k) k: entry.value,
      };
      switch (LeagueQuestItem.fromJson(questMap)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final quest):
          return LeagueBalanceSnapshot.fromJson(balanceMap).map(
            (balance) => LeagueQuestClaimResult(quest: quest, balance: balance),
          );
      }
    }
    return Err(AppFailure.validation());
  }
}

final class const LeagueDashboardSnapshot({
  required final List<LeagueQuestItem> quests,
  required final LeagueBalanceSnapshot balance,
  final LeagueStandingsSnapshot? standings,
  final String? currentUserId,
  final bool leagueUnavailable = false,
  final bool isFromCache = false,
});
