import 'package:flutter/services.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';

final class const LocalWipeService({
  required final AppDatabase db,
  required final TokenStore tokenStore,
  final Future<void> Function()? onHaltWorkers,
  final Future<void> Function()? onClearAuxStores,
}) {
  static const List<String> _deleteOrder = [
    'cached_reading_questions',
    'cached_reading_groups',
    'cached_reading_passages',
    'cached_presets',
    'local_lesson_session_items',
    'local_lesson_sessions',
    'cached_exercises',
    'cached_knowledge_prerequisites',
    'local_knowledge_mastery',
    'cached_knowledge_nodes',
    'local_vocab_items',
    'cached_quests',
    'cached_league_snapshot',
    'local_crdt_counters',
    'offline_mutation_outbox',
    'local_user_profile',
  ];

  Future<void> wipeAll({bool clearDeviceFingerprint = false}) async {
    await onHaltWorkers?.call();
    await _clearTokensSafely(clearDeviceFingerprint: clearDeviceFingerprint);
    await _clearAuxStoresSafely();
    await wipeDatabaseOnly();
  }

  Future<void> wipeDatabaseOnly() async {
    await db.transaction(() async {
      for (final table in _deleteOrder) {
        await db.customStatement('DELETE FROM $table;');
      }
    });
    try {
      await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
    } on Object {
      return;
    }
    try {
      await db.customStatement('PRAGMA optimize;');
    } on Object {
      return;
    }
  }

  Future<void> _clearAuxStoresSafely() async {
    try {
      await onClearAuxStores?.call();
    } on Object {
      return;
    }
  }

  Future<void> _clearTokensSafely({
    required bool clearDeviceFingerprint,
  }) async {
    try {
      await tokenStore.clearTokens(
        clearDeviceFingerprint: clearDeviceFingerprint,
      );
    } on PlatformException {
      return;
    }
  }
}
