import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';

@immutable
sealed class const LeagueState();

final class const LeagueLoading() extends LeagueState;

final class const LeagueError({required final AppFailure failure})
    extends LeagueState;

final class const LeagueLoaded({
  required final LeagueDashboardSnapshot dashboard,
  required final DateTime nowUtc,
  final bool isRefreshing = false,
  final bool isPurchasingHearts = false,
  final bool isPurchasingFreeze = false,
  final String? claimingQuestId,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends LeagueState {
  LeagueLoaded copyWith({
    LeagueDashboardSnapshot? dashboard,
    DateTime? nowUtc,
    bool? isRefreshing,
    bool? isPurchasingHearts,
    bool? isPurchasingFreeze,
    String? claimingQuestId,
    bool clearClaimingQuestId = false,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
  }) => LeagueLoaded(
    dashboard: dashboard ?? this.dashboard,
    nowUtc: nowUtc ?? this.nowUtc,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isPurchasingHearts: isPurchasingHearts ?? this.isPurchasingHearts,
    isPurchasingFreeze: isPurchasingFreeze ?? this.isPurchasingFreeze,
    claimingQuestId: clearClaimingQuestId
        ? null
        : (claimingQuestId ?? this.claimingQuestId),
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}
