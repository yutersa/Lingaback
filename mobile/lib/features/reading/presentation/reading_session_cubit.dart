import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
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

  static const Duration draftSaveDebounce = Duration(milliseconds: 600);

  final ValueNotifier<int> _elapsedSecondsNotifier = ValueNotifier<int>(0);
  Timer? _countdownTimer;
  Timer? _draftSaveTimer;
  Duration _initialDuration = const Duration(minutes: 20);
  int _elapsedSeconds = 0;
  int _lastPersistedElapsedSeconds = 0;
  bool _hasPendingDraftWrite = false;
  String? _passageId;
  String? _pendingStartKey;
  String? _pendingSubmitKey;
  List<ReadingAnswerSubmission>? _pendingSubmitAnswers;
  int? _pendingSubmitDurationSeconds;
  int _epoch = 0;

  ValueListenable<int> get elapsedSecondsListenable => _elapsedSecondsNotifier;

  Duration remainingForElapsed(int elapsedSeconds) {
    final elapsed = Duration(seconds: math.max(0, elapsedSeconds));
    return elapsed >= _initialDuration
        ? Duration.zero
        : _initialDuration - elapsed;
  }

  void _clearPendingSubmit() {
    _pendingSubmitKey = null;
    _pendingSubmitAnswers = null;
    _pendingSubmitDurationSeconds = null;
  }

  void _cancelDraftSaveTimer() {
    _draftSaveTimer?.cancel();
    _draftSaveTimer = null;
  }

  Future<void> load(String passageId) async {
    final epoch = ++_epoch;
    _stopTimer();
    _cancelDraftSaveTimer();
    _hasPendingDraftWrite = false;
    _clearPendingSubmit();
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
        _lastPersistedElapsedSeconds = 0;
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
    _lastPersistedElapsedSeconds = _elapsedSeconds;
    _elapsedSecondsNotifier.value = _elapsedSeconds;
    emit(
      ReadingSessionActive(
        session: session,
        answersByQuestionId: Map<String, List<String>>.unmodifiable(
          initialAnswers,
        ),
        remaining: remainingForElapsed(_elapsedSeconds),
      ),
    );
    _startTimer();
  }

  void setTimerPaused(bool paused) {
    if (paused) {
      unawaited(pauseSession());
    } else {
      resumeSession();
    }
  }

  Future<void> pauseSession() async {
    _stopTimer();
    if (state case final ReadingSessionActive active) {
      final syncedRemaining = remainingForElapsed(_elapsedSeconds);
      final targetState = active.remaining == syncedRemaining
          ? active
          : active.copyWith(remaining: syncedRemaining);
      if (!isClosed && active.remaining != syncedRemaining) {
        emit(targetState);
      }
      await _flushPendingDraft(force: true, overrideState: targetState);
    } else {
      _cancelDraftSaveTimer();
      _hasPendingDraftWrite = false;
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

  void _scheduleDraftSave() {
    _hasPendingDraftWrite = true;
    _cancelDraftSaveTimer();
    _draftSaveTimer = Timer(draftSaveDebounce, () {
      _draftSaveTimer = null;
      unawaited(_flushPendingDraft());
    });
  }

  Future<void> _flushPendingDraft({
    bool force = false,
    ReadingSessionActive? overrideState,
  }) async {
    _cancelDraftSaveTimer();
    if (!force && !_hasPendingDraftWrite) {
      return;
    }
    _hasPendingDraftWrite = false;
    final target =
        overrideState ??
        switch (state) {
          final ReadingSessionActive active => active,
          _ => null,
        };
    if (target == null) {
      return;
    }
    await _persistActiveDraft(target);
  }

  Future<void> _persistActiveDraft(ReadingSessionActive active) async {
    final passageId = _passageId ?? active.session.passage.id;
    final elapsedToSave = _elapsedSeconds;
    _lastPersistedElapsedSeconds = elapsedToSave;
    await _repository.saveLocalDraft(
      passageId: passageId,
      sessionId: active.session.id,
      answersByQuestionId: active.answersByQuestionId,
      elapsedSeconds: elapsedToSave,
    );
  }

  void selectSingleOption(String questionId, String option) {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    final previous = current.answersByQuestionId[questionId];
    if (previous == null || previous.length != 1 || previous.first != option) {
      _clearPendingSubmit();
    }
    final next = Map<String, List<String>>.from(current.answersByQuestionId);
    next[questionId] = List<String>.unmodifiable([option]);
    final nextState = current.copyWith(
      answersByQuestionId: Map<String, List<String>>.unmodifiable(next),
      remaining: remainingForElapsed(_elapsedSeconds),
    );
    emit(nextState);
    _scheduleDraftSave();
  }

  void toggleMultiOption(String questionId, String option) {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    _clearPendingSubmit();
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
      remaining: remainingForElapsed(_elapsedSeconds),
    );
    emit(nextState);
    _scheduleDraftSave();
  }

  void setTextAnswer(String questionId, String value) {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    final previous = current.answersByQuestionId[questionId];
    if (previous == null || previous.length != 1 || previous.first != value) {
      _clearPendingSubmit();
    }
    final next = Map<String, List<String>>.from(current.answersByQuestionId);
    next[questionId] = List<String>.unmodifiable([value]);
    final nextState = current.copyWith(
      answersByQuestionId: Map<String, List<String>>.unmodifiable(next),
      remaining: remainingForElapsed(_elapsedSeconds),
    );
    emit(nextState);
    _scheduleDraftSave();
  }

  Future<void> submit() async {
    final current = state;
    if (current is! ReadingSessionActive || current.isSubmitting) {
      return;
    }
    await _flushPendingDraft(overrideState: current);
    if (isClosed) {
      return;
    }
    final key = _pendingSubmitKey ??= _uuidV7.generate();
    final List<ReadingAnswerSubmission> submissions;
    final int durationSeconds;
    if ((_pendingSubmitAnswers, _pendingSubmitDurationSeconds) case (
      final frozenAnswers?,
      final frozenDuration?,
    )) {
      submissions = frozenAnswers;
      durationSeconds = frozenDuration;
    } else {
      final built = <ReadingAnswerSubmission>[];
      for (final group in current.session.passage.groups) {
        for (final question in group.questions) {
          final values = [
            for (final raw
                in current.answersByQuestionId[question.id] ?? const <String>[])
              if (raw.trim().isNotEmpty) raw.trim(),
          ];
          if (group.selectionMode == 'multiple') {
            built.add(
              ReadingAnswerSubmission(
                questionId: question.id,
                answer: values.join(', '),
                answers: List<String>.unmodifiable(values),
              ),
            );
          } else {
            final first = values.isNotEmpty ? values.first : '';
            built.add(
              ReadingAnswerSubmission(
                questionId: question.id,
                answer: first,
                answers: List<String>.unmodifiable(
                  first.isEmpty ? const <String>[] : <String>[first],
                ),
              ),
            );
          }
        }
      }
      submissions = List<ReadingAnswerSubmission>.unmodifiable(built);
      durationSeconds = _elapsedSeconds.clamp(0, 7200);
      _pendingSubmitAnswers = submissions;
      _pendingSubmitDurationSeconds = durationSeconds;
    }

    emit(
      current.copyWith(
        isSubmitting: true,
        remaining: remainingForElapsed(_elapsedSeconds),
        clearBannerFailure: true,
      ),
    );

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
        _clearPendingSubmit();
        _stopTimer();
        _cancelDraftSaveTimer();
        _hasPendingDraftWrite = false;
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
          _clearPendingSubmit();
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
        _elapsedSecondsNotifier.value = _elapsedSeconds;
      }
      if (_elapsedSeconds >= 7200) {
        _stopTimer();
      }
    });
  }

  void _stopTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  @override
  Future<void> close() {
    _stopTimer();
    _cancelDraftSaveTimer();
    if (state case final ReadingSessionActive active) {
      if (_hasPendingDraftWrite ||
          _elapsedSeconds != _lastPersistedElapsedSeconds) {
        _hasPendingDraftWrite = false;
        unawaited(_persistActiveDraft(active));
      }
    }
    _elapsedSecondsNotifier.dispose();
    return super.close();
  }
}
