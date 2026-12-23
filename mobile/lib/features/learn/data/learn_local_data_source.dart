import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';

final class LearnLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<UserDomainModel?> readCachedProfile() async {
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
    final rawInterestsJson = row.read<String>('interests_json');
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
      currentStreak: row.read<int>('current_streak') < 0
          ? 0
          : row.read<int>('current_streak'),
      longestStreak: row.read<int>('longest_streak') < 0
          ? 0
          : row.read<int>('longest_streak'),
      lastPlayedDate: _tryParseLocalDate(rawLastActivityDate),
      streakFreezes: row.read<int>('streak_freezes').clamp(0, 2),
      gems: row.read<int>('gems') < 0 ? 0 : row.read<int>('gems'),
      totalXp: row.read<int>('total_xp') < 0 ? 0 : row.read<int>('total_xp'),
      dailyXpEarned: row.read<int>('daily_xp_earned') < 0
          ? 0
          : row.read<int>('daily_xp_earned'),
      isPremium: tier == SubscriptionTier.premium,
      subscriptionTier: tier,
      interests: _decodeInterests(rawInterestsJson),
      dailyGoalXp: row.read<int>('daily_goal_xp') < 1
          ? 50
          : row.read<int>('daily_goal_xp'),
      calibrationExercisesCompleted:
          row.read<int>('calibration_exercises_completed') < 0
          ? 0
          : row.read<int>('calibration_exercises_completed'),
    );
  }

  Future<bool> _hasPendingProfileUpdate() async {
    final rows = await _db.customSelect('''
      SELECT 1
      FROM offline_mutation_outbox
      WHERE operation_type = 'profile_update'
        AND status IN ('pending', 'in_flight')
      LIMIT 1;
      ''').get();
    return rows.isNotEmpty;
  }

  Future<UserSessionMode> readPreferredSessionMode({String? userId}) async {
    final rows = userId == null
        ? await _db.customSelect('''
            SELECT preferred_session_mode
            FROM local_user_profile
            ORDER BY updated_at_ms DESC
            LIMIT 1;
            ''').get()
        : await _db
              .customSelect(
                '''
            SELECT preferred_session_mode
            FROM local_user_profile
            WHERE user_id = ?
            LIMIT 1;
            ''',
                variables: [Variable<String>(userId)],
              )
              .get();
    if (rows.isEmpty) {
      return UserSessionMode.auto;
    }
    return userSessionModeFromWire(
      rows.first.readNullable<String>('preferred_session_mode'),
    );
  }

  Future<void> upsertProfile(
    UserDomainModel user, {
    UserSessionMode? preferredSessionMode,
  }) async {
    final nowMs = _nowMsProvider();
    final hasPendingProfileUpdate = await _hasPendingProfileUpdate();
    final lastHeartRegenAtMs = lastHeartRegenMsForSqlite(
      user,
      fallbackUpdatedAtMs: nowMs,
    );
    final lastActivityDate = user.lastPlayedDate?.toString();
    final interestsJson = jsonEncode(user.interests);
    final safeElo = user.eloRating.clamp(100, 3000);
    final safeCalibration = user.calibrationExercisesCompleted < 0
        ? 0
        : user.calibrationExercisesCompleted;
    final safeHearts = user.hearts.clamp(0, 5);
    final safeGems = user.gems < 0 ? 0 : user.gems;
    final safeTotalXp = user.totalXp < 0 ? 0 : user.totalXp;
    final safeDailyXp = user.dailyXpEarned < 0 ? 0 : user.dailyXpEarned;
    final safeDailyGoalXp = user.dailyGoalXp < 1 ? 50 : user.dailyGoalXp;
    final safeCurrentStreak = user.currentStreak < 0 ? 0 : user.currentStreak;
    final safeLongestStreak = user.longestStreak < 0 ? 0 : user.longestStreak;
    final safeFreezes = user.streakFreezes.clamp(0, 2);
    final modeWire = userSessionModeToWire(
      preferredSessionMode ?? UserSessionMode.auto,
    );

    await _db.customStatement(
      '''
      INSERT INTO local_user_profile (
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
        interests_json,
        preferred_session_mode,
        updated_at_ms
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(user_id) DO UPDATE SET
        email = excluded.email,
        display_name = excluded.display_name,
        native_language = excluded.native_language,
        target_language = excluded.target_language,
        current_level = excluded.current_level,
        elo_rating = excluded.elo_rating,
        calibration_exercises_completed = excluded.calibration_exercises_completed,
        hearts = excluded.hearts,
        last_heart_regen_at_ms = excluded.last_heart_regen_at_ms,
        gems = excluded.gems,
        total_xp = excluded.total_xp,
        daily_xp_earned = excluded.daily_xp_earned,
        daily_goal_xp = ${hasPendingProfileUpdate ? 'local_user_profile.daily_goal_xp' : 'excluded.daily_goal_xp'},
        current_streak = excluded.current_streak,
        longest_streak = excluded.longest_streak,
        last_activity_date = excluded.last_activity_date,
        streak_freezes = excluded.streak_freezes,
        subscription_tier = excluded.subscription_tier,
        interests_json = ${hasPendingProfileUpdate ? 'local_user_profile.interests_json' : 'excluded.interests_json'},
        preferred_session_mode = ${hasPendingProfileUpdate || preferredSessionMode == null ? 'local_user_profile.preferred_session_mode' : 'excluded.preferred_session_mode'},
        updated_at_ms = excluded.updated_at_ms;
      ''',
      [
        user.id,
        user.email,
        user.displayName,
        user.nativeLanguage,
        user.targetLanguage,
        cefrToWire(user.currentLevel),
        safeElo,
        safeCalibration,
        safeHearts,
        lastHeartRegenAtMs,
        safeGems,
        safeTotalXp,
        safeDailyXp,
        safeDailyGoalXp,
        safeCurrentStreak,
        safeLongestStreak,
        lastActivityDate,
        safeFreezes,
        subscriptionTierToWire(user.subscriptionTier),
        interestsJson,
        modeWire,
        nowMs,
      ],
    );
  }

  Future<void> applyEconomyBalance(
    EconomyBalanceSnapshot balance, {
    String? userId,
  }) async {
    final resolvedUserId = userId ?? await _readLatestUserId();
    if (resolvedUserId == null) {
      return;
    }
    final nowMs = _nowMsProvider();
    final preserveProfileSettings = await _hasPendingProfileUpdate();
    final lastHeartRegenAtMs =
        balance.lastHeartRegenAtUtc?.millisecondsSinceEpoch ?? nowMs;
    await _db.customStatement(
      '''
      UPDATE local_user_profile
      SET
        gems = ?,
        total_xp = ?,
        daily_xp_earned = ?,
        ${preserveProfileSettings ? '' : 'daily_goal_xp = ?,'}
        hearts = ?,
        last_heart_regen_at_ms = ?,
        current_streak = ?,
        longest_streak = ?,
        streak_freezes = ?,
        subscription_tier = ?,
        updated_at_ms = ?
      WHERE user_id = ?;
      ''',
      [
        if (balance.gems < 0) 0 else balance.gems,
        if (balance.totalXp < 0) 0 else balance.totalXp,
        if (balance.dailyXpEarned < 0) 0 else balance.dailyXpEarned,
        if (!preserveProfileSettings)
          if (balance.dailyGoalXp < 1) 50 else balance.dailyGoalXp,
        balance.hearts.clamp(0, 5),
        lastHeartRegenAtMs,
        if (balance.currentStreak < 0) 0 else balance.currentStreak,
        if (balance.longestStreak < 0) 0 else balance.longestStreak,
        balance.streakFreezes.clamp(0, 2),
        subscriptionTierToWire(balance.subscriptionTier),
        nowMs,
        resolvedUserId,
      ],
    );
  }

  Future<void> applyHeartRegen(
    HeartRegenStatus status, {
    String? userId,
  }) async {
    final resolvedUserId = userId ?? await _readLatestUserId();
    if (resolvedUserId == null) {
      return;
    }
    final nowMs = _nowMsProvider();
    final lastHeartRegenAtMs =
        status.lastHeartRegenAtUtc?.millisecondsSinceEpoch ?? nowMs;
    await _db.customStatement(
      '''
      UPDATE local_user_profile
      SET
        hearts = ?,
        last_heart_regen_at_ms = ?,
        updated_at_ms = ?
      WHERE user_id = ?;
      ''',
      [status.hearts.clamp(0, 5), lastHeartRegenAtMs, nowMs, resolvedUserId],
    );
  }

  Future<void> saveGrammarGraph(
    String userId,
    GrammarGraphSnapshot graph,
  ) async {
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      final codeToId = <String, String>{};
      for (final node in graph.nodes) {
        codeToId[node.code] = node.id;
        await _db.customStatement(
          '''
          INSERT INTO cached_knowledge_nodes (
            id,
            code,
            title,
            cefr_level,
            updated_at_ms
          ) VALUES (?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            code = excluded.code,
            title = excluded.title,
            cefr_level = excluded.cefr_level,
            updated_at_ms = excluded.updated_at_ms;
          ''',
          [node.id, node.code, node.title, cefrToWire(node.cefrLevel), nowMs],
        );
      }

      for (final node in graph.nodes) {
        await _db.customStatement(
          'DELETE FROM cached_knowledge_prerequisites WHERE node_id = ?;',
          [node.id],
        );
      }

      final insertedEdges = <String>{};
      for (final node in graph.nodes) {
        for (final prereqCode in node.prerequisiteCodes) {
          final prereqId = codeToId[prereqCode];
          if (prereqId == null || prereqId == node.id) {
            continue;
          }
          final edgeKey = '${node.id}|$prereqId';
          if (insertedEdges.add(edgeKey)) {
            await _db.customStatement(
              '''
              INSERT INTO cached_knowledge_prerequisites (
                node_id,
                prerequisite_id
              ) VALUES (?, ?)
              ON CONFLICT(node_id, prerequisite_id) DO NOTHING;
              ''',
              [node.id, prereqId],
            );
          }
        }
      }

      for (final edge in graph.edges) {
        final targetId = codeToId[edge.targetCode];
        final prereqId = codeToId[edge.prerequisiteCode];
        if (targetId == null || prereqId == null || targetId == prereqId) {
          continue;
        }
        final edgeKey = '$targetId|$prereqId';
        if (insertedEdges.add(edgeKey)) {
          await _db.customStatement(
            '''
            INSERT INTO cached_knowledge_prerequisites (
              node_id,
              prerequisite_id
            ) VALUES (?, ?)
            ON CONFLICT(node_id, prerequisite_id) DO NOTHING;
            ''',
            [targetId, prereqId],
          );
        }
      }

      for (final node in graph.nodes) {
        await _db.customStatement(
          '''
          INSERT INTO local_knowledge_mastery (
            user_id,
            node_id,
            mastery,
            updated_at_ms,
            sync_status
          ) VALUES (?, ?, ?, ?, 'synced')
          ON CONFLICT(user_id, node_id) DO UPDATE SET
            mastery = excluded.mastery,
            updated_at_ms = excluded.updated_at_ms,
            sync_status = 'synced'
          WHERE local_knowledge_mastery.sync_status <> 'pending';
          ''',
          [userId, node.id, node.mastery.clamp(0.0, 1.0), nowMs],
        );
      }
    });
  }

  Future<GrammarGraphSnapshot> readCachedGrammarGraph(String userId) async {
    final nodeRows = await _db
        .customSelect(
          '''
      SELECT
        n.id AS id,
        n.code AS code,
        n.title AS title,
        n.cefr_level AS cefr_level,
        COALESCE(m.mastery, 0.0) AS mastery
      FROM cached_knowledge_nodes n
      LEFT JOIN local_knowledge_mastery m
        ON m.node_id = n.id AND m.user_id = ?
      ORDER BY n.cefr_level ASC, n.title ASC;
      ''',
          variables: [Variable.withString(userId)],
        )
        .get();

    if (nodeRows.isEmpty) {
      return const GrammarGraphSnapshot();
    }

    final edgeRows = await _db.customSelect('''
      SELECT
        n.code AS target_code,
        p.code AS prerequisite_code
      FROM cached_knowledge_prerequisites kp
      INNER JOIN cached_knowledge_nodes n ON n.id = kp.node_id
      INNER JOIN cached_knowledge_nodes p ON p.id = kp.prerequisite_id
      ORDER BY n.code ASC, p.code ASC;
      ''').get();

    final edges = <GrammarEdge>[];
    final prereqsByTarget = <String, List<String>>{};
    for (final row in edgeRows) {
      final targetCode = row.read<String>('target_code');
      final prereqCode = row.read<String>('prerequisite_code');
      edges.add(
        GrammarEdge(prerequisiteCode: prereqCode, targetCode: targetCode),
      );
      prereqsByTarget.putIfAbsent(targetCode, () => <String>[]).add(prereqCode);
    }

    final nodes = <GrammarNode>[
      for (final row in nodeRows)
        GrammarNode(
          id: row.read<String>('id'),
          code: row.read<String>('code'),
          title: row.read<String>('title'),
          cefrLevel:
              cefrFromWire(row.read<String>('cefr_level')) ?? CefrLevel.a1,
          mastery: row.read<double>('mastery').clamp(0.0, 1.0),
          prerequisiteCodes: List<String>.unmodifiable(
            prereqsByTarget[row.read<String>('code')] ?? const <String>[],
          ),
        ),
    ];

    return GrammarGraphSnapshot(
      nodes: List<GrammarNode>.unmodifiable(nodes),
      edges: List<GrammarEdge>.unmodifiable(edges),
    ).recomputeWeakPrerequisites();
  }

  Future<void> markGrammarMasteryPending(
    String userId,
    String topicCode,
    double mastery,
  ) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT id
      FROM cached_knowledge_nodes
      WHERE code = ?
      LIMIT 1;
      ''',
          variables: [Variable.withString(topicCode)],
        )
        .get();
    if (rows.isEmpty) {
      return;
    }
    final nodeId = rows.first.read<String>('id');
    final nowMs = _nowMsProvider();
    await _db.customStatement(
      '''
      INSERT INTO local_knowledge_mastery (
        user_id,
        node_id,
        mastery,
        updated_at_ms,
        sync_status
      ) VALUES (?, ?, ?, ?, 'pending')
      ON CONFLICT(user_id, node_id) DO UPDATE SET
        mastery = excluded.mastery,
        updated_at_ms = excluded.updated_at_ms,
        sync_status = 'pending';
      ''',
      [userId, nodeId, mastery.clamp(0.0, 1.0), nowMs],
    );
  }

  Future<void> upsertSyncedGrammarNode(String userId, GrammarNode node) async {
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      await _db.customStatement(
        '''
        INSERT INTO cached_knowledge_nodes (
          id,
          code,
          title,
          cefr_level,
          updated_at_ms
        ) VALUES (?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          code = excluded.code,
          title = excluded.title,
          cefr_level = excluded.cefr_level,
          updated_at_ms = excluded.updated_at_ms;
        ''',
        [node.id, node.code, node.title, cefrToWire(node.cefrLevel), nowMs],
      );
      await _db.customStatement(
        '''
        INSERT INTO local_knowledge_mastery (
          user_id,
          node_id,
          mastery,
          updated_at_ms,
          sync_status
        ) VALUES (?, ?, ?, ?, 'synced')
        ON CONFLICT(user_id, node_id) DO UPDATE SET
          mastery = excluded.mastery,
          updated_at_ms = excluded.updated_at_ms,
          sync_status = 'synced';
        ''',
        [userId, node.id, node.mastery.clamp(0.0, 1.0), nowMs],
      );
    });
  }

  Future<GrammarNode?> readCachedGrammarNodeByCode(
    String userId,
    String topicCode,
  ) async {
    final snapshot = await readCachedGrammarGraph(userId);
    for (final node in snapshot.nodes) {
      if (node.code == topicCode) {
        return node;
      }
    }
    return null;
  }

  Future<void> savePresets(List<SessionPreset> presets) async {
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      await _db.customStatement('DELETE FROM cached_presets;');
      for (final preset in presets) {
        final recLevelsJson = jsonEncode([
          for (final level in preset.recommendedForLevels) cefrToWire(level),
        ]);
        final interestsJson = jsonEncode(preset.interestCodes);
        await _db.customStatement(
          '''
          INSERT INTO cached_presets (
            id,
            title_ru,
            title_en,
            session_mode,
            min_cefr_level,
            recommended_for_levels_json,
            interest_codes_json,
            target_duration_minutes,
            selection_config_json,
            updated_at_ms
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, '{}', ?);
          ''',
          [
            preset.id,
            preset.titleRu,
            preset.titleEn,
            preset.sessionMode.wireValue,
            cefrToWire(preset.minCefrLevel),
            recLevelsJson,
            interestsJson,
            if (preset.targetDurationMinutes < 1)
              5
            else
              preset.targetDurationMinutes,
            nowMs,
          ],
        );
      }
    });
  }

  Future<List<SessionPreset>> readCachedPresets({CefrLevel? userLevel}) async {
    final rows = await _db.customSelect('''
      SELECT
        id,
        title_ru,
        title_en,
        session_mode,
        min_cefr_level,
        recommended_for_levels_json,
        interest_codes_json,
        target_duration_minutes
      FROM cached_presets
      ORDER BY target_duration_minutes ASC, id ASC;
      ''').get();

    final result = <SessionPreset>[];
    for (final row in rows) {
      final minLevel =
          cefrFromWire(row.read<String>('min_cefr_level')) ?? CefrLevel.a1;
      final recLevelWires = _decodeStringList(
        row.read<String>('recommended_for_levels_json'),
      );
      final recLevels = <CefrLevel>[
        for (final raw in recLevelWires) ?cefrFromWire(raw),
      ];
      final interests = _decodeStringList(
        row.read<String>('interest_codes_json'),
      );
      final duration = row.read<int>('target_duration_minutes');
      result.add(
        SessionPreset(
          id: row.read<String>('id'),
          titleRu: row.read<String>('title_ru'),
          titleEn: row.read<String>('title_en'),
          sessionMode: presetSessionModeFromWire(
            row.read<String>('session_mode'),
          ),
          minCefrLevel: minLevel,
          recommendedForLevels: List<CefrLevel>.unmodifiable(recLevels),
          interestCodes: List<String>.unmodifiable(interests),
          targetDurationMinutes: duration < 1 ? 5 : duration,
          isRecommended: userLevel != null && recLevels.contains(userLevel),
        ),
      );
    }
    return List<SessionPreset>.unmodifiable(result);
  }

  Future<List<bool>> readWeeklyActivityMask(
    String userId,
    DateTime nowLocal,
  ) async {
    final mask = List<bool>.filled(7, false);
    final localNow = nowLocal.isUtc ? nowLocal.toLocal() : nowLocal;
    final mondayStart = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
    ).subtract(Duration(days: localNow.weekday - 1));
    final nextMondayStart = mondayStart.add(const Duration(days: 7));
    final startMs = mondayStart.millisecondsSinceEpoch;
    final endMs = nextMondayStart.millisecondsSinceEpoch - 1;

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

    return List<bool>.unmodifiable(mask);
  }

  Future<List<RecentLessonEntry>> readRecentCompletedLessons(
    String userId, {
    int limit = 3,
  }) async {
    if (limit <= 0) {
      return const [];
    }
    final rows = await _db
        .customSelect(
          '''
      SELECT
        s.id AS id,
        s.xp_earned AS xp_earned,
        s.accuracy_ratio AS accuracy_ratio,
        s.completed_at_ms AS completed_at_ms,
        COALESCE((
          SELECT i.topic
          FROM local_lesson_session_items i
          WHERE i.lesson_id = s.id
          ORDER BY i.slot_index ASC
          LIMIT 1
        ), '') AS topic_title
      FROM local_lesson_sessions s
      WHERE s.user_id = ?
        AND s.state = 'completed'
        AND s.completed_at_ms IS NOT NULL
      ORDER BY s.completed_at_ms DESC
      LIMIT ?;
      ''',
          variables: [Variable<String>(userId), Variable<int>(limit)],
        )
        .get();

    final entries = <RecentLessonEntry>[];
    for (final row in rows) {
      final completedMs = row.readNullable<int>('completed_at_ms');
      if (completedMs == null) {
        continue;
      }
      final rawXp = row.read<int>('xp_earned');
      entries.add(
        RecentLessonEntry(
          id: row.read<String>('id'),
          topicTitle: row.read<String>('topic_title'),
          xpEarned: rawXp < 0 ? 0 : rawXp,
          accuracyRatio: row.read<double>('accuracy_ratio').clamp(0.0, 1.0),
          completedAtUtc: DateTime.fromMillisecondsSinceEpoch(
            completedMs,
            isUtc: true,
          ),
        ),
      );
    }
    return List<RecentLessonEntry>.unmodifiable(entries);
  }

  static List<String> _decodeStringList(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<Object?>) {
        return List<String>.unmodifiable([
          for (final item in decoded)
            if (item case final String value) value,
        ]);
      }
    } on FormatException {
      return const [];
    }
    return const [];
  }

  Future<String?> _readLatestUserId() async {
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

  static List<String> _decodeInterests(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<Object?>) {
        return List<String>.unmodifiable([
          for (final item in decoded)
            if (item case final String value) value,
        ]);
      }
    } on FormatException {
      return const [];
    }
    return const [];
  }

  static LocalDate? _tryParseLocalDate(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final datePart = raw.length >= 10 ? raw.substring(0, 10) : raw;
    final parts = datePart.split('-');
    if (parts.length != 3 ||
        parts[0].length != 4 ||
        parts[1].length != 2 ||
        parts[2].length != 2) {
      return null;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return null;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final check = DateTime.utc(year, month, day);
    if (check.year != year || check.month != month || check.day != day) {
      return null;
    }
    return LocalDate(year, month, day);
  }
}
