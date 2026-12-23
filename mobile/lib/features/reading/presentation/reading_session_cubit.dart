import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_state.dart';

final class ReadingSessionCubit(
  final ReadingRepository _repository,
  final UuidV7 _uuidV7,
) extends Cubit<ReadingSessionState> {
  this : super(const ReadingSessionLoading());

  Timer? _countdownTimer;
  Duration _initialDuration = const Duration(minutes: 20);
  int _elapsedSeconds = 0;
  String? _passageId;
  String? _pendingStartKey;
  String? _pendingSubmitKey;
  int _epoch = 0;

  Future<void> load(String passageId) async {
    final epoch = ++_epoch;
    _stopTimer();
    _passageId = passageId;
    emit(const ReadingSessionLoading());

    final draft = await _repository.loadLocalDraft(passageId);
    if (isClosed || epoch != _epoch) {
      return;
    }

    if (draft != null && draft.status == ReadingPassageLocalStatus.inProgress) {
      final draftSessionId = draft.sessionId;
      if (draftSessionId != null && draftSessionId.isNotEmpty) {
        final resumeResult = await _repository.getSession(draftSessionId);
        if (isClosed || epoch != _epoch) {
          return;
        }
        if (resumeResult case Ok(:final value) when !value.isCompleted) {
          _pendingStartKey = null;
          _activateSession(
            value,
            initialAnswers: draft.answersByQuestionId,
            initialElapsedSeconds: draft.elapsedSeconds,
          );
          return;
        }
      }
    }

    final key = _pendingStartKey ??= _uuidV7.generate();
    final result = await _repository.startSession(
      passageId: passageId,
      idempotencyKey: key,
    );
    if (isClosed || epoch != _epoch) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        _pendingStartKey = null;
        if (value.isCompleted) {
          emit(
            ReadingSessionCompleted(
              session: value,
              evaluationsByQuestionId: {
                for (final eval in value.evaluations) eval.questionId: eval,
              },
            ),
          );
          return;
        }
        _activateSession(
          value,
          initialAnswers: const {},
          initialElapsedSeconds: 0,
        );
        unawaited(
          _repository.saveLocalDraft(
            passageId: passageId,
            sessionId: value.id,
            answersByQuestionId: const {},
            elapsedSeconds: 0,
          ),
        );
      case Err(:final failure):
        if (!failure.retryable) {
          _pendingStartKey = null;
        }
        emit(ReadingSessionError(failure: failure));
    }
  }

  void _activateSession(
    ReadingSessionSnapshot session, {
    required Map<String, List<String>> initialAnswers,
    required int initialElapsedSeconds,
  }) {
    final targetMinutes = math.max(session.passage.estimatedMinutes, 1);
    _initialDuration = Duration(minutes: targetMinutes);
    _elapsedSeconds = math.max(0, initialElapsedSeconds);
    final elapsed = Duration(seconds: _elapsedSeconds);
    final remaining = elapsed >= _initialDuration
        ? Duration.zero
        : _initialDuration - elapsed;
    emit(
      ReadingSessionActive(
        session: session,
        answersByQuestionId: Map<String, List<String>>.unmodifiable(
          initialAnswers,
        ),
        remaining: remaining,
      ),
    );
    _startTimer();
  }

  Future<void> pauseSession() async {
    _stopTimer();
    if (state case final ReadingSessionActive active) {
      await _persistActiveDraft(active);
    }
  }

  void resumeSession() {
    if (isClosed || _countdownTimer != null) {
      return;
    }
    if (state case final ReadingSessionActive active
        when !active.isSubmitting) {
      _startTimer();
    }
  }

  Future<void> _persistActiveDraft(ReadingSessionActive active) async {
    final passageId = _passageId ?? active.session.passage.id;
    await _repository.saveLocalDraft(
      passageId: passageId,
      sessionId: active.session.id,
      answersByQuestionId: active.answersByQuestionId,
      elapsedSeconds: _elapsedSeconds,
    );
  }

  void selectSingleOption(String questionId, String option) {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    final next = Map<String, List<String>>.from(current.answersByQuestionId);
    next[questionId] = List<String>.unmodifiable([option]);
    final nextState = current.copyWith(
      answersByQuestionId: Map<String, List<String>>.unmodifiable(next),
    );
    emit(nextState);
    unawaited(_persistActiveDraft(nextState));
  }

  void toggleMultiOption(String questionId, String option) {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    final next = Map<String, List<String>>.from(current.answersByQuestionId);
    final selected = List<String>.from(next[questionId] ?? const []);
    if (selected.contains(option)) {
      selected.remove(option);
    } else {
      selected.add(option);
    }
    next[questionId] = List<String>.unmodifiable(selected);
    final nextState = current.copyWith(
      answersByQuestionId: Map<String, List<String>>.unmodifiable(next),
    );
    emit(nextState);
    unawaited(_persistActiveDraft(nextState));
  }

  void setTextAnswer(String questionId, String value) {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    final next = Map<String, List<String>>.from(current.answersByQuestionId);
    next[questionId] = List<String>.unmodifiable([value]);
    final nextState = current.copyWith(
      answersByQuestionId: Map<String, List<String>>.unmodifiable(next),
    );
    emit(nextState);
    unawaited(_persistActiveDraft(nextState));
  }

  Future<void> submit() async {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    final key = _pendingSubmitKey ??= _uuidV7.generate();
    emit(current.copyWith(isSubmitting: true, clearBannerFailure: true));

    final submissions = <ReadingAnswerSubmission>[];
    for (final group in current.session.passage.groups) {
      for (final question in group.questions) {
        final values = [
          for (final raw
              in current.answersByQuestionId[question.id] ?? const <String>[])
            if (raw.trim().isNotEmpty) raw.trim(),
        ];
        if (group.selectionMode == 'multiple') {
          submissions.add(
            ReadingAnswerSubmission(
              questionId: question.id,
              answer: values.join(', '),
              answers: values,
            ),
          );
        } else {
          final first = values.isNotEmpty ? values.first : '';
          submissions.add(
            ReadingAnswerSubmission(
              questionId: question.id,
              answer: first,
              answers: first.isEmpty ? const [] : [first],
            ),
          );
        }
      }
    }

    final durationSeconds = _elapsedSeconds.clamp(0, 7200);
    final result = await _repository.submitAnswers(
      sessionId: current.session.id,
      durationSeconds: durationSeconds,
      answers: submissions,
      idempotencyKey: key,
    );
    if (isClosed) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        _pendingSubmitKey = null;
        _stopTimer();
        emit(
          ReadingSessionCompleted(
            session: value,
            evaluationsByQuestionId: {
              for (final eval in value.evaluations) eval.questionId: eval,
            },
          ),
        );
      case Err(:final failure):
        if (!failure.retryable) {
          _pendingSubmitKey = null;
        }
        final latest = state;
        if (latest is ReadingSessionActive) {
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

  void clearBannerFailure() {
    if (state case final ReadingSessionActive active) {
      if (active.bannerFailure == null) {
        return;
      }
      emit(active.copyWith(clearBannerFailure: true));
    }
  }

  void _startTimer() {
    _stopTimer();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed) {
        _stopTimer();
        return;
      }
      final current = state;
      if (current is! ReadingSessionActive) {
        _stopTimer();
        return;
      }
      if (current.isSubmitting) {
        return;
      }
      if (_elapsedSeconds < 7200) {
        _elapsedSeconds++;
      }
      if (current.remaining <= Duration.zero) {
        if (_elapsedSeconds >= 7200) {
          _stopTimer();
        }
        return;
      }
      final nextRemaining = current.remaining > const Duration(seconds: 1)
          ? current.remaining - const Duration(seconds: 1)
          : Duration.zero;
      emit(current.copyWith(remaining: nextRemaining));
    });
  }

  void _stopTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  @override
  Future<void> close() {
    _stopTimer();
    if (state case final ReadingSessionActive active) {
      unawaited(_persistActiveDraft(active));
    }
    return super.close();
  }
}
