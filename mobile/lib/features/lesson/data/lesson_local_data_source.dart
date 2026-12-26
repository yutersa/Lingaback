import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

final class LessonLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
  UuidV7? uuidV7,
  final OutboxDispatcher? outboxDispatcher,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;
  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final Map<String, List<OfflineLessonAnswerWire>> _offlineAnswersByLessonId =
      <String, List<OfflineLessonAnswerWire>>{};
  String? _fallbackDeviceId;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<void> saveLessonSession(
    LessonSessionSnapshot session, {
    String? syncStatus,
  }) async {
    final nowMs = _nowMsProvider();
    final resolvedSyncStatus =
        syncStatus ?? (session.isOffline ? 'pending' : 'synced');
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
        final acceptableJson = jsonEncode(exercise.acceptableAnswers);
        final matchingPairsJson = _encodeMatchingPairsJson(exercise.pairs);
        final wireType = exerciseTypeToWire(exercise.type);
        final wireLevel = cefrToWire(exercise.level);
        final safeDifficulty = exercise.difficulty.clamp(100, 3000);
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
            wireType,
            exercise.topic,
            exercise.question,
            exercise.correctAnswer,
            acceptableJson,
            optionsJson,
            optionsJson,
            matchingPairsJson,
            audioText,
            exercise.explanation,
            selectionMode,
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
          resolvedSyncStatus,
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
        final acceptableJson = jsonEncode(exercise.acceptableAnswers);
        final matchingPairsJson = _encodeMatchingPairsJson(exercise.pairs);
        final selectionMode = exercise.selectionMode == 'multiple'
            ? 'multiple'
            : 'single';
        final audioText = exercise.audioText ?? exercise.expectedText;
        await _db.customStatement(
          '''
          INSERT INTO local_lesson_session_items (
            lesson_id,
            slot_index,
            exercise_id,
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
            cefr_level
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
          ''',
          [
            session.id,
            i,
            exercise.id,
            exerciseTypeToWire(exercise.type),
            exercise.topic,
            exercise.question,
            exercise.correctAnswer,
            acceptableJson,
            optionsJson,
            optionsJson,
            matchingPairsJson,
            audioText,
            exercise.explanation,
            selectionMode,
            exercise.difficulty.clamp(100, 3000),
            cefrToWire(exercise.level),
          ],
        );
      }
    });
  }

  Future<bool> isOfflineSession(String lessonId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT sync_status
      FROM local_lesson_sessions
      WHERE id = ?
      LIMIT 1;
      ''',
          variables: [Variable<String>(lessonId)],
        )
        .get();
    if (rows.isEmpty) {
      return false;
    }
    return rows.first.read<String>('sync_status') == 'pending';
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
        completed_at_ms,
        sync_status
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
    final isOffline = row.read<String>('sync_status') == 'pending';

    final itemRows = await _db
        .customSelect(
          '''
      SELECT
        i.exercise_id,
        i.exercise_type,
        i.topic,
        i.question,
        i.correct_answer,
        i.acceptable_answers_json,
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
        _exerciseFromRow(itemRow, idColumn: 'exercise_id'),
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
      isOffline: isOffline,
    );
  }

  Future<List<ExerciseDomainModel>> loadPlayableCachedExercises() async {
    final rows = await _db.customSelect('''
      SELECT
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
        cefr_level
      FROM cached_exercises
      WHERE TRIM(correct_answer) <> ''
      ORDER BY difficulty_elo ASC, id ASC;
      ''').get();

    return List<ExerciseDomainModel>.unmodifiable([
      for (final row in rows) _exerciseFromRow(row, idColumn: 'id'),
    ]);
  }

  Future<UserDomainModel?> loadLocalUserProfile() async {
    final rows = await _db.customSelect('''
      SELECT
        user_id,
        email,
        display_name,
        native_language,
        target_language,
        current_level,
        elo_rating,
        calibration_exercises_completed,
        hearts,
        last_heart_regen_at_ms,
        gems,
        total_xp,
        daily_xp_earned,
        daily_goal_xp,
        current_streak,
        longest_streak,
        last_activity_date,
        streak_freezes,
        subscription_tier,
        interests_json
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();

    if (rows.isEmpty) {
      return null;
    }

    final row = rows.first;
    final rawLevel = row.read<String>('current_level');
    final rawTier = row.read<String>('subscription_tier');
    final tier = subscriptionTierFromWire(rawTier) ?? SubscriptionTier.free;
    final rawLastActivityDate = row.readNullable<String>('last_activity_date');
    final safeHearts = row.read<int>('hearts').clamp(0, 5);
    final lastHeartRegenAtMs = row.read<int>('last_heart_regen_at_ms');

    return UserDomainModel(
      id: row.read<String>('user_id'),
      email: row.read<String>('email'),
      displayName: row.read<String>('display_name'),
      nativeLanguage: row.read<String>('native_language'),
      targetLanguage: row.read<String>('target_language'),
      currentLevel: cefrFromWire(rawLevel) ?? CefrLevel.a1,
      eloRating: row.read<int>('elo_rating').clamp(100, 3000),
      hearts: safeHearts,
      lastHeartRegenTimeUtc: safeHearts >= 5
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              lastHeartRegenAtMs,
              isUtc: true,
            ),
      currentStreak: math.max(0, row.read<int>('current_streak')),
      longestStreak: math.max(0, row.read<int>('longest_streak')),
      lastPlayedDate: _tryParseLocalDate(rawLastActivityDate),
      streakFreezes: row.read<int>('streak_freezes').clamp(0, 2),
      gems: math.max(0, row.read<int>('gems')),
      totalXp: math.max(0, row.read<int>('total_xp')),
      dailyXpEarned: math.max(0, row.read<int>('daily_xp_earned')),
      isPremium: tier == SubscriptionTier.premium,
      subscriptionTier: tier,
      interests: _decodeStringList(row.read<String>('interests_json')),
      dailyGoalXp: math.max(1, row.read<int>('daily_goal_xp')),
      calibrationExercisesCompleted: math.max(
        0,
        row.read<int>('calibration_exercises_completed'),
      ),
    );
  }

  Future<List<VocabItemDomainModel>> loadLocalVocabItems(String userId) async {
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
      WHERE user_id = ?
      ORDER BY next_review_at_ms ASC;
      ''',
          variables: [Variable<String>(userId)],
        )
        .get();

    return List<VocabItemDomainModel>.unmodifiable([
      for (final row in rows)
        () {
          final lastReviewedMs = row.readNullable<int>('last_reviewed_at_ms');
          final nextReviewMs = row.read<int>('next_review_at_ms');
          final updatedAtMs = row.read<int>('updated_at_ms');
          final stability = row.read<double>('stability');
          final difficulty = row.read<double>('difficulty_fsrs');
          final ef = row.read<double>('easiness_factor');
          return VocabItemDomainModel(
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
            updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
              updatedAtMs,
              isUtc: true,
            ),
          );
        }(),
    ]);
  }

  void saveOfflineLessonAnswer(
    String lessonId,
    OfflineLessonAnswerWire answer,
  ) {
    _offlineAnswersByLessonId
        .putIfAbsent(lessonId, () => <OfflineLessonAnswerWire>[])
        .add(answer);
  }

  List<OfflineLessonAnswerWire> readOfflineLessonAnswers(String lessonId) {
    final list = _offlineAnswersByLessonId[lessonId];
    if (list == null) {
      return const <OfflineLessonAnswerWire>[];
    }
    return List<OfflineLessonAnswerWire>.unmodifiable(list);
  }

  void clearOfflineLessonAnswers(String lessonId) {
    _offlineAnswersByLessonId.remove(lessonId);
  }

  Future<String> enqueueOfflineLessonSubmission({
    required OfflineLessonSubmissionWire submission,
    String? deviceId,
    String? idempotencyKey,
  }) async {
    final resolvedDeviceId = deviceId != null && deviceId.trim().length >= 4
        ? deviceId.trim()
        : await _resolveDeviceId();
    final resolvedKey = idempotencyKey != null && UuidV7.isValid(idempotencyKey)
        ? idempotencyKey
        : _uuidV7.generate();
    final payload = <String, Object?>{
      'device_id': resolvedDeviceId,
      'xp_g_counter': const <String, int>{},
      'gems_g_counter': const <String, int>{},
      'vocab_updates': const <Object?>[],
      'offline_lesson_submissions': <Map<String, Object?>>[submission.toJson()],
      'offline_reading_submissions': const <Object?>[],
    };
    if (outboxDispatcher case final dispatcher?) {
      return await dispatcher.enqueue(
        idempotencyKey: resolvedKey,
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: payload,
      );
    }
    final nowMs = _nowMsProvider();
    await _db.customStatement(
      '''
      INSERT INTO offline_mutation_outbox (
        idempotency_key,
        operation_type,
        http_method,
        endpoint_path,
        payload_json,
        created_at_ms,
        retry_count,
        max_retries,
        next_retry_at_ms,
        status
      ) VALUES (?, 'crdt_sync', 'POST', '/api/v1/sync/crdt', ?, ?, 0, 8, ?, 'pending')
      ON CONFLICT(idempotency_key) DO NOTHING;
      ''',
      [resolvedKey, jsonEncode(payload), nowMs, nowMs],
    );
    return resolvedKey;
  }

  Future<void> applyOfflineExerciseProgress({
    required String userId,
    required int eloRating,
    required CefrLevel currentLevel,
    required int calibrationExercisesCompleted,
    required int remainingHearts,
    required int xpDelta,
  }) async {
    final nowMs = _nowMsProvider();
    final safeElo = eloRating.clamp(100, 3000);
    final safeCalibration = math.max(0, calibrationExercisesCompleted);
    final safeHearts = remainingHearts.clamp(0, 5);
    final safeXp = math.max(0, xpDelta);
    if (safeXp > 0) {
      final todayIso = _todayIsoUtc(nowMs);
      await _db.customStatement(
        '''
        UPDATE local_user_profile
        SET
          elo_rating = ?,
          current_level = ?,
          calibration_exercises_completed = ?,
          hearts = ?,
          total_xp = total_xp + ?,
          daily_xp_earned = CASE
            WHEN last_activity_date = ? THEN daily_xp_earned + ?
            ELSE ?
          END,
          last_activity_date = ?,
          updated_at_ms = ?
        WHERE user_id = ?;
        ''',
        [
          safeElo,
          cefrToWire(currentLevel),
          safeCalibration,
          safeHearts,
          safeXp,
          todayIso,
          safeXp,
          safeXp,
          todayIso,
          nowMs,
          userId,
        ],
      );
      return;
    }

    await _db.customStatement(
      '''
      UPDATE local_user_profile
      SET
        elo_rating = ?,
        current_level = ?,
        calibration_exercises_completed = ?,
        hearts = ?,
        updated_at_ms = ?
      WHERE user_id = ?;
      ''',
      [
        safeElo,
        cefrToWire(currentLevel),
        safeCalibration,
        safeHearts,
        nowMs,
        userId,
      ],
    );
  }

  Future<void> applyOfflineCompletionBonus({
    required String userId,
    required int bonusXp,
    required int gemReward,
    required int remainingHearts,
  }) async {
    final nowMs = _nowMsProvider();
    final safeBonusXp = math.max(0, bonusXp);
    final safeGems = math.max(0, gemReward);
    final safeHearts = remainingHearts.clamp(0, 5);
    final todayIso = _todayIsoUtc(nowMs);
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
        safeBonusXp,
        todayIso,
        safeBonusXp,
        safeBonusXp,
        todayIso,
        safeGems,
        nowMs,
        userId,
      ],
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
      final todayIso = _todayIsoUtc(nowMs);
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

  Future<String> _resolveDeviceId() async {
    final counterRows = await _db.customSelect('''
      SELECT device_id
      FROM local_crdt_counters
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (counterRows.isNotEmpty) {
      final existing = counterRows.first.read<String>('device_id').trim();
      if (existing.length >= 4) {
        return existing;
      }
    }
    return _fallbackDeviceId ??= _uuidV7.generate();
  }

  static ExerciseDomainModel _exerciseFromRow(
    QueryRow row, {
    required String idColumn,
  }) {
    final type =
        exerciseTypeFromWire(row.read<String>('exercise_type')) ??
        ExerciseType.multipleChoice;
    final rawOpts = _decodeStringList(row.read<String>('options_json'));
    final fallbackOpts = _decodeStringList(
      row.read<String>('distractors_json'),
    );
    final resolvedOpts = rawOpts.isNotEmpty ? rawOpts : fallbackOpts;
    final pairs = _decodeMatchingPairsJson(
      row.readNullable<String>('matching_pairs_json'),
    );
    final correctAnswer = row.read<String>('correct_answer');
    final acceptableAnswers = _decodeStringList(
      row.read<String>('acceptable_answers_json'),
    );
    final audioText = row.readNullable<String>('audio_text');
    final expectedText =
        type == ExerciseType.speaking || type == ExerciseType.listening
        ? (audioText ?? (correctAnswer.isNotEmpty ? correctAnswer : null))
        : null;
    return ExerciseDomainModel(
      id: row.read<String>(idColumn),
      type: type,
      question: row.read<String>('question'),
      correctAnswer: correctAnswer,
      acceptableAnswers: acceptableAnswers,
      options: resolvedOpts,
      pairs: pairs,
      shuffledWords: type == ExerciseType.wordOrder && resolvedOpts.isNotEmpty
          ? resolvedOpts
          : null,
      expectedText: expectedText,
      audioText: audioText,
      explanation: row.readNullable<String>('explanation'),
      selectionMode: row.read<String>('selection_mode'),
      topic: row.read<String>('topic'),
      level: cefrFromWire(row.read<String>('cefr_level')) ?? CefrLevel.a1,
      difficulty: row.read<int>('difficulty_elo').clamp(100, 3000),
    );
  }

  static String _todayIsoUtc(int nowMs) {
    final todayUtc = DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true);
    return '${todayUtc.year.toString().padLeft(4, '0')}-'
        '${todayUtc.month.toString().padLeft(2, '0')}-'
        '${todayUtc.day.toString().padLeft(2, '0')}';
  }

  static LocalDate? _tryParseLocalDate(String? raw) {
    if (raw == null || raw.length < 10) {
      return null;
    }
    final parts = raw.substring(0, 10).split('-');
    if (parts.length != 3) {
      return null;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return null;
    }
    return LocalDate(year, month, day);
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
