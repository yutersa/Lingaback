import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';

@immutable
sealed class const ReadingSessionState();

final class const ReadingSessionLoading() extends ReadingSessionState;

final class const ReadingSessionError({required final AppFailure failure})
    extends ReadingSessionState;

final class const ReadingSessionActive({
  required final ReadingSessionSnapshot session,
  required final Map<String, List<String>> answersByQuestionId,
  required final Duration remaining,
  final bool isSubmitting = false,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends ReadingSessionState {
  int get totalQuestionCount {
    var count = 0;
    for (final group in session.passage.groups) {
      count += group.questions.length;
    }
    return count;
  }

  int get answeredCount {
    var count = 0;
    for (final entry in answersByQuestionId.entries) {
      if (entry.value.any((v) => v.trim().isNotEmpty)) {
        count++;
      }
    }
    return count;
  }

  ReadingSessionActive copyWith({
    ReadingSessionSnapshot? session,
    Map<String, List<String>>? answersByQuestionId,
    Duration? remaining,
    bool? isSubmitting,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
  }) => ReadingSessionActive(
    session: session ?? this.session,
    answersByQuestionId: answersByQuestionId ?? this.answersByQuestionId,
    remaining: remaining ?? this.remaining,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}

final class const ReadingSessionCompleted({
  required final ReadingSessionSnapshot session,
  required final Map<String, ReadingAnswerEvaluation> evaluationsByQuestionId,
}) extends ReadingSessionState;
