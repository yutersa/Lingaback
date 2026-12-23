import 'package:flutter/foundation.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';

@immutable
sealed class const VocabReviewState();

final class const VocabReviewLoading() extends VocabReviewState;

final class const VocabReviewError({required final AppFailure failure})
    extends VocabReviewState;

final class const VocabReviewEmpty() extends VocabReviewState;

final class const VocabReviewActive({
  required final List<VocabItemDomainModel> queue,
  required final int currentIndex,
  final bool isTranslationRevealed = false,
  final bool isSubmitting = false,
  final int reviewedCount = 0,
  final bool anyStagedOffline = false,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends VocabReviewState {
  VocabItemDomainModel get currentItem => queue[currentIndex];

  int get totalCount => queue.length;

  VocabReviewActive copyWith({
    List<VocabItemDomainModel>? queue,
    int? currentIndex,
    bool? isTranslationRevealed,
    bool? isSubmitting,
    int? reviewedCount,
    bool? anyStagedOffline,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
  }) => VocabReviewActive(
    queue: queue ?? this.queue,
    currentIndex: currentIndex ?? this.currentIndex,
    isTranslationRevealed: isTranslationRevealed ?? this.isTranslationRevealed,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    reviewedCount: reviewedCount ?? this.reviewedCount,
    anyStagedOffline: anyStagedOffline ?? this.anyStagedOffline,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}

final class const VocabReviewCompleted({
  required final int reviewedCount,
  final bool anyStagedOffline = false,
}) extends VocabReviewState;
