import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

@immutable
final class const PronunciationEvaluationResult({
  required final int accuracyScore,
  required final bool isCorrect,
  required final List<String> mispronouncedPhonemes,
  required final String feedback,
  required final bool isSilentOrNoise,
}) {
  factory evaluate({
    required int accuracyScore,
    List<String> mispronouncedPhonemes = const [],
    String feedback = '',
    bool? isSilentOrNoise,
  }) {
    final clampedScore = accuracyScore.clamp(0, 100);
    return PronunciationEvaluationResult(
      accuracyScore: clampedScore,
      isCorrect: clampedScore >= 70,
      mispronouncedPhonemes: List<String>.unmodifiable(mispronouncedPhonemes),
      feedback: feedback,
      isSilentOrNoise: isSilentOrNoise ?? (clampedScore == 0),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PronunciationEvaluationResult &&
          runtimeType == other.runtimeType &&
          accuracyScore == other.accuracyScore &&
          isCorrect == other.isCorrect &&
          const ListEquality<String>().equals(
            mispronouncedPhonemes,
            other.mispronouncedPhonemes,
          ) &&
          feedback == other.feedback &&
          isSilentOrNoise == other.isSilentOrNoise;

  @override
  int get hashCode => Object.hash(
    accuracyScore,
    isCorrect,
    const ListEquality<String>().hash(mispronouncedPhonemes),
    feedback,
    isSilentOrNoise,
  );
}
