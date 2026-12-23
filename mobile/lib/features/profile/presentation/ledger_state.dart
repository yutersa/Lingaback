import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';

@immutable
sealed class const LedgerState();

final class const LedgerLoading() extends LedgerState;

final class const LedgerError({required final AppFailure failure})
    extends LedgerState;

final class const LedgerLoaded({
  required final List<EconomyLedgerEntry> entries,
  required final int total,
  required final bool hasMore,
  required final int currentGems,
  required final DateTime nowUtc,
  final bool isLoadingMore = false,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends LedgerState {
  LedgerLoaded copyWith({
    List<EconomyLedgerEntry>? entries,
    int? total,
    bool? hasMore,
    int? currentGems,
    DateTime? nowUtc,
    bool? isLoadingMore,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
  }) => LedgerLoaded(
    entries: entries ?? this.entries,
    total: total ?? this.total,
    hasMore: hasMore ?? this.hasMore,
    currentGems: currentGems ?? this.currentGems,
    nowUtc: nowUtc ?? this.nowUtc,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}
