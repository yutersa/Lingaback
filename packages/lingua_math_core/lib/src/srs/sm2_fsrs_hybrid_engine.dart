import 'dart:math' as math;

import 'package:lingua_math_core/src/models/vocab_item_domain_model.dart';
import 'package:lingua_math_core/src/srs/leech_detector.dart';
import 'package:lingua_math_core/src/srs/srs_scheduler.dart';

const List<double> kFsrs6DefaultWeights = [
  0.212,
  1.2931,
  2.3065,
  8.2956,
  6.4133,
  0.8334,
  3.0194,
  0.001,
  1.8722,
  0.1666,
  0.796,
  1.4835,
  0.0614,
  0.2629,
  1.6483,
  0.6014,
  1.8729,
  0.5425,
  0.0912,
  0.0658,
  0.1542,
];

enum SrsEngineMode() {
  sm2,
  fsrs6,
}

final class const Sm2FsrsHybridEngine({
  final SrsEngineMode mode = SrsEngineMode.fsrs6,
  final List<double> fsrsWeights = kFsrs6DefaultWeights,
  final double targetRetention = 0.90,
  final bool enableOverdueBonus = false,
}) implements SrsScheduler {
  double get w20 => fsrsWeights[20];
  double get factorW20 => math.pow(0.9, -1.0 / w20).toDouble() - 1.0;

  double calculateRetention(double elapsedDays, double stability) {
    if (stability <= 0.0) return 0.0;
    if (elapsedDays <= 0.0) return 1.0;
    final inner = 1.0 + factorW20 * (elapsedDays / stability);
    return math.pow(inner, -w20).toDouble();
  }

  double calculateUrgency(double elapsedDays, double stability) =>
      (1.0 - calculateRetention(elapsedDays, stability)).clamp(0.0, 1.0);

  int calculateOptimalInterval(double stability, [double? requestedRetention]) {
    final rReq = requestedRetention ?? targetRetention;
    if (stability <= 0.0) return 1;
    final powerTerm = math.pow(rReq, -1.0 / w20).toDouble() - 1.0;
    final raw = (stability / factorW20) * powerTerm;
    if (raw.isNaN || raw <= 1.0) return 1;
    if (raw.isInfinite || raw >= 36500.0) return 36500;
    return raw.round().clamp(1, 36500);
  }

  VocabItemDomainModel scheduleFsrs6({
    required VocabItemDomainModel item,
    required int grade, // 1: Again, 2: Hard, 3: Good, 4: Easy
    required DateTime reviewTimeUtc,
  }) {
    final gClamped = grade.clamp(1, 4);
    final isFirstReview = item.lastReviewedAtUtc == null;

    final double elapsedDays;
    if (item.lastReviewedAtUtc != null) {
      final diffMs = reviewTimeUtc
          .difference(item.lastReviewedAtUtc!)
          .inMilliseconds;
      elapsedDays = math.max(0.0, diffMs / (1000.0 * 60 * 60 * 24));
    } else {
      elapsedDays = 0.0;
    }

    final double rawStability;
    final double newDifficulty;
    final int newConsecutiveFailures;
    final int newLapseCount;

    final w = fsrsWeights;
    final d0of4 = (w[4] - math.exp(w[5] * 3.0) + 1.0).clamp(1.0, 10.0);

    if (isFirstReview) {
      rawStability = w[gClamped - 1];
      newDifficulty = (w[4] - math.exp(w[5] * (gClamped - 1.0)) + 1.0).clamp(
        1.0,
        10.0,
      );
      newConsecutiveFailures = gClamped == 1 ? 1 : 0;
      newLapseCount = gClamped == 1 ? 1 : 0;
    } else {
      final deltaD = -w[6] * (gClamped - 3.0);
      final dTemp =
          item.difficultyFsrs + deltaD * ((10.0 - item.difficultyFsrs) / 9.0);
      newDifficulty = (w[7] * d0of4 + (1.0 - w[7]) * dTemp).clamp(1.0, 10.0);

      if (elapsedDays < 1.0) {
        rawStability =
            item.stability *
            math.exp(w[17] * (gClamped - 3.0 + w[18])) *
            math.pow(item.stability, -w[19]).toDouble();
      } else {
        final r = calculateRetention(elapsedDays, item.stability);
        if (gClamped >= 2) {
          final hardPenalty = gClamped == 2 ? w[15] : 1.0;
          final easyBonus = gClamped == 4 ? w[16] : 1.0;
          final sPower = math.pow(item.stability, -w[9]).toDouble();
          final expTerm = math.exp(w[10] * (1.0 - r)) - 1.0;
          rawStability =
              item.stability *
              (1.0 +
                  math.exp(w[8]) *
                      (11.0 - item.difficultyFsrs) *
                      sPower *
                      expTerm *
                      hardPenalty *
                      easyBonus);
        } else {
          final dPower = math.pow(item.difficultyFsrs, -w[12]).toDouble();
          final sPlusOnePower =
              math.pow(item.stability + 1.0, w[13]).toDouble() - 1.0;
          final expTerm = math.exp(w[14] * (1.0 - r));
          final rawSf = w[11] * dPower * sPlusOnePower * expTerm;
          rawStability = math.min(item.stability, rawSf);
        }
      }

      if (gClamped == 1) {
        newConsecutiveFailures = item.consecutiveFailures + 1;
        newLapseCount = item.lapseCount + 1;
      } else {
        newConsecutiveFailures = 0;
        newLapseCount = item.lapseCount;
      }
    }

    final newStability = rawStability.clamp(0.01, 36500.0);
    final newInterval = calculateOptimalInterval(newStability);
    final becomesLeech = LeechDetector.isLeech(newConsecutiveFailures);

    return item.copyWith(
      repetition: gClamped == 1 ? 0 : item.repetition + 1,
      interval: newInterval,
      stability: newStability,
      difficultyFsrs: newDifficulty,
      consecutiveFailures: newConsecutiveFailures,
      lapseCount: newLapseCount,
      isLeech: becomesLeech || item.isLeech,
      lastReviewedAtUtc: reviewTimeUtc,
      nextReviewDateUtc: reviewTimeUtc.add(Duration(days: newInterval)),
    );
  }

  VocabItemDomainModel scheduleSm2({
    required VocabItemDomainModel item,
    required int q, // 0..5
    required DateTime reviewTimeUtc,
  }) {
    final qClamped = q.clamp(0, 5);

    final double elapsedDays;
    if (item.lastReviewedAtUtc != null) {
      final diffMs = reviewTimeUtc
          .difference(item.lastReviewedAtUtc!)
          .inMilliseconds;
      elapsedDays = math.max(0.0, diffMs / (1000.0 * 60 * 60 * 24));
    } else {
      elapsedDays = 0.0;
    }

    final efDelta = 0.1 - (5 - qClamped) * (0.08 + (5 - qClamped) * 0.02);
    var newEf = (item.easinessFactor + efDelta).clamp(1.3, 10.0);

    final int newRepetition;
    final int newInterval;
    final int newLapseCount;
    final int newConsecutiveFailures;
    var newIsLeech = item.isLeech;

    if (qClamped >= 3) {
      if (item.repetition == 0) {
        newRepetition = 1;
        newInterval = 1;
      } else if (item.repetition == 1) {
        newRepetition = 2;
        newInterval = 6;
      } else {
        newRepetition = item.repetition + 1;
        if (!enableOverdueBonus) {
          newInterval = (item.interval * newEf).round();
        } else {
          final overdueBonus = math.max(
            0.0,
            (elapsedDays - item.interval) / 2.0,
          );
          newInterval = ((item.interval + overdueBonus) * newEf).round();
        }
      }
      newConsecutiveFailures = 0;
      newLapseCount = item.lapseCount;
    } else {
      newRepetition = 0;
      newInterval = 0;
      newLapseCount = item.lapseCount + 1;
      newConsecutiveFailures = item.consecutiveFailures + 1;
      if (newConsecutiveFailures >= LeechDetector.kLeechThreshold) {
        newIsLeech = true;
        newEf = 1.3;
      }
    }

    final clampedInterval = newInterval.clamp(0, 36500);

    return item.copyWith(
      repetition: newRepetition,
      interval: clampedInterval,
      easinessFactor: newEf,
      lapseCount: newLapseCount,
      consecutiveFailures: newConsecutiveFailures,
      isLeech: newIsLeech,
      lastReviewedAtUtc: reviewTimeUtc,
      nextReviewDateUtc: reviewTimeUtc.add(Duration(days: clampedInterval)),
    );
  }

  @override
  VocabItemDomainModel scheduleReview({
    required VocabItemDomainModel item,
    required int rating,
    required DateTime reviewTimeUtc,
  }) {
    if (mode == SrsEngineMode.fsrs6) {
      final fsrsGrade = rating.clamp(1, 4);
      return scheduleFsrs6(
        item: item,
        grade: fsrsGrade,
        reviewTimeUtc: reviewTimeUtc,
      );
    } else {
      final q = rating <= 4 && rating >= 1
          ? (rating == 4 ? 5 : (rating == 3 ? 4 : (rating == 2 ? 3 : 1)))
          : rating;
      return scheduleSm2(item: item, q: q, reviewTimeUtc: reviewTimeUtc);
    }
  }
}
