import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

enum LeagueTier(final int orderIndex, final int promotionRewardGems) {
  bronze(0, 25),
  silver(1, 40),
  gold(2, 60),
  sapphire(3, 80),
  ruby(4, 100),
  emerald(5, 110),
  amethyst(6, 120),
  pearl(7, 130),
  obsidian(8, 140),
  diamond(9, 150);

  LeagueTier? get nextTier {
    final nextIndex = orderIndex + 1;
    for (final tier in LeagueTier.values) {
      if (tier.orderIndex == nextIndex) return tier;
    }
    return null;
  }

  LeagueTier? get previousTier {
    final prevIndex = orderIndex - 1;
    for (final tier in LeagueTier.values) {
      if (tier.orderIndex == prevIndex) return tier;
    }
    return null;
  }
}

enum LeagueZone() {
  promotion,
  safe,
  relegation,
}

@immutable
final class const LeaderboardEntry({
  required final String userId,
  required final String displayName,
  final String? avatarUrl,
  required final int weeklyXp,
  required final int eloRating,
  required final int rank,
  required final LeagueZone zone,
  required final DateTime lastActivityUtc,
}) {
  LeaderboardEntry copyWith({
    String? userId,
    String? displayName,
    String? avatarUrl,
    int? weeklyXp,
    int? eloRating,
    int? rank,
    LeagueZone? zone,
    DateTime? lastActivityUtc,
  }) => LeaderboardEntry(
    userId: userId ?? this.userId,
    displayName: displayName ?? this.displayName,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    weeklyXp: weeklyXp ?? this.weeklyXp,
    eloRating: eloRating ?? this.eloRating,
    rank: rank ?? this.rank,
    zone: zone ?? this.zone,
    lastActivityUtc: lastActivityUtc ?? this.lastActivityUtc,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeaderboardEntry &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          displayName == other.displayName &&
          avatarUrl == other.avatarUrl &&
          weeklyXp == other.weeklyXp &&
          eloRating == other.eloRating &&
          rank == other.rank &&
          zone == other.zone &&
          lastActivityUtc == other.lastActivityUtc;

  @override
  int get hashCode => Object.hash(
    userId,
    displayName,
    avatarUrl,
    weeklyXp,
    eloRating,
    rank,
    zone,
    lastActivityUtc,
  );
}

@immutable
final class const LeagueDomainModel({
  required final String id,
  required final LeagueTier tier,
  required final DateTime startDateUtc,
  required final DateTime endDateUtc,
  required final List<LeaderboardEntry> participants,
}) {
  LeagueDomainModel copyWith({
    String? id,
    LeagueTier? tier,
    DateTime? startDateUtc,
    DateTime? endDateUtc,
    List<LeaderboardEntry>? participants,
  }) => LeagueDomainModel(
    id: id ?? this.id,
    tier: tier ?? this.tier,
    startDateUtc: startDateUtc ?? this.startDateUtc,
    endDateUtc: endDateUtc ?? this.endDateUtc,
    participants: participants != null
        ? List<LeaderboardEntry>.unmodifiable(participants)
        : this.participants,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeagueDomainModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          tier == other.tier &&
          startDateUtc == other.startDateUtc &&
          endDateUtc == other.endDateUtc &&
          const ListEquality<LeaderboardEntry>().equals(
            participants,
            other.participants,
          );

  @override
  int get hashCode => Object.hash(
    id,
    tier,
    startDateUtc,
    endDateUtc,
    const ListEquality<LeaderboardEntry>().hash(participants),
  );
}
