import 'dart:math' as math;

import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

final class const OfflineAnswerOutcome({
  required final LessonEvaluationSnapshot evaluation,
  required final bool shouldRecordAnswer,
  required final UserDomainModel? updatedUser,
});

final class const OfflineAdvanceOutcome({
  required final LessonSessionSnapshot session,
  required final int bonusXp,
  required final bool shouldEnqueueSubmission,
});

final class OfflineLessonRuntime({
  required final String lessonId,
  required final String userId,
  required final bool isPremium,
  required final int initialHearts,
  required final DateTime startedAtUtc,
  required List<ExerciseDomainModel> exercises,
  required final DamerauLevenshteinMatcher matcher,
  required final XpCalculator xpCalculator,
  required final EloIrtCalculator eloCalculator,
  required DateTime nowUtc,
  int indexOffset = 0,
  int baseXpEarned = 0,
  int baseCorrectCount = 0,
  int baseHeartsLost = 0,
  LessonSessionStatus? rehydratedStatus,
  DateTime? rehydratedFreezeExpiresAtUtc,
  bool rehydratedSilenceForgiveness = false,
}) {
  this {
    final slice = _indexOffset < _exercises.length
        ? _exercises.sublist(_indexOffset)
        : const <ExerciseDomainModel>[];
    _machine = LessonStateMachine(
      exercises: slice,
      initialHearts: initialHearts,
      isPremium: isPremium,
      stringMatcher: matcher,
      xpCalculator: xpCalculator,
      startTimeUtc: startedAtUtc,
    )..start(nowUtc);
    if (_rehydratedStatus == LessonSessionStatus.inProgress &&
        _rehydratedSilenceForgiveness &&
        _machine.state is LessonInProgressState) {
      _rehydratedStatus = null;
    }
  }

  factory fromSnapshot({
    required LessonSessionSnapshot snapshot,
    required bool isPremium,
    required DamerauLevenshteinMatcher matcher,
    required XpCalculator xpCalculator,
    required EloIrtCalculator eloCalculator,
    required DateTime nowUtc,
  }) => OfflineLessonRuntime(
    lessonId: snapshot.id,
    userId: snapshot.userId,
    isPremium: isPremium,
    initialHearts: snapshot.remainingHearts,
    startedAtUtc: snapshot.startedAtUtc,
    exercises: snapshot.exercises,
    matcher: matcher,
    xpCalculator: xpCalculator,
    eloCalculator: eloCalculator,
    nowUtc: nowUtc,
    indexOffset: snapshot.currentIndex.clamp(0, snapshot.exercises.length),
    baseXpEarned: snapshot.xpEarned,
    baseCorrectCount: snapshot.correctCount,
    baseHeartsLost: snapshot.heartsLost,
    rehydratedStatus: snapshot.status == LessonSessionStatus.inProgress
        ? null
        : snapshot.status,
    rehydratedFreezeExpiresAtUtc: snapshot.freezeExpiresAtUtc,
    rehydratedSilenceForgiveness: snapshot.hasUsedSilenceForgiveness,
  );

  List<ExerciseDomainModel> _exercises = List<ExerciseDomainModel>.of(
    exercises,
  );
  late LessonStateMachine _machine;
  int _indexOffset = indexOffset;
  int _baseXpEarned = baseXpEarned;
  int _baseCorrectCount = baseCorrectCount;
  int _heartsLost = baseHeartsLost;
  LessonSessionStatus? _rehydratedStatus = rehydratedStatus;
  DateTime? _rehydratedFreezeExpiresAtUtc = rehydratedFreezeExpiresAtUtc;
  final bool _rehydratedSilenceForgiveness = rehydratedSilenceForgiveness;
  DateTime? _completedAtUtc;

  int get totalXpEarned => _baseXpEarned + _machine.totalXpEarned;

  int get totalCorrectCount => _baseCorrectCount + _machine.correctCount;

  int get currentHearts => _machine.remainingHearts;

  int get currentAbsoluteIndex {
    if (_rehydratedStatus != null) {
      return _indexOffset;
    }
    return switch (_machine.state) {
      LessonLoadingState() => _indexOffset,
      LessonInProgressState(:final currentIndex) => _indexOffset + currentIndex,
      LessonAnswerEvaluatingState(:final currentIndex) =>
        _indexOffset + currentIndex,
      LessonFeedbackGoodState(:final currentIndex) =>
        _indexOffset + currentIndex,
      LessonFeedbackBadState(:final currentIndex) =>
        _indexOffset + currentIndex,
      LessonGameOverState(:final frozenExerciseIndex) =>
        _indexOffset + frozenExerciseIndex,
      LessonCompletedState() => _exercises.length,
    };
  }

  LessonSessionSnapshot toSnapshot() {
    if (_rehydratedStatus case final pendingStatus?) {
      final total = _exercises.length;
      final accuracy = total > 0
          ? (totalCorrectCount / total).clamp(0.0, 1.0)
          : 1.0;
      return LessonSessionSnapshot(
        id: lessonId,
        userId: userId,
        status: pendingStatus,
        currentIndex: _indexOffset,
        remainingHearts: _machine.remainingHearts.clamp(0, 5),
        comboStreak: _machine.comboStreak,
        correctCount: totalCorrectCount,
        hasUsedSilenceForgiveness: _rehydratedSilenceForgiveness,
        freezeExpiresAtUtc: _rehydratedFreezeExpiresAtUtc,
        accuracyRatio: accuracy,
        xpEarned: totalXpEarned,
        heartsLost: _heartsLost,
        exercises: List<ExerciseDomainModel>.unmodifiable(_exercises),
        startedAtUtc: startedAtUtc,
        completedAtUtc: _completedAtUtc,
        isOffline: true,
      );
    }

    final state = _machine.state;
    final LessonSessionStatus status;
    final int currentIndex;
    final bool hasUsedSilenceForgiveness;
    final DateTime? freezeExpiresAtUtc;
    final double accuracyRatio;

    switch (state) {
      case LessonLoadingState():
        status = LessonSessionStatus.loading;
        currentIndex = _indexOffset;
        hasUsedSilenceForgiveness = false;
        freezeExpiresAtUtc = null;
        accuracyRatio = _computeActiveAccuracy(_indexOffset);
      case LessonInProgressState(
        currentIndex: final relIndex,
        hasUsedSilenceForgiveness: final silenceUsed,
      ):
        status = LessonSessionStatus.inProgress;
        currentIndex = _indexOffset + relIndex;
        hasUsedSilenceForgiveness = silenceUsed;
        freezeExpiresAtUtc = null;
        accuracyRatio = _computeActiveAccuracy(currentIndex);
      case LessonAnswerEvaluatingState(currentIndex: final relIndex):
        status = LessonSessionStatus.inProgress;
        currentIndex = _indexOffset + relIndex;
        hasUsedSilenceForgiveness = false;
        freezeExpiresAtUtc = null;
        accuracyRatio = _computeActiveAccuracy(currentIndex);
      case LessonFeedbackGoodState(currentIndex: final relIndex):
        status = LessonSessionStatus.feedbackGood;
        currentIndex = _indexOffset + relIndex;
        hasUsedSilenceForgiveness = false;
        freezeExpiresAtUtc = null;
        accuracyRatio = _computeActiveAccuracy(currentIndex + 1);
      case LessonFeedbackBadState(currentIndex: final relIndex):
        status = LessonSessionStatus.feedbackBad;
        currentIndex = _indexOffset + relIndex;
        hasUsedSilenceForgiveness = false;
        freezeExpiresAtUtc = null;
        accuracyRatio = _computeActiveAccuracy(currentIndex + 1);
      case LessonGameOverState(
        frozenExerciseIndex: final relIndex,
        freezeExpiresAtUtc: final freezeUtc,
      ):
        status = LessonSessionStatus.gameOver;
        currentIndex = _indexOffset + relIndex;
        hasUsedSilenceForgiveness = false;
        freezeExpiresAtUtc = freezeUtc;
        accuracyRatio = _computeActiveAccuracy(currentIndex + 1);
      case LessonCompletedState():
        status = LessonSessionStatus.completed;
        currentIndex = _exercises.length;
        hasUsedSilenceForgiveness = false;
        freezeExpiresAtUtc = null;
        accuracyRatio = _exercises.isEmpty
            ? 1.0
            : (totalCorrectCount / _exercises.length).clamp(0.0, 1.0);
    }

    return LessonSessionSnapshot(
      id: lessonId,
      userId: userId,
      status: status,
      currentIndex: currentIndex,
      remainingHearts: _machine.remainingHearts.clamp(0, 5),
      comboStreak: _machine.comboStreak,
      correctCount: totalCorrectCount,
      hasUsedSilenceForgiveness: hasUsedSilenceForgiveness,
      freezeExpiresAtUtc: freezeExpiresAtUtc,
      accuracyRatio: accuracyRatio,
      xpEarned: totalXpEarned,
      heartsLost: _heartsLost,
      exercises: List<ExerciseDomainModel>.unmodifiable(_exercises),
      startedAtUtc: startedAtUtc,
      completedAtUtc: _completedAtUtc,
      isOffline: true,
    );
  }

  Result<OfflineAnswerOutcome, AppFailure> submitAnswer({
    required String userAnswer,
    required double responseTimeSeconds,
    required UserDomainModel? userProfile,
    required DateTime nowUtc,
  }) {
    if (_rehydratedStatus != null) {
      return Err(AppFailure.validation());
    }
    final state = _machine.state;
    if (state is! LessonInProgressState) {
      return Err(AppFailure.validation());
    }
    final exercise = state.currentExercise;
    final heartsBefore = _machine.remainingHearts;
    final eval = _evaluateTextAnswer(exercise, userAnswer);
    final machineAnswer = eval.isCorrect
        ? exercise.correctAnswer
        : _wrongSentinel(exercise);

    final step = _machine.handleEvent(
      LessonSubmitAnswerEvent(
        answer: machineAnswer,
        responseSeconds: responseTimeSeconds,
      ),
      nowUtc,
    );

    final xpAwarded = switch (step.state) {
      LessonFeedbackGoodState(:final earnedXp) => earnedXp,
      _ => 0,
    };
    if (_machine.remainingHearts < heartsBefore) {
      _heartsLost += heartsBefore - _machine.remainingHearts;
    }

    final UserDomainModel? updatedUser;
    final int eloDelta;
    if (userProfile != null) {
      final nextUser = eloCalculator.updateUserAfterExercise(
        user: userProfile,
        exerciseDifficulty: exercise.difficulty,
        isCorrect: eval.isCorrect,
      );
      eloDelta = nextUser.eloRating - userProfile.eloRating;
      updatedUser = nextUser;
    } else {
      eloDelta = 0;
      updatedUser = null;
    }

    final String messageKey;
    final String feedback;
    final String? expectedAnswer;
    final String? matchedAnswer;
    if (eval.isCorrect && !eval.isTypoAccepted) {
      messageKey = 'lesson.feedback.correct';
      feedback = '';
      expectedAnswer = null;
      matchedAnswer = eval.matchedAnswer;
    } else if (eval.isCorrect && eval.isTypoAccepted) {
      messageKey = 'lesson.feedback.correct_typo';
      feedback = eval.matchedAnswer;
      expectedAnswer = null;
      matchedAnswer = eval.matchedAnswer;
    } else {
      messageKey = 'lesson.feedback.incorrect';
      feedback = exercise.correctAnswer;
      expectedAnswer = exercise.correctAnswer;
      matchedAnswer = null;
    }

    return Ok(
      OfflineAnswerOutcome(
        evaluation: LessonEvaluationSnapshot(
          isCorrect: eval.isCorrect,
          isTypoAccepted: eval.isTypoAccepted,
          feedback: feedback,
          messageKey: messageKey,
          expectedAnswer: expectedAnswer,
          matchedAnswer: matchedAnswer,
          explanation: exercise.explanation,
          xpAwarded: xpAwarded,
          eloDelta: eloDelta,
          session: toSnapshot(),
        ),
        shouldRecordAnswer: true,
        updatedUser: updatedUser,
      ),
    );
  }

  Result<OfflineAnswerOutcome, AppFailure> submitPronunciation({
    required int accuracyScore,
    required List<String> mispronouncedPhonemes,
    required bool? isSilentOrNoise,
    required UserDomainModel? userProfile,
    required DateTime nowUtc,
  }) {
    if (_rehydratedStatus != null) {
      return Err(AppFailure.validation());
    }
    final state = _machine.state;
    if (state is! LessonInProgressState) {
      return Err(AppFailure.validation());
    }
    final exercise = state.currentExercise;
    if (exercise.type != ExerciseType.speaking) {
      return Err(AppFailure.validation());
    }

    final heartsBefore = _machine.remainingHearts;
    final pronResult = PronunciationEvaluationResult.evaluate(
      accuracyScore: accuracyScore,
      mispronouncedPhonemes: mispronouncedPhonemes,
      isSilentOrNoise: isSilentOrNoise,
    );
    final step = _machine.handleEvent(
      LessonSubmitPronunciationEvent(result: pronResult),
      nowUtc,
    );

    final isSilenceForgiven = step.sideEffects.any(
      (effect) => effect is LessonSilentAudioRetryEffect,
    );
    if (isSilenceForgiven) {
      return Ok(
        OfflineAnswerOutcome(
          evaluation: LessonEvaluationSnapshot(
            isCorrect: false,
            isTypoAccepted: false,
            feedback: '',
            xpAwarded: 0,
            eloDelta: 0,
            session: toSnapshot(),
          ),
          shouldRecordAnswer: false,
          updatedUser: null,
        ),
      );
    }

    final isCorrect = step.state is LessonFeedbackGoodState;
    final xpAwarded = switch (step.state) {
      LessonFeedbackGoodState(:final earnedXp) => earnedXp,
      _ => 0,
    };
    if (_machine.remainingHearts < heartsBefore) {
      _heartsLost += heartsBefore - _machine.remainingHearts;
    }

    final UserDomainModel? updatedUser;
    final int eloDelta;
    if (userProfile != null) {
      final nextUser = eloCalculator.updateUserAfterExercise(
        user: userProfile,
        exerciseDifficulty: exercise.difficulty,
        isCorrect: isCorrect,
      );
      eloDelta = nextUser.eloRating - userProfile.eloRating;
      updatedUser = nextUser;
    } else {
      eloDelta = 0;
      updatedUser = null;
    }

    final expected = exercise.expectedText ?? exercise.correctAnswer;
    return Ok(
      OfflineAnswerOutcome(
        evaluation: LessonEvaluationSnapshot(
          isCorrect: isCorrect,
          isTypoAccepted: false,
          feedback: isCorrect ? '' : expected,
          messageKey: isCorrect
              ? 'lesson.feedback.pronunciation_accepted'
              : 'lesson.feedback.pronunciation_below_threshold',
          expectedAnswer: isCorrect ? null : expected,
          explanation: exercise.explanation,
          xpAwarded: xpAwarded,
          eloDelta: eloDelta,
          session: toSnapshot(),
        ),
        shouldRecordAnswer: true,
        updatedUser: updatedUser,
      ),
    );
  }

  Result<OfflineAdvanceOutcome, AppFailure> advanceNext({
    required DateTime nowUtc,
  }) {
    if (_rehydratedStatus case final pendingStatus?) {
      return _advanceRehydrated(pendingStatus, nowUtc);
    }

    final prevXp = totalXpEarned;
    final step = _machine.handleEvent(const LessonNextExerciseEvent(), nowUtc);
    final nextState = step.state;
    var bonusXp = math.max(0, totalXpEarned - prevXp);
    var shouldEnqueue = false;

    if (nextState is LessonCompletedState) {
      _completedAtUtc = nowUtc;
      if (_baseCorrectCount > 0 && _machine.correctCount == 0 && bonusXp == 0) {
        _baseXpEarned += XpCalculator.kLessonCompletionBonus;
        bonusXp = XpCalculator.kLessonCompletionBonus;
      }
      shouldEnqueue = true;
    } else if (nextState is LessonGameOverState) {
      shouldEnqueue = true;
    }

    return Ok(
      OfflineAdvanceOutcome(
        session: toSnapshot(),
        bonusXp: bonusXp,
        shouldEnqueueSubmission: shouldEnqueue,
      ),
    );
  }

  Result<LessonSessionSnapshot, AppFailure> skipExerciseTypes({
    required Set<ExerciseType> excludedTypes,
    required List<ExerciseDomainModel> cachedPool,
    required DateTime nowUtc,
  }) {
    if (_rehydratedStatus != null) {
      return Err(AppFailure.validation());
    }
    final state = _machine.state;
    if (state is! LessonInProgressState) {
      return Err(AppFailure.validation());
    }

    final absIndex = currentAbsoluteIndex;
    final prefix = _exercises.sublist(0, absIndex);
    final usedIds = <String>{for (final item in prefix) item.id};
    final rebuiltTail = <ExerciseDomainModel>[];

    for (var i = absIndex; i < _exercises.length; i++) {
      final candidate = _exercises[i];
      if (!excludedTypes.contains(candidate.type)) {
        rebuiltTail.add(candidate);
        usedIds.add(candidate.id);
        continue;
      }
      ExerciseDomainModel? replacement;
      var bestDiff = 100000;
      for (final item in cachedPool) {
        if (usedIds.contains(item.id) || excludedTypes.contains(item.type)) {
          continue;
        }
        final diff = (item.difficulty - candidate.difficulty).abs();
        if (diff < bestDiff) {
          bestDiff = diff;
          replacement = item;
        }
      }
      if (replacement != null) {
        rebuiltTail.add(replacement);
        usedIds.add(replacement.id);
      }
    }

    _baseXpEarned = totalXpEarned;
    _baseCorrectCount = totalCorrectCount;
    final preservedHearts = _machine.remainingHearts;
    _exercises = [...prefix, ...rebuiltTail];
    _indexOffset = absIndex;

    if (rebuiltTail.isEmpty) {
      if (totalCorrectCount > 0) {
        _baseXpEarned += XpCalculator.kLessonCompletionBonus;
      }
      _completedAtUtc = nowUtc;
      _machine = LessonStateMachine(
        exercises: const <ExerciseDomainModel>[],
        initialHearts: preservedHearts,
        isPremium: isPremium,
        stringMatcher: matcher,
        xpCalculator: xpCalculator,
        startTimeUtc: startedAtUtc,
      )..start(nowUtc);
      return Ok(toSnapshot());
    }

    _machine = LessonStateMachine(
      exercises: rebuiltTail,
      initialHearts: preservedHearts,
      isPremium: isPremium,
      stringMatcher: matcher,
      xpCalculator: xpCalculator,
      startTimeUtc: startedAtUtc,
    )..start(nowUtc);
    return Ok(toSnapshot());
  }

  Result<OfflineAdvanceOutcome, AppFailure> _advanceRehydrated(
    LessonSessionStatus pendingStatus,
    DateTime nowUtc,
  ) {
    if (pendingStatus == LessonSessionStatus.gameOver) {
      final expiresAt = _rehydratedFreezeExpiresAtUtc;
      if (expiresAt == null || !nowUtc.isAfter(expiresAt)) {
        return Err(AppFailure.validation());
      }
      _rehydratedStatus = null;
      _rehydratedFreezeExpiresAtUtc = null;
      final restoredHearts = initialHearts > 0 ? initialHearts : 5;
      final remaining = _indexOffset < _exercises.length
          ? _exercises.sublist(_indexOffset)
          : const <ExerciseDomainModel>[];
      _machine = LessonStateMachine(
        exercises: remaining,
        initialHearts: restoredHearts,
        isPremium: isPremium,
        stringMatcher: matcher,
        xpCalculator: xpCalculator,
        startTimeUtc: startedAtUtc,
      )..start(nowUtc);
      return Ok(
        OfflineAdvanceOutcome(
          session: toSnapshot(),
          bonusXp: 0,
          shouldEnqueueSubmission: false,
        ),
      );
    }

    if (pendingStatus == LessonSessionStatus.feedbackBad &&
        _machine.remainingHearts == 0 &&
        !isPremium) {
      _rehydratedStatus = LessonSessionStatus.gameOver;
      _rehydratedFreezeExpiresAtUtc = nowUtc.add(const Duration(minutes: 15));
      return Ok(
        OfflineAdvanceOutcome(
          session: toSnapshot(),
          bonusXp: 0,
          shouldEnqueueSubmission: true,
        ),
      );
    }

    if (pendingStatus == LessonSessionStatus.feedbackGood ||
        pendingStatus == LessonSessionStatus.feedbackBad) {
      _rehydratedStatus = null;
      _indexOffset += 1;
      if (_indexOffset >= _exercises.length) {
        final bonus = totalCorrectCount > 0
            ? XpCalculator.kLessonCompletionBonus
            : 0;
        _baseXpEarned += bonus;
        _completedAtUtc = nowUtc;
        _machine = LessonStateMachine(
          exercises: const <ExerciseDomainModel>[],
          initialHearts: _machine.remainingHearts,
          isPremium: isPremium,
          stringMatcher: matcher,
          xpCalculator: xpCalculator,
          startTimeUtc: startedAtUtc,
        )..start(nowUtc);
        return Ok(
          OfflineAdvanceOutcome(
            session: toSnapshot(),
            bonusXp: bonus,
            shouldEnqueueSubmission: true,
          ),
        );
      }
      final remaining = _exercises.sublist(_indexOffset);
      _machine = LessonStateMachine(
        exercises: remaining,
        initialHearts: _machine.remainingHearts,
        isPremium: isPremium,
        stringMatcher: matcher,
        xpCalculator: xpCalculator,
        startTimeUtc: startedAtUtc,
      )..start(nowUtc);
      return Ok(
        OfflineAdvanceOutcome(
          session: toSnapshot(),
          bonusXp: 0,
          shouldEnqueueSubmission: false,
        ),
      );
    }

    return Err(AppFailure.validation());
  }

  ({bool isCorrect, bool isTypoAccepted, String matchedAnswer})
  _evaluateTextAnswer(ExerciseDomainModel exercise, String userAnswer) {
    if (exercise.type == ExerciseType.multipleChoice &&
        exercise.selectionMode == 'multiple') {
      final userParts = [
        for (final part in userAnswer.split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ];
      final correctParts = exercise.correctAnswer.contains(',')
          ? [
              for (final part in exercise.correctAnswer.split(','))
                if (part.trim().isNotEmpty) part.trim(),
            ]
          : [
              if (exercise.correctAnswer.trim().isNotEmpty)
                exercise.correctAnswer.trim(),
              for (final alt in exercise.acceptableAnswers)
                if (alt.trim().isNotEmpty) alt.trim(),
            ];
      final result = matcher.matchMultiSelect(
        userAnswers: userParts,
        correctAnswers: correctParts,
      );
      return (
        isCorrect: result.isCorrect,
        isTypoAccepted: false,
        matchedAnswer: result.matchedAnswer,
      );
    }

    if (exercise.type == ExerciseType.matchingPairs) {
      final userPairs = _parseMatchingPairs(userAnswer);
      final candidates = [
        exercise.correctAnswer,
        ...exercise.acceptableAnswers,
      ];
      for (final candidate in candidates) {
        final targetPairs = _parseMatchingPairs(candidate);
        if (targetPairs.isNotEmpty &&
            userPairs.length == targetPairs.length &&
            userPairs.containsAll(targetPairs)) {
          return (
            isCorrect: true,
            isTypoAccepted: false,
            matchedAnswer: candidate,
          );
        }
      }
      final exact = matcher.match(
        userAnswer: userAnswer,
        correctAnswer: exercise.correctAnswer,
        acceptableAnswers: exercise.acceptableAnswers,
      );
      final isExactMatch = exact.isCorrect && !exact.hasMinorTypos;
      return (
        isCorrect: isExactMatch,
        isTypoAccepted: false,
        matchedAnswer: exact.matchedAnswer,
      );
    }

    final hasOptions = (exercise.options ?? const <String>[]).isNotEmpty;
    final allowTypos =
        exercise.type != ExerciseType.multipleChoice &&
        exercise.type != ExerciseType.matchingPairs &&
        !(exercise.type == ExerciseType.fillBlank && hasOptions);

    final raw = matcher.match(
      userAnswer: userAnswer,
      correctAnswer: exercise.correctAnswer,
      acceptableAnswers: exercise.acceptableAnswers,
      requiredMorphemeSuffix: exercise.requiredMorphemeSuffix,
    );
    if (!allowTypos && raw.hasMinorTypos) {
      return (
        isCorrect: false,
        isTypoAccepted: false,
        matchedAnswer: exercise.correctAnswer,
      );
    }
    return (
      isCorrect: raw.isCorrect,
      isTypoAccepted: raw.hasMinorTypos,
      matchedAnswer: raw.matchedAnswer,
    );
  }

  double _computeActiveAccuracy(int answeredCount) {
    if (answeredCount <= 0) {
      return 0.0;
    }
    return (totalCorrectCount / answeredCount).clamp(0.0, 1.0);
  }

  static Set<String> _parseMatchingPairs(String raw) {
    final result = <String>{};
    for (final segment in raw.split(',')) {
      final colonIdx = segment.indexOf(':');
      if (colonIdx <= 0 || colonIdx >= segment.length - 1) {
        continue;
      }
      final left = segment.substring(0, colonIdx).trim().toLowerCase();
      final right = segment.substring(colonIdx + 1).trim().toLowerCase();
      if (left.isNotEmpty && right.isNotEmpty) {
        result.add('$left:$right');
      }
    }
    return result;
  }

  static String _wrongSentinel(ExerciseDomainModel exercise) =>
      '\u0000__offline_wrong_${exercise.correctAnswer.length}__';
}
