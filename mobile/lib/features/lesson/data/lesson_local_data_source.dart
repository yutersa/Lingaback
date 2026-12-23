import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

final class LessonLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<void> saveLessonSession(LessonSessionSnapshot session) async {
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      await _db.customStatement(
        '''
        INSERT INTO local_user_profile (
          user_id,
          email,
          display_name,
          last_heart_regen_at_ms,
          updated_at_ms
        ) VALUES (?, ?, ?, ?, ?)
        ON CONFLICT(user_id) DO NOTHING;
        ''',
        [session.userId, '', '', nowMs, nowMs],
      );

      final slotLimit = session.exercises.length > 7
          ? 7
          : session.exercises.length;
      for (var i = 0; i < slotLimit; i++) {
        final exercise = session.exercises[i];
        final optionsList =
            exercise.options ?? exercise.shuffledWords ?? const <String>[];
        final optionsJson = jsonEncode(optionsList);
        final matchingPairsJson = _encodeMatchingPairsJson(exercise.pairs);
        final wireType = exerciseTypeToWire(exercise.type);
        final wireLevel = cefrToWire(exercise.level);
        final safeDifficulty = exercise.difficulty.clamp(100, 3000);

        await _db.customStatement(
          '''
          INSERT INTO cached_exercises (
            id,
            exercise_type,
            topic,
            question,
            distractors_json,
            options_json,
            matching_pairs_json,
            audio_text,
            explanation,
            selection_mode,
            difficulty_elo,
            cefr_level,
            updated_at_ms
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            exercise_type = excluded.exercise_type,
            topic = excluded.topic,
            question = excluded.question,
            distractors_json = excluded.distractors_json,
            options_json = excluded.options_json,
            matching_pairs_json = excluded.matching_pairs_json,
            audio_text = excluded.audio_text,
            explanation = excluded.explanation,
            selection_mode = excluded.selection_mode,
            difficulty_elo = excluded.difficulty_elo,
            cefr_level = excluded.cefr_level,
            updated_at_ms = excluded.updated_at_ms;
          ''',
          [
            exercise.id,
            wireType,
            exercise.topic,
            exercise.question,
            optionsJson,
            optionsJson,
            matchingPairsJson,
            exercise.audioText,
            exercise.explanation,
            exercise.selectionMode,
            safeDifficulty,
            wireLevel,
            nowMs,
          ],
        );
      }

      final safeCurrentIndex = session.currentIndex.clamp(0, 7);
      final safeRemainingHearts = session.remainingHearts.clamp(0, 5);
      final safeComboStreak = session.comboStreak < 0 ? 0 : session.comboStreak;
      final safeCorrectCount = session.correctCount < 0
          ? 0
          : session.correctCount;
      final safeSilenceForgiveness = session.hasUsedSilenceForgiveness ? 1 : 0;
      final safeAccuracyRatio = session.accuracyRatio.clamp(0.0, 1.0);
      final safeXpEarned = session.xpEarned < 0 ? 0 : session.xpEarned;
      final safeHeartsLost = session.heartsLost < 0 ? 0 : session.heartsLost;

