import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';

final class LeagueLocalDataSource(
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

  Future<LeagueBalanceSnapshot?> readCachedBalance() async {
    final rows = await _db.customSelect('''
      SELECT
        gems,
        total_xp,
        daily_xp_earned,
        daily_goal_xp,
        hearts,
        last_heart_regen_at_ms,
        current_streak,
        longest_streak,
        streak_freezes,
        subscription_tier
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    final hearts = row.read<int>('hearts').clamp(0, 5);
    final regenMs = row.read<int>('last_heart_regen_at_ms');
    final rawTier = row.read<String>('subscription_tier');
    return LeagueBalanceSnapshot(
      gems: math.max(0, row.read<int>('gems')),
      totalXp: math.max(0, row.read<int>('total_xp')),
      dailyXpEarned: math.max(0, row.read<int>('daily_xp_earned')),
      dailyGoalXp: math.max(1, row.read<int>('daily_goal_xp')),
      hearts: hearts,
      lastHeartRegenAtUtc: hearts >= 5
          ? null
          : DateTime.fromMillisecondsSinceEpoch(regenMs, isUtc: true),
      currentStreak: math.max(0, row.read<int>('current_streak')),
      longestStreak: math.max(0, row.read<int>('longest_streak')),
      streakFreezes: row.read<int>('streak_freezes').clamp(0, 2),
      subscriptionTier:
          subscriptionTierFromWire(rawTier) ?? SubscriptionTier.free,
    );
  }

  Future<void> applyBalance(
    LeagueBalanceSnapshot balance, {
    String? userId,
  }) async {
    final resolvedUserId = userId ?? await readActiveUserId();
    if (resolvedUserId == null) {
      return;
    }
    final nowMs = _nowMsProvider();
    final regenMs =
        balance.lastHeartRegenAtUtc?.toUtc().millisecondsSinceEpoch ?? nowMs;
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
        math.max(0, balance.gems),
        math.max(0, balance.totalXp),
        math.max(0, balance.dailyXpEarned),
        if (!preserveProfileSettings) math.max(1, balance.dailyGoalXp),
        balance.hearts.clamp(0, 5),
        regenMs,
        math.max(0, balance.currentStreak),
        math.max(0, balance.longestStreak),
        balance.streakFreezes.clamp(0, 2),
        subscriptionTierToWire(balance.subscriptionTier),
        nowMs,
        resolvedUserId,
      ],
    );
  }

  Future<void> saveQuests(String userId, List<LeagueQuestItem> quests) async {
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      await _db.customStatement(
        'DELETE FROM cached_quests WHERE user_id = ?;',
        [userId],
      );
      for (final quest in quests) {
        await _db.customStatement(
          '''
          INSERT INTO cached_quests (
            id,
            user_id,
            action_type,
            target_amount,
            current_amount,
            reward_gems,
            is_completed,
            reward_claimed,
            expires_at_ms,
            updated_at_ms
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            action_type = excluded.action_type,
            target_amount = excluded.target_amount,
            current_amount = excluded.current_amount,
            reward_gems = excluded.reward_gems,
            is_completed = excluded.is_completed,
            reward_claimed = excluded.reward_claimed,
            expires_at_ms = excluded.expires_at_ms,
            updated_at_ms = excluded.updated_at_ms;
          ''',
          [
            quest.id,
            userId,
            questActionToWire(quest.actionType),
            math.max(1, quest.targetAmount),
            math.max(0, quest.currentAmount),
            math.max(0, quest.rewardGems),
            if (quest.isCompleted) 1 else 0,
            if (quest.rewardClaimed) 1 else 0,
            quest.expiresAtUtc.toUtc().millisecondsSinceEpoch,
            nowMs,
          ],
        );
      }
    });
  }

  Future<List<LeagueQuestItem>> readCachedQuests(String userId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT
        id,
        action_type,
        target_amount,
        current_amount,
        reward_gems,
        is_completed,
        reward_claimed,
        expires_at_ms
      FROM cached_quests
      WHERE user_id = ?
      ORDER BY expires_at_ms ASC, id ASC;
      ''',
          variables: [Variable.withString(userId)],
        )
        .get();

    final items = <LeagueQuestItem>[];
    for (final row in rows) {
      final actionType = questActionFromWire(row.read<String>('action_type'));
      if (actionType == null) {
        continue;
      }
      items.add(
        LeagueQuestItem(
          id: row.read<String>('id'),
          actionType: actionType,
          targetAmount: math.max(1, row.read<int>('target_amount')),
          currentAmount: math.max(0, row.read<int>('current_amount')),
          rewardGems: math.max(0, row.read<int>('reward_gems')),
          isCompleted: row.read<int>('is_completed') == 1,
          rewardClaimed: row.read<int>('reward_claimed') == 1,
          expiresAtUtc: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('expires_at_ms'),
            isUtc: true,
          ),
        ),
      );
    }
    return List<LeagueQuestItem>.unmodifiable(items);
  }

  Future<void> markQuestClaimed(String questId) async {
    await _db.customStatement(
      '''
      UPDATE cached_quests
      SET reward_claimed = 1, updated_at_ms = ?
      WHERE id = ?;
      ''',
      [_nowMsProvider(), questId],
    );
  }

  Future<void> saveStandings(LeagueStandingsSnapshot standings) async {
    final nowMs = _nowMsProvider();
    final cycleEndsAtMs = standings.cycleEndsAtUtc
        .toUtc()
        .millisecondsSinceEpoch;
    final wireTier = contractLeagueTierToWire(standings.tier);

    await _db.transaction(() async {
      await _db.customStatement('DELETE FROM cached_league_snapshot;');
      for (final participant in standings.participants) {
        await _db.customStatement(
          '''
          INSERT INTO cached_league_snapshot (
            league_id,
            user_id,
            display_name,
            tier,
            weekly_xp,
            rank,
            zone,
            promotion_xp_threshold,
            relegation_xp_threshold,
            cycle_ends_at_ms,
            last_activity_at_ms,
            fetched_at_ms
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
          ''',
          [
            standings.leagueId,
            participant.userId,
            participant.displayName,
            wireTier,
            math.max(0, participant.weeklyXp),
            participant.rank.clamp(1, 30),
            leagueZoneToWire(participant.zone),
            math.max(0, standings.promotionXpThreshold),
            math.max(0, standings.relegationXpThreshold),
            cycleEndsAtMs,
            participant.lastActivityAtUtc.toUtc().millisecondsSinceEpoch,
            nowMs,
          ],
        );
      }
    });
  }

  Future<void> clearCachedStandings() async {
    await _db.customStatement('DELETE FROM cached_league_snapshot;');
  }

  Future<LeagueStandingsSnapshot?> readCachedStandings() async {
    final rows = await _db.customSelect('''
      SELECT
        league_id,
        user_id,
        display_name,
        tier,
        weekly_xp,
        rank,
        zone,
        promotion_xp_threshold,
        relegation_xp_threshold,
        cycle_ends_at_ms,
        last_activity_at_ms
      FROM cached_league_snapshot
      ORDER BY rank ASC;
      ''').get();
    if (rows.isEmpty) {
      return null;
    }

    final first = rows.first;
    final tier =
        contractLeagueTierFromWire(first.read<String>('tier')) ??
        ContractLeagueTier.bronze;
    final participants = <LeagueParticipant>[];
    for (final row in rows) {
      final zone =
          leagueZoneFromWire(row.read<String>('zone')) ?? LeagueZone.safe;
      final lastActivityMs = row.readNullable<int>('last_activity_at_ms');
      participants.add(
        LeagueParticipant(
          userId: row.read<String>('user_id'),
          displayName: row.read<String>('display_name'),
          weeklyXp: math.max(0, row.read<int>('weekly_xp')),
          rank: row.read<int>('rank').clamp(1, 30),
          zone: zone,
          lastActivityAtUtc: DateTime.fromMillisecondsSinceEpoch(
            lastActivityMs ?? first.read<int>('cycle_ends_at_ms'),
            isUtc: true,
          ),
        ),
      );
    }

    return LeagueStandingsSnapshot(
      leagueId: first.read<String>('league_id'),
      tier: tier,
      promotionXpThreshold: math.max(
        0,
        first.read<int>('promotion_xp_threshold'),
      ),
      relegationXpThreshold: math.max(
        0,
        first.read<int>('relegation_xp_threshold'),
      ),
      cycleEndsAtUtc: DateTime.fromMillisecondsSinceEpoch(
        first.read<int>('cycle_ends_at_ms'),
        isUtc: true,
      ),
      participants: List<LeagueParticipant>.unmodifiable(participants),
    );
  }
}
