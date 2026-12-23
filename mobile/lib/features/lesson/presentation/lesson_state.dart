import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

@immutable
sealed class const LessonViewState();

final class const LessonLoading() extends LessonViewState;

final class const LessonLoadError(final AppFailure failure)
    extends LessonViewState;

final class const LessonActive({
  required final LessonSessionSnapshot session,
  required final String currentAnswer,
  final LessonEvaluationSnapshot? evaluation,
  final bool isSilenceForgivenessActive = false,
  final bool isSubmitting = false,
}) extends LessonViewState {
  LessonActive copyWith({
    LessonSessionSnapshot? session,
    String? currentAnswer,
    LessonEvaluationSnapshot? evaluation,
    bool clearEvaluation = false,
    bool? isSilenceForgivenessActive,
    bool? isSubmitting,
  }) => LessonActive(
    session: session ?? this.session,
    currentAnswer: currentAnswer ?? this.currentAnswer,
    evaluation: clearEvaluation ? null : (evaluation ?? this.evaluation),
    isSilenceForgivenessActive:
        isSilenceForgivenessActive ?? this.isSilenceForgivenessActive,
    isSubmitting: isSubmitting ?? this.isSubmitting,
  );
}

final class const LessonGameOver({
  required final LessonSessionSnapshot session,
  final bool isRefilling = false,
  final bool isResuming = false,
  final Duration? freezeRemaining,
  final bool canContinueFree = false,
}) extends LessonViewState {
  LessonGameOver copyWith({
    LessonSessionSnapshot? session,
    bool? isRefilling,
    bool? isResuming,
    Duration? freezeRemaining,
    bool clearFreezeRemaining = false,
    bool? canContinueFree,
  }) => LessonGameOver(
    session: session ?? this.session,
    isRefilling: isRefilling ?? this.isRefilling,
    isResuming: isResuming ?? this.isResuming,
    freezeRemaining: clearFreezeRemaining
        ? null
        : (freezeRemaining ?? this.freezeRemaining),
    canContinueFree: canContinueFree ?? this.canContinueFree,
  );
}

final class const LessonCompleted({
  required final LessonSessionSnapshot session,
  final int currentStreak = 0,
  final List<bool> weeklyActivity = const [],
}) extends LessonViewState;
