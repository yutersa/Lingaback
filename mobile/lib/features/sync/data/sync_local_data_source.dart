import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';

final class SyncLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<String?> readActiveUserId() async {
    final rows = await _db.customSelect('''
      SELECT user_id
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return null;
    }
    return rows.first.read<String>('user_id');
  }

  Future<int> countPendingOutbox() async {
    final rows = await _db.customSelect('''
      SELECT COUNT(*) AS cnt
      FROM offline_mutation_outbox
      WHERE status IN ('pending', 'in_flight');
      ''').get();
    if (rows.isEmpty) {
      return 0;
    }
    return rows.first.read<int>('cnt');
  }

  Future<void> addOfflineCounterDeltas({
    required String deviceId,
    required String userId,
    required int xpDelta,
    required int gemsDelta,
  }) async {
    if (xpDelta < 0) {
      throw ArgumentError.value(xpDelta, 'xpDelta', 'Must be non-negative');
    }
    if (gemsDelta < 0) {
      throw ArgumentError.value(gemsDelta, 'gemsDelta', 'Must be non-negative');
    }
    if (xpDelta == 0 && gemsDelta == 0) {
      return;
    }
    final nowMs = _nowMsProvider();
    await _db.customStatement(
      '''
      INSERT INTO local_crdt_counters (
        device_id,
        user_id,
        xp_delta_pending,
        gems_delta_pending,
        updated_at_ms
      ) VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(device_id) DO UPDATE SET
        user_id = excluded.user_id,
        xp_delta_pending = local_crdt_counters.xp_delta_pending + excluded.xp_delta_pending,
        gems_delta_pending = local_crdt_counters.gems_delta_pending + excluded.gems_delta_pending,
        updated_at_ms = excluded.updated_at_ms;
      ''',
      [deviceId, userId, xpDelta, gemsDelta, nowMs],
    );
  }

  Future<List<CrdtCounterSnapshot>> readPendingCounters(String userId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT
        device_id,
        user_id,
        xp_delta_pending,
        gems_delta_pending,
        updated_at_ms
      FROM local_crdt_counters
      WHERE user_id = ?
        AND (xp_delta_pending > 0 OR gems_delta_pending > 0)
      ORDER BY updated_at_ms ASC;
      ''',
          variables: [Variable.withString(userId)],
        )
        .get();
    return [
      for (final row in rows)
        CrdtCounterSnapshot(
          deviceId: row.read<String>('device_id'),
          userId: row.read<String>('user_id'),
          xpDeltaPending: math.max(0, row.read<int>('xp_delta_pending')),
          gemsDeltaPending: math.max(0, row.read<int>('gems_delta_pending')),
          updatedAtMs: row.read<int>('updated_at_ms'),
        ),
    ];
  }

  Future<List<CrdtVocabUpdateRecord>> readPendingVocabUpdates(
    String userId,
  ) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT
        id,
        user_id,
        word,
        translation,
        context_sentence,
        stability,
        difficulty_fsrs,
        easiness_factor,
        interval_days,
        repetition,
        lapse_count,
        consecutive_failures,
        is_leech,
        last_reviewed_at_ms,
        next_review_at_ms,
        updated_at_ms
      FROM local_vocab_items
      WHERE user_id = ? AND sync_status = 'pending'
      ORDER BY updated_at_ms ASC;
      ''',
          variables: [Variable.withString(userId)],
        )
        .get();

    return [
      for (final row in rows)
        () {
          final updatedAtMs = row.read<int>('updated_at_ms');
          final lastReviewedMs = row.readNullable<int>('last_reviewed_at_ms');
          final nextReviewMs = row.read<int>('next_review_at_ms');
          final stability = row.read<double>('stability');
          final difficulty = row.read<double>('difficulty_fsrs');
          final ef = row.read<double>('easiness_factor');
          final item = VocabItemDomainModel(
            id: row.read<String>('id'),
            userId: row.read<String>('user_id'),
            word: row.read<String>('word'),
            translation: row.read<String>('translation'),
            contextSentence: row.readNullable<String>('context_sentence'),
            repetition: math.max(0, row.read<int>('repetition')),
            interval: math.max(0, row.read<int>('interval_days')),
            easinessFactor: ef.isFinite ? math.max(1.3, ef) : 2.5,
            nextReviewDateUtc: DateTime.fromMillisecondsSinceEpoch(
              nextReviewMs,
              isUtc: true,
            ),
            lapseCount: math.max(0, row.read<int>('lapse_count')),
            stability: stability.isFinite && stability > 0.0 ? stability : 0.4,
            difficultyFsrs: difficulty.isFinite
                ? difficulty.clamp(1.0, 10.0)
                : 5.0,
            consecutiveFailures: math.max(
              0,
              row.read<int>('consecutive_failures'),
            ),
            isLeech: row.read<int>('is_leech') == 1,
            lastReviewedAtUtc: lastReviewedMs == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(
                    lastReviewedMs,
                    isUtc: true,
                  ),
          );
          return CrdtVocabUpdateRecord(
            item: item,
            updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
              updatedAtMs,
              isUtc: true,
            ),
          );
        }(),
    ];
  }

  Future<bool> hasPendingCrdt(String userId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT 1
      FROM local_vocab_items
      WHERE user_id = ? AND sync_status = 'pending'
      LIMIT 1;
      ''',
          variables: [Variable.withString(userId)],
        )
        .get();
    return rows.isNotEmpty;
  }

  Future<void> reconcileCrdtSuccess({
    required String userId,
    required CrdtSyncResult result,
    required Map<String, int> flushedXpByDevice,
    required Map<String, int> flushedGemsByDevice,
    required Map<String, int> flushedVocabUpdatedAtMsById,
  }) async {
    final nowMs = _nowMsProvider();
    final balance = result.balance;

    await _db.transaction(() async {
      final pendingProfileRows = await _db.customSelect('''
        SELECT 1
        FROM offline_mutation_outbox
        WHERE operation_type = 'profile_update'
          AND status IN ('pending', 'in_flight')
        LIMIT 1;
        ''').get();
      final preserveProfileSettings = pendingProfileRows.isNotEmpty;

      await _db.customStatement(
        '''
        UPDATE local_user_profile
        SET
          gems = ?,
          total_xp = ?,
          daily_xp_earned = ?,
          ${preserveProfileSettings ? '' : 'daily_goal_xp = ?,'}
          current_streak = ?,
          longest_streak = ?,
          streak_freezes = ?,
          subscription_tier = ?,
          updated_at_ms = ?
        WHERE user_id = ?;
        ''',
        [
          math.max(0, balance.gems),
          math.max(0, balance.totalXp),
          math.max(0, balance.dailyXpEarned),
          if (!preserveProfileSettings) math.max(1, balance.dailyGoalXp),
          math.max(0, balance.currentStreak),
          math.max(0, balance.longestStreak),
          balance.streakFreezes.clamp(0, 2),
          subscriptionTierToWire(balance.subscriptionTier),
          nowMs,
          userId,
        ],
      );

      final allDevices = <String>{
        ...flushedXpByDevice.keys,
        ...flushedGemsByDevice.keys,
      };
      for (final deviceId in allDevices) {
        final xpFlushed = math.max(0, flushedXpByDevice[deviceId] ?? 0);
        final gemsFlushed = math.max(0, flushedGemsByDevice[deviceId] ?? 0);
        await _db.customStatement(
          '''
          UPDATE local_crdt_counters
          SET
            xp_delta_pending = MAX(0, xp_delta_pending - ?),
            gems_delta_pending = MAX(0, gems_delta_pending - ?),
            updated_at_ms = ?
          WHERE device_id = ? AND user_id = ?;
          ''',
          [xpFlushed, gemsFlushed, nowMs, deviceId, userId],
        );
      }

      for (final entry in flushedVocabUpdatedAtMsById.entries) {
        await _db.customStatement(
          '''
          UPDATE local_vocab_items
          SET sync_status = 'synced'
          WHERE user_id = ?
            AND id = ?
            AND updated_at_ms <= ?
            AND sync_status = 'pending';
          ''',
          [userId, entry.key, entry.value],
        );
      }
    });
  }

  Future<void> reconcileConflictFromServer({
    required String userId,
    required CrdtBalanceSnapshot balance,
    required List<VocabItemDomainModel> serverVocabItems,
  }) async {
    final nowMs = _nowMsProvider();

    await _db.transaction(() async {
      final pendingProfileRows = await _db.customSelect('''
        SELECT 1
        FROM offline_mutation_outbox
        WHERE operation_type = 'profile_update'
          AND status IN ('pending', 'in_flight')
        LIMIT 1;
        ''').get();
      final preserveProfileSettings = pendingProfileRows.isNotEmpty;

      await _db.customStatement(
        '''
        UPDATE local_user_profile
        SET
          gems = ?,
          total_xp = ?,
          daily_xp_earned = ?,
          ${preserveProfileSettings ? '' : 'daily_goal_xp = ?,'}
          current_streak = ?,
          longest_streak = ?,
          streak_freezes = ?,
          subscription_tier = ?,
          updated_at_ms = ?
        WHERE user_id = ?;
        ''',
        [
          math.max(0, balance.gems),
          math.max(0, balance.totalXp),
          math.max(0, balance.dailyXpEarned),
          if (!preserveProfileSettings) math.max(1, balance.dailyGoalXp),
          math.max(0, balance.currentStreak),
          math.max(0, balance.longestStreak),
          balance.streakFreezes.clamp(0, 2),
          subscriptionTierToWire(balance.subscriptionTier),
          nowMs,
          userId,
        ],
      );

      await _db.customStatement(
        '''
        UPDATE local_crdt_counters
        SET
          xp_delta_pending = 0,
          gems_delta_pending = 0,
          updated_at_ms = ?
        WHERE user_id = ?;
        ''',
        [nowMs, userId],
      );

      await _db.customStatement(
        "DELETE FROM local_vocab_items WHERE user_id = ? AND sync_status = 'synced';",
        [userId],
      );

      final pendingWordsRows = await _db
          .customSelect(
            "SELECT LOWER(TRIM(word)) AS lw FROM local_vocab_items WHERE user_id = ? AND sync_status = 'pending';",
            variables: [Variable.withString(userId)],
          )
          .get();
      final pendingLowerWords = <String>{
        for (final row in pendingWordsRows) row.read<String>('lw'),
      };

      for (final item in serverVocabItems) {
        if (pendingLowerWords.contains(item.word.trim().toLowerCase())) {
          continue;
        }
        final safeStability = item.stability.isFinite && item.stability > 0.0
            ? item.stability
            : 0.4;
        final safeDifficulty = item.difficultyFsrs.isFinite
            ? item.difficultyFsrs.clamp(1.0, 10.0)
            : 5.0;
        final safeEf = item.easinessFactor.isFinite
            ? math.max(1.3, item.easinessFactor)
            : 2.5;
        final nextReviewMs =
            (item.nextReviewDateUtc ??
                    DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true))
                .toUtc()
                .millisecondsSinceEpoch;
        final trimmedContext = item.contextSentence?.trim();
        final contextSentence =
            trimmedContext != null && trimmedContext.isNotEmpty
            ? trimmedContext
            : null;

        await _db.customStatement(
          '''
          INSERT INTO local_vocab_items (
            id,
            user_id,
            word,
            translation,
            context_sentence,
            stability,
            difficulty_fsrs,
            easiness_factor,
            interval_days,
            repetition,
            lapse_count,
            consecutive_failures,
            is_leech,
            last_reviewed_at_ms,
            next_review_at_ms,
            updated_at_ms,
            sync_status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'synced')
          ON CONFLICT(id) DO UPDATE SET
            word = excluded.word,
            translation = excluded.translation,
            context_sentence = excluded.context_sentence,
            stability = excluded.stability,
            difficulty_fsrs = excluded.difficulty_fsrs,
            easiness_factor = excluded.easiness_factor,
            interval_days = excluded.interval_days,
            repetition = excluded.repetition,
            lapse_count = excluded.lapse_count,
            consecutive_failures = excluded.consecutive_failures,
            is_leech = excluded.is_leech,
            last_reviewed_at_ms = excluded.last_reviewed_at_ms,
            next_review_at_ms = excluded.next_review_at_ms,
            updated_at_ms = excluded.updated_at_ms,
            sync_status = 'synced';
          ''',
          [
            item.id,
            userId,
            item.word,
            item.translation,
            contextSentence,
            safeStability,
            safeDifficulty,
            safeEf,
            math.max(0, item.interval),
            math.max(0, item.repetition),
            math.max(0, item.lapseCount),
            math.max(0, item.consecutiveFailures),
            if (item.isLeech) 1 else 0,
            item.lastReviewedAtUtc?.toUtc().millisecondsSinceEpoch,
            nextReviewMs,
            nowMs,
          ],
        );
      }
    });
  }

  Future<void> saveOfflinePack(OfflineSyncPackWire pack) async {
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      for (final item in pack.exercises) {
        final exercise = item.exercise;
        final optionsList =
            exercise.options ?? exercise.shuffledWords ?? const <String>[];
        final optionsJson = jsonEncode(optionsList);
        final correctAnswer = item.correctAnswer.isNotEmpty
            ? item.correctAnswer
            : exercise.correctAnswer;
        final acceptableAnswers = item.acceptableAnswers.isNotEmpty
            ? item.acceptableAnswers
            : exercise.acceptableAnswers;
        final acceptableJson = jsonEncode(acceptableAnswers);
        final matchingPairsJson = _encodeMatchingPairsJson(exercise.pairs);
        final selectionMode = exercise.selectionMode == 'multiple'
            ? 'multiple'
            : 'single';
        final audioText = exercise.audioText ?? exercise.expectedText;

        await _db.customStatement(
          '''
          INSERT INTO cached_exercises (
            id,
            exercise_type,
            topic,
            question,
            correct_answer,
            acceptable_answers_json,
            distractors_json,
            options_json,
            matching_pairs_json,
            audio_text,
            explanation,
            selection_mode,
            difficulty_elo,
            cefr_level,
            updated_at_ms
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            exercise_type = excluded.exercise_type,
            topic = excluded.topic,
            question = excluded.question,
            correct_answer = CASE
              WHEN excluded.correct_answer <> '' THEN excluded.correct_answer
              ELSE cached_exercises.correct_answer
            END,
            acceptable_answers_json = CASE
              WHEN excluded.acceptable_answers_json <> '[]' THEN excluded.acceptable_answers_json
              ELSE cached_exercises.acceptable_answers_json
            END,
            distractors_json = excluded.distractors_json,
            options_json = excluded.options_json,
            matching_pairs_json = excluded.matching_pairs_json,
            audio_text = COALESCE(excluded.audio_text, cached_exercises.audio_text),
            explanation = COALESCE(excluded.explanation, cached_exercises.explanation),
            selection_mode = excluded.selection_mode,
            difficulty_elo = excluded.difficulty_elo,
            cefr_level = excluded.cefr_level,
            updated_at_ms = excluded.updated_at_ms;
          ''',
          [
            exercise.id,
            exerciseTypeToWire(exercise.type),
            exercise.topic,
            exercise.question,
            correctAnswer,
            acceptableJson,
            optionsJson,
            optionsJson,
            matchingPairsJson,
            audioText,
            exercise.explanation,
            selectionMode,
            exercise.difficulty.clamp(100, 3000),
            cefrToWire(exercise.level),
            nowMs,
          ],
        );
      }

      for (final readingPack in pack.readingPassages) {
        final passage = readingPack.passage;
        final bodyText = [for (final p in passage.paragraphs) p.text]
            .join('\n\n');
        final paragraphsJson = jsonEncode([
          for (final p in passage.paragraphs) {'id': p.id, 'text': p.text},
        ]);

        await _db.customStatement(
          '''
          INSERT INTO cached_reading_passages (
            id,
            source_test_id,
            passage_number,
            title,
            subtitle,
            body_text,
            paragraphs_json,
            word_count,
            estimated_minutes,
            primary_interest,
            interest_codes_json,
            subtopics_json,
            cefr_level,
            difficulty_elo,
            updated_at_ms
          ) VALUES (?, ?, 1, ?, ?, ?, ?, ?, ?, ?, ?, '[]', ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            title = excluded.title,
            subtitle = excluded.subtitle,
            body_text = excluded.body_text,
            paragraphs_json = excluded.paragraphs_json,
            word_count = excluded.word_count,
            estimated_minutes = excluded.estimated_minutes,
            primary_interest = excluded.primary_interest,
            interest_codes_json = excluded.interest_codes_json,
            cefr_level = excluded.cefr_level,
            difficulty_elo = excluded.difficulty_elo,
            updated_at_ms = excluded.updated_at_ms;
          ''',
          [
            passage.id,
            passage.id,
            passage.title,
            passage.subtitle,
            bodyText,
            paragraphsJson,
            if (passage.wordCount < 1) 1 else passage.wordCount,
            if (passage.estimatedMinutes < 1) 1 else passage.estimatedMinutes,
            passage.primaryInterest,
            jsonEncode(passage.interestCodes),
            cefrToWire(passage.cefrLevel),
            passage.difficultyElo.clamp(100, 3000),
            nowMs,
          ],
        );

        await _db.customStatement(
          'DELETE FROM cached_reading_groups WHERE passage_id = ?;',
          [passage.id],
        );

        for (final group in passage.groups) {
          await _db.customStatement(
            '''
            INSERT INTO cached_reading_groups (
              id,
              passage_id,
              sort_order,
              question_type,
              selection_mode,
              instruction,
              context_title,
              context_text,
              has_word_bank,
              requires_media,
              media_status,
              options_json
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 'not_required', ?);
            ''',
            [
              group.id,
              passage.id,
              if (group.sortOrder < 0) 0 else group.sortOrder,
              group.questionType,
              if (group.selectionMode == 'multiple') 'multiple' else 'single',
              group.instruction,
              group.contextTitle,
              group.contextText,
              if (group.hasWordBank) 1 else 0,
              jsonEncode(group.options),
            ],
          );

          for (final question in group.questions) {
            final answerKey =
                readingPack.answerKeys[question.id] ?? const <String>[];
            final explanation = readingPack.explanations[question.id];
            await _db.customStatement(
              '''
              INSERT INTO cached_reading_questions (
                id,
                group_id,
                question_number,
                prompt_text,
                options_json,
                answer_key_json,
                explanation,
                cefr_level,
                difficulty_elo
              ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
              ''',
              [
                question.id,
                group.id,
                if (question.questionNumber < 1) 1 else question.questionNumber,
                question.text,
                if (question.options == null)
                  null
                else
                  jsonEncode(question.options),
                jsonEncode(answerKey),
                explanation,
                cefrToWire(question.cefrLevel),
                question.difficultyElo.clamp(100, 3000),
              ],
            );
          }
        }
      }
    });
  }

  Future<OfflinePackStats> countOfflinePackStats() async {
    final exerciseRows = await _db.customSelect('''
      SELECT COUNT(*) AS cnt
      FROM cached_exercises
      WHERE TRIM(correct_answer) <> '';
      ''').get();
    final passageRows = await _db.customSelect('''
      SELECT COUNT(DISTINCT g.passage_id) AS cnt
      FROM cached_reading_groups g
      INNER JOIN cached_reading_questions q ON q.group_id = g.id
      WHERE TRIM(q.answer_key_json) <> ''
        AND TRIM(q.answer_key_json) <> '[]';
      ''').get();
    final cachedExerciseCount = exerciseRows.isEmpty
        ? 0
        : math.max(0, exerciseRows.first.read<int>('cnt'));
    final cachedPassageCount = passageRows.isEmpty
        ? 0
        : math.max(0, passageRows.first.read<int>('cnt'));
    return OfflinePackStats(
      cachedExerciseCount: cachedExerciseCount,
      cachedPassageCount: cachedPassageCount,
    );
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
}
