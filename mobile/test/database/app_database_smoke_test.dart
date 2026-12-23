import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';

import 'sqlite_test_bootstrap.dart';

void main() {
  const expectedTables = <String>{
    'local_user_profile',
    'local_vocab_items',
    'cached_knowledge_nodes',
    'cached_knowledge_prerequisites',
    'local_knowledge_mastery',
    'cached_exercises',
    'local_lesson_sessions',
    'local_lesson_session_items',
    'cached_quests',
    'cached_league_snapshot',
    'local_crdt_counters',
    'offline_mutation_outbox',
    'cached_presets',
    'cached_reading_passages',
    'cached_reading_groups',
    'cached_reading_questions',
  };

  late AppDatabase database;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'opens in-memory database with foreign keys and all 16 tables',
    () async {
      final fkRow = await database
          .customSelect('PRAGMA foreign_keys;')
          .getSingle();
      expect(fkRow.read<int>('foreign_keys'), 1);

      final tableRows = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%';",
          )
          .get();
      final actualTables = {
        for (final row in tableRows) row.read<String>('name'),
      };
      expect(actualTables, containsAll(expectedTables));
      expect(actualTables.length, expectedTables.length);
    },
  );
}
