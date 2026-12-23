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

        await _db.customStatement(
          '''
          INSERT INTO local_vocab_items (
            id,
            user_id,
            word,
            translation,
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
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'synced')
          ON CONFLICT(id) DO UPDATE SET
            word = excluded.word,
            translation = excluded.translation,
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
}
