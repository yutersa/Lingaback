import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class VocabLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<({String userId, SrsEngineMode srsMode})?> readUserSrsContext() async {
    final rows = await _db.customSelect('''
      SELECT user_id, preferred_srs_mode
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    final userId = row.read<String>('user_id');
    final rawMode = row.read<String>('preferred_srs_mode');
    return (
      userId: userId,
      srsMode: srsModeFromWire(rawMode) ?? SrsEngineMode.fsrs6,
    );
  }

  Future<bool> hasWord(String userId, String word) async {
    final normalized = word.trim().toLowerCase();
    final rows = await _db
        .customSelect(
          '''
      SELECT 1
      FROM local_vocab_items
      WHERE user_id = ? AND LOWER(TRIM(word)) = ?
      LIMIT 1;
      ''',
          variables: [
            Variable.withString(userId),
            Variable.withString(normalized),
          ],
        )
        .get();
    return rows.isNotEmpty;
  }

  Future<bool> isItemPending(String userId, String id) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT 1
      FROM local_vocab_items
      WHERE user_id = ? AND id = ? AND sync_status = 'pending'
      LIMIT 1;
      ''',
          variables: [Variable.withString(userId), Variable.withString(id)],
        )
        .get();
    return rows.isNotEmpty;
  }

  Future<List<VocabItemDomainModel>> readAllItems(String userId) async {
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
        next_review_at_ms
      FROM local_vocab_items
      WHERE user_id = ?
      ORDER BY next_review_at_ms ASC, word ASC;
      ''',
          variables: [Variable.withString(userId)],
        )
        .get();
    return [for (final row in rows) _mapRow(row)];
  }

  Future<List<VocabItemDomainModel>> readPendingItems(String userId) async {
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
        next_review_at_ms
      FROM local_vocab_items
      WHERE user_id = ? AND sync_status = 'pending'
      ORDER BY updated_at_ms ASC;
      ''',
          variables: [Variable.withString(userId)],
        )
        .get();
    return [for (final row in rows) _mapRow(row)];
  }

  Future<void> applyReviewRewards({
    required String userId,
    required int xpAwarded,
    int? hearts,
  }) async {
    if (xpAwarded <= 0 && hearts == null) {
      return;
    }
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      if (xpAwarded > 0 && hearts != null) {
        await _db.customStatement(
          '''
          UPDATE local_user_profile
          SET
            total_xp = total_xp + ?,
            daily_xp_earned = daily_xp_earned + ?,
            hearts = ?,
            updated_at_ms = ?
          WHERE user_id = ?;
          ''',
          [xpAwarded, xpAwarded, hearts.clamp(0, 5), nowMs, userId],
        );
      } else if (xpAwarded > 0) {
        await _db.customStatement(
          '''
          UPDATE local_user_profile
          SET
            total_xp = total_xp + ?,
            daily_xp_earned = daily_xp_earned + ?,
            updated_at_ms = ?
          WHERE user_id = ?;
          ''',
          [xpAwarded, xpAwarded, nowMs, userId],
        );
      } else if (hearts != null) {
        await _db.customStatement(
          '''
          UPDATE local_user_profile
          SET
            hearts = ?,
            updated_at_ms = ?
          WHERE user_id = ?;
          ''',
          [hearts.clamp(0, 5), nowMs, userId],
        );
      }
    });
  }

  Future<void> upsertItem(
    VocabItemDomainModel item, {
    required String syncStatus,
    required int updatedAtMs,
  }) async {
    await _db.transaction(() async {
      await _db.customStatement(
        'DELETE FROM local_vocab_items WHERE user_id = ? AND LOWER(TRIM(word)) = LOWER(TRIM(?)) AND id <> ?;',
        [item.userId, item.word, item.id],
      );
      await _insertOrUpdateRow(
        item,
        syncStatus: syncStatus,
        updatedAtMs: updatedAtMs,
      );
    });
  }

  Future<List<VocabItemDomainModel>> mergeAndSaveServerItems({
    required String userId,
    required List<VocabItemDomainModel> serverItems,
  }) async {
    final nowMs = _nowMsProvider();
    final pendingItems = await readPendingItems(userId);
    final serverByWord = <String, VocabItemDomainModel>{
      for (final item in serverItems) item.word.trim().toLowerCase(): item,
    };

    final alignedPending = <VocabItemDomainModel>[
      for (final local in pendingItems)
        switch (serverByWord[local.word.trim().toLowerCase()]) {
          final serverMatch? => local.copyWith(id: serverMatch.id),
          null => local,
        },
    ];
    final pendingIds = <String>{for (final item in alignedPending) item.id};

    final merged = const CrdtStateMerger().mergeVocabItems(
      localItems: alignedPending,
      remoteItems: serverItems,
    );

    final pendingById = <String, VocabItemDomainModel>{
      for (final item in alignedPending) item.id: item,
    };

    final normalizedMerged = <VocabItemDomainModel>[
      for (final item in merged)
        if (item.contextSentence == null &&
            pendingById[item.id]?.contextSentence != null)
          item.copyWith(contextSentence: pendingById[item.id]?.contextSentence)
        else
          item,
    ];

    await _db.transaction(() async {
      await _db.customStatement(
        'DELETE FROM local_vocab_items WHERE user_id = ?;',
        [userId],
      );

      for (final item in normalizedMerged) {
        final localPending = pendingById[item.id];
        final isStillPending =
            pendingIds.contains(item.id) &&
            localPending != null &&
            localPending.lastReviewedAtUtc == item.lastReviewedAtUtc &&
            localPending.repetition == item.repetition;
        await _insertOrUpdateRow(
          item,
          syncStatus: isStillPending ? 'pending' : 'synced',
          updatedAtMs: nowMs,
        );
      }
    });

    final sorted = List<VocabItemDomainModel>.of(normalizedMerged)
      ..sort((a, b) {
        final aNext = a.nextReviewDateUtc;
        final bNext = b.nextReviewDateUtc;
        if (aNext != null && bNext != null) {
          final cmp = aNext.compareTo(bNext);
          if (cmp != 0) {
            return cmp;
          }
        }
        return a.word.compareTo(b.word);
      });
    return List<VocabItemDomainModel>.unmodifiable(sorted);
  }

  Future<void> _insertOrUpdateRow(
    VocabItemDomainModel item, {
    required String syncStatus,
    required int updatedAtMs,
  }) async {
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
                DateTime.fromMillisecondsSinceEpoch(updatedAtMs, isUtc: true))
            .toUtc()
            .millisecondsSinceEpoch;
    final trimmedContext = item.contextSentence?.trim();
    final contextSentence = trimmedContext != null && trimmedContext.isNotEmpty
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
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        word = excluded.word,
        translation = excluded.translation,
        context_sentence = COALESCE(excluded.context_sentence, local_vocab_items.context_sentence),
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
        sync_status = excluded.sync_status;
      ''',
      [
        item.id,
        item.userId,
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
        updatedAtMs,
        syncStatus,
      ],
    );
  }

  static VocabItemDomainModel _mapRow(QueryRow row) {
    final stability = row.read<double>('stability');
    final difficulty = row.read<double>('difficulty_fsrs');
    final ef = row.read<double>('easiness_factor');
    final lastReviewedMs = row.readNullable<int>('last_reviewed_at_ms');
    final nextReviewMs = row.read<int>('next_review_at_ms');
    final rawContext = row.readNullable<String>('context_sentence')?.trim();

    return VocabItemDomainModel(
      id: row.read<String>('id'),
      userId: row.read<String>('user_id'),
      word: row.read<String>('word'),
      translation: row.read<String>('translation'),
      contextSentence: rawContext != null && rawContext.isNotEmpty
          ? rawContext
          : null,
      repetition: math.max(0, row.read<int>('repetition')),
      interval: math.max(0, row.read<int>('interval_days')),
      easinessFactor: ef.isFinite ? math.max(1.3, ef) : 2.5,
      nextReviewDateUtc: DateTime.fromMillisecondsSinceEpoch(
        nextReviewMs,
        isUtc: true,
      ),
      lapseCount: math.max(0, row.read<int>('lapse_count')),
      stability: stability.isFinite && stability > 0.0 ? stability : 0.4,
      difficultyFsrs: difficulty.isFinite ? difficulty.clamp(1.0, 10.0) : 5.0,
      consecutiveFailures: math.max(0, row.read<int>('consecutive_failures')),
      isLeech: row.read<int>('is_leech') == 1,
      lastReviewedAtUtc: lastReviewedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastReviewedMs, isUtc: true),
    );
  }
}
