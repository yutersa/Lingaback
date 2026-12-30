import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/push/push_notification_service.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

import 'sqlite_test_bootstrap.dart';

const List<String> _v3SchemaStatements = <String>[
  '''
  CREATE TABLE local_user_profile (
    user_id TEXT PRIMARY KEY,
    email TEXT NOT NULL,
    display_name TEXT NOT NULL,
    native_language TEXT NOT NULL DEFAULT 'ru',
    target_language TEXT NOT NULL DEFAULT 'en',
    current_level TEXT NOT NULL DEFAULT 'A1' CHECK (current_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    elo_rating INTEGER NOT NULL DEFAULT 1000 CHECK (elo_rating BETWEEN 100 AND 3000),
    calibration_exercises_completed INTEGER NOT NULL DEFAULT 0 CHECK (calibration_exercises_completed >= 0),
    hearts INTEGER NOT NULL DEFAULT 5 CHECK (hearts BETWEEN 0 AND 5),
    last_heart_regen_at_ms INTEGER NOT NULL,
    gems INTEGER NOT NULL DEFAULT 0 CHECK (gems >= 0),
    total_xp INTEGER NOT NULL DEFAULT 0 CHECK (total_xp >= 0),
    daily_xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (daily_xp_earned >= 0),
    daily_goal_xp INTEGER NOT NULL DEFAULT 50 CHECK (daily_goal_xp > 0),
    current_streak INTEGER NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
    longest_streak INTEGER NOT NULL DEFAULT 0 CHECK (longest_streak >= 0),
    last_activity_date TEXT,
    streak_freezes INTEGER NOT NULL DEFAULT 0 CHECK (streak_freezes BETWEEN 0 AND 2),
    subscription_tier TEXT NOT NULL DEFAULT 'free' CHECK (subscription_tier IN ('free', 'basic', 'premium')),
    preferred_srs_mode TEXT NOT NULL DEFAULT 'fsrs6' CHECK (preferred_srs_mode IN ('fsrs6', 'sm2')),
    preferred_session_mode TEXT NOT NULL DEFAULT 'micro_lesson' CHECK (preferred_session_mode IN ('micro_lesson', 'auto', 'long_reading')),
    active_placement_session_id TEXT,
    interests_json TEXT NOT NULL DEFAULT '[]',
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE local_vocab_items (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    word TEXT NOT NULL,
    translation TEXT NOT NULL,
    stability REAL NOT NULL DEFAULT 0.4 CHECK (stability > 0.0),
    difficulty_fsrs REAL NOT NULL DEFAULT 5.0 CHECK (difficulty_fsrs BETWEEN 1.0 AND 10.0),
    easiness_factor REAL NOT NULL DEFAULT 2.5 CHECK (easiness_factor >= 1.3),
    interval_days INTEGER NOT NULL DEFAULT 0 CHECK (interval_days >= 0),
    repetition INTEGER NOT NULL DEFAULT 0 CHECK (repetition >= 0),
    lapse_count INTEGER NOT NULL DEFAULT 0 CHECK (lapse_count >= 0),
    consecutive_failures INTEGER NOT NULL DEFAULT 0 CHECK (consecutive_failures >= 0),
    is_leech INTEGER NOT NULL DEFAULT 0 CHECK (is_leech IN (0, 1)),
    last_reviewed_at_ms INTEGER,
    next_review_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    sync_status TEXT NOT NULL DEFAULT 'synced' CHECK (sync_status IN ('pending', 'synced', 'failed')),
    UNIQUE (user_id, word)
  );
  ''',
  '''
  CREATE TABLE cached_knowledge_nodes (
    id TEXT PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL,
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE cached_knowledge_prerequisites (
    node_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    prerequisite_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    PRIMARY KEY (node_id, prerequisite_id),
    CHECK (node_id <> prerequisite_id)
  );
  ''',
  '''
  CREATE TABLE local_knowledge_mastery (
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    node_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    mastery REAL NOT NULL DEFAULT 0.0 CHECK (mastery BETWEEN 0.0 AND 1.0),
    updated_at_ms INTEGER NOT NULL,
    sync_status TEXT NOT NULL DEFAULT 'synced' CHECK (sync_status IN ('pending', 'synced', 'failed')),
    PRIMARY KEY (user_id, node_id)
  );
  ''',
  '''
  CREATE TABLE cached_exercises (
    id TEXT PRIMARY KEY,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN ('matching_pairs', 'multiple_choice', 'word_order', 'fill_blank', 'listening', 'translation', 'speaking')),
    topic TEXT NOT NULL,
    question TEXT NOT NULL,
    distractors_json TEXT NOT NULL DEFAULT '[]',
    options_json TEXT NOT NULL DEFAULT '[]',
    matching_pairs_json TEXT,
    audio_text TEXT,
    explanation TEXT,
    selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000),
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE local_lesson_sessions (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    state TEXT NOT NULL CHECK (state IN ('loading', 'in_progress', 'feedback_good', 'feedback_bad', 'game_over', 'completed')),
    current_index INTEGER NOT NULL DEFAULT 0 CHECK (current_index BETWEEN 0 AND 7),
    remaining_hearts INTEGER NOT NULL DEFAULT 5 CHECK (remaining_hearts BETWEEN 0 AND 5),
    combo_streak INTEGER NOT NULL DEFAULT 0 CHECK (combo_streak >= 0),
    correct_count INTEGER NOT NULL DEFAULT 0 CHECK (correct_count >= 0),
    has_used_silence_forgiveness INTEGER NOT NULL DEFAULT 0 CHECK (has_used_silence_forgiveness IN (0, 1)),
    freeze_expires_at_ms INTEGER,
    accuracy_ratio REAL NOT NULL DEFAULT 0.0 CHECK (accuracy_ratio BETWEEN 0.0 AND 1.0),
    xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (xp_earned >= 0),
    hearts_lost INTEGER NOT NULL DEFAULT 0 CHECK (hearts_lost >= 0),
    started_at_ms INTEGER NOT NULL,
    completed_at_ms INTEGER,
    sync_status TEXT NOT NULL DEFAULT 'synced' CHECK (sync_status IN ('pending', 'synced', 'failed'))
  );
  ''',
  '''
  CREATE TABLE local_lesson_session_items (
    lesson_id TEXT NOT NULL REFERENCES local_lesson_sessions(id) ON DELETE CASCADE,
    slot_index INTEGER NOT NULL CHECK (slot_index BETWEEN 0 AND 6),
    exercise_id TEXT NOT NULL REFERENCES cached_exercises(id) ON DELETE RESTRICT,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN ('matching_pairs', 'multiple_choice', 'word_order', 'fill_blank', 'listening', 'translation', 'speaking')),
    topic TEXT NOT NULL,
    question TEXT NOT NULL,
    distractors_json TEXT NOT NULL DEFAULT '[]',
    options_json TEXT NOT NULL DEFAULT '[]',
    matching_pairs_json TEXT,
    audio_text TEXT,
    explanation TEXT,
    selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000),
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    PRIMARY KEY (lesson_id, slot_index)
  );
  ''',
  '''
  CREATE TABLE cached_quests (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    action_type TEXT NOT NULL CHECK (action_type IN ('earn_xp', 'complete_lessons', 'perfect_answers', 'speak_words')),
    target_amount INTEGER NOT NULL CHECK (target_amount > 0),
    current_amount INTEGER NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
    reward_gems INTEGER NOT NULL CHECK (reward_gems >= 0),
    is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
    reward_claimed INTEGER NOT NULL DEFAULT 0 CHECK (reward_claimed IN (0, 1)),
    expires_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE cached_league_snapshot (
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
  ''',
  '''
  CREATE TABLE local_crdt_counters (
    device_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    xp_delta_pending INTEGER NOT NULL DEFAULT 0 CHECK (xp_delta_pending >= 0),
    gems_delta_pending INTEGER NOT NULL DEFAULT 0 CHECK (gems_delta_pending >= 0),
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE offline_mutation_outbox (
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
  ''',
  '''
  CREATE TABLE cached_presets (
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
  ''',
  '''
  CREATE TABLE cached_reading_passages (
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
    updated_at_ms INTEGER NOT NULL,
    local_status TEXT NOT NULL DEFAULT 'not_started' CHECK (local_status IN ('not_started', 'in_progress', 'completed')),
    local_session_id TEXT,
    local_answers_json TEXT NOT NULL DEFAULT '{}',
    local_elapsed_seconds INTEGER NOT NULL DEFAULT 0 CHECK (local_elapsed_seconds >= 0),
    local_last_accuracy_ratio REAL CHECK (local_last_accuracy_ratio IS NULL OR local_last_accuracy_ratio BETWEEN 0.0 AND 1.0),
    local_completed_at_ms INTEGER
  );
  ''',
  '''
  CREATE TABLE cached_reading_groups (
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
  ''',
  '''
  CREATE TABLE cached_reading_questions (
    id TEXT PRIMARY KEY,
    group_id TEXT NOT NULL REFERENCES cached_reading_groups(id) ON DELETE CASCADE,
    question_number INTEGER NOT NULL CHECK (question_number > 0),
    prompt_text TEXT NOT NULL,
    options_json TEXT,
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
  );
  ''',
];

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('AppDatabase v3 -> v4 migration', () {
    test('upgrades v3 database to v4, preserves existing rows with defaults, enforces FKs, and reads/writes all 7 new columns', () async {
      const nowMs = 1735000000000;
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('PRAGMA foreign_keys = ON;');
            for (final statement in _v3SchemaStatements) {
              rawDb.execute(statement);
            }
            rawDb
              ..execute(
                'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
                ['u-1', 'reader@example.com', 'Анна', nowMs, nowMs],
              )
              ..execute(
                'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
                ['v-legacy', 'u-1', 'resilient', 'устойчивый', nowMs, nowMs],
              )
              ..execute(
                'INSERT INTO cached_exercises (id, exercise_type, topic, question, difficulty_elo, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
                [
                  'ex-legacy',
                  'fill_blank',
                  'present_simple',
                  'She ___ to work every day.',
                  1050,
                  'A2',
                  nowMs,
                ],
              )
              ..execute(
                'INSERT INTO local_lesson_sessions (id, user_id, state, started_at_ms) VALUES (?, ?, ?, ?);',
                ['les-legacy', 'u-1', 'in_progress', nowMs],
              )
              ..execute(
                'INSERT INTO local_lesson_session_items (lesson_id, slot_index, exercise_id, exercise_type, topic, question, difficulty_elo, cefr_level) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
                [
                  'les-legacy',
                  0,
                  'ex-legacy',
                  'fill_blank',
                  'present_simple',
                  'She ___ to work every day.',
                  1050,
                  'A2',
                ],
              )
              ..execute(
                'INSERT INTO cached_reading_passages (id, source_test_id, passage_number, title, body_text, word_count, estimated_minutes, primary_interest, cefr_level, difficulty_elo, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
                [
                  'p-1',
                  'src-1',
                  1,
                  'Solar Grids',
                  'Solar grids balance urban electricity demand.',
                  6,
                  2,
                  'science',
                  'B2',
                  1400,
                  nowMs,
                ],
              )
              ..execute(
                'INSERT INTO cached_reading_groups (id, passage_id, sort_order, question_type, instruction) VALUES (?, ?, ?, ?, ?);',
                ['g-1', 'p-1', 0, 'true_false_not_given', 'Decide if true.'],
              )
              ..execute(
                'INSERT INTO cached_reading_questions (id, group_id, question_number, prompt_text, cefr_level, difficulty_elo) VALUES (?, ?, ?, ?, ?, ?);',
                [
                  'q-legacy',
                  'g-1',
                  1,
                  'Solar grids balance demand.',
                  'B2',
                  1400,
                ],
              )
              ..execute('PRAGMA user_version = 3;');
          },
        ),
      );
      addTearDown(db.close);

      final versionRow = await db
          .customSelect('PRAGMA user_version;')
          .getSingle();
      expect(versionRow.read<int>('user_version'), 5);

      final fkRow = await db.customSelect('PRAGMA foreign_keys;').getSingle();
      expect(fkRow.read<int>('foreign_keys'), 1);

      final legacyVocab = await db
          .customSelect(
            'SELECT word, context_sentence FROM local_vocab_items WHERE id = ?;',
            variables: [Variable.withString('v-legacy')],
          )
          .getSingle();
      expect(legacyVocab.read<String>('word'), 'resilient');
      expect(legacyVocab.readNullable<String>('context_sentence'), isNull);

      final legacyExercise = await db
          .customSelect(
            'SELECT correct_answer, acceptable_answers_json FROM cached_exercises WHERE id = ?;',
            variables: [Variable.withString('ex-legacy')],
          )
          .getSingle();
      expect(legacyExercise.read<String>('correct_answer'), '');
      expect(legacyExercise.read<String>('acceptable_answers_json'), '[]');

      final legacyItem = await db
          .customSelect(
            'SELECT correct_answer, acceptable_answers_json FROM local_lesson_session_items WHERE lesson_id = ? AND slot_index = 0;',
            variables: [Variable.withString('les-legacy')],
          )
          .getSingle();
      expect(legacyItem.read<String>('correct_answer'), '');
      expect(legacyItem.read<String>('acceptable_answers_json'), '[]');

      final legacyQuestion = await db
          .customSelect(
            'SELECT answer_key_json, explanation FROM cached_reading_questions WHERE id = ?;',
            variables: [Variable.withString('q-legacy')],
          )
          .getSingle();
      expect(legacyQuestion.read<String>('answer_key_json'), '[]');
      expect(legacyQuestion.readNullable<String>('explanation'), isNull);

      await db.customStatement(
        'INSERT INTO local_vocab_items (id, user_id, word, translation, context_sentence, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
        [
          'v-new',
          'u-1',
          'grid',
          'сеть',
          'Solar grids balance urban electricity demand.',
          nowMs,
          nowMs,
        ],
      );
      final newVocab = await db
          .customSelect(
            'SELECT context_sentence FROM local_vocab_items WHERE id = ?;',
            variables: [Variable.withString('v-new')],
          )
          .getSingle();
      expect(
        newVocab.readNullable<String>('context_sentence'),
        'Solar grids balance urban electricity demand.',
      );

      await db.customStatement(
        'INSERT INTO cached_exercises (id, exercise_type, topic, question, correct_answer, acceptable_answers_json, difficulty_elo, cefr_level, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
        [
          'ex-new',
          'translation',
          'travel',
          'Translate: вокзал',
          'train station',
          '["train station","railway station"]',
          1100,
          'A2',
          nowMs,
        ],
      );
      final newEx = await db
          .customSelect(
            'SELECT correct_answer, acceptable_answers_json FROM cached_exercises WHERE id = ?;',
            variables: [Variable.withString('ex-new')],
          )
          .getSingle();
      expect(newEx.read<String>('correct_answer'), 'train station');
      expect(
        newEx.read<String>('acceptable_answers_json'),
        '["train station","railway station"]',
      );

      await db.customStatement(
        'INSERT INTO local_lesson_session_items (lesson_id, slot_index, exercise_id, exercise_type, topic, question, correct_answer, acceptable_answers_json, difficulty_elo, cefr_level) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        [
          'les-legacy',
          1,
          'ex-new',
          'translation',
          'travel',
          'Translate: вокзал',
          'train station',
          '["train station","railway station"]',
          1100,
          'A2',
        ],
      );
      final newItem = await db
          .customSelect(
            'SELECT correct_answer, acceptable_answers_json FROM local_lesson_session_items WHERE lesson_id = ? AND slot_index = 1;',
            variables: [Variable.withString('les-legacy')],
          )
          .getSingle();
      expect(newItem.read<String>('correct_answer'), 'train station');
      expect(
        newItem.read<String>('acceptable_answers_json'),
        '["train station","railway station"]',
      );

      await db.customStatement(
        'INSERT INTO cached_reading_questions (id, group_id, question_number, prompt_text, answer_key_json, explanation, cefr_level, difficulty_elo) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        [
          'q-new',
          'g-1',
          2,
          'What balances urban demand?',
          '["TRUE","T"]',
          'The first sentence states this directly.',
          'B2',
          1400,
        ],
      );
      final newQuestion = await db
          .customSelect(
            'SELECT answer_key_json, explanation FROM cached_reading_questions WHERE id = ?;',
            variables: [Variable.withString('q-new')],
          )
          .getSingle();
      expect(newQuestion.read<String>('answer_key_json'), '["TRUE","T"]');
      expect(
        newQuestion.readNullable<String>('explanation'),
        'The first sentence states this directly.',
      );

      await expectLater(
        db.customStatement(
          'INSERT INTO local_vocab_items (id, user_id, word, translation, context_sentence, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?);',
          ['v-orphan', 'missing-u', 'orphan', 'сирота', 'ctx', nowMs, nowMs],
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        db.customStatement(
          'INSERT INTO cached_reading_questions (id, group_id, question_number, prompt_text, answer_key_json, explanation, cefr_level, difficulty_elo) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
          ['q-orphan', 'missing-g', 1, 'Orphan?', '[]', null, 'B2', 1400],
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('fresh v4 database creates all 7 new columns cleanly', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      Future<Set<String>> columnsOf(String table) async {
        final rows = await db.customSelect('PRAGMA table_info($table);').get();
        return {for (final row in rows) row.read<String>('name')};
      }

      expect(
        await columnsOf('local_vocab_items'),
        contains('context_sentence'),
      );
      expect(
        await columnsOf('cached_exercises'),
        containsAll(<String>['correct_answer', 'acceptable_answers_json']),
      );
      expect(
        await columnsOf('local_lesson_session_items'),
        containsAll(<String>['correct_answer', 'acceptable_answers_json']),
      );
      expect(
        await columnsOf('cached_reading_questions'),
        containsAll(<String>['answer_key_json', 'explanation']),
      );
    });
  });

  group('Phase B & C wire mappers and push helpers', () {
    test(
      'vocabItemFromJson and vocabItemToCrdtJson preserve context_sentence',
      () {
        final decoded = vocabItemFromJson(<String, Object?>{
          'id': 'v-1',
          'user_id': 'u-1',
          'word': 'curious',
          'translation': 'любопытный',
          'context_sentence': '  She is curious about history.  ',
          'stability': 1.2,
          'difficulty_fsrs': 4.5,
          'easiness_factor': 2.5,
          'interval_days': 2,
          'repetition': 1,
          'lapse_count': 0,
          'consecutive_failures': 0,
          'is_leech': false,
          'next_review_at': '2026-06-01T12:00:00Z',
        });
        switch (decoded) {
          case Err(:final failure):
            fail('Unexpected decode error: ${failure.errorCode}');
          case Ok(:final value):
            expect(value.contextSentence, 'She is curious about history.');
            final crdt = vocabItemToCrdtJson(
              value,
              updatedAtUtc: DateTime.utc(2026, 6, 1, 12),
            );
            expect(crdt['context_sentence'], 'She is curious about history.');
        }
      },
    );

    test('VocabReviewWireResponse parses new XP and heart recovery fields with safe defaults', () {
      final baseItem = <String, Object?>{
        'id': 'v-1',
        'user_id': 'u-1',
        'word': 'bridge',
        'translation': 'мост',
        'stability': 2.0,
        'difficulty_fsrs': 5.0,
        'easiness_factor': 2.5,
        'interval_days': 3,
        'repetition': 2,
        'lapse_count': 0,
        'consecutive_failures': 0,
        'is_leech': false,
        'next_review_at': '2026-06-04T12:00:00Z',
      };
      final decoded = VocabReviewWireResponse.fromJson(<String, Object?>{
        'item': baseItem,
        'algorithm': 'fsrs6',
        'retrievability': 0.91,
        'scheduled_interval_days': 3,
        'xp_awarded': 5,
        'heart_restored': true,
        'hearts': 1,
        'practice_reviews_today': 3,
        'practice_heart_target': 3,
      });
      switch (decoded) {
        case Err(:final failure):
          fail('Unexpected decode error: ${failure.errorCode}');
        case Ok(:final value):
          expect(value.xpAwarded, 5);
          expect(value.heartRestored, isTrue);
          expect(value.hearts, 1);
          expect(value.practiceReviewsToday, 3);
          expect(value.practiceHeartTarget, 3);
      }

      final legacy = vocabReviewResponseFromJson(<String, Object?>{
        'item': baseItem,
        'algorithm': 'sm2',
        'retrievability': 0.8,
        'scheduled_interval_days': 1,
      });
      switch (legacy) {
        case Err(:final failure):
          fail('Unexpected legacy decode error: ${failure.errorCode}');
        case Ok(:final value):
          expect(value.xpAwarded, 0);
          expect(value.heartRestored, isFalse);
          expect(value.hearts, isNull);
          expect(value.practiceReviewsToday, 0);
          expect(value.practiceHeartTarget, 3);
      }
    });

    test('OfflineSyncPackWire parses offline exercises and reading packs', () {
      final decoded = OfflineSyncPackWire.fromJson(<String, Object?>{
        'generated_at': '2026-06-01T10:00:00Z',
        'exercises': <Object?>[
          <String, Object?>{
            'id': '11111111-1111-7111-8111-111111111111',
            'exercise_type': 'fill_blank',
            'topic': 'tenses',
            'question': 'She ___ coffee.',
            'distractors': const <Object?>['drink', 'drinking'],
            'options': const <Object?>['drinks', 'drink', 'drinking'],
            'selection_mode': 'single',
            'difficulty_elo': 1050,
            'cefr_level': 'A2',
            'correct_answer': 'drinks',
            'acceptable_answers': const <Object?>['drinks'],
          },
        ],
        'reading_passages': <Object?>[
          <String, Object?>{
            'passage': <String, Object?>{
              'id': 'passage-1',
              'title': 'Urban Parks',
              'subtitle': 'Green cities',
              'paragraphs': <Object?>[
                <String, Object?>{'id': 'A', 'text': 'Parks cool cities.'},
              ],
              'word_count': 3,
              'estimated_minutes': 2,
              'primary_interest': 'culture',
              'interest_codes': const <Object?>['culture'],
              'cefr_level': 'B1',
              'difficulty_elo': 1250,
              'groups': <Object?>[
                <String, Object?>{
                  'id': 'grp-1',
                  'sort_order': 0,
                  'question_type': 'true_false_not_given',
                  'selection_mode': 'single',
                  'instruction': 'Decide true or false.',
                  'has_word_bank': false,
                  'options': const <Object?>['TRUE', 'FALSE'],
                  'questions': <Object?>[
                    <String, Object?>{
                      'id': 'q-1',
                      'question_number': 1,
                      'text': 'Parks lower temperatures.',
                      'cefr_level': 'B1',
                      'difficulty_elo': 1250,
                    },
                  ],
                },
              ],
            },
            'answer_keys': <String, Object?>{
              'q-1': const <Object?>['TRUE'],
            },
            'explanations': <String, Object?>{
              'q-1': 'Paragraph A mentions cooling.',
            },
          },
        ],
      });
      switch (decoded) {
        case Err(:final failure):
          fail('Unexpected pack decode error: ${failure.errorCode}');
        case Ok(:final value):
          expect(value.exercises.length, 1);
          expect(value.exercises.first.correctAnswer, 'drinks');
          expect(value.exercises.first.exercise.correctAnswer, 'drinks');
          expect(value.readingPassages.length, 1);
          expect(value.readingPassages.first.passage.cefrLevel, CefrLevel.b1);
          expect(value.readingPassages.first.answerKeys['q-1'], ['TRUE']);
          expect(
            value.readingPassages.first.explanations['q-1'],
            'Paragraph A mentions cooling.',
          );
      }
    });

    test('FirebasePushNotificationService sanitizes routes against allowlist and parses messages', () {
      expect(FirebasePushNotificationService.sanitizeRoute('/learn'), '/learn');
      expect(
        FirebasePushNotificationService.sanitizeRoute(' /vocab/review '),
        '/vocab/review',
      );
      expect(
        FirebasePushNotificationService.sanitizeRoute('/admin/secret'),
        isNull,
      );
      expect(
        FirebasePushNotificationService.sanitizeRoute('https://evil.test'),
        isNull,
      );

      final parsed = FirebasePushNotificationService.parseRemoteMessage(
        const RemoteMessage(
          notification: RemoteNotification(
            title: 'Не потеряйте серию',
            body: 'Осталось 3 часа до конца дня',
          ),
          data: <String, Object?>{'route': '/learn'},
        ),
      );
      expect(
        parsed,
        const IncomingPushNotification(
          title: 'Не потеряйте серию',
          body: 'Осталось 3 часа до конца дня',
          route: '/learn',
        ),
      );

      final disallowedRoute =
          FirebasePushNotificationService.parseRemoteMessage(
            const RemoteMessage(
              notification: RemoteNotification(title: 'Ping', body: 'Hello'),
              data: <String, Object?>{'route': '/unknown'},
            ),
          );
      expect(disallowedRoute?.route, isNull);
    });
  });
}
