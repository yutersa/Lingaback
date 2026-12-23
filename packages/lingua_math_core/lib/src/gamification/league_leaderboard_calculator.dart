import 'package:lingua_math_core/src/models/league_domain_model.dart';

final class const LeagueResolutionResult({
  required final List<LeaderboardEntry> rankedEntries,
  required final List<String> promotedUserIds,
  required final List<String> relegatedUserIds,
  required final List<String> safeUserIds,
});

final class const LeagueLeaderboardCalculator() {
  static const int kPromotionCutoff = 7;
  static const int kSafeCutoff = 25;
  static const int kMaxParticipants = 30;

  List<LeaderboardEntry> rankParticipants(
    List<LeaderboardEntry> entries, {
    int promotionXpThreshold = 0,
  }) {
    final sorted = List<LeaderboardEntry>.from(entries)
      ..sort((a, b) {
        final xpComparison = b.weeklyXp.compareTo(a.weeklyXp);
        if (xpComparison != 0) return xpComparison;

        final eloComparison = b.eloRating.compareTo(a.eloRating);
        if (eloComparison != 0) return eloComparison;

        return a.lastActivityUtc.compareTo(b.lastActivityUtc);
      });

    final ranked = <LeaderboardEntry>[];
    for (var i = 0; i < sorted.length; i++) {
      final rank = i + 1;
      final entry = sorted[i];
      final meetsPromotion =
          promotionXpThreshold <= 0 ||
          (entry.weeklyXp >= promotionXpThreshold && entry.weeklyXp > 0);
      final LeagueZone zone;
      if (rank <= kPromotionCutoff && meetsPromotion) {
        zone = .promotion;
      } else if (rank <= kSafeCutoff) {
        zone = .safe;
      } else {
        zone = .relegation;
      }

      ranked.add(entry.copyWith(rank: rank, zone: zone));
    }

    return List<LeaderboardEntry>.unmodifiable(ranked);
  }

  LeagueResolutionResult resolveWeeklyLeague({
    required LeagueDomainModel league,
    int promotionXpThreshold = 0,
  }) {
    final ranked = rankParticipants(
      league.participants,
      promotionXpThreshold: promotionXpThreshold,
    );
    final promoted = <String>[];
    final relegated = <String>[];
    final safe = <String>[];

    for (final entry in ranked) {
      switch (entry.zone) {
        case .promotion:
          promoted.add(entry.userId);
        case .safe:
          safe.add(entry.userId);
        case .relegation:
          relegated.add(entry.userId);
      }
    }

    return LeagueResolutionResult(
      rankedEntries: ranked,
      promotedUserIds: List<String>.unmodifiable(promoted),
      relegatedUserIds: List<String>.unmodifiable(relegated),
      safeUserIds: List<String>.unmodifiable(safe),
    );
  }

  LeagueTier computeNextTierForUser({
    required LeagueTier currentTier,
    required LeagueZone zone,
  }) {
    switch (zone) {
      case .promotion:
        return currentTier.nextTier ?? currentTier;
      case .safe:
        return currentTier;
      case .relegation:
        return currentTier.previousTier ?? currentTier;
    }
  }
}
