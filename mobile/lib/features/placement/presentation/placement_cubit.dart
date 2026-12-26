import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_repository.dart';
import 'package:yazykoved_mobile/features/placement/presentation/placement_state.dart';

final class PlacementCubit(
  final PlacementRepository _repository, {
  final UuidV7? uuidV7,
  final int Function()? nowMsProvider,
}) extends Cubit<PlacementState> {
  this : super(const PlacementIntro());

  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final int Function() _nowMs = nowMsProvider ?? _defaultNowMs;

  String? _pendingStartIdempotencyKey;
  String? _pendingAnswerKey;
  double? _pendingAnswerResponseTimeSeconds;
  String? _pendingSkipTypeKey;
  String? _pendingSkipTypeExerciseId;
  bool _isStarting = false;
  int _accumulatedQuestionMs = 0;
  int? _questionResumedAtMs;
  bool _isTimerPaused = false;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  void _resetQuestionTimer() {
    _accumulatedQuestionMs = 0;
    _questionResumedAtMs = _nowMs();
    _isTimerPaused = false;
  }

  void pauseQuestionTimer() {
    if (_isTimerPaused) {
      return;
    }
    final resumedAt = _questionResumedAtMs;
    if (resumedAt != null) {
      final deltaMs = _nowMs() - resumedAt;
      if (deltaMs > 0) {
        _accumulatedQuestionMs += deltaMs;
      }
    }
    _questionResumedAtMs = null;
    _isTimerPaused = true;
  }

  void resumeQuestionTimer() {
    if (!_isTimerPaused) {
      return;
    }
    _isTimerPaused = false;
    if (state is PlacementQuestionActive) {
      _questionResumedAtMs = _nowMs();
    }
  }

  double _computeActiveQuestionSeconds() {
    var totalMs = _accumulatedQuestionMs;
    final resumedAt = _questionResumedAtMs;
    if (!_isTimerPaused && resumedAt != null) {
      final deltaMs = _nowMs() - resumedAt;
      if (deltaMs > 0) {
        totalMs += deltaMs;
      }
    }
    return (totalMs / 1000.0).clamp(0.0, 600.0);
  }

  Future<void> restoreActivePlacement() async {
    if (state is! PlacementIntro || _isStarting) {
      return;
    }
    final activeId = await _repository.loadActivePlacementSessionId();
    if (isClosed || activeId == null || activeId.isEmpty) {
      return;
    }
    emit(const PlacementLoading());
    final result = await _repository.getPlacementState(activeId);
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok(value: final session) when !session.isFinished:
        _emitSessionState(session);
      case Ok() || Err():
        emit(const PlacementIntro());
    }
  }

  Future<void> startTest({int totalQuestions = 15}) async {
    if (_isStarting || state is PlacementLoading) {
      return;
    }
    _isStarting = true;
    final key = _pendingStartIdempotencyKey ??= _uuidV7.generate();
    _pendingSkipTypeKey = null;
    _pendingSkipTypeExerciseId = null;
    emit(const PlacementLoading());

    try {
      final result = await _repository.startPlacement(
        totalQuestions: totalQuestions,
        idempotencyKey: key,
      );
      if (isClosed) {
        return;
      }
      switch (result) {
        case Ok(value: final session):
          _pendingStartIdempotencyKey = null;
          _emitSessionState(session);
        case Err(:final failure):
          emit(
            PlacementError(
              failure: failure,
              bannerFailure: _bannerForFailure(failure),
            ),
          );
      }
    } finally {
      _isStarting = false;
    }
  }

  void updateAnswer(String value) {
    if (state case final PlacementQuestionActive active
        when !active.isSubmitting) {
      final answerChanged = value != active.currentAnswer;
      if (answerChanged) {
        _pendingAnswerKey = null;
        _pendingAnswerResponseTimeSeconds = null;
      }
      emit(
        active.copyWith(
          currentAnswer: value,
          clearValidationError: true,
          clearServerValidationMessage: true,
          clearPendingAnswerIdempotencyKey: answerChanged,
          clearBannerFailure: true,
        ),
      );
    }
  }

  Future<void> submitAnswer() async {
    if (state case final PlacementQuestionActive active) {
      if (active.isSubmitting) {
        return;
      }
      final trimmed = active.currentAnswer.trim();
      if (trimmed.isEmpty) {
        emit(
          active.copyWith(
            validationError: PlacementAnswerValidationError.empty,
            clearServerValidationMessage: true,
            clearBannerFailure: true,
          ),
        );
        return;
      }
      if (trimmed.length > 500) {
        emit(
          active.copyWith(
            validationError: PlacementAnswerValidationError.tooLong,
            clearServerValidationMessage: true,
            clearBannerFailure: true,
          ),
        );
        return;
      }

      final pendingKey =
          active.pendingAnswerIdempotencyKey ?? _uuidV7.generate();
      final double elapsedSeconds;
      if (_pendingAnswerKey == pendingKey &&
          _pendingAnswerResponseTimeSeconds != null) {
        elapsedSeconds = _pendingAnswerResponseTimeSeconds ?? 0.0;
      } else {
        elapsedSeconds = _computeActiveQuestionSeconds();
        _pendingAnswerKey = pendingKey;
        _pendingAnswerResponseTimeSeconds = elapsedSeconds;
      }

      emit(
        active.copyWith(
          isSubmitting: true,
          pendingAnswerIdempotencyKey: pendingKey,
          clearValidationError: true,
          clearServerValidationMessage: true,
          clearBannerFailure: true,
        ),
      );

      final result = await _repository.submitAnswer(
        sessionId: active.session.id,
        exerciseId: active.exercise.id,
        userAnswer: trimmed,
        responseTimeSeconds: elapsedSeconds,
        idempotencyKey: pendingKey,
      );
      if (isClosed) {
        return;
      }

      switch (result) {
        case Ok(value: final nextSession):
          _emitSessionState(nextSession);
        case Err(:final failure):
          if (failure.clientAction == ClientAction.showInline) {
            final inlineMessage = failure.details.isNotEmpty
                ? failure.details.first.issue
                : failure.uiMessageRu;
            emit(
              active.copyWith(
                isSubmitting: false,
                serverValidationMessage: inlineMessage,
                pendingAnswerIdempotencyKey: pendingKey,
                clearBannerFailure: true,
              ),
            );
          } else {
            emit(
              active.copyWith(
                isSubmitting: false,
                pendingAnswerIdempotencyKey: pendingKey,
                bannerFailure: _bannerForFailure(failure),
              ),
            );
          }
      }
    }
  }

  void clearBannerFailure() {
    switch (state) {
      case final PlacementIntro intro when intro.bannerFailure != null:
        emit(const PlacementIntro());
      case final PlacementLoading loading when loading.bannerFailure != null:
        emit(const PlacementLoading());
      case final PlacementQuestionActive active
          when active.bannerFailure != null:
        emit(active.copyWith(clearBannerFailure: true));
      case final PlacementCompleted completed
          when completed.bannerFailure != null:
        emit(completed.copyWith(clearBannerFailure: true));
      case final PlacementError error when error.bannerFailure != null:
        emit(error.copyWith(clearBannerFailure: true));
      default:
        return;
    }
  }

  Future<void> skipCurrentExerciseType() async {
    final active = state;
    if (active is! PlacementQuestionActive || active.isSubmitting) {
      return;
    }
    final type = active.exercise.type;
    if (type != ExerciseType.speaking && type != ExerciseType.listening) {
      return;
    }
    final wireType = switch (type) {
      ExerciseType.speaking => 'speaking',
      ExerciseType.listening => 'listening',
      _ => null,
    };
    if (wireType == null) {
      return;
    }
    if (_pendingSkipTypeExerciseId != active.exercise.id) {
      _pendingSkipTypeExerciseId = active.exercise.id;
      _pendingSkipTypeKey = _uuidV7.generate();
    }
    final key = _pendingSkipTypeKey ??= _uuidV7.generate();

    emit(
      active.copyWith(
        isSubmitting: true,
        clearValidationError: true,
        clearServerValidationMessage: true,
        clearBannerFailure: true,
      ),
    );

    final result = await _repository.skipExerciseType(
      sessionId: active.session.id,
      exerciseType: wireType,
      idempotencyKey: key,
    );
    if (isClosed) {
      return;
    }

    switch (result) {
      case Ok(value: final nextSession):
        _pendingSkipTypeKey = null;
        _pendingSkipTypeExerciseId = null;
        _emitSessionState(nextSession);
      case Err(:final failure):
        if (failure.clientAction == ClientAction.showInline) {
          final inlineMessage = failure.details.isNotEmpty
              ? failure.details.first.issue
              : failure.uiMessageRu;
          emit(
            active.copyWith(
              isSubmitting: false,
              serverValidationMessage: inlineMessage,
              clearBannerFailure: true,
            ),
          );
        } else {
          emit(
            active.copyWith(
              isSubmitting: false,
              bannerFailure: _bannerForFailure(failure),
            ),
          );
        }
    }
  }

  void _emitSessionState(PlacementSession session) {
    _pendingAnswerKey = null;
    _pendingAnswerResponseTimeSeconds = null;
    if (session.isFinished) {
      pauseQuestionTimer();
      emit(PlacementCompleted(session: session));
      return;
    }
    if (session.nextExercise case final ExerciseDomainModel nextExercise) {
      _resetQuestionTimer();
      emit(
        PlacementQuestionActive(
          session: session,
          exercise: nextExercise,
          questionDisplayedAtMs: _nowMs(),
        ),
      );
      return;
    }
    pauseQuestionTimer();
    emit(PlacementError(failure: AppFailure.validation()));
  }

  static AppFailure? _bannerForFailure(AppFailure failure) =>
      switch (failure.clientAction) {
        ClientAction.showBanner ||
        ClientAction.queueRetry ||
        ClientAction.forceLogout ||
        ClientAction.none => failure,
        ClientAction.refreshToken ||
        ClientAction.showInline => null,
      };
}
