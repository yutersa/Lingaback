import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_catalog.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';
import 'package:yazykoved_mobile/features/trial/presentation/guest_trial_state.dart';

final class GuestTrialCubit({
  GuestTrialStore? trialStore,
  List<GuestTrialExercise>? exercises,
  DamerauLevenshteinMatcher? matcher,
  DateTime Function()? nowUtc,
}) extends Cubit<GuestTrialState> {
  this
    : super(
        GuestTrialInProgress(
          exercises: (exercises == null || exercises.isEmpty)
              ? GuestTrialCatalog.defaultExercises
              : List<GuestTrialExercise>.unmodifiable(exercises),
          currentIndex: 0,
          hearts: _initialHearts,
          maxHearts: _initialHearts,
          comboStreak: 0,
          correctCount: 0,
          xpEarned: 0,
        ),
      );

  static const int _initialHearts = 5;
  static const int _completionBonusXp = 25;

  final GuestTrialStore? _trialStore = trialStore;
  final DamerauLevenshteinMatcher _matcher =
      matcher ?? DamerauLevenshteinMatcher();
  final DateTime Function() _nowUtc = nowUtc ?? DateTime.now;

  void selectOption(String option) {
    final current = _editableState;
    if (current == null) {
      return;
    }
    emit(current.copyWith(selectedOption: option));
  }

  void toggleWordIndex(int optionIndex) {
    final current = _editableState;
    if (current == null ||
        current.currentExercise.kind != GuestTrialExerciseKind.wordOrder) {
      return;
    }
    if (optionIndex < 0 ||
        optionIndex >= current.currentExercise.options.length) {
      return;
    }
    final nextIndices = List<int>.of(current.selectedWordIndices);
    if (nextIndices.contains(optionIndex)) {
      nextIndices.remove(optionIndex);
    } else {
      nextIndices.add(optionIndex);
    }
    emit(
      current.copyWith(
        selectedWordIndices: List<int>.unmodifiable(nextIndices),
      ),
    );
  }

  void removeAssembledWordAt(int position) {
    final current = _editableState;
    if (current == null ||
        position < 0 ||
        position >= current.selectedWordIndices.length) {
      return;
    }
    final nextIndices = List<int>.of(current.selectedWordIndices)
      ..removeAt(position);
    emit(
      current.copyWith(
        selectedWordIndices: List<int>.unmodifiable(nextIndices),
      ),
    );
  }

  void clearWordOrder() {
    final current = _editableState;
    if (current == null || current.selectedWordIndices.isEmpty) {
      return;
    }
    emit(current.copyWith(selectedWordIndices: const <int>[]));
  }

  void updateTypedAnswer(String value) {
    final current = _editableState;
    if (current == null ||
        current.currentExercise.kind != GuestTrialExerciseKind.listening) {
      return;
    }
    emit(current.copyWith(typedAnswer: value));
  }

  void toggleShowAudioText() {
    final current = _editableState;
    if (current == null ||
        current.currentExercise.kind != GuestTrialExerciseKind.listening) {
      return;
    }
    emit(current.copyWith(showAudioText: !current.showAudioText));
  }

  void enableCantListenMode() {
    final current = _editableState;
    if (current == null ||
        current.currentExercise.kind != GuestTrialExerciseKind.listening) {
      return;
    }
    emit(
      current.copyWith(
        cantListenMode: true,
        typedAnswer: '',
        clearSelectedOption: true,
      ),
    );
  }

  void selectLeftPair(String left) {
    final current = _editableState;
    if (current == null ||
        current.currentExercise.kind != GuestTrialExerciseKind.matchingPairs) {
      return;
    }
    if (current.matchedPairs.containsKey(left)) {
      return;
    }
    if (current.selectedLeftPair == left) {
      emit(current.copyWith(clearSelectedLeftPair: true, clearWrongPair: true));
      return;
    }
    final pendingRight = current.selectedRightPair;
    if (pendingRight != null) {
      _evaluatePair(current, left: left, right: pendingRight);
      return;
    }
    emit(current.copyWith(selectedLeftPair: left, clearWrongPair: true));
  }

  void selectRightPair(String right) {
    final current = _editableState;
    if (current == null ||
        current.currentExercise.kind != GuestTrialExerciseKind.matchingPairs) {
      return;
    }
    if (current.matchedPairs.containsValue(right)) {
      return;
    }
    if (current.selectedRightPair == right) {
      emit(
        current.copyWith(clearSelectedRightPair: true, clearWrongPair: true),
      );
      return;
    }
    final pendingLeft = current.selectedLeftPair;
    if (pendingLeft != null) {
      _evaluatePair(current, left: pendingLeft, right: right);
      return;
    }
    emit(current.copyWith(selectedRightPair: right, clearWrongPair: true));
  }

  void submitAnswer() {
    final current = _editableState;
    if (current == null || !current.canSubmit) {
      return;
    }
    final exercise = current.currentExercise;
    final GuestTrialFeedbackKind kind = switch (exercise.kind) {
      GuestTrialExerciseKind.multipleChoice ||
      GuestTrialExerciseKind.fillBlank => _gradeClosedChoice(
        current.selectedOption ?? '',
        exercise,
      ),
      GuestTrialExerciseKind.wordOrder => _gradeWordOrder(
        current.assembledWords.join(' '),
        exercise,
      ),
      GuestTrialExerciseKind.matchingPairs => GuestTrialFeedbackKind.correct,
      GuestTrialExerciseKind.listening =>
        current.cantListenMode
            ? _gradeClosedChoice(current.selectedOption ?? '', exercise)
            : _gradeTypedAnswer(current.typedAnswer, exercise),
    };

    _applyGradedOutcome(current, exercise: exercise, kind: kind);
  }

  Future<void> continueToNext() async {
    final current = state;
    if (current is! GuestTrialInProgress || !current.isAwaitingContinue) {
      return;
    }
    final nextIndex = current.currentIndex + 1;
    if (nextIndex < current.totalExercises) {
      emit(
        GuestTrialInProgress(
          exercises: current.exercises,
          currentIndex: nextIndex,
          hearts: current.hearts,
          maxHearts: current.maxHearts,
          comboStreak: current.comboStreak,
          correctCount: current.correctCount,
          xpEarned: current.xpEarned,
        ),
      );
      return;
    }

    final accuracyRatio = current.totalExercises == 0
        ? 0.0
        : (current.correctCount / current.totalExercises).clamp(0.0, 1.0);
    final estimatedCefr = _estimateCefr(accuracyRatio);
    final totalXp = current.xpEarned + _completionBonusXp;
    final result = GuestTrialResult(
      xpEarned: totalXp,
      accuracyRatio: accuracyRatio,
      estimatedCefr: estimatedCefr,
      completedAtUtc: _nowUtc().toUtc(),
    );

    final store = _trialStore;
    if (store != null) {
      await store.saveResult(result);
    }
    if (isClosed) {
      return;
    }
    emit(
      GuestTrialCompleted(
        result: result,
        correctCount: current.correctCount,
        totalExercises: current.totalExercises,
        heartsRemaining: current.hearts,
        maxHearts: current.maxHearts,
      ),
    );
  }

  GuestTrialInProgress? get _editableState {
    final current = state;
    if (current is! GuestTrialInProgress || current.isAwaitingContinue) {
      return null;
    }
    return current;
  }

  void _evaluatePair(
    GuestTrialInProgress current, {
    required String left,
    required String right,
  }) {
    final exercise = current.currentExercise;
    final expectedRight = exercise.matchingPairs[left];
    if (expectedRight == right) {
      final updatedPairs = Map<String, String>.unmodifiable(<String, String>{
        ...current.matchedPairs,
        left: right,
      });
      final nextState = current.copyWith(
        matchedPairs: updatedPairs,
        clearSelectedLeftPair: true,
        clearSelectedRightPair: true,
        clearWrongPair: true,
      );
      if (updatedPairs.length == exercise.matchingPairs.length) {
        final flawless = nextState.matchingMistakes == 0;
        final nextCombo = flawless ? nextState.comboStreak + 1 : 0;
        final nextCorrect = flawless
            ? nextState.correctCount + 1
            : nextState.correctCount;
        final earnedXp = flawless ? 10 + (nextCombo * 2) : 10;
        emit(
          nextState.copyWith(
            comboStreak: nextCombo,
            correctCount: nextCorrect,
            xpEarned: nextState.xpEarned + earnedXp,
            feedback: GuestTrialFeedback(
              kind: GuestTrialFeedbackKind.correct,
              correctAnswer: exercise.correctAnswer,
              explanationRu: exercise.explanationRu,
              explanationEn: exercise.explanationEn,
            ),
          ),
        );
        return;
      }
      emit(nextState);
      return;
    }

    final nextHearts = (current.hearts - 1).clamp(0, current.maxHearts);
    emit(
      current.copyWith(
        hearts: nextHearts,
        clearSelectedLeftPair: true,
        clearSelectedRightPair: true,
        wrongPairLeft: left,
        wrongPairRight: right,
        matchingMistakes: current.matchingMistakes + 1,
      ),
    );
  }

  GuestTrialFeedbackKind _gradeClosedChoice(
    String selected,
    GuestTrialExercise exercise,
  ) {
    final normalizedSelected = selected.trim().toLowerCase();
    final candidates = <String>[
      exercise.correctAnswer,
      ...exercise.acceptableAnswers,
    ];
    final matched = candidates.any(
      (candidate) => candidate.trim().toLowerCase() == normalizedSelected,
    );
    return matched
        ? GuestTrialFeedbackKind.correct
        : GuestTrialFeedbackKind.incorrect;
  }

  GuestTrialFeedbackKind _gradeWordOrder(
    String assembled,
    GuestTrialExercise exercise,
  ) {
    final normalized = _collapseSpaces(assembled).toLowerCase();
    final candidates = <String>[
      exercise.correctAnswer,
      ...exercise.acceptableAnswers,
    ];
    final matched = candidates.any(
      (candidate) => _collapseSpaces(candidate).toLowerCase() == normalized,
    );
    return matched
        ? GuestTrialFeedbackKind.correct
        : GuestTrialFeedbackKind.incorrect;
  }

  GuestTrialFeedbackKind _gradeTypedAnswer(
    String typed,
    GuestTrialExercise exercise,
  ) {
    final matchResult = _matcher.match(
      userAnswer: typed,
      correctAnswer: exercise.correctAnswer,
      acceptableAnswers: exercise.acceptableAnswers,
    );
    if (matchResult.isCorrect) {
      return matchResult.hasMinorTypos
          ? GuestTrialFeedbackKind.typoAccepted
          : GuestTrialFeedbackKind.correct;
    }
    return GuestTrialFeedbackKind.incorrect;
  }

  void _applyGradedOutcome(
    GuestTrialInProgress current, {
    required GuestTrialExercise exercise,
    required GuestTrialFeedbackKind kind,
  }) {
    final isPositive = kind != GuestTrialFeedbackKind.incorrect;
    final nextCombo = isPositive ? current.comboStreak + 1 : 0;
    final nextCorrect = isPositive
        ? current.correctCount + 1
        : current.correctCount;
    final nextXp = isPositive
        ? current.xpEarned + 10 + (nextCombo * 2)
        : current.xpEarned;
    final nextHearts = isPositive
        ? current.hearts
        : (current.hearts - 1).clamp(0, current.maxHearts);

    emit(
      current.copyWith(
        hearts: nextHearts,
        comboStreak: nextCombo,
        correctCount: nextCorrect,
        xpEarned: nextXp,
        feedback: GuestTrialFeedback(
          kind: kind,
          correctAnswer: exercise.correctAnswer,
          explanationRu: exercise.explanationRu,
          explanationEn: exercise.explanationEn,
        ),
      ),
    );
  }

  static String _collapseSpaces(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _estimateCefr(double accuracyRatio) {
    if (accuracyRatio >= 0.85) {
      return 'B1';
    }
    if (accuracyRatio >= 0.60) {
      return 'A2';
    }
    return 'A1';
  }
}
