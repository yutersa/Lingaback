enum CefrLevel(
  final int minElo,
  final int maxEloExclusive,
  final int basePriorElo,
  final int difficultyTier,
) {
  a1(100, 1100, 950, 0),
  a2(1100, 1300, 1200, 1),
  b1(1300, 1500, 1400, 2),
  b2(1500, 1700, 1600, 3),
  c1(1700, 2000, 1850, 4),
  c2(2000, 3001, 2150, 5);

  static CefrLevel fromElo(int elo) {
    final clamped = elo.clamp(100, 3000);
    for (final level in CefrLevel.values) {
      if (clamped >= level.minElo && clamped < level.maxEloExclusive) {
        return level;
      }
    }
    return .c2;
  }
}
