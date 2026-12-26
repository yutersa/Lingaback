import 'package:flutter/foundation.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';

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
  final DateTime? cardShownAtUtc,
  final VocabReviewRating? suggestedRating,
  final int sessionXpEarned = 0,
  final bool heartRestoredInSession = false,
  final int? latestHearts,
  final int practiceReviewsToday = 0,
  final int practiceHeartTarget = 3,
  final bool showRequeuedNotice = false,
  final int requeuedNoticeTick = 0,
  final Map<String, int> requeueCountsByItemId = const {},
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
    DateTime? cardShownAtUtc,
    VocabReviewRating? suggestedRating,
    bool clearSuggestedRating = false,
    int? sessionXpEarned,
    bool? heartRestoredInSession,
    int? latestHearts,
    int? practiceReviewsToday,
    int? practiceHeartTarget,
    bool? showRequeuedNotice,
    int? requeuedNoticeTick,
    Map<String, int>? requeueCountsByItemId,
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
    cardShownAtUtc: cardShownAtUtc ?? this.cardShownAtUtc,
    suggestedRating: clearSuggestedRating
        ? null
        : (suggestedRating ?? this.suggestedRating),
    sessionXpEarned: sessionXpEarned ?? this.sessionXpEarned,
    heartRestoredInSession:
        heartRestoredInSession ?? this.heartRestoredInSession,
    latestHearts: latestHearts ?? this.latestHearts,
    practiceReviewsToday: practiceReviewsToday ?? this.practiceReviewsToday,
    practiceHeartTarget: practiceHeartTarget ?? this.practiceHeartTarget,
    showRequeuedNotice: showRequeuedNotice ?? this.showRequeuedNotice,
    requeuedNoticeTick: requeuedNoticeTick ?? this.requeuedNoticeTick,
    requeueCountsByItemId: requeueCountsByItemId ?? this.requeueCountsByItemId,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}

final class const VocabReviewCompleted({
  required final int reviewedCount,
  final bool anyStagedOffline = false,
  final int sessionXpEarned = 0,
  final bool heartRestoredInSession = false,
  final int? latestHearts,
  final int practiceReviewsToday = 0,
  final int practiceHeartTarget = 3,
}) extends VocabReviewState;
