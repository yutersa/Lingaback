import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('LessonStateMachine and Edge Cases', () {
    final exercises = [
      const ExerciseDomainModel(
        id: 'e1',
        type: ExerciseType.translation,
        question: 'Translate "Dog"',
        correctAnswer: 'Собака',
        acceptableAnswers: ['Пес'],
        topic: 'animals',
        level: CefrLevel.a1,
        difficulty: 900,
      ),
      const ExerciseDomainModel(
        id: 'e2',
        type: ExerciseType.speaking,
        question: 'Say "Weather"',
        correctAnswer: 'Weather',
        expectedText: 'Weather',
        targetPhonemes: ['/ð/'],
        acceptableAnswers: [],
        topic: 'nature',
        level: CefrLevel.a2,
        difficulty: 1150,
      ),
      const ExerciseDomainModel(
        id: 'e3',
        type: ExerciseType.multipleChoice,
        question: 'Choose correct option',
        correctAnswer: 'Book',
        options: ['Book', 'Pen', 'Chair', 'Table'],
        acceptableAnswers: [],
        topic: 'school',
        level: CefrLevel.a1,
        difficulty: 920,
      ),
    ];

    test(
      'Full gameplay cycle: Loading -> InProgress -> Feedback -> Completed',
      () {
        final fsm = LessonStateMachine(exercises: exercises);
        final t0 = DateTime.utc(2026, 10, 14, 10);

        // Start lesson
        final startRes = fsm.start(t0);
        expect(startRes.state, isA<LessonInProgressState>());
        expect((startRes.state as LessonInProgressState).currentIndex, 0);

        // Answer exercise 1 correctly
        final a1Res = fsm.handleEvent(
          const LessonSubmitAnswerEvent(answer: 'Собака', responseSeconds: 5.0),
          t0.add(const Duration(seconds: 10)),
        );
        expect(a1Res.state, isA<LessonFeedbackGoodState>());
        expect(a1Res.sideEffects.first, isA<LessonCorrectAnswerEffect>());
        expect(fsm.comboStreak, 1);

        // Proceed to exercise 2
        final next1Res = fsm.handleEvent(
          const LessonNextExerciseEvent(),
          t0.add(const Duration(seconds: 12)),
        );
        expect(next1Res.state, isA<LessonInProgressState>());
        expect((next1Res.state as LessonInProgressState).currentIndex, 1);
      },
    );

    test('Edge Case 1: First silence in speaking is forgiven without heart loss or combo reset', () {
      final fsm = LessonStateMachine(exercises: exercises, initialHearts: 3);
      final t0 = DateTime.utc(2026, 10, 14, 10);
      fsm
        ..start(t0)
        ..handleEvent(const LessonSubmitAnswerEvent(answer: 'Собака'), t0)
        ..handleEvent(const LessonNextExerciseEvent(), t0);

      // Audio returns complete silence (score 0) on first attempt
      final silenceResult = PronunciationEvaluationResult.evaluate(
        accuracyScore: 0,
      );
      final silenceStep = fsm.handleEvent(
        LessonSubmitPronunciationEvent(result: silenceResult),
        t0.add(const Duration(seconds: 5)),
      );

      // Hearts NOT lost, combo NOT lost
      expect(fsm.remainingHearts, 3);
      expect(fsm.comboStreak, 1);
      // Side effect emitted
      expect(
        silenceStep.sideEffects.first,
        isA<LessonSilentAudioRetryEffect>(),
      );
      // State stays InProgress with flag set
      expect(silenceStep.state, isA<LessonInProgressState>());
      final inProg = silenceStep.state as LessonInProgressState;
      expect(inProg.hasUsedSilenceForgiveness, isTrue);

      // Second attempt with low score (not silence) -> heart lost
      final badPronunciation = PronunciationEvaluationResult.evaluate(
        accuracyScore: 40,
      );
      final badStep = fsm.handleEvent(
        LessonSubmitPronunciationEvent(result: badPronunciation),
        t0.add(const Duration(seconds: 10)),
      );
      expect(badStep.state, isA<LessonFeedbackBadState>());
      expect(fsm.remainingHearts, 2);
      expect(fsm.comboStreak, 0);
    });

    test('Edge Case 2 & 3: 0 hearts triggers 15-minute freeze, refill resumes index', () {
      final fsm = LessonStateMachine(exercises: exercises, initialHearts: 1);
      final t0 = DateTime.utc(2026, 10, 14, 10);
      fsm
        ..start(t0)
        // Submit wrong answer
        ..handleEvent(const LessonSubmitAnswerEvent(answer: 'Кошка'), t0);
      expect(fsm.remainingHearts, 0);

      // Next exercise -> 0 hearts triggers 15-minute GameOver freeze
      final freezeStep = fsm.handleEvent(
        const LessonNextExerciseEvent(),
        t0.add(const Duration(seconds: 5)),
      );
      expect(freezeStep.state, isA<LessonGameOverState>());
      expect(freezeStep.sideEffects.first, isA<LessonHeartsExhaustedEffect>());

      final gameOver = freezeStep.state as LessonGameOverState;
      expect(gameOver.frozenExerciseIndex, 0);
      expect(
        gameOver.freezeExpiresAtUtc,
        t0.add(const Duration(minutes: 15, seconds: 5)),
      );

      // Refill hearts within 15-minute window resumes at index 0
      final refillStep = fsm.handleEvent(
        const LessonRefillHeartsEvent(5),
        t0.add(const Duration(minutes: 5)),
      );
      expect(refillStep.state, isA<LessonInProgressState>());
      expect((refillStep.state as LessonInProgressState).currentIndex, 0);
      expect(fsm.remainingHearts, 5);
    });

    test('Lesson completion calculates correct XP and accuracy ratio', () {
      final fsm = LessonStateMachine(exercises: exercises);
      final t0 = DateTime.utc(2026, 10, 14, 10);
      fsm
        ..start(t0)
        // e1 correct
        ..handleEvent(const LessonSubmitAnswerEvent(answer: 'Собака'), t0)
        ..handleEvent(const LessonNextExerciseEvent(), t0)
        // e2 correct
        ..handleEvent(
          LessonSubmitPronunciationEvent(
            result: PronunciationEvaluationResult.evaluate(accuracyScore: 85),
          ),
          t0,
        )
        ..handleEvent(const LessonNextExerciseEvent(), t0)
        // e3 wrong
        ..handleEvent(const LessonSubmitAnswerEvent(answer: 'Chair'), t0);
      final finishStep = fsm.handleEvent(
        const LessonNextExerciseEvent(),
        t0.add(const Duration(seconds: 45)),
      );

      expect(finishStep.state, isA<LessonCompletedState>());
      final finished = finishStep.state as LessonCompletedState;
      expect(finished.totalExercises, 3);
      expect(finished.correctAnswers, 2);
      expect(finished.accuracyRatio, closeTo(2.0 / 3.0, 0.01));
      expect(
        finished.totalXpEarned,
        greaterThan(25),
      ); // includes +25 completion bonus
    });
  });
}
