import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class AuthLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<UserDomainModel?> readCachedUser() async {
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

    return UserDomainModel(
      id: row.read<String>('user_id'),
      email: row.read<String>('email'),
      displayName: row.read<String>('display_name'),
      nativeLanguage: row.read<String>('native_language'),
      targetLanguage: row.read<String>('target_language'),
      currentLevel: cefrFromWire(rawLevel) ?? CefrLevel.a1,
      eloRating: row.read<int>('elo_rating').clamp(100, 3000),
      hearts: row.read<int>('hearts').clamp(0, 5),
      lastHeartRegenTimeUtc: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('last_heart_regen_at_ms'),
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

  Future<void> upsertUser(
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
