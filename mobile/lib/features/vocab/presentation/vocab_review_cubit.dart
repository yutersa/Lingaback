import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_state.dart';

final class VocabReviewCubit(
  final VocabRepository _repository,
  final UuidV7 _uuidV7, {
  DateTime Function()? nowUtcProvider,
}) extends Cubit<VocabReviewState> {
  this : super(const VocabReviewLoading());

  static const int maxRequeuesPerCard = 2;

  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;

  String? _pendingKey;
  int? _pendingKeyIndex;
  VocabReviewRating? _pendingKeyRating;

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  static VocabReviewRating _ratingFromGrade(int grade) => switch (grade) {
    4 => VocabReviewRating.easy,
    3 => VocabReviewRating.good,
    2 => VocabReviewRating.hard,
    _ => VocabReviewRating.again,
  };

  Future<void> load() async {
    emit(const VocabReviewLoading());
    final result = await _repository.loadVocab(dueOnly: true);
    if (isClosed) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        if (value.items.isEmpty) {
          emit(const VocabReviewEmpty());
        } else {
          _pendingKey = null;
          _pendingKeyIndex = null;
          _pendingKeyRating = null;
          emit(
            VocabReviewActive(
              queue: value.items,
              currentIndex: 0,
              cardShownAtUtc: _nowUtcProvider(),
            ),
          );
        }
      case Err(:final failure):
        emit(VocabReviewError(failure: failure));
    }
  }

  void revealAnswer() => revealTranslation();

  void revealTranslation() {
    if (state case final VocabReviewActive active) {
      if (active.isTranslationRevealed || active.isSubmitting) {
        return;
      }
      final nowUtc = _nowUtcProvider();
      final shownAt = active.cardShownAtUtc ?? nowUtc;
      final elapsedSeconds = math.max(
        0.0,
        nowUtc.difference(shownAt).inMilliseconds / 1000.0,
      );
      final graded = const ObjectiveQualityGrader().gradeRecall(
        isCorrect: true,
        normativeSeconds: 4.0,
        actualResponseSeconds: elapsedSeconds,
        usedHint: elapsedSeconds > 10.0,
      );
      emit(
        active.copyWith(
          isTranslationRevealed: true,
          suggestedRating: _ratingFromGrade(graded.grade),
          showRequeuedNotice: false,
        ),
      );
    }
  }

  void clearBannerFailure() {
    if (state case final VocabReviewActive active) {
      if (active.bannerFailure == null) {
        return;
      }
      emit(active.copyWith(clearBannerFailure: true));
    }
  }

  Future<void> rateCurrent(VocabReviewRating rating) async {
    final current = state;
    if (current is! VocabReviewActive ||
        !current.isTranslationRevealed ||
        current.isSubmitting) {
      return;
    }

    if (_pendingKey == null ||
        _pendingKeyIndex != current.currentIndex ||
        _pendingKeyRating != rating) {
      _pendingKey = _uuidV7.generate();
      _pendingKeyIndex = current.currentIndex;
      _pendingKeyRating = rating;
    }

    emit(current.copyWith(isSubmitting: true, clearBannerFailure: true));

    final result = await _repository.submitReview(
      item: current.currentItem,
      rating: rating,
      idempotencyKey: _pendingKey ?? _uuidV7.generate(),
    );
    if (isClosed) {
      return;
    }

    final latest = state;
    if (latest is! VocabReviewActive) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        _pendingKey = null;
        _pendingKeyIndex = null;
        _pendingKeyRating = null;
        final nextReviewed = latest.reviewedCount + 1;
        final stagedOffline = latest.anyStagedOffline || value.stagedOffline;
        final nextSessionXp = latest.sessionXpEarned + value.xpAwarded;
        final nextHeartRestored =
            latest.heartRestoredInSession || value.heartRestored;
        final nextHearts = value.hearts ?? latest.latestHearts;
        final nextPracticeDone = value.practiceReviewsToday > 0
            ? value.practiceReviewsToday
            : latest.practiceReviewsToday;
        final nextPracticeTarget = value.practiceHeartTarget > 0
            ? value.practiceHeartTarget
            : latest.practiceHeartTarget;

        var nextQueue = latest.queue;
        var nextRequeueCounts = latest.requeueCountsByItemId;
        var didRequeue = false;

        if (rating == VocabReviewRating.again) {
          final currentCardId = latest.currentItem.id;
          final currentRequeues = nextRequeueCounts[currentCardId] ?? 0;
          if (currentRequeues < maxRequeuesPerCard) {
            nextQueue = List<VocabItemDomainModel>.unmodifiable([
              ...latest.queue,
              value.item,
            ]);
            nextRequeueCounts = Map<String, int>.unmodifiable({
              ...latest.requeueCountsByItemId,
              currentCardId: currentRequeues + 1,
            });
            didRequeue = true;
          }
        }

        final nextIndex = latest.currentIndex + 1;
        if (nextIndex >= nextQueue.length) {
          emit(
            VocabReviewCompleted(
              reviewedCount: nextReviewed,
              anyStagedOffline: stagedOffline,
              sessionXpEarned: nextSessionXp,
              heartRestoredInSession: nextHeartRestored,
              latestHearts: nextHearts,
              practiceReviewsToday: nextPracticeDone,
              practiceHeartTarget: nextPracticeTarget,
            ),
          );
          return;
        }
        emit(
          latest.copyWith(
            queue: nextQueue,
            currentIndex: nextIndex,
            isTranslationRevealed: false,
            isSubmitting: false,
            reviewedCount: nextReviewed,
            anyStagedOffline: stagedOffline,
            cardShownAtUtc: _nowUtcProvider(),
            clearSuggestedRating: true,
            sessionXpEarned: nextSessionXp,
            heartRestoredInSession: nextHeartRestored,
            latestHearts: nextHearts,
            practiceReviewsToday: nextPracticeDone,
            practiceHeartTarget: nextPracticeTarget,
            showRequeuedNotice: didRequeue,
            requeuedNoticeTick: didRequeue
                ? latest.requeuedNoticeTick + 1
                : latest.requeuedNoticeTick,
            requeueCountsByItemId: nextRequeueCounts,
          ),
        );
      case Err(:final failure):
        emit(
          latest.copyWith(
            isSubmitting: false,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }
}
