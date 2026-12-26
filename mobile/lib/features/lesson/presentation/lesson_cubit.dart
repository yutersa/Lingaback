import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_state.dart';

final class LessonCubit(
  final LessonRepository _repository,
  final UuidV7 _uuidV7, {
  DamerauLevenshteinMatcher? matcher,
  DateTime Function()? nowUtcProvider,
}) extends Cubit<LessonViewState> {
  this : super(const LessonLoading());

  final DamerauLevenshteinMatcher _matcher =
      matcher ?? DamerauLevenshteinMatcher();
  final DateTime Function() _nowUtcProvider =
      nowUtcProvider ?? DateTime.timestamp;

  String? _lessonId;
  String? _pendingSubmitKey;
  double? _pendingSubmitResponseTimeSeconds;
  String? _pendingPronunciationKey;
  (int, bool, String)? _pendingPronunciationSignature;
  String? _pendingNextKey;
  String? _pendingRefillKey;
  String? _pendingSkipKey;
  ExerciseType? _pendingSkipType;
  final Set<ExerciseType> _excludedTypes = <ExerciseType>{};
  int _accumulatedExerciseMs = 0;
  DateTime? _exerciseResumedAtUtc;
  bool _isTimerPaused = false;
  Timer? _freezeTimer;

  void _clearPendingSubmissionState() {
    _pendingSubmitKey = null;
    _pendingSubmitResponseTimeSeconds = null;
    _pendingPronunciationKey = null;
    _pendingPronunciationSignature = null;
    _pendingSkipKey = null;
    _pendingSkipType = null;
  }

  void _resetActiveTimer() {
    _accumulatedExerciseMs = 0;
    _exerciseResumedAtUtc = _nowUtcProvider();
    _isTimerPaused = false;
  }

  void pauseActiveTimer() {
    if (_isTimerPaused) {
      return;
    }
    final resumedAt = _exerciseResumedAtUtc;
    if (resumedAt != null) {
      final deltaMs = _nowUtcProvider().difference(resumedAt).inMilliseconds;
      if (deltaMs > 0) {
        _accumulatedExerciseMs += deltaMs;
      }
    }
    _exerciseResumedAtUtc = null;
    _isTimerPaused = true;
  }

  void resumeActiveTimer() {
    if (!_isTimerPaused) {
      return;
    }
    _isTimerPaused = false;
    if (state is LessonActive) {
      _exerciseResumedAtUtc = _nowUtcProvider();
    }
  }

  double _computeActiveSeconds() {
    var totalMs = _accumulatedExerciseMs;
    final resumedAt = _exerciseResumedAtUtc;
    if (!_isTimerPaused && resumedAt != null) {
      final deltaMs = _nowUtcProvider().difference(resumedAt).inMilliseconds;
      if (deltaMs > 0) {
        totalMs += deltaMs;
      }
    }
    return (totalMs / 1000.0).clamp(0.0, 600.0);
  }

  static String resolveExpectedSpeechPhrase(ExerciseDomainModel exercise) =>
      resolveSpeakableText(exercise) ?? '';

  Future<void> load(String lessonId) async {
    _lessonId = lessonId;
    _freezeTimer?.cancel();
    _freezeTimer = null;
    _clearPendingSubmissionState();
    _pendingNextKey = null;
    _pendingRefillKey = null;
    _excludedTypes.clear();
    emit(const LessonLoading());

    final result = await _repository.loadLesson(lessonId);
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok(value: final session):
        await _emitForSession(session);
      case Err(:final failure):
        emit(LessonLoadError(failure));
    }
  }

  Future<void> retry() async {
    final lessonId = _lessonId;
    if (lessonId == null || lessonId.isEmpty) {
      return;
    }
    await load(lessonId);
  }

  void updateAnswer(String answer) {
    if (state case final LessonActive active) {
      if (active.evaluation != null ||
          active.session.status != LessonSessionStatus.inProgress ||
          active.isSubmitting) {
        return;
      }
      if (answer != active.currentAnswer) {
        _pendingSubmitKey = null;
        _pendingSubmitResponseTimeSeconds = null;
      }
      emit(
        active.copyWith(
          currentAnswer: answer,
          isSilenceForgivenessActive: false,
        ),
      );
    }
  }

  Future<AppFailure?> submitTextAnswer() async {
    final current = state;
    if (current is! LessonActive) {
      return null;
    }
    if (current.isSubmitting ||
        current.evaluation != null ||
        current.session.status != LessonSessionStatus.inProgress) {
      return null;
    }

    final trimmed = current.currentAnswer.trim();
    if (trimmed.isEmpty || trimmed.length > 500) {
      return AppFailure.validation();
    }

    final lessonId = _lessonId ?? current.session.id;
    final key = _pendingSubmitKey ??= _uuidV7.generate();
    final double responseTimeSeconds;
    if (_pendingSubmitResponseTimeSeconds case final cachedTime?) {
      responseTimeSeconds = cachedTime;
    } else {
      responseTimeSeconds = _computeActiveSeconds();
      _pendingSubmitResponseTimeSeconds = responseTimeSeconds;
    }

    emit(
      current.copyWith(isSubmitting: true, isSilenceForgivenessActive: false),
    );

    final result = await _repository.submitAnswer(
      lessonId: lessonId,
      userAnswer: trimmed,
      responseTimeSeconds: responseTimeSeconds,
      idempotencyKey: key,
    );
    if (isClosed) {
      return null;
    }

    switch (result) {
      case Ok(value: final evaluation):
        _clearPendingSubmissionState();
        emit(
          LessonActive(
            session: evaluation.session,
            currentAnswer: current.currentAnswer,
            evaluation: evaluation,
          ),
        );
        return null;
      case Err(:final failure):
        if (state case final LessonActive active) {
          emit(active.copyWith(isSubmitting: false));
        }
        return failure;
    }
  }

  Future<AppFailure?> submitPronunciationCapture(
    SpeechCaptureResult capture,
  ) async {
    final current = state;
    if (current is! LessonActive) {
      return null;
    }
    if (current.isSubmitting ||
        current.evaluation != null ||
        current.session.status != LessonSessionStatus.inProgress) {
      return null;
    }

    final exercise = current.session.currentExercise;
    if (exercise == null) {
      return null;
    }

    final lessonId = _lessonId ?? current.session.id;
    final trimmedTranscript = capture.transcript.trim();
    final isSilent = capture.isSilentOrNoise || trimmedTranscript.isEmpty;

    final int accuracyScore;
    if (isSilent) {
      accuracyScore = 0;
    } else {
      final expectedPhrase = resolveExpectedSpeechPhrase(exercise);
      final matchResult = _matcher.match(
        userAnswer: trimmedTranscript,
        correctAnswer: expectedPhrase,
        acceptableAnswers: exercise.acceptableAnswers,
        requiredMorphemeSuffix: exercise.requiredMorphemeSuffix,
      );
      accuracyScore = matchResult.accuracyPercentage;
    }

    final normalizedTranscript = isSilent ? '' : trimmedTranscript;
    final signature = (accuracyScore, isSilent, normalizedTranscript);
    if (_pendingPronunciationSignature != signature) {
      _pendingPronunciationSignature = signature;
      _pendingPronunciationKey = _uuidV7.generate();
    }
    final key = _pendingPronunciationKey ??= _uuidV7.generate();

    emit(
      current.copyWith(isSubmitting: true, isSilenceForgivenessActive: false),
    );

    final result = await _repository.submitPronunciation(
      lessonId: lessonId,
      accuracyScore: accuracyScore,
      transcript: isSilent ? null : trimmedTranscript,
      isSilentOrNoise: isSilent,
      idempotencyKey: key,
    );
    if (isClosed) {
      return null;
    }

    switch (result) {
      case Ok(value: final evaluation):
        _clearPendingSubmissionState();
        if (isSilent &&
            evaluation.session.status == LessonSessionStatus.inProgress &&
            evaluation.session.hasUsedSilenceForgiveness &&
            !evaluation.isCorrect) {
          emit(
            LessonActive(
              session: evaluation.session,
              currentAnswer: '',
              isSilenceForgivenessActive: true,
            ),
          );
          return null;
        }
        emit(
          LessonActive(
            session: evaluation.session,
            currentAnswer: trimmedTranscript,
            evaluation: evaluation,
          ),
        );
        return null;
      case Err(:final failure):
        if (state case final LessonActive active) {
          emit(active.copyWith(isSubmitting: false));
        }
        return failure;
    }
  }

  Future<AppFailure?> advanceNext() async {
    final String lessonId;
    switch (state) {
      case final LessonActive active:
        if (active.isSubmitting) {
          return null;
        }
        if (active.evaluation == null &&
            active.session.status == LessonSessionStatus.inProgress) {
          return null;
        }
        lessonId = _lessonId ?? active.session.id;
        emit(active.copyWith(isSubmitting: true));
      case final LessonGameOver gameOver:
        if (gameOver.isRefilling || gameOver.isResuming) {
          return null;
        }
        final expiresAt = gameOver.session.freezeExpiresAtUtc;
        if (expiresAt == null || !_nowUtcProvider().isAfter(expiresAt)) {
          return null;
        }
        lessonId = _lessonId ?? gameOver.session.id;
        emit(gameOver.copyWith(isResuming: true));
      case LessonLoading() || LessonLoadError() || LessonCompleted():
        return null;
    }

    final key = _pendingNextKey ??= _uuidV7.generate();
    final result = await _repository.advanceNext(
      lessonId: lessonId,
      idempotencyKey: key,
    );
    if (isClosed) {
      return null;
    }

    switch (result) {
      case Ok(value: final session):
        _pendingNextKey = null;
        _clearPendingSubmissionState();
        await _emitForSession(session);
        return null;
      case Err(:final failure):
        switch (state) {
          case final LessonActive active:
            emit(active.copyWith(isSubmitting: false));
          case final LessonGameOver gameOver:
            emit(gameOver.copyWith(isResuming: false));
          case LessonLoading() || LessonLoadError() || LessonCompleted():
            break;
        }
        return failure;
    }
  }

  Future<AppFailure?> refillHearts() async {
    final current = state;
    if (current is! LessonGameOver) {
      return null;
    }
    if (current.isRefilling || current.isResuming) {
      return null;
    }

    final lessonId = _lessonId ?? current.session.id;
    final key = _pendingRefillKey ??= _uuidV7.generate();
    emit(current.copyWith(isRefilling: true));

    final result = await _repository.refillHearts(
      lessonId: lessonId,
      idempotencyKey: key,
    );
    if (isClosed) {
      return null;
    }

    switch (result) {
      case Ok(value: final session):
        _pendingRefillKey = null;
        _pendingNextKey = null;
        _clearPendingSubmissionState();
        await _emitForSession(session);
        return null;
      case Err(:final failure):
        if (state case final LessonGameOver gameOver) {
          emit(gameOver.copyWith(isRefilling: false));
        }
        return failure;
    }
  }

  Future<AppFailure?> skipCurrentExerciseType() async {
    final current = state;
    if (current is! LessonActive) {
      return null;
    }
    if (current.isSubmitting ||
        current.evaluation != null ||
        current.session.status != LessonSessionStatus.inProgress) {
      return null;
    }
    final exercise = current.session.currentExercise;
    if (exercise == null) {
      return null;
    }
    final type = exercise.type;
    if (type != ExerciseType.speaking && type != ExerciseType.listening) {
      return null;
    }

    final nextExcluded = <ExerciseType>{..._excludedTypes, type};
    final wireExcluded = <String>[
      for (final item in nextExcluded) exerciseTypeToWire(item),
    ]..sort();
    if (_pendingSkipType != type) {
      _pendingSkipType = type;
      _pendingSkipKey = _uuidV7.generate();
    }
    final key = _pendingSkipKey ??= _uuidV7.generate();
    final lessonId = _lessonId ?? current.session.id;

    emit(
      current.copyWith(isSubmitting: true, isSilenceForgivenessActive: false),
    );

    final result = await _repository.skipExerciseType(
      lessonId: lessonId,
      excludedTypes: wireExcluded,
      idempotencyKey: key,
    );
    if (isClosed) {
      return null;
    }

    switch (result) {
      case Ok(value: final session):
        _excludedTypes.add(type);
        _clearPendingSubmissionState();
        await _emitForSession(session);
        return null;
      case Err(:final failure):
        if (state case final LessonActive active) {
          emit(active.copyWith(isSubmitting: false));
        }
        return failure;
    }
  }

  Future<void> _emitForSession(LessonSessionSnapshot session) async {
    _lessonId = session.id;
    switch (session.status) {
      case LessonSessionStatus.gameOver:
        pauseActiveTimer();
        _emitGameOver(session);
      case LessonSessionStatus.completed:
        _freezeTimer?.cancel();
        _freezeTimer = null;
        pauseActiveTimer();
        final completionCtx = await _repository.loadCompletionContext(
          session.userId,
        );
        if (isClosed) {
          return;
        }
        emit(
          LessonCompleted(
            session: session,
            currentStreak: completionCtx.currentStreak,
            weeklyActivity: completionCtx.weeklyActivity,
          ),
        );
      case LessonSessionStatus.loading:
        _freezeTimer?.cancel();
        _freezeTimer = null;
        pauseActiveTimer();
        emit(const LessonLoading());
      case LessonSessionStatus.inProgress:
      case LessonSessionStatus.feedbackGood:
      case LessonSessionStatus.feedbackBad:
        _freezeTimer?.cancel();
        _freezeTimer = null;
        _resetActiveTimer();
        emit(LessonActive(session: session, currentAnswer: ''));
    }
  }

  void _emitGameOver(LessonSessionSnapshot session) {
    _freezeTimer?.cancel();
    _freezeTimer = null;

    final expiresAt = session.freezeExpiresAtUtc;
    if (expiresAt == null) {
      emit(LessonGameOver(session: session));
      return;
    }

    final nowUtc = _nowUtcProvider();
    final canContinue = nowUtc.isAfter(expiresAt);
    final remaining = canContinue
        ? Duration.zero
        : expiresAt.difference(nowUtc);

    emit(
      LessonGameOver(
        session: session,
        freezeRemaining: remaining,
        canContinueFree: canContinue,
      ),
    );

    if (canContinue) {
      return;
    }

    _freezeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed) {
        _freezeTimer?.cancel();
        _freezeTimer = null;
        return;
      }
      final current = state;
      if (current is! LessonGameOver) {
        _freezeTimer?.cancel();
        _freezeTimer = null;
        return;
      }
      final tickNow = _nowUtcProvider();
      final tickCanContinue = tickNow.isAfter(expiresAt);
      final tickRemaining = tickCanContinue
          ? Duration.zero
          : expiresAt.difference(tickNow);
      if (tickCanContinue) {
        _freezeTimer?.cancel();
        _freezeTimer = null;
      }
      emit(
        current.copyWith(
          freezeRemaining: tickRemaining,
          canContinueFree: tickCanContinue,
        ),
      );
    });
  }

  @override
  Future<void> close() {
    _freezeTimer?.cancel();
    _freezeTimer = null;
    return super.close();
  }
}