      await _db.customStatement(
        '''
        INSERT INTO local_lesson_sessions (
          id,
          user_id,
          state,
          current_index,
          remaining_hearts,
          combo_streak,
          correct_count,
          has_used_silence_forgiveness,
          freeze_expires_at_ms,
          accuracy_ratio,
          xp_earned,
          hearts_lost,
          started_at_ms,
          completed_at_ms,
          sync_status
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          user_id = excluded.user_id,
          state = excluded.state,
          current_index = excluded.current_index,
          remaining_hearts = excluded.remaining_hearts,
          combo_streak = excluded.combo_streak,
          correct_count = excluded.correct_count,
          has_used_silence_forgiveness = excluded.has_used_silence_forgiveness,
          freeze_expires_at_ms = excluded.freeze_expires_at_ms,
          accuracy_ratio = excluded.accuracy_ratio,
          xp_earned = excluded.xp_earned,
          hearts_lost = excluded.hearts_lost,
          started_at_ms = excluded.started_at_ms,
          completed_at_ms = excluded.completed_at_ms,
          sync_status = excluded.sync_status;
        ''',
        [
          session.id,
          session.userId,
          session.status.wireValue,
          safeCurrentIndex,
          safeRemainingHearts,
          safeComboStreak,
          safeCorrectCount,
          safeSilenceForgiveness,
          session.freezeExpiresAtUtc?.toUtc().millisecondsSinceEpoch,
          safeAccuracyRatio,
          safeXpEarned,
          safeHeartsLost,
          session.startedAtUtc.toUtc().millisecondsSinceEpoch,
          session.completedAtUtc?.toUtc().millisecondsSinceEpoch,
          'synced',
        ],
      );

      await _db.customStatement(
        'DELETE FROM local_lesson_session_items WHERE lesson_id = ?;',
        [session.id],
      );

