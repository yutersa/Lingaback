enum GuestTrialExerciseKind() {
  multipleChoice,
  fillBlank,
  wordOrder,
  matchingPairs,
  listening,
}

final class const GuestTrialExercise({
  required final String id,
  required final GuestTrialExerciseKind kind,
  required final String promptEn,
  required final String promptRu,
  required final String correctAnswer,
  final List<String> acceptableAnswers = const <String>[],
  final List<String> options = const <String>[],
  final Map<String, String> matchingPairs = const <String, String>{},
  final String? audioText,
  required final String explanationRu,
  required final String explanationEn,
});

final class const GuestTrialResult({
  required final int xpEarned,
  required final double accuracyRatio,
  required final String estimatedCefr,
  required final DateTime completedAtUtc,
}) {
  static GuestTrialResult? fromJson(Map<String, Object?> json) {
    if (json case {
      'xp_earned': final num xp,
      'accuracy_ratio': final num accuracy,
      'estimated_cefr': final String cefr,
      'completed_at_utc': final String completedRaw,
    }) {
      final parsedDate = DateTime.tryParse(completedRaw);
      final normalizedCefr = cefr.trim();
      if (parsedDate == null || normalizedCefr.isEmpty) {
        return null;
      }
      return GuestTrialResult(
        xpEarned: xp.toInt(),
        accuracyRatio: accuracy.toDouble().clamp(0.0, 1.0),
        estimatedCefr: normalizedCefr,
        completedAtUtc: parsedDate.toUtc(),
      );
    }
    return null;
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'xp_earned': xpEarned,
    'accuracy_ratio': accuracyRatio,
    'estimated_cefr': estimatedCefr,
    'completed_at_utc': completedAtUtc.toUtc().toIso8601String(),
  };
}

abstract interface class GuestTrialStore() {
  Future<GuestTrialResult?> readLastResult();

  Future<void> saveResult(GuestTrialResult result);

  Future<void> clear();
}

final class InMemoryGuestTrialStore({GuestTrialResult? initialResult})
    implements GuestTrialStore {
  GuestTrialResult? _result = initialResult;

  @override
  Future<GuestTrialResult?> readLastResult() =>
      Future<GuestTrialResult?>.value(_result);

  @override
  Future<void> saveResult(GuestTrialResult result) {
    _result = result;
    return Future<void>.value();
  }

  @override
  Future<void> clear() {
    _result = null;
    return Future<void>.value();
  }
}
