import 'package:lingua_math_core/lingua_math_core.dart';

enum ProgressPeriod() {
  days30,
  days90,
  allTime,
}

enum SkillKind() {
  grammar,
  vocab,
  reading,
  listening,
  speaking,
}

final class const ActivityDayCell({
  required final DateTime dateLocal,
  required final int activityPoints,
  required final int intensityLevel,
});

final class const VocabMasteryBreakdown({
  required final int totalCount,
  required final int masteredCount,
  required final int learningCount,
  required final int newCount,
  required final int dueNowCount,
});

final class const SkillProgressItem({
  required final SkillKind kind,
  required final double scoreRatio,
  required final int samplesCount,
});

final class const ProgressStatsSnapshot({
  required final CefrLevel currentLevel,
  required final int totalXp,
  required final int dailyXpEarned,
  required final int dailyGoalXp,
  required final int currentStreak,
  required final int longestStreak,
  required final ProgressPeriod period,
  required final List<ActivityDayCell> heatmapDays,
  required final int activeDaysCount,
  required final VocabMasteryBreakdown vocab,
  required final List<SkillProgressItem> skills,
  required final bool hasAnyActivity,
});
