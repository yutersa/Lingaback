import 'dart:math' as math;

import 'package:drift/drift.dart' show Variable;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_repository.dart';

final class ProgressStatsRepositoryImpl(
  final AppDatabase _db, {
  DateTime Function()? nowProvider,
}) implements ProgressStatsRepository {
  static const int _gridDays30 = 30;
  static const int _gridDays90 = 91;
  static const int _maxStreakBackfillDays = 3650;
  static final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final DateTime Function() _nowProvider = nowProvider ?? DateTime.now;

  @override
  Future<Result<ProgressStatsSnapshot, AppFailure>> loadStats({
    ProgressPeriod period = ProgressPeriod.days90,
  }) async {
    try {
      final nowLocal = _nowProvider().toLocal();
      final todayLocal = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
      final nowMs = nowLocal.toUtc().millisecondsSinceEpoch;
      final gridLength = period == ProgressPeriod.days30
          ? _gridDays30
          : _gridDays90;
      final gridStartDay = DateTime(
        todayLocal.year,
        todayLocal.month,
        todayLocal.day - (gridLength - 1),
      );
      final windowStartMs = period == ProgressPeriod.allTime
          ? null
          : gridStartDay.millisecondsSinceEpoch;

      final profileRows = await _db.customSelect('''
        SELECT
          user_id,
          current_level,
          total_xp,
          daily_xp_earned,
          daily_goal_xp,
          current_streak,
          longest_streak,
          last_activity_date
        FROM local_user_profile
        ORDER BY updated_at_ms DESC
        LIMIT 1;
        ''').get();

      if (profileRows.isEmpty) {
        return Ok(
          _emptySnapshot(
            period: period,
            gridStartDay: gridStartDay,
            gridLength: gridLength,
          ),
        );
      }

      final profile = profileRows.first;
      final userId = profile.read<String>('user_id');
      final currentLevel =
          cefrFromWire(profile.read<String>('current_level')) ?? CefrLevel.a1;
      final totalXp = math.max(0, profile.read<int>('total_xp'));
      final dailyXpEarned = math.max(0, profile.read<int>('daily_xp_earned'));
      final rawGoalXp = profile.read<int>('daily_goal_xp');
      final dailyGoalXp = rawGoalXp > 0 ? rawGoalXp : 50;
      final currentStreak = math.max(0, profile.read<int>('current_streak'));
      final longestStreak = math.max(
        currentStreak,
        profile.read<int>('longest_streak'),
      );
      final lastActivityDate = _tryParseLocalDate(
        profile.readNullable<String>('last_activity_date'),
      );

      final dailyPoints = <DateTime, int>{};

      final lessonRows = await _db
          .customSelect(
            '''
        SELECT
          state,
          xp_earned,
          correct_count,
          started_at_ms,
          completed_at_ms
        FROM local_lesson_sessions
        WHERE user_id = ?;
        ''',
            variables: [Variable.withString(userId)],
          )
          .get();

      for (final row in lessonRows) {
        final state = row.read<String>('state');
        final xpEarned = math.max(0, row.read<int>('xp_earned'));
        final correctCount = math.max(0, row.read<int>('correct_count'));
        final eventMs =
            row.readNullable<int>('completed_at_ms') ??
            row.read<int>('started_at_ms');
        final points = switch (state) {
          'completed' => xpEarned > 0 ? xpEarned : 15,
          _ when xpEarned > 0 => xpEarned,
          _ when correctCount > 0 => correctCount * 3,
          _ => 0,
        };
        if (points > 0) {
          _addPoints(dailyPoints, _dayFromEpochMs(eventMs), points);
        }
      }

      final readingRows = await _db.customSelect('''
        SELECT
          local_completed_at_ms,
          local_last_accuracy_ratio
        FROM cached_reading_passages
        WHERE local_status = 'completed';
        ''').get();

      var readingAccuracySum = 0.0;
      var readingSamples = 0;
      for (final row in readingRows) {
        final completedAtMs = row.readNullable<int>('local_completed_at_ms');
        final accuracy = row.readNullable<double>('local_last_accuracy_ratio');
        if (completedAtMs != null) {
          _addPoints(dailyPoints, _dayFromEpochMs(completedAtMs), 25);
        }
        final inPeriod =
            windowStartMs == null ||
            (completedAtMs != null && completedAtMs >= windowStartMs);
        if (inPeriod) {
          readingSamples += 1;
          readingAccuracySum += (accuracy ?? 0.7).clamp(0.0, 1.0);
        }
      }

      final vocabRows = await _db
          .customSelect(
            '''
        SELECT
          repetition,
          interval_days,
          last_reviewed_at_ms,
          next_review_at_ms
        FROM local_vocab_items
        WHERE user_id = ?;
        ''',
            variables: [Variable.withString(userId)],
          )
          .get();

      var masteredCount = 0;
      var learningCount = 0;
      var newCount = 0;
      var dueNowCount = 0;

      for (final row in vocabRows) {
        final repetition = math.max(0, row.read<int>('repetition'));
        final intervalDays = math.max(0, row.read<int>('interval_days'));
        final lastReviewedAtMs = row.readNullable<int>('last_reviewed_at_ms');
        final nextReviewAtMs = row.read<int>('next_review_at_ms');

        if (repetition >= 3 && intervalDays >= 14) {
          masteredCount += 1;
        } else if (repetition >= 1) {
          learningCount += 1;
        } else {
          newCount += 1;
        }

        if (nextReviewAtMs <= nowMs) {
          dueNowCount += 1;
        }

        if (lastReviewedAtMs != null) {
          _addPoints(dailyPoints, _dayFromEpochMs(lastReviewedAtMs), 5);
        }
      }

      if (currentStreak > 0 && lastActivityDate != null) {
        final streakDays = math.min(currentStreak, _maxStreakBackfillDays);
        for (var i = 0; i < streakDays; i++) {
          final streakDay = DateTime(
            lastActivityDate.year,
            lastActivityDate.month,
            lastActivityDate.day - i,
          );
          final existing = dailyPoints[streakDay] ?? 0;
          if (existing < 10) {
            dailyPoints[streakDay] = 10;
          }
        }
      }

      final heatmapDays = List<ActivityDayCell>.unmodifiable([
        for (var i = 0; i < gridLength; i++)
          _buildDayCell(
            DateTime(
              gridStartDay.year,
              gridStartDay.month,
              gridStartDay.day + i,
            ),
            dailyPoints,
          ),
      ]);

      final activeDaysCount = period == ProgressPeriod.allTime
          ? dailyPoints.values.where((points) => points > 0).length
          : heatmapDays.where((cell) => cell.activityPoints > 0).length;

      final masteryRows = await _db
          .customSelect(
            '''
        SELECT mastery
        FROM local_knowledge_mastery
        WHERE user_id = ?;
        ''',
            variables: [Variable.withString(userId)],
          )
          .get();

      var grammarSum = 0.0;
      for (final row in masteryRows) {
        grammarSum += row.read<double>('mastery').clamp(0.0, 1.0);
      }
      final grammarScore = masteryRows.isEmpty
          ? 0.0
          : (grammarSum / masteryRows.length).clamp(0.0, 1.0);

      final vocabTotal = vocabRows.length;
      final vocab = VocabMasteryBreakdown(
        totalCount: vocabTotal,
        masteredCount: masteredCount,
        learningCount: learningCount,
        newCount: newCount,
        dueNowCount: dueNowCount,
      );

      final vocabScore = _computeVocabSkillScore(vocab);
      final readingScore = readingSamples == 0
          ? 0.0
          : (readingAccuracySum / readingSamples).clamp(0.0, 1.0);

      final lessonSkillRows = await _db
          .customSelect(
            '''
        SELECT DISTINCT
          s.id AS lesson_id,
          s.accuracy_ratio AS accuracy_ratio,
          COALESCE(s.completed_at_ms, s.started_at_ms) AS event_ms,
          i.exercise_type AS exercise_type
        FROM local_lesson_sessions AS s
        INNER JOIN local_lesson_session_items AS i
          ON i.lesson_id = s.id
        WHERE s.user_id = ?
          AND s.state = 'completed'
          AND i.exercise_type IN ('listening', 'speaking');
        ''',
            variables: [Variable.withString(userId)],
          )
          .get();

      var listeningSum = 0.0;
      var listeningSamples = 0;
      var speakingSum = 0.0;
      var speakingSamples = 0;

      for (final row in lessonSkillRows) {
        final eventMs = row.read<int>('event_ms');
        if (windowStartMs != null && eventMs < windowStartMs) {
          continue;
        }
        final accuracy = row.read<double>('accuracy_ratio').clamp(0.0, 1.0);
        switch (row.read<String>('exercise_type')) {
          case 'listening':
            listeningSamples += 1;
            listeningSum += accuracy;
          case 'speaking':
            speakingSamples += 1;
            speakingSum += accuracy;
        }
      }

      final listeningScore = listeningSamples == 0
          ? 0.0
          : (listeningSum / listeningSamples).clamp(0.0, 1.0);
      final speakingScore = speakingSamples == 0
          ? 0.0
          : (speakingSum / speakingSamples).clamp(0.0, 1.0);

      final skills = List<SkillProgressItem>.unmodifiable([
        SkillProgressItem(
          kind: SkillKind.grammar,
          scoreRatio: grammarScore,
          samplesCount: masteryRows.length,
        ),
        SkillProgressItem(
          kind: SkillKind.vocab,
          scoreRatio: vocabScore,
          samplesCount: vocabTotal,
        ),
        SkillProgressItem(
          kind: SkillKind.reading,
          scoreRatio: readingScore,
          samplesCount: readingSamples,
        ),
        SkillProgressItem(
          kind: SkillKind.listening,
          scoreRatio: listeningScore,
          samplesCount: listeningSamples,
        ),
        SkillProgressItem(
          kind: SkillKind.speaking,
          scoreRatio: speakingScore,
          samplesCount: speakingSamples,
        ),
      ]);

      final hasAnyActivity =
          totalXp > 0 ||
          activeDaysCount > 0 ||
          vocabTotal > 0 ||
          skills.any((skill) => skill.samplesCount > 0);

      return Ok(
        ProgressStatsSnapshot(
          currentLevel: currentLevel,
          totalXp: totalXp,
          dailyXpEarned: dailyXpEarned,
          dailyGoalXp: dailyGoalXp,
          currentStreak: currentStreak,
          longestStreak: longestStreak,
          period: period,
          heatmapDays: heatmapDays,
          activeDaysCount: activeDaysCount,
          vocab: vocab,
          skills: skills,
          hasAnyActivity: hasAnyActivity,
        ),
      );
    } on Exception catch (error) {
      return Err(
        AppFailure.unexpected(message: error.toString(), retryable: true),
      );
    }
  }

  static ProgressStatsSnapshot _emptySnapshot({
    required ProgressPeriod period,
    required DateTime gridStartDay,
    required int gridLength,
  }) => ProgressStatsSnapshot(
    currentLevel: CefrLevel.a1,
    totalXp: 0,
    dailyXpEarned: 0,
    dailyGoalXp: 50,
    currentStreak: 0,
    longestStreak: 0,
    period: period,
    heatmapDays: List<ActivityDayCell>.unmodifiable([
      for (var i = 0; i < gridLength; i++)
        ActivityDayCell(
          dateLocal: DateTime(
            gridStartDay.year,
            gridStartDay.month,
            gridStartDay.day + i,
          ),
          activityPoints: 0,
          intensityLevel: 0,
        ),
    ]),
    activeDaysCount: 0,
    vocab: const VocabMasteryBreakdown(
      totalCount: 0,
      masteredCount: 0,
      learningCount: 0,
      newCount: 0,
      dueNowCount: 0,
    ),
    skills: const [
      SkillProgressItem(
        kind: SkillKind.grammar,
        scoreRatio: 0,
        samplesCount: 0,
      ),
      SkillProgressItem(kind: SkillKind.vocab, scoreRatio: 0, samplesCount: 0),
      SkillProgressItem(
        kind: SkillKind.reading,
        scoreRatio: 0,
        samplesCount: 0,
      ),
      SkillProgressItem(
        kind: SkillKind.listening,
        scoreRatio: 0,
        samplesCount: 0,
      ),
      SkillProgressItem(
        kind: SkillKind.speaking,
        scoreRatio: 0,
        samplesCount: 0,
      ),
    ],
    hasAnyActivity: false,
  );

  static DateTime _dayFromEpochMs(int epochMs) {
    final local = DateTime.fromMillisecondsSinceEpoch(epochMs);
    return DateTime(local.year, local.month, local.day);
  }

  static DateTime? _tryParseLocalDate(String? raw) {
    if (raw == null) {
      return null;
    }
    final match = _isoDatePattern.firstMatch(raw.trim());
    if (match == null) {
      return null;
    }
    final year = int.tryParse(match.group(1) ?? '');
    final month = int.tryParse(match.group(2) ?? '');
    final day = int.tryParse(match.group(3) ?? '');
    if (year == null || month == null || day == null) {
      return null;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    return DateTime(year, month, day);
  }

  static void _addPoints(
    Map<DateTime, int> dailyPoints,
    DateTime day,
    int pts,
  ) {
    dailyPoints[day] = (dailyPoints[day] ?? 0) + pts;
  }

  static ActivityDayCell _buildDayCell(
    DateTime day,
    Map<DateTime, int> dailyPoints,
  ) {
    final points = dailyPoints[day] ?? 0;
    return ActivityDayCell(
      dateLocal: day,
      activityPoints: points,
      intensityLevel: _intensityForPoints(points),
    );
  }

  static int _intensityForPoints(int points) {
    if (points <= 0) {
      return 0;
    }
    if (points < 15) {
      return 1;
    }
    if (points < 35) {
      return 2;
    }
    if (points < 70) {
      return 3;
    }
    return 4;
  }

  static double _computeVocabSkillScore(VocabMasteryBreakdown vocab) {
    if (vocab.totalCount <= 0) {
      return 0.0;
    }
    final weighted =
        (vocab.masteredCount * 1.0 +
            vocab.learningCount * 0.55 +
            vocab.newCount * 0.15) /
        math.max(vocab.totalCount, 1);
    final volumeBoost = 0.35 + 0.65 * (vocab.totalCount / 50.0).clamp(0.0, 1.0);
    return (weighted * volumeBoost).clamp(0.0, 1.0);
  }
}
