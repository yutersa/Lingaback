import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:glados/glados.dart' hide expect, group, setUp, test;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';

void main() {
  group('Vocab & CRDT Sync Property-Based Tests', () {
    Glados2(any.positiveIntOrZero, any.positiveIntOrZero).test(
      'CrdtSyncPayload.toJson keeps non-negative G-counters and never includes hearts',
      (int xpDelta, int gemsDelta) {
        final nowUtc = DateTime.utc(2026, 5, 1, 12);
        final item = VocabItemDomainModel(
          id: 'vocab-1',
          userId: 'user-1',
          word: 'compass',
          translation: 'компас',
          repetition: 1,
          interval: 1,
          easinessFactor: 2.5,
          nextReviewDateUtc: nowUtc.add(const Duration(days: 1)),
          lapseCount: 0,
          stability: 0.4,
          difficultyFsrs: 5.0,
          consecutiveFailures: 0,
          isLeech: false,
          lastReviewedAtUtc: nowUtc,
        );

        final payload = CrdtSyncPayload(
          deviceId: 'device-pbt-1',
          xpGCounter: {'device-pbt-1': xpDelta},
          gemsGCounter: {'device-pbt-1': gemsDelta},
          vocabUpdates: [
            CrdtVocabUpdateRecord(item: item, updatedAtUtc: nowUtc),
          ],
        );

        final json = payload.toJson();
        expect(json.containsKey('hearts'), isFalse);
        expect(json['device_id'], 'device-pbt-1');

        final xpMap = json['xp_g_counter']! as Map<String, int>;
        final gemsMap = json['gems_g_counter']! as Map<String, int>;
        for (final value in xpMap.values) {
          expect(value, greaterThan(0));
        }
        for (final value in gemsMap.values) {
          expect(value, greaterThan(0));
        }

        final vocabUpdates =
            json['vocab_updates']! as List<Map<String, Object?>>;
        expect(vocabUpdates.length, 1);
        expect(
          (vocabUpdates.first['stability']! as num).toDouble(),
          greaterThan(0),
        );
        final difficulty = (vocabUpdates.first['difficulty_fsrs']! as num)
            .toDouble();
        expect(difficulty, inInclusiveRange(1.0, 10.0));
        expect(
          (vocabUpdates.first['easiness_factor']! as num).toDouble(),
          greaterThanOrEqualTo(1.3),
        );
      },
    );

    Glados3(
      any.intInRange(1, 5),
      any.intInRange(0, 6),
      any.intInRange(0, 6),
    ).test(
      'Sm2FsrsHybridEngine offline scheduling satisfies SQLite CHECK bounds for FSRS-6 and SM-2',
      (int rating, int repetition, int failures) {
        final nowUtc = DateTime.utc(2026, 5, 1, 10);
        final item = VocabItemDomainModel(
          id: 'vocab-srs',
          userId: 'user-1',
          word: 'harbor',
          translation: 'гавань',
          repetition: repetition,
          interval: repetition == 0 ? 0 : 4,
          easinessFactor: 2.4,
          nextReviewDateUtc: nowUtc,
          lapseCount: failures,
          stability: repetition == 0 ? 0.4 : 4.2,
          difficultyFsrs: 5.0,
          consecutiveFailures: failures,
          isLeech: failures >= 5,
          lastReviewedAtUtc: repetition == 0
              ? null
              : nowUtc.subtract(const Duration(days: 4)),
        );

        const fsrs = Sm2FsrsHybridEngine();
        final fsrsNext = fsrs.scheduleFsrs6(
          item: item,
          grade: rating,
          reviewTimeUtc: nowUtc,
        );
        expect(fsrsNext.stability, greaterThan(0.0));
        expect(fsrsNext.difficultyFsrs, inInclusiveRange(1.0, 10.0));
        expect(fsrsNext.easinessFactor, greaterThanOrEqualTo(1.3));
        expect(fsrsNext.interval, greaterThanOrEqualTo(0));
        expect(fsrsNext.repetition, greaterThanOrEqualTo(0));
        expect(fsrsNext.lapseCount, greaterThanOrEqualTo(0));
        if (repetition > 0) {
          expect(fsrsNext.lapseCount, greaterThanOrEqualTo(item.lapseCount));
        }

        const sm2 = Sm2FsrsHybridEngine(mode: SrsEngineMode.sm2);
        final sm2Next = sm2.scheduleReview(
          item: item,
          rating: rating,
          reviewTimeUtc: nowUtc,
        );
        expect(sm2Next.easinessFactor, greaterThanOrEqualTo(1.3));
        expect(sm2Next.interval, greaterThanOrEqualTo(0));
        expect(sm2Next.repetition, greaterThanOrEqualTo(0));
        expect(sm2Next.lapseCount, greaterThanOrEqualTo(item.lapseCount));
      },
    );

    Glados2(any.intInRange(0, 10), any.intInRange(0, 10)).test(
      'CrdtStateMerger preserves monotonic isLeech, max lapseCount, and latest review timestamp',
      (int localLapse, int remoteLapse) {
        final older = DateTime.utc(2026, 5, 1, 8);
        final newer = DateTime.utc(2026, 5, 1, 12);
        final local = VocabItemDomainModel(
          id: 'item-1',
          userId: 'user-1',
          word: 'voyage',
          translation: 'путешествие',
          repetition: 2,
          interval: 5,
          easinessFactor: 2.4,
          nextReviewDateUtc: newer.add(const Duration(days: 5)),
          lapseCount: localLapse,
          stability: 5.0,
          difficultyFsrs: 5.0,
          consecutiveFailures: 0,
          isLeech: localLapse >= 5,
          lastReviewedAtUtc: newer,
        );
        final remote = local.copyWith(
          repetition: 1,
          interval: 1,
          lapseCount: remoteLapse,
          isLeech: remoteLapse >= 5,
          lastReviewedAtUtc: older,
          nextReviewDateUtc: older.add(const Duration(days: 1)),
        );

        const merger = CrdtStateMerger();
        final mergedAB = merger.mergeVocabItems(
          localItems: [local],
          remoteItems: [remote],
        );
        final mergedAA = merger.mergeVocabItems(
          localItems: mergedAB,
          remoteItems: mergedAB,
        );

        expect(mergedAB.length, 1);
        expect(mergedAB.first.lastReviewedAtUtc, newer);
        expect(mergedAB.first.lapseCount, math.max(localLapse, remoteLapse));
        expect(mergedAB.first.isLeech, local.isLeech || remote.isLeech);
        expect(mergedAA, mergedAB);
      },
    );
  });
}
