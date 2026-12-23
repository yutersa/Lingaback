import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_state.dart';

final class VocabReviewCubit(
  final VocabRepository _repository,
  final UuidV7 _uuidV7,
) extends Cubit<VocabReviewState> {
  this : super(const VocabReviewLoading());

  String? _pendingKey;
  int? _pendingKeyIndex;
  VocabReviewRating? _pendingKeyRating;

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
          emit(VocabReviewActive(queue: value.items, currentIndex: 0));
        }
      case Err(:final failure):
        emit(VocabReviewError(failure: failure));
    }
  }

  void revealTranslation() {
    if (state case final VocabReviewActive active) {
      if (active.isTranslationRevealed || active.isSubmitting) {
        return;
      }
      emit(active.copyWith(isTranslationRevealed: true));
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
        final nextIndex = latest.currentIndex + 1;
        final stagedOffline = latest.anyStagedOffline || value.stagedOffline;
        if (nextIndex >= latest.totalCount) {
          emit(
            VocabReviewCompleted(
              reviewedCount: nextReviewed,
              anyStagedOffline: stagedOffline,
            ),
          );
          return;
        }
        emit(
          latest.copyWith(
            currentIndex: nextIndex,
            isTranslationRevealed: false,
            isSubmitting: false,
            reviewedCount: nextReviewed,
            anyStagedOffline: stagedOffline,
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