      for (var i = 0; i < slotLimit; i++) {
        final exercise = session.exercises[i];
        final optionsJson = jsonEncode(
          exercise.options ?? exercise.shuffledWords ?? const <String>[],
        );
        final matchingPairsJson = _encodeMatchingPairsJson(exercise.pairs);
        await _db.customStatement(
          '''
          INSERT INTO local_lesson_session_items (
            lesson_id,
            slot_index,
            exercise_id,
            exercise_type,
            topic,
            question,
            distractors_json,
            options_json,
            matching_pairs_json,
            audio_text,
            explanation,
            selection_mode,
            difficulty_elo,
            cefr_level
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
          ''',
          [
            session.id,
            i,
            exercise.id,
            exerciseTypeToWire(exercise.type),
            exercise.topic,
            exercise.question,
            optionsJson,
            optionsJson,
            matchingPairsJson,
            exercise.audioText,
            exercise.explanation,
            exercise.selectionMode,
            exercise.difficulty.clamp(100, 3000),
            cefrToWire(exercise.level),
          ],
        );
      }
    });
  }

  Future<LessonSessionSnapshot?> readCachedLessonSession(
    String lessonId,
  ) async {
    final sessionRows = await _db
        .customSelect(
          '''
      SELECT
        id,
        user_id,
        state,
        current_index,
        remaining_hearts,
        combo_streak,
        correct_count,
        has_used_silence_forgiveness,
        freeze_expires_at_ms,
        accuracy_ratio,
        xp_earned,
        hearts_lost,
        started_at_ms,
        completed_at_ms
      FROM local_lesson_sessions
      WHERE id = ?
      LIMIT 1;
      ''',
          variables: [Variable<String>(lessonId)],
        )
        .get();

    if (sessionRows.isEmpty) {
      return null;
    }

    final row = sessionRows.first;
    final status =
        LessonSessionStatus.fromWire(row.read<String>('state')) ??
        LessonSessionStatus.inProgress;

    final itemRows = await _db
        .customSelect(
          '''
      SELECT
        i.exercise_id,
        i.exercise_type,
        i.topic,
        i.question,
        i.distractors_json,
        i.options_json,
        i.matching_pairs_json,
        i.audio_text,
        i.explanation,
        i.selection_mode,
        i.difficulty_elo,
        i.cefr_level
      FROM local_lesson_session_items i
      INNER JOIN local_lesson_sessions s ON s.id = i.lesson_id
      WHERE i.lesson_id = ?
      ORDER BY i.slot_index ASC;
      ''',
          variables: [Variable<String>(lessonId)],
        )
        .get();

    final exercises = List<ExerciseDomainModel>.unmodifiable([
      for (final itemRow in itemRows)
        () {
          final rawOpts = _decodeStringList(
            itemRow.read<String>('options_json'),
          );
          final fallbackOpts = _decodeStringList(
            itemRow.read<String>('distractors_json'),
          );
          final resolvedOpts = rawOpts.isNotEmpty ? rawOpts : fallbackOpts;
          final pairs = _decodeMatchingPairsJson(
            itemRow.readNullable<String>('matching_pairs_json'),
          );
          return ExerciseDomainModel(
            id: itemRow.read<String>('exercise_id'),
            type:
                exerciseTypeFromWire(itemRow.read<String>('exercise_type')) ??
                ExerciseType.multipleChoice,
            question: itemRow.read<String>('question'),
            correctAnswer: '',
            acceptableAnswers: const [],
            options: resolvedOpts,
            pairs: pairs,
            audioText: itemRow.readNullable<String>('audio_text'),
            explanation: itemRow.readNullable<String>('explanation'),
            selectionMode: itemRow.read<String>('selection_mode'),
            topic: itemRow.read<String>('topic'),
            level:
                cefrFromWire(itemRow.read<String>('cefr_level')) ??
                CefrLevel.a1,
            difficulty: itemRow.read<int>('difficulty_elo').clamp(100, 3000),
          );
        }(),
    ]);

    final freezeMs = row.readNullable<int>('freeze_expires_at_ms');
    final completedMs = row.readNullable<int>('completed_at_ms');

    return LessonSessionSnapshot(
      id: row.read<String>('id'),
      userId: row.read<String>('user_id'),
      status: status,
      currentIndex: row.read<int>('current_index').clamp(0, 7),
      remainingHearts: row.read<int>('remaining_hearts').clamp(0, 5),
      comboStreak: row.read<int>('combo_streak') < 0
          ? 0
          : row.read<int>('combo_streak'),
      correctCount: row.read<int>('correct_count') < 0
          ? 0
          : row.read<int>('correct_count'),
      hasUsedSilenceForgiveness:
          row.read<int>('has_used_silence_forgiveness') == 1,
      freezeExpiresAtUtc: freezeMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(freezeMs, isUtc: true),
      accuracyRatio: row.read<double>('accuracy_ratio').clamp(0.0, 1.0),
      xpEarned: row.read<int>('xp_earned') < 0 ? 0 : row.read<int>('xp_earned'),
      heartsLost: row.read<int>('hearts_lost') < 0
          ? 0
          : row.read<int>('hearts_lost'),
      exercises: exercises,
      startedAtUtc: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('started_at_ms'),
        isUtc: true,
      ),
      completedAtUtc: completedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(completedMs, isUtc: true),
    );
  }

  Future<void> syncUserHeartsAndRewards(
    LessonSessionSnapshot session, {
    bool applyCompletionRewards = true,
  }) async {
    final nowMs = _nowMsProvider();
    final safeHearts = session.remainingHearts.clamp(0, 5);
    if (session.status == LessonSessionStatus.completed &&
        applyCompletionRewards) {
      final safeXp = session.xpEarned < 0 ? 0 : session.xpEarned;
      final gemReward = session.completionGemReward;
      final todayUtc = DateTime.fromMillisecondsSinceEpoch(
        nowMs,
        isUtc: true,
      );
      final todayIso =
          '${todayUtc.year.toString().padLeft(4, '0')}-'
          '${todayUtc.month.toString().padLeft(2, '0')}-'
          '${todayUtc.day.toString().padLeft(2, '0')}';
      await _db.customStatement(
        '''
        UPDATE local_user_profile
        SET
          hearts = ?,
          total_xp = total_xp + ?,
          daily_xp_earned = CASE
            WHEN last_activity_date = ? THEN daily_xp_earned + ?
            ELSE ?
          END,
          last_activity_date = ?,
          gems = gems + ?,
          updated_at_ms = ?
        WHERE user_id = ?;
        ''',
        [
          safeHearts,
          safeXp,
          todayIso,
          safeXp,
          safeXp,
          todayIso,
          gemReward,
          nowMs,
          session.userId,
        ],
      );
      return;
    }

    await _db.customStatement(
      '''
      UPDATE local_user_profile
      SET
        hearts = ?,
        updated_at_ms = ?
      WHERE user_id = ?;
      ''',
      [safeHearts, nowMs, session.userId],
    );
  }

  Future<LessonCompletionContext> readCompletionContext(
    String userId, {
    DateTime? nowLocal,
  }) async {
    var currentStreak = 0;
    if (userId.isNotEmpty) {
      final profileRows = await _db
          .customSelect(
            '''
        SELECT current_streak
        FROM local_user_profile
        WHERE user_id = ?
        LIMIT 1;
        ''',
            variables: [Variable<String>(userId)],
          )
          .get();
      if (profileRows.isNotEmpty) {
        final rawStreak = profileRows.first.read<int>('current_streak');
        currentStreak = rawStreak < 0 ? 0 : rawStreak;
      }
    }

    final mask = List<bool>.filled(7, false);
    final resolvedNow = nowLocal ?? DateTime.now();
    final localNow = resolvedNow.isUtc ? resolvedNow.toLocal() : resolvedNow;
    final mondayStart = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
    ).subtract(Duration(days: localNow.weekday - 1));
    final nextMondayStart = mondayStart.add(const Duration(days: 7));
    final startMs = mondayStart.millisecondsSinceEpoch;
    final endMs = nextMondayStart.millisecondsSinceEpoch - 1;

    if (userId.isNotEmpty) {
      final lessonRows = await _db
          .customSelect(
            '''
        SELECT completed_at_ms
        FROM local_lesson_sessions
        WHERE user_id = ?
          AND state = 'completed'
          AND completed_at_ms BETWEEN ? AND ?;
        ''',
            variables: [
              Variable<String>(userId),
              Variable<int>(startMs),
              Variable<int>(endMs),
            ],
          )
          .get();

      for (final row in lessonRows) {
        final completedMs = row.readNullable<int>('completed_at_ms');
        if (completedMs != null) {
          final dayIndex =
              DateTime.fromMillisecondsSinceEpoch(completedMs).weekday - 1;
          if (dayIndex >= 0 && dayIndex < 7) {
            mask[dayIndex] = true;
          }
        }
      }
    }

    final readingRows = await _db
        .customSelect(
          '''
      SELECT local_completed_at_ms
      FROM cached_reading_passages
      WHERE local_status = 'completed'
        AND local_completed_at_ms BETWEEN ? AND ?;
      ''',
          variables: [Variable<int>(startMs), Variable<int>(endMs)],
        )
        .get();

    for (final row in readingRows) {
      final completedMs = row.readNullable<int>('local_completed_at_ms');
      if (completedMs != null) {
        final dayIndex =
            DateTime.fromMillisecondsSinceEpoch(completedMs).weekday - 1;
        if (dayIndex >= 0 && dayIndex < 7) {
          mask[dayIndex] = true;
        }
      }
    }

    return LessonCompletionContext(
      currentStreak: currentStreak,
      weeklyActivity: List<bool>.unmodifiable(mask),
    );
  }

  static List<String> _decodeStringList(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<Object?>) {
        return List<String>.unmodifiable([
          for (final item in decoded)
            if (item case final String s) s,
        ]);
      }
    } on FormatException {
      return const [];
    }
    return const [];
  }

  static String? _encodeMatchingPairsJson(Map<String, String>? pairs) {
    if (pairs == null || pairs.isEmpty) {
      return null;
    }
    return jsonEncode([
      for (final entry in pairs.entries)
        {'left': entry.key, 'right': entry.value},
    ]);
  }

  static Map<String, String>? _decodeMatchingPairsJson(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<Object?>) {
        final map = <String, String>{};
        for (final item in decoded) {
          if (item case {'left': final String l, 'right': final String r}) {
            map[l] = r;
          }
        }
        return map.isEmpty ? null : Map<String, String>.unmodifiable(map);
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
