import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';

@immutable
sealed class const ReadingListState();

final class const ReadingListLoading() extends ReadingListState;

final class const ReadingListError({required final AppFailure failure})
    extends ReadingListState;

final class const ReadingListReady({
  required final List<ReadingPassageSummary> passages,
  final String? selectedInterest,
  final bool isRefreshing = false,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends ReadingListState {
  ReadingListReady copyWith({
    List<ReadingPassageSummary>? passages,
    String? selectedInterest,
    bool clearSelectedInterest = false,
    bool? isRefreshing,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
  }) => ReadingListReady(
    passages: passages ?? this.passages,
    selectedInterest: clearSelectedInterest
        ? null
        : (selectedInterest ?? this.selectedInterest),
    isRefreshing: isRefreshing ?? this.isRefreshing,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}
