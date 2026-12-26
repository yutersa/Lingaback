import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

enum SyncActivityStatus() {
  idle,
  offline,
  syncing,
  backingOff,
  authPaused,
}

final class const OfflinePackStats({
  required final int cachedExerciseCount,
  required final int cachedPassageCount,
});

final class const SyncStatusSnapshot({
  required final SyncActivityStatus status,
  final int pendingMutationCount = 0,
  final bool hasPendingCrdt = false,
  final int cachedExerciseCount = 0,
  final int cachedPassageCount = 0,
}) {
  bool get isOffline => status == SyncActivityStatus.offline;

  bool get isSyncing => status == SyncActivityStatus.syncing;

  bool get shouldShowBanner => isOffline || isSyncing;

  SyncStatusSnapshot copyWith({
    SyncActivityStatus? status,
    int? pendingMutationCount,
    bool? hasPendingCrdt,
    int? cachedExerciseCount,
    int? cachedPassageCount,
  }) => SyncStatusSnapshot(
    status: status ?? this.status,
    pendingMutationCount: pendingMutationCount ?? this.pendingMutationCount,
    hasPendingCrdt: hasPendingCrdt ?? this.hasPendingCrdt,
    cachedExerciseCount: cachedExerciseCount ?? this.cachedExerciseCount,
    cachedPassageCount: cachedPassageCount ?? this.cachedPassageCount,
  );
}

final class const CrdtCounterSnapshot({
  required final String deviceId,
  required final String userId,
  required final int xpDeltaPending,
  required final int gemsDeltaPending,
  required final int updatedAtMs,
});

final class const CrdtVocabUpdateRecord({
  required final VocabItemDomainModel item,
  required final DateTime updatedAtUtc,
});

final class const CrdtSyncPayload({
  required final String deviceId,
  final Map<String, int> xpGCounter = const {},
  final Map<String, int> gemsGCounter = const {},
  final List<CrdtVocabUpdateRecord> vocabUpdates = const [],
}) {
  bool get isEmpty =>
      xpGCounter.values.every((v) => v <= 0) &&
      gemsGCounter.values.every((v) => v <= 0) &&
      vocabUpdates.isEmpty;

  Map<String, Object?> toJson() => {
    'device_id': deviceId,
    'xp_g_counter': <String, int>{
      for (final entry in xpGCounter.entries)
        if (entry.value > 0) entry.key: entry.value,
    },
    'gems_g_counter': <String, int>{
      for (final entry in gemsGCounter.entries)
        if (entry.value > 0) entry.key: entry.value,
    },
    'vocab_updates': <Map<String, Object?>>[
      for (final update in vocabUpdates)
        vocabItemToCrdtJson(
          update.item,
          updatedAtUtc: update.updatedAtUtc,
          fallbackNextReviewAtUtc: update.updatedAtUtc,
        ),
    ],
  };
}

final class const CrdtBalanceSnapshot({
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
  static Result<CrdtBalanceSnapshot, AppFailure> fromJson(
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
        CrdtBalanceSnapshot(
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
}

final class const CrdtSyncResult({
  required final int mergedXpDelta,
  required final int mergedGemsDelta,
  required final int mergedVocabCount,
  required final CrdtBalanceSnapshot balance,
}) {
  static Result<CrdtSyncResult, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'merged_xp_delta': final int mergedXpDelta,
      'merged_gems_delta': final int mergedGemsDelta,
      'merged_vocab_count': final int mergedVocabCount,
      'balance': final Map<Object?, Object?> rawBalance,
    }) {
      final balanceMap = <String, Object?>{
        for (final entry in rawBalance.entries)
          if (entry.key case final String k) k: entry.value,
      };
      switch (CrdtBalanceSnapshot.fromJson(balanceMap)) {
        case Ok(:final value):
          return Ok(
            CrdtSyncResult(
              mergedXpDelta: mergedXpDelta < 0 ? 0 : mergedXpDelta,
              mergedGemsDelta: mergedGemsDelta < 0 ? 0 : mergedGemsDelta,
              mergedVocabCount: mergedVocabCount < 0 ? 0 : mergedVocabCount,
              balance: value,
            ),
          );
        case Err(:final failure):
          return Err(failure);
      }
    }
    return Err(AppFailure.validation());
  }
}

final class const SyncOutcome({
  required final bool didSync,
  final int mergedXpDelta = 0,
  final int mergedGemsDelta = 0,
  final int mergedVocabCount = 0,
  final bool conflictResolved = false,
});
