import 'package:lingua_math_core/src/models/local_date.dart';
import 'package:lingua_math_core/src/models/subscription_tier.dart';
import 'package:lingua_math_core/src/models/user_domain_model.dart';

final class const ShopEconomyEngine() {
  static const int kHeartRefillCostGems = 100;
  static const int kStreakFreezeCostGems = 200;
  static const int kMaxStreakFreezes = 2;

  bool canPurchaseHeartRefill(UserDomainModel user) =>
      !user.isPremium && user.hearts < 5 && user.gems >= kHeartRefillCostGems;

  UserDomainModel? purchaseHeartRefill(
    UserDomainModel user,
    DateTime trustedNowUtc,
  ) {
    if (!canPurchaseHeartRefill(user)) return null;

    return user.copyWith(
      gems: user.gems - kHeartRefillCostGems,
      hearts: 5,
      clearLastHeartRegenTimeUtc: true,
    );
  }

  bool canPurchaseStreakFreeze(UserDomainModel user) =>
      user.streakFreezes < kMaxStreakFreezes &&
      user.gems >= kStreakFreezeCostGems;

  UserDomainModel? purchaseStreakFreeze(UserDomainModel user) {
    if (!canPurchaseStreakFreeze(user)) return null;

    return user.copyWith(
      gems: user.gems - kStreakFreezeCostGems,
      streakFreezes: user.streakFreezes + 1,
    );
  }

  UserDomainModel grantMonthlyProFreezeIfEligible(
    UserDomainModel user,
    LocalDate today,
  ) {
    if (user.subscriptionTier != SubscriptionTier.premium) return user;
    if (user.streakFreezes >= kMaxStreakFreezes) return user;

    final currentMonthKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}';
    if (user.lastProFreezeGrantedMonth == currentMonthKey) return user;

    return user.copyWith(
      streakFreezes: user.streakFreezes + 1,
      lastProFreezeGrantedMonth: currentMonthKey,
    );
  }
}
