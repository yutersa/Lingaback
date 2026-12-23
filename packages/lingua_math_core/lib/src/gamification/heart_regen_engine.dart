import 'dart:math' as math;

import 'package:lingua_math_core/src/models/user_domain_model.dart';

final class const HeartRegenEngine({
  final int maxHearts = 5,
  final Duration regenInterval = const Duration(hours: 4),
}) {
  UserDomainModel evaluateHeartRegeneration(
    UserDomainModel user,
    DateTime trustedNowUtc,
  ) {
    if (user.isPremium) {
      return user.copyWith(hearts: maxHearts, clearLastHeartRegenTimeUtc: true);
    }

    if (user.hearts >= maxHearts) {
      if (user.lastHeartRegenTimeUtc != null) {
        return user.copyWith(clearLastHeartRegenTimeUtc: true);
      }
      return user;
    }

    final lastRegen = user.lastHeartRegenTimeUtc;
    if (lastRegen == null) {
      return user.copyWith(lastHeartRegenTimeUtc: trustedNowUtc);
    }

    final diffMs = trustedNowUtc.difference(lastRegen).inMilliseconds;
    if (diffMs <= 0) return user;

    final intervalMs = regenInterval.inMilliseconds;
    final heartsGained = diffMs ~/ intervalMs;

    if (heartsGained <= 0) return user;

    final newHearts = math.min(maxHearts, user.hearts + heartsGained);
    if (newHearts >= maxHearts) {
      return user.copyWith(hearts: maxHearts, clearLastHeartRegenTimeUtc: true);
    }

    final elapsedConsumed = Duration(milliseconds: heartsGained * intervalMs);
    final newLastRegenTime = lastRegen.add(elapsedConsumed);

    return user.copyWith(
      hearts: newHearts,
      lastHeartRegenTimeUtc: newLastRegenTime,
    );
  }

  UserDomainModel consumeHeart(UserDomainModel user, DateTime trustedNowUtc) {
    if (user.isPremium) return user;
    if (user.hearts <= 0) return user;

    final newHearts = user.hearts - 1;
    final newLastRegenTime = user.hearts == maxHearts
        ? trustedNowUtc
        : user.lastHeartRegenTimeUtc ?? trustedNowUtc;

    return user.copyWith(
      hearts: newHearts,
      lastHeartRegenTimeUtc: newLastRegenTime,
    );
  }

  UserDomainModel awardPracticeHeart(UserDomainModel user) {
    if (user.isPremium) return user;

    final newHearts = math.min(maxHearts, user.hearts + 1);
    final shouldClearTimer = newHearts >= maxHearts;

    return user.copyWith(
      hearts: newHearts,
      clearLastHeartRegenTimeUtc: shouldClearTimer,
    );
  }
}
