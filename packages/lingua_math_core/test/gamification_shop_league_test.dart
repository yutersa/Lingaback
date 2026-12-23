import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('XpCalculator', () {
    const calc = XpCalculator();

    test('Computes multi-factor XP accurately', () {
      // Correct B1 (tier 2), combo 4 (+2), speed 6s (+3), no hint -> 10 + 4 + 2 + 3 = 19
      final xp = calc.calculateExerciseXp(
        isCorrect: true,
        level: CefrLevel.b1,
        comboStreak: 4,
        responseSeconds: 6.0,
      );
      expect(xp, 19);

      // Hint penalty cannot reduce correct answer below 5 XP
      final xpWithHint = calc.calculateExerciseXp(
        isCorrect: true,
        level: CefrLevel.a1, // tier 0
        responseSeconds: 15.0, // no speed bonus
        usedHint: true, // -5 penalty -> 10 - 5 = 5 (clamped min 5)
      );
      expect(xpWithHint, 5);

      // Wrong answer yields 0 XP
      final wrongXp = calc.calculateExerciseXp(
        isCorrect: false,
        level: CefrLevel.c2,
      );
      expect(wrongXp, 0);

      // Lesson completion adds +25 XP
      final completionXp = calc.calculateLessonCompletionXp(
        exercisesCount: 7,
        correctCount: 7,
        accumulatedExerciseXp: 100,
      );
      expect(completionXp, 125);
    });
  });

  group('HeartRegenEngine & AntiCheatTimeValidator', () {
    const regen = HeartRegenEngine();
    final validator = AntiCheatTimeValidator();

    test('4-hour regen preserves incomplete cycle remainder', () {
      final t0 = DateTime.utc(2026, 10, 14, 10);
      var user = UserDomainModel.createNew(
        id: 'u1',
        email: 'test@example.com',
        displayName: 'Player',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
      ).copyWith(hearts: 2, lastHeartRegenTimeUtc: t0);

      // 6 hours later (1 heart gained, 2 hours remaining in current cycle)
      final t6h = t0.add(const Duration(hours: 6));
      user = regen.evaluateHeartRegeneration(user, t6h);

      expect(user.hearts, 3);
      // Remainder preserved: lastHeartRegenTimeUtc moved forward by exactly 4 hours
      expect(user.lastHeartRegenTimeUtc, t0.add(const Duration(hours: 4)));

      // Another 3 hours later (total 9h from t0 -> +1 heart, now 4 hearts)
      final t9h = t0.add(const Duration(hours: 9));
      user = regen.evaluateHeartRegeneration(user, t9h);
      expect(user.hearts, 4);
      expect(user.lastHeartRegenTimeUtc, t0.add(const Duration(hours: 8)));
    });

    test('Losing heart from 4 -> 3 does NOT overwrite active regen timer', () {
      final t0 = DateTime.utc(2026, 10, 14, 10);
      final user = UserDomainModel.createNew(
        id: 'u2',
        email: 'test@example.com',
        displayName: 'Player',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
      ).copyWith(hearts: 4, lastHeartRegenTimeUtc: t0);

      final laterTime = t0.add(const Duration(hours: 1));
      final afterLoss = regen.consumeHeart(user, laterTime);

      expect(afterLoss.hearts, 3);
      // Still anchored to t0!
      expect(afterLoss.lastHeartRegenTimeUtc, t0);
    });

    test('AntiCheatTimeValidator detects fast-forward clock tampering', () {
      final srvSync = DateTime.utc(2026, 10, 14, 12);
      const monoStart = 10000; // 10s
      validator.syncWithServer(srvSync, monoStart);

      // 10 minutes elapsed in real monotonic time (600,000 ms)
      const monoCurrent = monoStart + 600000;
      final expectedMonoTime = srvSync.add(const Duration(minutes: 10));

      // User changed phone clock 5 hours forward to bypass 4-hour heart regen!
      final tamperedSysTime = srvSync.add(const Duration(hours: 5));
      final snapshot = validator.evaluateTime(tamperedSysTime, monoCurrent);

      expect(snapshot.isClockTampered, isTrue);
      // Trusted time clamps to monotonic time, defeating cheat!
      expect(snapshot.trustedUtc, expectedMonoTime);
      expect(snapshot.detectedDrift.inMinutes, greaterThan(120));
    });
  });

  group('ShopEconomyEngine & StreakEvaluator', () {
    const shop = ShopEconomyEngine();
    const streakEval = StreakEvaluator();

    test('Heart refill costs 100 gems and resets hearts to 5', () {
      final user = UserDomainModel.createNew(
        id: 'u_shop',
        email: 'test@example.com',
        displayName: 'Player',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
      ).copyWith(hearts: 1, gems: 250);

      final updated = shop.purchaseHeartRefill(
        user,
        DateTime.utc(2026, 10, 14),
      );
      expect(updated, isNotNull);
      expect(updated!.hearts, 5);
      expect(updated.gems, 150);
      expect(updated.lastHeartRegenTimeUtc, isNull);
    });

    test('Streak freeze purchase capped at 2 in inventory', () {
      var user = UserDomainModel.createNew(
        id: 'u_freeze',
        email: 'test@example.com',
        displayName: 'Player',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
      ).copyWith(gems: 500, streakFreezes: 1);

      // First purchase -> 2 freezes
      user = shop.purchaseStreakFreeze(user)!;
      expect(user.streakFreezes, 2);
      expect(user.gems, 300);

      // Attempting to buy 3rd freeze is rejected
      expect(shop.canPurchaseStreakFreeze(user), isFalse);
      expect(shop.purchaseStreakFreeze(user), isNull);
    });

    test('Streak evaluation: Consecutive day increments, missed day uses freeze', () {
      final user =
          UserDomainModel.createNew(
            id: 'u_streak',
            email: 'test@example.com',
            displayName: 'Player',
            nativeLanguage: 'ru',
            targetLanguage: 'en',
          ).copyWith(
            currentStreak: 5,
            longestStreak: 5,
            streakFreezes: 1,
            lastPlayedDate: const LocalDate(2026, 10, 10),
          );

      // Same day activity (10th) does not increment streak
      final sameDay = streakEval.evaluateOnLessonComplete(
        user: user,
        lessonDate: const LocalDate(2026, 10, 10),
      );
      expect(sameDay.newStreak, 5);

      // Next day activity (11th) increments streak to 6
      final nextDay = streakEval.evaluateOnLessonComplete(
        user: user,
        lessonDate: const LocalDate(2026, 10, 11),
      );
      expect(nextDay.newStreak, 6);
      expect(nextDay.updatedUser.currentStreak, 6);

      // Missed 1 day (played on 12th instead of 11th): 1 freeze covers the gap!
      final freezeSaved = streakEval.evaluateOnLessonComplete(
        user: user,
        lessonDate: const LocalDate(2026, 10, 12),
      );
      expect(freezeSaved.isStreakPreservedByFreeze, isTrue);
      expect(freezeSaved.freezesUsed, 1);
      expect(freezeSaved.newStreak, 6);
      expect(freezeSaved.updatedUser.streakFreezes, 0);

      // Missed 2 days with 0 freezes: streak breaks back to 1
      final broken = streakEval.evaluateOnLessonComplete(
        user: freezeSaved.updatedUser,
        lessonDate: const LocalDate(2026, 10, 15),
      );
      expect(broken.isStreakBroken, isTrue);
      expect(broken.newStreak, 1);
    });
  });

  group('Quests & Competitive Leagues', () {
    const questTracker = QuestProgressTracker();
    const leagueCalc = LeagueLeaderboardCalculator();

    test('Quest progress clamped and claiming reward is idempotent', () {
      var quest = const QuestDomainModel(
        id: 'q1',
        title: 'Earn 50 XP',
        actionType: QuestActionType.earnXp,
        targetAmount: 50,
        currentAmount: 30,
        rewardGems: 20,
        isClaimed: false,
        assignedDate: LocalDate(2026, 10, 14),
      );

      quest = questTracker.updateQuestProgress(
        quest: quest,
        action: QuestActionType.earnXp,
        amount: 30, // 30 + 30 = 60 -> clamped to 50
      );
      expect(quest.currentAmount, 50);
      expect(quest.isCompleted, isTrue);
      expect(quest.canClaimReward, isTrue);

      final user = UserDomainModel.createNew(
        id: 'u_q',
        email: 'test@example.com',
        displayName: 'Player',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
      );

      final claim1 = questTracker.claimQuestReward(user: user, quest: quest);
      expect(claim1.wasClaimed, isTrue);
      expect(claim1.user.gems, 20);
      expect(claim1.quest.isClaimed, isTrue);

      // Idempotent duplicate claim rejected
      final claim2 = questTracker.claimQuestReward(
        user: claim1.user,
        quest: claim1.quest,
      );
      expect(claim2.wasClaimed, isFalse);
      expect(claim2.user.gems, 20);
    });

    test('30 participants assigned promotion (1-7), safe (8-25), relegation (26-30)', () {
      final now = DateTime.utc(2026, 10, 14);
      final entries = List<LeaderboardEntry>.generate(
        30,
        (i) => LeaderboardEntry(
          userId: 'user_$i',
          displayName: 'Player $i',
          weeklyXp: (30 - i) * 100, // strictly decreasing XP
          eloRating: 1200 + i * 10,
          rank: 0,
          zone: LeagueZone.safe,
          lastActivityUtc: now,
        ),
      );

      final ranked = leagueCalc.rankParticipants(entries);
      expect(ranked.length, 30);
      expect(ranked.first.rank, 1);
      expect(ranked.first.zone, LeagueZone.promotion);
      expect(ranked[6].rank, 7);
      expect(ranked[6].zone, LeagueZone.promotion);
      expect(ranked[7].rank, 8);
      expect(ranked[7].zone, LeagueZone.safe);
      expect(ranked[24].rank, 25);
      expect(ranked[24].zone, LeagueZone.safe);
      expect(ranked[25].rank, 26);
      expect(ranked[25].zone, LeagueZone.relegation);
      expect(ranked.last.rank, 30);
      expect(ranked.last.zone, LeagueZone.relegation);

      // Tier transition
      expect(
        leagueCalc.computeNextTierForUser(
          currentTier: LeagueTier.silver,
          zone: LeagueZone.promotion,
        ),
        LeagueTier.gold,
      );
      expect(
        leagueCalc.computeNextTierForUser(
          currentTier: LeagueTier.silver,
          zone: LeagueZone.relegation,
        ),
        LeagueTier.bronze,
      );
      expect(
        leagueCalc.computeNextTierForUser(
          currentTier: LeagueTier.bronze,
          zone: LeagueZone.relegation,
        ),
        LeagueTier.bronze, // Bronze does not demote
      );
    });
  });
}
