import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';

enum GuestTrialFeedbackKind() {
  correct,
  typoAccepted,
  incorrect,
}

final class const GuestTrialFeedback({
  required final GuestTrialFeedbackKind kind,
  required final String correctAnswer,
  required final String explanationRu,
  required final String explanationEn,
});

sealed class const GuestTrialState();

final class const GuestTrialInProgress({
  required final List<GuestTrialExercise> exercises,
  required final int currentIndex,
  required final int hearts,
  required final int maxHearts,
  required final int comboStreak,
  required final int correctCount,
  required final int xpEarned,
  final String? selectedOption,
  final List<int> selectedWordIndices = const <int>[],
  final String typedAnswer = '',
  final String? selectedLeftPair,
  final String? selectedRightPair,
  final Map<String, String> matchedPairs = const <String, String>{},
  final String? wrongPairLeft,
  final String? wrongPairRight,
  final int matchingMistakes = 0,
  final bool showAudioText = false,
  final bool cantListenMode = false,
  final GuestTrialFeedback? feedback,
}) extends GuestTrialState {
  GuestTrialExercise get currentExercise => exercises[currentIndex];

  int get totalExercises => exercises.length;

  double get progress => totalExercises == 0
      ? 0
      : (currentIndex + (feedback != null ? 1 : 0)) / totalExercises;

  bool get isAwaitingContinue => feedback != null;

  List<String> get assembledWords => <String>[
    for (final index in selectedWordIndices)
      if (index >= 0 && index < currentExercise.options.length)
        currentExercise.options[index],
  ];

  bool get canSubmit {
    if (isAwaitingContinue) {
      return false;
    }
    return switch (currentExercise.kind) {
      GuestTrialExerciseKind.multipleChoice ||
      GuestTrialExerciseKind.fillBlank => selectedOption != null,
      GuestTrialExerciseKind.wordOrder => selectedWordIndices.isNotEmpty,
      GuestTrialExerciseKind.matchingPairs =>
        matchedPairs.length == currentExercise.matchingPairs.length &&
            currentExercise.matchingPairs.isNotEmpty,
      GuestTrialExerciseKind.listening =>
        cantListenMode ? selectedOption != null : typedAnswer.trim().isNotEmpty,
    };
  }

  GuestTrialInProgress copyWith({
    int? currentIndex,
    int? hearts,
    int? comboStreak,
    int? correctCount,
    int? xpEarned,
    String? selectedOption,
    bool clearSelectedOption = false,
    List<int>? selectedWordIndices,
    String? typedAnswer,
    String? selectedLeftPair,
    bool clearSelectedLeftPair = false,
    String? selectedRightPair,
    bool clearSelectedRightPair = false,
    Map<String, String>? matchedPairs,
    String? wrongPairLeft,
    String? wrongPairRight,
    bool clearWrongPair = false,
    int? matchingMistakes,
    bool? showAudioText,
    bool? cantListenMode,
    GuestTrialFeedback? feedback,
    bool clearFeedback = false,
  }) => GuestTrialInProgress(
    exercises: exercises,
    currentIndex: currentIndex ?? this.currentIndex,
    hearts: hearts ?? this.hearts,
    maxHearts: maxHearts,
    comboStreak: comboStreak ?? this.comboStreak,
    correctCount: correctCount ?? this.correctCount,
    xpEarned: xpEarned ?? this.xpEarned,
    selectedOption: clearSelectedOption
        ? null
        : (selectedOption ?? this.selectedOption),
    selectedWordIndices: selectedWordIndices ?? this.selectedWordIndices,
    typedAnswer: typedAnswer ?? this.typedAnswer,
    selectedLeftPair: clearSelectedLeftPair
        ? null
        : (selectedLeftPair ?? this.selectedLeftPair),
    selectedRightPair: clearSelectedRightPair
        ? null
        : (selectedRightPair ?? this.selectedRightPair),
    matchedPairs: matchedPairs ?? this.matchedPairs,
    wrongPairLeft: clearWrongPair
        ? null
        : (wrongPairLeft ?? this.wrongPairLeft),
    wrongPairRight: clearWrongPair
        ? null
        : (wrongPairRight ?? this.wrongPairRight),
    matchingMistakes: matchingMistakes ?? this.matchingMistakes,
    showAudioText: showAudioText ?? this.showAudioText,
    cantListenMode: cantListenMode ?? this.cantListenMode,
    feedback: clearFeedback ? null : (feedback ?? this.feedback),
  );
}

final class const GuestTrialCompleted({
  required final GuestTrialResult result,
  required final int correctCount,
  required final int totalExercises,
  required final int heartsRemaining,
  required final int maxHearts,
}) extends GuestTrialState {
  int get accuracyPercent => (result.accuracyRatio * 100).round();
}
