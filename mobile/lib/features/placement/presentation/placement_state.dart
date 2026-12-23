import 'package:flutter/foundation.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';

enum PlacementAnswerValidationError() {
  empty,
  tooLong,
}

@immutable
sealed class const PlacementState({final AppFailure? bannerFailure});

final class const PlacementIntro({super.bannerFailure}) extends PlacementState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementIntro &&
          runtimeType == other.runtimeType &&
          bannerFailure == other.bannerFailure;

  @override
  int get hashCode => Object.hash(PlacementIntro, bannerFailure);
}

final class const PlacementLoading({super.bannerFailure})
    extends PlacementState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementLoading &&
          runtimeType == other.runtimeType &&
          bannerFailure == other.bannerFailure;

  @override
  int get hashCode => Object.hash(PlacementLoading, bannerFailure);
}

final class const PlacementQuestionActive({
  required final PlacementSession session,
  required final ExerciseDomainModel exercise,
  required final int questionDisplayedAtMs,
  final String currentAnswer = '',
  final PlacementAnswerValidationError? validationError,
  final String? serverValidationMessage,
  final bool isSubmitting = false,
  final String? pendingAnswerIdempotencyKey,
  super.bannerFailure,
}) extends PlacementState {
  PlacementQuestionActive copyWith({
    PlacementSession? session,
    ExerciseDomainModel? exercise,
    int? questionDisplayedAtMs,
    String? currentAnswer,
    PlacementAnswerValidationError? validationError,
    bool clearValidationError = false,
    String? serverValidationMessage,
    bool clearServerValidationMessage = false,
    bool? isSubmitting,
    String? pendingAnswerIdempotencyKey,
    bool clearPendingAnswerIdempotencyKey = false,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
  }) => PlacementQuestionActive(
    session: session ?? this.session,
    exercise: exercise ?? this.exercise,
    questionDisplayedAtMs: questionDisplayedAtMs ?? this.questionDisplayedAtMs,
    currentAnswer: currentAnswer ?? this.currentAnswer,
    validationError: clearValidationError
        ? null
        : (validationError ?? this.validationError),
    serverValidationMessage: clearServerValidationMessage
        ? null
        : (serverValidationMessage ?? this.serverValidationMessage),
    isSubmitting: isSubmitting ?? this.isSubmitting,
    pendingAnswerIdempotencyKey: clearPendingAnswerIdempotencyKey
        ? null
        : (pendingAnswerIdempotencyKey ?? this.pendingAnswerIdempotencyKey),
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementQuestionActive &&
          runtimeType == other.runtimeType &&
          session.sameValues(other.session) &&
          exercise == other.exercise &&
          questionDisplayedAtMs == other.questionDisplayedAtMs &&
          currentAnswer == other.currentAnswer &&
          validationError == other.validationError &&
          serverValidationMessage == other.serverValidationMessage &&
          isSubmitting == other.isSubmitting &&
          pendingAnswerIdempotencyKey == other.pendingAnswerIdempotencyKey &&
          bannerFailure == other.bannerFailure;

  @override
  int get hashCode => Object.hash(
    session.valueHashCode,
    exercise,
    questionDisplayedAtMs,
    currentAnswer,
    validationError,
    serverValidationMessage,
    isSubmitting,
    pendingAnswerIdempotencyKey,
    bannerFailure,
  );
}

final class const PlacementCompleted({
  required final PlacementSession session,
  super.bannerFailure,
}) extends PlacementState {
  PlacementCompleted copyWith({
    PlacementSession? session,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
  }) => PlacementCompleted(
    session: session ?? this.session,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementCompleted &&
          runtimeType == other.runtimeType &&
          session.sameValues(other.session) &&
          bannerFailure == other.bannerFailure;

  @override
  int get hashCode => Object.hash(session.valueHashCode, bannerFailure);
}

final class const PlacementError({
  required final AppFailure failure,
  super.bannerFailure,
}) extends PlacementState {
  PlacementError copyWith({
    AppFailure? failure,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
  }) => PlacementError(
    failure: failure ?? this.failure,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementError &&
          runtimeType == other.runtimeType &&
          failure == other.failure &&
          bannerFailure == other.bannerFailure;

  @override
  int get hashCode => Object.hash(failure, bannerFailure);
}
