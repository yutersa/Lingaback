import 'dart:math' as math;

import 'package:lingua_math_core/src/models/exercise_domain_model.dart';
import 'package:lingua_math_core/src/models/exercise_type.dart';
import 'package:lingua_math_core/src/models/user_domain_model.dart';
import 'package:lingua_math_core/src/models/vocab_item_domain_model.dart';

final class const FlowChannelLessonBuilder() {
  static const List<int> kPacingOffsets = [-60, -40, -10, 20, 50, 80, -30];
  static const int kLessonExerciseCount = 7;
  static const int kMinDistinctExerciseTypes = 3;

  List<ExerciseDomainModel> buildLesson({
    required UserDomainModel user,
    required List<ExerciseDomainModel> candidatePool,
    List<VocabItemDomainModel> dueVocab = const [],
    math.Random? random,
    int corridorMargin = 100,
    String? focusInterest,
    int? seed,
  }) {
    final eligiblePool = [
      for (final item in candidatePool)
        if (!item.requiresMedia) item,
    ];
    if (eligiblePool.isEmpty) return const [];
    if (eligiblePool.length <= kLessonExerciseCount) {
      return List<ExerciseDomainModel>.unmodifiable(eligiblePool);
    }

    final rng = random ?? math.Random(seed ?? 42);
    final chosen = <ExerciseDomainModel>[];
    final chosenIds = <String>{};
    final chosenTypes = <ExerciseType>{};

    final dueWordsLower = dueVocab.map((v) => v.word.toLowerCase()).toSet();
    final userInterestsLower = user.interests
        .map((s) => s.toLowerCase())
        .toSet();
    final normalizedFocus = focusInterest?.trim().toLowerCase();
    final hasFocus = normalizedFocus != null && normalizedFocus.isNotEmpty;

    final userElo = user.eloRating;
    final minCorridor = userElo - corridorMargin;
    final maxCorridor = userElo + corridorMargin;

    final inCorridorCandidates = eligiblePool
        .where(
          (e) => e.difficulty >= minCorridor && e.difficulty <= maxCorridor,
        )
        .toList();

    final pool = inCorridorCandidates.length >= kLessonExerciseCount
        ? inCorridorCandidates
        : eligiblePool;

    for (var slot = 0; slot < kLessonExerciseCount; slot++) {
      final targetDifficulty = (userElo + kPacingOffsets[slot]).clamp(
        100,
        3000,
      );

      ExerciseDomainModel? bestCandidate;
      var bestScore = double.infinity;

      final remainingSlots = kLessonExerciseCount - slot;
      final neededTypes = kMinDistinctExerciseTypes - chosenTypes.length;
      final mustPickNewType = neededTypes >= remainingSlots;

      for (final candidate in pool) {
        if (chosenIds.contains(candidate.id)) continue;

        if (chosen.length >= 2) {
          final lastType = chosen[chosen.length - 1].type;
          final prevType = chosen[chosen.length - 2].type;
          if (candidate.type == lastType && candidate.type == prevType) {
            continue;
          }
        }

        final isNewType = !chosenTypes.contains(candidate.type);
        if (mustPickNewType && !isNewType) {
          continue;
        }

        var score = (candidate.difficulty - targetDifficulty).abs().toDouble();

        final topicLower = candidate.topic.toLowerCase();
        final interestMatch =
            userInterestsLower.contains(topicLower) ||
            candidate.interestCodes.any(
              (c) => userInterestsLower.contains(c.toLowerCase()),
            );
        if (interestMatch) {
          score -= 30.0;
        }
        if (hasFocus &&
            (topicLower == normalizedFocus ||
                candidate.interestCodes.any(
                  (c) => c.toLowerCase() == normalizedFocus,
                ))) {
          score -= 45.0;
        }

        final qLower = candidate.question.toLowerCase();
        final aLower = candidate.correctAnswer.toLowerCase();
        final hasDueWord = dueWordsLower.any(
          (w) => qLower.contains(w) || aLower.contains(w),
        );
        if (hasDueWord) {
          score -= 40.0;
        }

        if (isNewType && chosenTypes.length < kMinDistinctExerciseTypes) {
          score -= 20.0;
        }

        score += rng.nextDouble() * 2.0;

        if (score < bestScore) {
          bestScore = score;
          bestCandidate = candidate;
        }
      }

      bestCandidate ??= pool.firstWhere(
        (c) => !chosenIds.contains(c.id),
        orElse: () =>
            eligiblePool.firstWhere((c) => !chosenIds.contains(c.id)),
      );

      chosen.add(bestCandidate);
      chosenIds.add(bestCandidate.id);
      chosenTypes.add(bestCandidate.type);
    }

    return List<ExerciseDomainModel>.unmodifiable(chosen);
  }
}
