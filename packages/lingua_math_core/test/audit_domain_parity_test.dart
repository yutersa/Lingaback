import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('Audit Domain Parity Checks', () {
    test('LeagueTier exposes all 10 canonical tiers in ascending order', () {
      expect(LeagueTier.values.length, 10);
      expect(LeagueTier.ruby.nextTier, LeagueTier.emerald);
      expect(LeagueTier.emerald.nextTier, LeagueTier.amethyst);
      expect(LeagueTier.diamond.previousTier, LeagueTier.obsidian);
      expect(LeagueTier.diamond.nextTier, isNull);
    });

    test('LeagueLeaderboardCalculator enforces promotionXpThreshold when set', () {
      const calc = LeagueLeaderboardCalculator();
      final now = DateTime.utc(2026, 12, 16);
      final entries = [
        LeaderboardEntry(
          userId: 'u0',
          displayName: 'Zero',
          weeklyXp: 0,
          eloRating: 1200,
          rank: 0,
          zone: LeagueZone.safe,
          lastActivityUtc: now,
        ),
        LeaderboardEntry(
          userId: 'u1',
          displayName: 'High',
          weeklyXp: 600,
          eloRating: 1200,
          rank: 0,
          zone: LeagueZone.safe,
          lastActivityUtc: now,
        ),
      ];

      final ranked = calc.rankParticipants(
        entries,
        promotionXpThreshold: 500,
      );
      expect(ranked.first.userId, 'u1');
      expect(ranked.first.zone, LeagueZone.promotion);
      expect(ranked.last.userId, 'u0');
      expect(ranked.last.zone, LeagueZone.safe);
    });

    test('DamerauLevenshteinMatcher protects morphemes inside multi-word sentences', () {
      final matcher = DamerauLevenshteinMatcher();
      final missingSuffix = matcher.match(
        userAnswer: 'If the weather improve we will hold the meeting',
        correctAnswer: 'If the weather improves we will hold the meeting',
        requiredMorphemeSuffix: 's',
      );
      expect(missingSuffix.isCorrect, isFalse);

      final intactSuffix = matcher.match(
        userAnswer: 'They were reviwing the quarter report',
        correctAnswer: 'They were reviewing the quarter report',
        requiredMorphemeSuffix: 'ing',
      );
      expect(intactSuffix.isCorrect, isTrue);
      expect(intactSuffix.hasMinorTypos, isTrue);

      final multiOk = matcher.matchMultiSelect(
        userAnswers: ['E', 'D'],
        correctAnswers: ['D', 'E'],
      );
      expect(multiOk.isCorrect, isTrue);
    });

    test('StreakEvaluator preserves unused freezes when streak breaks', () {
      const evaluator = StreakEvaluator();
      final user = UserDomainModel.createNew(
        id: 'u1',
        email: 'a@b.c',
        displayName: 'A',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
      ).copyWith(
        currentStreak: 5,
        longestStreak: 5,
        streakFreezes: 1,
        lastPlayedDate: const LocalDate(2026, 12, 1),
      );
      final broken = evaluator.evaluateOnLessonComplete(
        user: user,
        lessonDate: const LocalDate(2026, 12, 5),
      );
      expect(broken.isStreakBroken, isTrue);
      expect(broken.freezesUsed, 0);
      expect(broken.updatedUser.streakFreezes, 1);
    });

    test('LessonStateMachine ignores pronunciation events on non-speaking slots', () {
      final t0 = DateTime.utc(2026, 12, 16);
      final fsm = LessonStateMachine(
        exercises: [
          const ExerciseDomainModel(
            id: 'e1',
            type: ExerciseType.listening,
            question: 'Listen',
            correctAnswer: 'Hello',
            acceptableAnswers: [],
            topic: 'daily',
            level: CefrLevel.a1,
            difficulty: 900,
          ),
        ],
      )..start(t0);
      final step = fsm.handleEvent(
        LessonSubmitPronunciationEvent(
          result: PronunciationEvaluationResult.evaluate(accuracyScore: 100),
        ),
        t0,
      );
      expect(step.state, isA<LessonInProgressState>());
      expect(step.sideEffects, isEmpty);
    });

    test('CrdtStateMerger breaks ties with updatedAtUtc when lastReviewedAtUtc is equal', () {
      const merger = CrdtStateMerger();
      final reviewAt = DateTime.utc(2026, 12, 10);
      final older = DateTime.utc(2026, 12, 11);
      final newer = DateTime.utc(2026, 12, 12);
      final local = VocabItemDomainModel.createNew(
        id: 'v1',
        userId: 'u1',
        word: 'word',
        translation: 'слово_новое',
      ).copyWith(lastReviewedAtUtc: reviewAt, updatedAtUtc: newer);
      final remote = VocabItemDomainModel.createNew(
        id: 'v1',
        userId: 'u1',
        word: 'word',
        translation: 'слово',
      ).copyWith(lastReviewedAtUtc: reviewAt, updatedAtUtc: older);

      final merged = merger.mergeVocabItems(
        localItems: [local],
        remoteItems: [remote],
      );
      expect(merged.single.translation, 'слово_новое');
    });

    test('SessionModeAdvisor recommends long reading on B2+ in auto or explicit mode', () {
      expect(
        SessionModeAdvisor.shouldRecommendLongReading(
          level: CefrLevel.b1,
          preferredMode: UserSessionMode.auto,
        ),
        isFalse,
      );
      expect(
        SessionModeAdvisor.shouldRecommendLongReading(
          level: CefrLevel.b2,
          preferredMode: UserSessionMode.auto,
        ),
        isTrue,
      );
      expect(
        SessionModeAdvisor.shouldRecommendLongReading(
          level: CefrLevel.a1,
          preferredMode: UserSessionMode.longReading,
        ),
        isTrue,
      );
      expect(
        SessionModeAdvisor.shouldRecommendLongReading(
          level: CefrLevel.c2,
          preferredMode: UserSessionMode.microLesson,
        ),
        isFalse,
      );
    });
  });
}
