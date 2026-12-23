import 'package:meta/meta.dart';

@immutable
final class const GradedRecallResult({
  required final int q,
  required final int grade,
  required final String description,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradedRecallResult &&
          runtimeType == other.runtimeType &&
          q == other.q &&
          grade == other.grade &&
          description == other.description;

  @override
  int get hashCode => Object.hash(q, grade, description);
}

final class const ObjectiveQualityGrader() {
  GradedRecallResult gradeRecall({
    required bool isCorrect,
    required double normativeSeconds,
    required double actualResponseSeconds,
    bool usedHint = false,
    bool hasMinorTypos = false,
    bool isSilentOrNoise = false,
  }) {
    if (!isCorrect) {
      if (isSilentOrNoise) {
        return const GradedRecallResult(
          q: 0,
          grade: 1,
          description: 'Complete blackout / noise',
        );
      }
      if (usedHint) {
        return const GradedRecallResult(
          q: 2,
          grade: 1,
          description: 'Incorrect recall even with hint',
        );
      }
      return const GradedRecallResult(
        q: 1,
        grade: 1,
        description: 'Incorrect response; familiar upon seeing correct answer',
      );
    }

    if (usedHint || hasMinorTypos) {
      return const GradedRecallResult(
        q: 3,
        grade: 2,
        description: 'Correct response with difficulty / hint / minor typo',
      );
    }

    if (actualResponseSeconds <= normativeSeconds) {
      return const GradedRecallResult(
        q: 5,
        grade: 4,
        description: 'Perfect, rapid recall',
      );
    }

    return const GradedRecallResult(
      q: 4,
      grade: 3,
      description: 'Correct response after hesitation',
    );
  }
}
