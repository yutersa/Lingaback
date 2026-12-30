import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'schema.drift'})
final class AppDatabase(super.executor) extends _$AppDatabase {
  factory production() => AppDatabase(driftDatabase(name: 'yazykoved_local'));

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await customStatement(
          "ALTER TABLE local_user_profile ADD COLUMN preferred_session_mode TEXT NOT NULL DEFAULT 'micro_lesson' CHECK (preferred_session_mode IN ('micro_lesson', 'auto', 'long_reading'));",
        );
        await customStatement(
          'ALTER TABLE local_user_profile ADD COLUMN active_placement_session_id TEXT;',
        );
        await customStatement(
          "ALTER TABLE cached_exercises ADD COLUMN options_json TEXT NOT NULL DEFAULT '[]';",
        );
        await customStatement(
          'ALTER TABLE cached_exercises ADD COLUMN matching_pairs_json TEXT;',
        );
        await customStatement(
          'ALTER TABLE cached_exercises ADD COLUMN audio_text TEXT;',
        );
        await customStatement(
          'ALTER TABLE cached_exercises ADD COLUMN explanation TEXT;',
        );
        await customStatement(
          "ALTER TABLE cached_exercises ADD COLUMN selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple'));",
        );
        await customStatement(
          "ALTER TABLE local_lesson_session_items ADD COLUMN options_json TEXT NOT NULL DEFAULT '[]';",
        );
        await customStatement(
          'ALTER TABLE local_lesson_session_items ADD COLUMN matching_pairs_json TEXT;',
        );
        await customStatement(
          'ALTER TABLE local_lesson_session_items ADD COLUMN audio_text TEXT;',
        );
        await customStatement(
          'ALTER TABLE local_lesson_session_items ADD COLUMN explanation TEXT;',
        );
        await customStatement(
          "ALTER TABLE local_lesson_session_items ADD COLUMN selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple'));",
        );
        await customStatement('''
          CREATE TABLE offline_mutation_outbox_v2 (
            outbox_id INTEGER PRIMARY KEY AUTOINCREMENT,
            idempotency_key TEXT NOT NULL UNIQUE,
            operation_type TEXT NOT NULL CHECK (operation_type IN ('vocab_create', 'vocab_review', 'grammar_mastery_update', 'crdt_sync', 'shop_heart_refill', 'shop_streak_freeze', 'account_delete', 'profile_update', 'quest_claim')),
            http_method TEXT NOT NULL CHECK (http_method IN ('POST', 'PUT', 'PATCH', 'DELETE')),
            endpoint_path TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            created_at_ms INTEGER NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0 CHECK (retry_count >= 0),
            max_retries INTEGER NOT NULL DEFAULT 8 CHECK (max_retries > 0),
            next_retry_at_ms INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_flight', 'failed_permanent')),
            last_error_code TEXT
          );
        ''');
        await customStatement('''
          INSERT INTO offline_mutation_outbox_v2 (
            outbox_id, idempotency_key, operation_type, http_method, endpoint_path,
            payload_json, created_at_ms, retry_count, max_retries, next_retry_at_ms,
            status, last_error_code
          )
          SELECT
            outbox_id, idempotency_key, operation_type, http_method, endpoint_path,
            payload_json, created_at_ms, retry_count, max_retries, next_retry_at_ms,
            status, last_error_code
          FROM offline_mutation_outbox;
        ''');
        await customStatement('DROP TABLE offline_mutation_outbox;');
        await customStatement(
          'ALTER TABLE offline_mutation_outbox_v2 RENAME TO offline_mutation_outbox;',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_outbox_pending_schedule ON offline_mutation_outbox (status, next_retry_at_ms, outbox_id);',
        );
        await customStatement('''
          CREATE TABLE cached_league_snapshot_v2 (
            league_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            display_name TEXT NOT NULL,
            tier TEXT NOT NULL CHECK (tier IN ('bronze', 'silver', 'gold', 'sapphire', 'ruby', 'emerald', 'amethyst', 'pearl', 'obsidian', 'diamond')),
            weekly_xp INTEGER NOT NULL DEFAULT 0 CHECK (weekly_xp >= 0),
            rank INTEGER NOT NULL CHECK (rank BETWEEN 1 AND 30),
            zone TEXT NOT NULL CHECK (zone IN ('promotion', 'safe', 'relegation')),
            promotion_xp_threshold INTEGER NOT NULL CHECK (promotion_xp_threshold >= 0),
            relegation_xp_threshold INTEGER NOT NULL CHECK (relegation_xp_threshold >= 0),
            cycle_ends_at_ms INTEGER NOT NULL,
            last_activity_at_ms INTEGER,
            fetched_at_ms INTEGER NOT NULL,
            PRIMARY KEY (league_id, user_id)
          );
        ''');
        await customStatement('''
          INSERT INTO cached_league_snapshot_v2 (
            league_id, user_id, display_name, tier, weekly_xp, rank, zone,
            promotion_xp_threshold, relegation_xp_threshold, cycle_ends_at_ms,
            last_activity_at_ms, fetched_at_ms
          )
          SELECT
            league_id, user_id, display_name, tier, weekly_xp, rank, zone,
            promotion_xp_threshold, relegation_xp_threshold, cycle_ends_at_ms,
            last_activity_at_ms, fetched_at_ms
          FROM cached_league_snapshot;
        ''');
        await customStatement('DROP TABLE cached_league_snapshot;');
        await customStatement(
          'ALTER TABLE cached_league_snapshot_v2 RENAME TO cached_league_snapshot;',
        );
        await customStatement('''
          CREATE TABLE IF NOT EXISTS cached_presets (
            id TEXT PRIMARY KEY,
            title_ru TEXT NOT NULL,
            title_en TEXT NOT NULL,
            session_mode TEXT NOT NULL CHECK (session_mode IN ('micro_lesson', 'interest_preset', 'long_reading')),
            min_cefr_level TEXT NOT NULL CHECK (min_cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
            recommended_for_levels_json TEXT NOT NULL DEFAULT '[]',
            interest_codes_json TEXT NOT NULL DEFAULT '[]',
            target_duration_minutes INTEGER NOT NULL CHECK (target_duration_minutes > 0),
            selection_config_json TEXT NOT NULL DEFAULT '{}',
            updated_at_ms INTEGER NOT NULL
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS cached_reading_passages (
            id TEXT PRIMARY KEY,
            source_test_id TEXT NOT NULL,
            passage_number INTEGER NOT NULL CHECK (passage_number > 0),
            title TEXT NOT NULL,
            subtitle TEXT NOT NULL DEFAULT '',
            body_text TEXT NOT NULL,
            paragraphs_json TEXT NOT NULL DEFAULT '[]',
            word_count INTEGER NOT NULL CHECK (word_count > 0),
            estimated_minutes INTEGER NOT NULL CHECK (estimated_minutes > 0),
            primary_interest TEXT NOT NULL,
            interest_codes_json TEXT NOT NULL DEFAULT '[]',
            subtopics_json TEXT NOT NULL DEFAULT '[]',
            cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
            difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000),
            updated_at_ms INTEGER NOT NULL
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS cached_reading_groups (
            id TEXT PRIMARY KEY,
            passage_id TEXT NOT NULL REFERENCES cached_reading_passages(id) ON DELETE CASCADE,
            sort_order INTEGER NOT NULL CHECK (sort_order >= 0),
            question_type TEXT NOT NULL,
            selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
            instruction TEXT NOT NULL,
            context_title TEXT,
            context_text TEXT,
            has_word_bank INTEGER NOT NULL DEFAULT 0 CHECK (has_word_bank IN (0, 1)),
            requires_media INTEGER NOT NULL DEFAULT 0 CHECK (requires_media IN (0, 1)),
            media_status TEXT NOT NULL DEFAULT 'not_required' CHECK (media_status IN ('not_required', 'missing_image_text_only', 'ready')),
            options_json TEXT NOT NULL DEFAULT '[]'
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS cached_reading_questions (
            id TEXT PRIMARY KEY,
            group_id TEXT NOT NULL REFERENCES cached_reading_groups(id) ON DELETE CASCADE,
            question_number INTEGER NOT NULL CHECK (question_number > 0),
            prompt_text TEXT NOT NULL,
            options_json TEXT,
            cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
            difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cached_reading_groups_passage ON cached_reading_groups (passage_id, sort_order);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cached_reading_questions_group ON cached_reading_questions (group_id, question_number);',
        );
      }
      if (from < 3) {
        await customStatement(
          "ALTER TABLE cached_reading_passages ADD COLUMN local_status TEXT NOT NULL DEFAULT 'not_started' CHECK (local_status IN ('not_started', 'in_progress', 'completed'));",
        );
        await customStatement(
          'ALTER TABLE cached_reading_passages ADD COLUMN local_session_id TEXT;',
        );
        await customStatement(
          "ALTER TABLE cached_reading_passages ADD COLUMN local_answers_json TEXT NOT NULL DEFAULT '{}';",
        );
        await customStatement(
          'ALTER TABLE cached_reading_passages ADD COLUMN local_elapsed_seconds INTEGER NOT NULL DEFAULT 0 CHECK (local_elapsed_seconds >= 0);',
        );
        await customStatement(
          'ALTER TABLE cached_reading_passages ADD COLUMN local_last_accuracy_ratio REAL CHECK (local_last_accuracy_ratio IS NULL OR local_last_accuracy_ratio BETWEEN 0.0 AND 1.0);',
        );
        await customStatement(
          'ALTER TABLE cached_reading_passages ADD COLUMN local_completed_at_ms INTEGER;',
        );
      }
      if (from < 4) {
        await customStatement(
          'ALTER TABLE local_vocab_items ADD COLUMN context_sentence TEXT;',
        );
        await customStatement(
          "ALTER TABLE cached_exercises ADD COLUMN correct_answer TEXT NOT NULL DEFAULT '';",
        );
        await customStatement(
          "ALTER TABLE cached_exercises ADD COLUMN acceptable_answers_json TEXT NOT NULL DEFAULT '[]';",
        );
        await customStatement(
          "ALTER TABLE local_lesson_session_items ADD COLUMN correct_answer TEXT NOT NULL DEFAULT '';",
        );
        await customStatement(
          "ALTER TABLE local_lesson_session_items ADD COLUMN acceptable_answers_json TEXT NOT NULL DEFAULT '[]';",
        );
        await customStatement(
          "ALTER TABLE cached_reading_questions ADD COLUMN answer_key_json TEXT NOT NULL DEFAULT '[]';",
        );
        await customStatement(
          'ALTER TABLE cached_reading_questions ADD COLUMN explanation TEXT;',
        );
      }
      if (from < 5) {
        await customStatement('''
          DELETE FROM local_vocab_items
          WHERE EXISTS (
            SELECT 1
            FROM local_vocab_items AS newer
            WHERE newer.user_id = local_vocab_items.user_id
              AND LOWER(newer.word) = LOWER(local_vocab_items.word)
              AND (
                newer.updated_at_ms > local_vocab_items.updated_at_ms
                OR (
                  newer.updated_at_ms = local_vocab_items.updated_at_ms
                  AND newer.rowid > local_vocab_items.rowid
                )
              )
          );
        ''');
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_local_vocab_user_lower_word ON local_vocab_items (user_id, LOWER(word));',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_local_vocab_sync_status ON local_vocab_items (user_id, sync_status);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_local_lessons_user_started ON local_lesson_sessions (user_id, started_at_ms DESC);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cached_quests_user_expires ON cached_quests (user_id, expires_at_ms);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cached_reading_passages_level ON cached_reading_passages (cefr_level, primary_interest);',
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
      await customStatement('PRAGMA journal_mode = WAL;');
      await customStatement('PRAGMA synchronous = NORMAL;');
      await customStatement('PRAGMA busy_timeout = 5000;');
      await customStatement('PRAGMA temp_store = MEMORY;');
      await customStatement('PRAGMA cache_size = -8000;');
    },
  );
}
