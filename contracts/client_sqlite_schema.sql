PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;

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

CREATE TABLE local_vocab_items (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    word TEXT NOT NULL,
    translation TEXT NOT NULL,
    context_sentence TEXT,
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

CREATE TABLE cached_knowledge_nodes (
    id TEXT PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL,
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE cached_knowledge_prerequisites (
    node_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    prerequisite_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    PRIMARY KEY (node_id, prerequisite_id),
    CHECK (node_id <> prerequisite_id)
);

CREATE TABLE local_knowledge_mastery (
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    node_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    mastery REAL NOT NULL DEFAULT 0.0 CHECK (mastery BETWEEN 0.0 AND 1.0),
    updated_at_ms INTEGER NOT NULL,
    sync_status TEXT NOT NULL DEFAULT 'synced' CHECK (sync_status IN ('pending', 'synced', 'failed')),
    PRIMARY KEY (user_id, node_id)
);

CREATE TABLE cached_exercises (
    id TEXT PRIMARY KEY,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN ('matching_pairs', 'multiple_choice', 'word_order', 'fill_blank', 'listening', 'translation', 'speaking')),
    topic TEXT NOT NULL,
    question TEXT NOT NULL,
    correct_answer TEXT NOT NULL DEFAULT '',
    acceptable_answers_json TEXT NOT NULL DEFAULT '[]',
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

CREATE TABLE local_lesson_session_items (
    lesson_id TEXT NOT NULL REFERENCES local_lesson_sessions(id) ON DELETE CASCADE,
    slot_index INTEGER NOT NULL CHECK (slot_index BETWEEN 0 AND 6),
    exercise_id TEXT NOT NULL REFERENCES cached_exercises(id) ON DELETE RESTRICT,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN ('matching_pairs', 'multiple_choice', 'word_order', 'fill_blank', 'listening', 'translation', 'speaking')),
    topic TEXT NOT NULL,
    question TEXT NOT NULL,
    correct_answer TEXT NOT NULL DEFAULT '',
    acceptable_answers_json TEXT NOT NULL DEFAULT '[]',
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

CREATE TABLE local_crdt_counters (
    device_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    xp_delta_pending INTEGER NOT NULL DEFAULT 0 CHECK (xp_delta_pending >= 0),
    gems_delta_pending INTEGER NOT NULL DEFAULT 0 CHECK (gems_delta_pending >= 0),
    updated_at_ms INTEGER NOT NULL
);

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

CREATE TABLE cached_reading_questions (
    id TEXT PRIMARY KEY,
    group_id TEXT NOT NULL REFERENCES cached_reading_groups(id) ON DELETE CASCADE,
    question_number INTEGER NOT NULL CHECK (question_number > 0),
    prompt_text TEXT NOT NULL,
    options_json TEXT,
    answer_key_json TEXT NOT NULL DEFAULT '[]',
    explanation TEXT,
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
);

CREATE INDEX IF NOT EXISTS idx_local_vocab_due ON local_vocab_items (user_id, next_review_at_ms);
CREATE INDEX IF NOT EXISTS idx_local_vocab_leech ON local_vocab_items (user_id, is_leech);
CREATE INDEX IF NOT EXISTS idx_local_mastery_user ON local_knowledge_mastery (user_id, mastery);
CREATE INDEX IF NOT EXISTS idx_cached_exercises_type_elo ON cached_exercises (exercise_type, difficulty_elo);
CREATE INDEX IF NOT EXISTS idx_local_lessons_user_state ON local_lesson_sessions (user_id, state);
CREATE INDEX IF NOT EXISTS idx_outbox_pending_schedule ON offline_mutation_outbox (status, next_retry_at_ms, outbox_id);
CREATE INDEX IF NOT EXISTS idx_cached_reading_groups_passage ON cached_reading_groups (passage_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_cached_reading_questions_group ON cached_reading_questions (group_id, question_number);
CREATE UNIQUE INDEX IF NOT EXISTS idx_local_vocab_user_lower_word ON local_vocab_items (user_id, LOWER(word));
CREATE INDEX IF NOT EXISTS idx_local_vocab_sync_status ON local_vocab_items (user_id, sync_status);
CREATE INDEX IF NOT EXISTS idx_local_lessons_user_started ON local_lesson_sessions (user_id, started_at_ms DESC);
CREATE INDEX IF NOT EXISTS idx_cached_quests_user_expires ON cached_quests (user_id, expires_at_ms);
CREATE INDEX IF NOT EXISTS idx_cached_reading_passages_level ON cached_reading_passages (cefr_level, primary_interest);
