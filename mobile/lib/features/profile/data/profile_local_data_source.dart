import 'dart:convert';

import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class ProfileLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<bool> hasPendingProfileUpdate() async {
    final rows = await _db.customSelect('''
      SELECT 1
      FROM offline_mutation_outbox
      WHERE operation_type = 'profile_update'
        AND status IN ('pending', 'in_flight')
      LIMIT 1;
      ''').get();
    return rows.isNotEmpty;
  }

  Future<UserSessionMode> readPreferredSessionMode() async {
    final rows = await _db.customSelect('''
      SELECT preferred_session_mode
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return UserSessionMode.auto;
    }
    return userSessionModeFromWire(
      rows.first.readNullable<String>('preferred_session_mode'),
    );
  }

  Future<void> updateProfileFields({
    int? dailyGoalXp,
    List<String>? interests,
    UserSessionMode? preferredSessionMode,
  }) async {
    final rows = await _db.customSelect('''
      SELECT user_id
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return;
    }
    final userId = rows.first.read<String>('user_id');
    final assignments = <String>[];
    final args = <Object?>[];
    if (dailyGoalXp != null) {
      assignments.add('daily_goal_xp = ?');
      args.add(dailyGoalXp < 1 ? 50 : dailyGoalXp);
    }
    if (interests != null) {
      assignments.add('interests_json = ?');
      args.add(jsonEncode(interests));
    }
    if (preferredSessionMode != null) {
      assignments.add('preferred_session_mode = ?');
      args.add(userSessionModeToWire(preferredSessionMode));
    }
    if (assignments.isEmpty) {
      return;
    }
    assignments.add('updated_at_ms = ?');
    args
      ..add(_nowMsProvider())
      ..add(userId);
    await _db.customStatement('''
      UPDATE local_user_profile
      SET ${assignments.join(', ')}
      WHERE user_id = ?;
      ''', args);
  }

  Future<int> updateDailyGoalXp(int dailyGoalXp) async {
    final safeGoal = dailyGoalXp < 1 ? 50 : dailyGoalXp;
    await updateProfileFields(dailyGoalXp: safeGoal);
    return safeGoal;
  }
}
