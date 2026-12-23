import 'package:lingua_math_core/src/models/cefr_level.dart';
import 'package:lingua_math_core/src/models/exercise_domain_model.dart';
import 'package:lingua_math_core/src/models/exercise_type.dart';

final class const ExerciseDifficultyEstimator() {
  int estimateDifficulty({
    required CefrLevel level,
    required ExerciseType type,
    String? questionText,
    String? answerText,
    List<String>? targetPhonemes,
    int wordCount = 0,
    int clauseCount = 1,
  }) {
    final baseElo = level.basePriorElo;
    final mechOffset = type.cognitiveEloOffset;

    final effectiveWordCount = wordCount > 0
        ? wordCount
        : ((questionText ?? '')
                  .split(RegExp(r'\s+'))
                  .where((w) => w.isNotEmpty)
                  .length +
              (answerText ?? '')
                  .split(RegExp(r'\s+'))
                  .where((w) => w.isNotEmpty)
                  .length);

    final lexOffset =
        (effectiveWordCount > 6 ? (effectiveWordCount - 6) * 4 : 0).clamp(
          0,
          80,
        );
    final syntOffset = (clauseCount > 1 ? (clauseCount - 1) * 15 : 0).clamp(
      0,
      60,
    );

    final phonOffset = type == ExerciseType.speaking && targetPhonemes != null
        ? (targetPhonemes.length * 20).clamp(0, 100)
        : 0;

    final raw = baseElo + mechOffset + lexOffset + syntOffset + phonOffset;
    return raw.clamp(100, 3000);
  }

  int estimateForExercise(ExerciseDomainModel exercise) => estimateDifficulty(
    level: exercise.level,
    type: exercise.type,
    questionText: exercise.question,
    answerText: exercise.correctAnswer,
    targetPhonemes: exercise.targetPhonemes,
  );
}
