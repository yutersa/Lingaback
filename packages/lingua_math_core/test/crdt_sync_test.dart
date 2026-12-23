import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('CrdtStateMerger (CRDT Semilattices & LWW-Element-Set)', () {
    const merger = CrdtStateMerger();

    test(
      'User state merge: Max-semilattice for streaks, PN-counter for XP & Gems',
      () {
        final local =
            UserDomainModel.createNew(
              id: 'u1',
              email: 'test@example.com',
              displayName: 'Alex',
              nativeLanguage: 'ru',
              targetLanguage: 'en',
              interests: const ['travel'],
            ).copyWith(
              currentStreak: 4,
              longestStreak: 7,
              totalXp: 500,
              gems: 120,
              streakFreezes: 1,
              calibrationExercisesCompleted: 10,
              eloRating: 1450,
            );

        final remote =
            UserDomainModel.createNew(
              id: 'u1',
              email: 'test@example.com',
              displayName: 'Alex',
              nativeLanguage: 'ru',
              targetLanguage: 'en',
              interests: const ['it', 'cinema'],
            ).copyWith(
              currentStreak: 6,
              longestStreak: 6,
              totalXp: 800,
              gems: 200,
              streakFreezes: 2,
              calibrationExercisesCompleted: 25,
              eloRating: 1520,
            );

        final merged = merger.mergeUserState(
          local: local,
          remote: remote,
          xpDeltaFromOffline: 150,
          gemsDeltaFromOffline: 30,
        );

        // Streaks: max(4, 6) = 6, longest = max(7, 6, 6) = 7
        expect(merged.currentStreak, 6);
        expect(merged.longestStreak, 7);

        // XP & Gems: offline deltas applied to remote base (800 + 150 = 950; 200 + 30 = 230)
        expect(merged.totalXp, 950);
        expect(merged.gems, 230);

        // Higher calibration count takes precedence for Elo
        expect(merged.calibrationExercisesCompleted, 25);
        expect(merged.eloRating, 1520);
        expect(merged.currentLevel, CefrLevel.b2);

        // Interests: union of ['travel', 'it', 'cinema']
        expect(merged.interests, containsAll(['travel', 'it', 'cinema']));
        expect(merged.streakFreezes, 2);
      },
    );

    test('Vocab cards merge: LWW-Element-Set based on lastReviewedAtUtc', () {
      final t1 = DateTime.utc(2026, 10, 10, 10);
      final t2 = DateTime.utc(2026, 10, 12, 14); // Later

      final localCards = [
        VocabItemDomainModel.createNew(
          id: 'card_1',
          userId: 'u1',
          word: 'ubiquitous',
          translation: 'вездесущий',
        ).copyWith(
          repetition: 2,
          interval: 6,
          lastReviewedAtUtc: t1,
          isLeech: false,
        ),
        VocabItemDomainModel.createNew(
          id: 'card_local_only',
          userId: 'u1',
          word: 'resilient',
          translation: 'устойчивый',
        ),
      ];

      final remoteCards = [
        VocabItemDomainModel.createNew(
          id: 'card_1',
          userId: 'u1',
          word: 'ubiquitous',
          translation: 'вездесущий',
        ).copyWith(
          repetition: 3,
          interval: 15,
          lastReviewedAtUtc: t2, // later than t1
          isLeech: true, // discovered leech remotely
        ),
        VocabItemDomainModel.createNew(
          id: 'card_remote_only',
          userId: 'u1',
          word: 'diligent',
          translation: 'прилежный',
        ),
      ];

      final merged = merger.mergeVocabItems(
        localItems: localCards,
        remoteItems: remoteCards,
      );

      expect(merged.length, 3);

      final card1 = merged.firstWhere((c) => c.id == 'card_1');
      expect(card1.repetition, 3);
      expect(card1.interval, 15);
      expect(card1.lastReviewedAtUtc, t2);
      expect(card1.isLeech, isTrue);

      expect(merged.any((c) => c.id == 'card_local_only'), isTrue);
      expect(merged.any((c) => c.id == 'card_remote_only'), isTrue);
    });
  });
}
