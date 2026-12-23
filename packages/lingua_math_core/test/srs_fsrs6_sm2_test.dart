import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('FSRS-6 21-parameter SRS Engine', () {
    const engine = Sm2FsrsHybridEngine();

    test('Initial review creates stability and difficulty correctly', () {
      final item = VocabItemDomainModel.createNew(
        id: 'v1',
        userId: 'u1',
        word: 'ubiquitous',
        translation: 'вездесущий',
      );

      final now = DateTime.utc(2026, 10, 14, 12);

      // Grade 4 (Easy)
      final easyItem = engine.scheduleFsrs6(
        item: item,
        grade: 4,
        reviewTimeUtc: now,
      );
      expect(easyItem.repetition, 1);
      expect(easyItem.stability, kFsrs6DefaultWeights[3]); // w3 for grade 4
      expect(easyItem.interval, greaterThanOrEqualTo(1));
      expect(easyItem.consecutiveFailures, 0);
      expect(easyItem.lapseCount, 0);

      // Grade 1 (Again)
      final againItem = engine.scheduleFsrs6(
        item: item,
        grade: 1,
        reviewTimeUtc: now,
      );
      expect(againItem.repetition, 0);
      expect(againItem.stability, kFsrs6DefaultWeights[0]); // w0 for grade 1
      expect(againItem.consecutiveFailures, 1);
      expect(againItem.lapseCount, 1);
    });

    test('Retention probability decreases monotonically with elapsed days', () {
      const stability = 5.0;
      final r0 = engine.calculateRetention(0.0, stability);
      final r1 = engine.calculateRetention(1.0, stability);
      final r5 = engine.calculateRetention(5.0, stability);
      final r20 = engine.calculateRetention(20.0, stability);

      expect(r0, 1.0);
      expect(r1, lessThan(r0));
      expect(r5, lessThan(r1));
      expect(r20, lessThan(r5));
      expect(r20, greaterThan(0.0));
    });

    test('Optimal interval increases with higher stability', () {
      final i1 = engine.calculateOptimalInterval(2.0);
      final i2 = engine.calculateOptimalInterval(10.0);
      final i3 = engine.calculateOptimalInterval(50.0);

      expect(i1, greaterThanOrEqualTo(1));
      expect(i2, greaterThan(i1));
      expect(i3, greaterThan(i2));
    });

    test('Same day review damps stability update correctly', () {
      final initialDate = DateTime.utc(2026, 10, 14, 8);
      final item = engine.scheduleFsrs6(
        item: VocabItemDomainModel.createNew(
          id: 'v_same',
          userId: 'u1',
          word: 'ephemeral',
          translation: 'эфемерный',
        ),
        grade: 3,
        reviewTimeUtc: initialDate,
      );

      final sameDayReview = initialDate.add(const Duration(hours: 3));
      final updated = engine.scheduleFsrs6(
        item: item,
        grade: 3,
        reviewTimeUtc: sameDayReview,
      );

      expect(updated.stability, greaterThan(0.0));
      expect(updated.lastReviewedAtUtc, sameDayReview);
    });

    test(
      'Lapse on subsequent day decreases stability and increments failures',
      () {
        final day1 = DateTime.utc(2026, 10);
        var item = engine.scheduleFsrs6(
          item: VocabItemDomainModel.createNew(
            id: 'v2',
            userId: 'u1',
            word: 'resilient',
            translation: 'устойчивый',
          ),
          grade: 4,
          reviewTimeUtc: day1,
        );

        final day5 = DateTime.utc(2026, 10, 5);
        item = engine.scheduleFsrs6(item: item, grade: 1, reviewTimeUtc: day5);

        expect(item.repetition, 0);
        expect(item.consecutiveFailures, 1);
        expect(item.lapseCount, 1);
      },
    );
  });

  group('Classic SM-2 Algorithm and Leech Detection', () {
    const sm2Strict = Sm2FsrsHybridEngine(mode: SrsEngineMode.sm2);
    const sm2Overdue = Sm2FsrsHybridEngine(
      mode: SrsEngineMode.sm2,
      enableOverdueBonus: true,
    );

    test('Standard interval progression 1 -> 6 -> round(I * EF)', () {
      final t0 = DateTime.utc(2026, 10);
      var item = VocabItemDomainModel.createNew(
        id: 'sm1',
        userId: 'u1',
        word: 'diligent',
        translation: 'прилежный',
      );

      // Repetition 1
      item = sm2Strict.scheduleSm2(item: item, q: 5, reviewTimeUtc: t0);
      expect(item.repetition, 1);
      expect(item.interval, 1);
      expect(item.easinessFactor, closeTo(2.6, 0.01));

      // Repetition 2
      final t1 = t0.add(const Duration(days: 1));
      item = sm2Strict.scheduleSm2(item: item, q: 4, reviewTimeUtc: t1);
      expect(item.repetition, 2);
      expect(item.interval, 6);

      // Repetition 3
      final t2 = t1.add(const Duration(days: 6));
      item = sm2Strict.scheduleSm2(item: item, q: 5, reviewTimeUtc: t2);
      expect(item.repetition, 3);
      expect(item.interval, (6 * item.easinessFactor).round());
    });

    test('Overdue bonus expands interval when reviewed late', () {
      final t0 = DateTime.utc(2026, 10);
      var item = sm2Strict.scheduleSm2(
        item: VocabItemDomainModel.createNew(
          id: 'sm_overdue',
          userId: 'u1',
          word: 'serendipity',
          translation: 'интуитивная прозорливость',
        ),
        q: 5,
        reviewTimeUtc: t0,
      );
      item = sm2Strict.scheduleSm2(
        item: item,
        q: 5,
        reviewTimeUtc: t0.add(const Duration(days: 1)),
      );
      expect(item.interval, 6);

      // Reviewed 16 days later instead of 6 days later (10 days overdue)
      final lateDate = t0.add(const Duration(days: 17));
      final strictResult = sm2Strict.scheduleSm2(
        item: item,
        q: 5,
        reviewTimeUtc: lateDate,
      );
      final overdueResult = sm2Overdue.scheduleSm2(
        item: item,
        q: 5,
        reviewTimeUtc: lateDate,
      );

      expect(overdueResult.interval, greaterThan(strictResult.interval));
    });

    test('5 consecutive failures flags item as Leech, sets EF = 1.3', () {
      var item = VocabItemDomainModel.createNew(
        id: 'leech1',
        userId: 'u1',
        word: 'anachronism',
        translation: 'анахронизм',
      );

      var currentDate = DateTime.utc(2026, 10);
      for (var i = 1; i <= 4; i++) {
        currentDate = currentDate.add(const Duration(days: 1));
        item = sm2Strict.scheduleSm2(
          item: item,
          q: 2,
          reviewTimeUtc: currentDate,
        );
        expect(item.isLeech, isFalse);
        expect(item.consecutiveFailures, i);
      }

      currentDate = currentDate.add(const Duration(days: 1));
      item = sm2Strict.scheduleSm2(
        item: item,
        q: 1,
        reviewTimeUtc: currentDate,
      );
      expect(item.consecutiveFailures, 5);
      expect(item.isLeech, isTrue);
      expect(item.easinessFactor, 1.3);
      expect(LeechDetector.shouldTriggerMnemonicMicroExercise(item), isTrue);
    });
  });

  group('Objective Quality Grader', () {
    const grader = ObjectiveQualityGrader();

    test(
      'Translates incorrect and correct recalls to appropriate q and Grade',
      () {
        final silent = grader.gradeRecall(
          isCorrect: false,
          normativeSeconds: 15.0,
          actualResponseSeconds: 5.0,
          isSilentOrNoise: true,
        );
        expect(silent.q, 0);
        expect(silent.grade, 1);

        final incorrectWithHint = grader.gradeRecall(
          isCorrect: false,
          normativeSeconds: 15.0,
          actualResponseSeconds: 12.0,
          usedHint: true,
        );
        expect(incorrectWithHint.q, 2);
        expect(incorrectWithHint.grade, 1);

        final correctWithHint = grader.gradeRecall(
          isCorrect: true,
          normativeSeconds: 15.0,
          actualResponseSeconds: 8.0,
          usedHint: true,
        );
        expect(correctWithHint.q, 3);
        expect(correctWithHint.grade, 2);

        final fastCorrect = grader.gradeRecall(
          isCorrect: true,
          normativeSeconds: 15.0,
          actualResponseSeconds: 7.0,
        );
        expect(fastCorrect.q, 5);
        expect(fastCorrect.grade, 4);

        final slowCorrect = grader.gradeRecall(
          isCorrect: true,
          normativeSeconds: 15.0,
          actualResponseSeconds: 18.0,
        );
        expect(slowCorrect.q, 4);
        expect(slowCorrect.grade, 3);
      },
    );
  });
}
