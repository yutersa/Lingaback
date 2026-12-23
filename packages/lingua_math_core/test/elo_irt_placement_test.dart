import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('Elo-IRT Psychometric Model', () {
    const eloCalc = EloIrtCalculator();

    test('Expected score is 0.5 when user Elo equals exercise difficulty', () {
      final e = eloCalc.calculateExpectedScore(1400, 1400);
      expect(e, closeTo(0.5, 0.001));
    });

    test('Fisher Information is maximized at E = 0.5', () {
      final fisherMax = eloCalc.calculateFisherInformation(1400, 1400);
      final fisherOff = eloCalc.calculateFisherInformation(1400, 1800);

      expect(fisherMax, closeTo(1.0, 0.001));
      expect(fisherOff, lessThan(fisherMax));
    });

    test('Dynamic K decreases as completed exercises increase', () {
      final k0 = eloCalc.calculateK(0);
      final k5 = eloCalc.calculateK(5);
      final k20 = eloCalc.calculateK(20);
      final k100 = eloCalc.calculateK(100);

      expect(k0, 240.0);
      expect(k5, lessThan(k0));
      expect(k20, lessThan(k5));
      expect(k100, closeTo(32.0, 5.0));
      expect(k100, greaterThanOrEqualTo(32.0));
    });

    test(
      'Lesson batch calibration rule updates Elo based on 70% threshold',
      () {
        final user = UserDomainModel.createNew(
          id: 'u_batch',
          email: 'test@example.com',
          displayName: 'Student',
          nativeLanguage: 'ru',
          targetLanguage: 'en',
          eloRating: 1400,
        );

        // Accuracy 80% >= 70% -> S = 1.0 (rating increases)
        final passedUser = eloCalc.updateUserAfterLesson(
          user: user,
          averageExerciseDifficulty: 1400,
          accuracyRatio: 0.80,
        );
        expect(passedUser.eloRating, greaterThan(1400));

        // Accuracy 60% < 70% -> S = 0.0 (rating decreases)
        final failedUser = eloCalc.updateUserAfterLesson(
          user: user,
          averageExerciseDifficulty: 1400,
          accuracyRatio: 0.60,
        );
        expect(failedUser.eloRating, lessThan(1400));
      },
    );
  });

  group('Adaptive Placement Test Engine (15 questions)', () {
    final engine = PlacementTestEngine();

    test('Beginner onboarding path sets 900 Elo and CEFR A1 immediately', () {
      final state = engine.startTest(isBeginnerOnboarding: true);
      expect(state.isFinished, isTrue);
      expect(state.currentEstimatedElo, 900);
      expect(state.estimatedLevel, CefrLevel.a1);
    });

    test('15 questions adapt target difficulty by +150 / -150', () {
      var state = engine.startTest();
      expect(state.isFinished, isFalse);
      expect(state.currentTargetDifficulty, 1300);

      // Question 1: correct -> next target 1450
      state = engine.processAnswer(currentState: state, isCorrect: true);
      expect(state.questionsCompleted, 1);
      expect(state.currentTargetDifficulty, 1450);

      // Question 2: wrong -> next target 1300
      state = engine.processAnswer(currentState: state, isCorrect: false);
      expect(state.questionsCompleted, 2);
      expect(state.currentTargetDifficulty, 1300);

      // Complete remaining 13 questions
      for (var q = 3; q <= 15; q++) {
        state = engine.processAnswer(currentState: state, isCorrect: true);
      }

      expect(state.questionsCompleted, 15);
      expect(state.isFinished, isTrue);
      expect(state.answersHistory.length, 15);
      expect(state.currentEstimatedElo, greaterThan(1300));
    });
  });

  group('A Priori Exercise Difficulty Estimator', () {
    const estimator = ExerciseDifficultyEstimator();

    test('Calculates difficulty incorporating level base, mechanic offset and phonemes', () {
      final a1MultipleChoice = estimator.estimateDifficulty(
        level: CefrLevel.a1,
        type: ExerciseType.multipleChoice,
        questionText: 'Cat',
        answerText: 'Кошка',
      );

      final c1Speaking = estimator.estimateDifficulty(
        level: CefrLevel.c1,
        type: ExerciseType.speaking,
        questionText: 'Pronounce the following text correctly',
        answerText: 'Through thoughtful thorough analysis',
        targetPhonemes: ['/θ/', '/ð/'],
      );

      expect(a1MultipleChoice, lessThan(1100));
      expect(c1Speaking, greaterThan(1800));
      expect(c1Speaking, greaterThan(a1MultipleChoice));
    });
  });
}
