BEGIN;

CREATE TYPE cefr_level AS ENUM (
    'A1',
    'A2',
    'B1',
    'B2',
    'C1',
    'C2'
);

CREATE TYPE subscription_tier AS ENUM (
    'free',
    'basic',
    'premium'
);

CREATE TYPE exercise_type AS ENUM (
    'matching_pairs',
    'multiple_choice',
    'word_order',
    'fill_blank',
    'listening',
    'translation',
    'speaking'
);

CREATE TYPE lesson_state AS ENUM (
    'loading',
    'in_progress',
    'feedback_good',
    'feedback_bad',
    'game_over',
    'completed'
);

CREATE TYPE quest_action_type AS ENUM (
    'earn_xp',
    'complete_lessons',
    'perfect_answers',
    'speak_words'
);

CREATE TYPE league_tier AS ENUM (
    'bronze',
    'silver',
    'gold',
    'sapphire',
    'ruby',
    'emerald',
    'amethyst',
    'pearl',
    'obsidian',
    'diamond'
);

CREATE TYPE league_zone AS ENUM (
    'promotion',
    'safe',
    'relegation'
);

CREATE TYPE economy_operation_type AS ENUM (
    'lesson_reward',
    'quest_reward',
    'shop_heart_refill',
    'shop_streak_freeze',
    'streak_freeze_consumed',
    'crdt_offline_sync',
    'admin_adjustment'
);

CREATE TYPE srs_algorithm_mode AS ENUM (
    'fsrs6',
    'sm2'
);

CREATE TYPE user_session_mode AS ENUM (
    'micro_lesson',
    'auto',
    'long_reading'
);

CREATE TYPE preset_session_mode AS ENUM (
    'micro_lesson',
    'interest_preset',
    'long_reading'
);

CREATE TYPE auth_provider AS ENUM (
    'google',
    'vk'
);

CREATE TYPE push_platform AS ENUM (
    'android',
    'ios'
);

CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash TEXT,
    display_name VARCHAR(120) NOT NULL CHECK (btrim(display_name) <> ''),
    native_language VARCHAR(16) NOT NULL DEFAULT 'ru' CHECK (btrim(native_language) <> ''),
    target_language VARCHAR(16) NOT NULL DEFAULT 'en' CHECK (btrim(target_language) <> ''),
    current_level cefr_level NOT NULL DEFAULT 'A1',
    elo_rating INTEGER NOT NULL DEFAULT 1000 CHECK (elo_rating BETWEEN 100 AND 3000),
    calibration_exercises_completed INTEGER NOT NULL DEFAULT 0 CHECK (calibration_exercises_completed >= 0),
    hearts SMALLINT NOT NULL DEFAULT 5 CHECK (hearts BETWEEN 0 AND 5),
    last_heart_regen_at TIMESTAMPTZ,
    gems INTEGER NOT NULL DEFAULT 0 CHECK (gems >= 0),
    total_xp INTEGER NOT NULL DEFAULT 0 CHECK (total_xp >= 0),
    daily_xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (daily_xp_earned >= 0),
    daily_goal_xp INTEGER NOT NULL DEFAULT 50 CHECK (daily_goal_xp > 0),
    current_streak INTEGER NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
    longest_streak INTEGER NOT NULL DEFAULT 0 CHECK (longest_streak >= 0),
    last_activity_date DATE,
    streak_freezes SMALLINT NOT NULL DEFAULT 0 CHECK (streak_freezes BETWEEN 0 AND 2),
    subscription_tier subscription_tier NOT NULL DEFAULT 'free',
    preferred_session_mode user_session_mode NOT NULL DEFAULT 'micro_lesson',
    timezone VARCHAR(64) NOT NULL DEFAULT 'UTC' CHECK (btrim(timezone) <> '' AND char_length(timezone) <= 64),
    email_verified_at TIMESTAMPTZ,
    timezone_updated_at TIMESTAMPTZ,
    last_streak_push_date DATE,
    last_srs_push_date DATE,
    vocab_practice_date DATE,
    vocab_reviews_today SMALLINT NOT NULL DEFAULT 0 CHECK (vocab_reviews_today >= 0),
    vocab_hearts_earned_today SMALLINT NOT NULL DEFAULT 0 CHECK (vocab_hearts_earned_today >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE auth_refresh_sessions (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    family_id UUID NOT NULL,
    token_hash CHAR(64) NOT NULL UNIQUE,
    device_fingerprint VARCHAR(128) NOT NULL,
    user_agent TEXT,
    ip_address INET,
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    replaced_by UUID REFERENCES auth_refresh_sessions(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_auth_refresh_sessions_user_id
    ON auth_refresh_sessions (user_id, expires_at DESC);
CREATE INDEX idx_auth_refresh_sessions_family_id
    ON auth_refresh_sessions (family_id);
CREATE INDEX IF NOT EXISTS idx_auth_refresh_sessions_expires
    ON auth_refresh_sessions (expires_at);

CREATE TABLE user_interests (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    interest_code VARCHAR(64) NOT NULL CHECK (interest_code IN ('daily', 'travel', 'business', 'culture', 'science')),
    PRIMARY KEY (user_id, interest_code)
);

CREATE TABLE user_auth_identities (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider auth_provider NOT NULL,
    provider_subject VARCHAR(255) NOT NULL CHECK (btrim(provider_subject) <> ''),
    provider_email VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (provider, provider_subject),
    UNIQUE (user_id, provider)
);

CREATE INDEX idx_user_auth_identities_user_id
    ON user_auth_identities (user_id);

CREATE TABLE user_push_devices (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_fingerprint VARCHAR(128) NOT NULL CHECK (btrim(device_fingerprint) <> ''),
    platform push_platform NOT NULL,
    fcm_token TEXT NOT NULL CHECK (btrim(fcm_token) <> ''),
    locale VARCHAR(16) NOT NULL DEFAULT 'ru' CHECK (btrim(locale) <> ''),
    notifications_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, device_fingerprint),
    UNIQUE (fcm_token)
);

CREATE INDEX idx_user_push_devices_user_active
    ON user_push_devices (user_id)
    WHERE notifications_enabled = TRUE;

CREATE TABLE vocab_items (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    word VARCHAR(120) NOT NULL CHECK (btrim(word) <> ''),
    translation VARCHAR(200) NOT NULL CHECK (btrim(translation) <> ''),
    context_sentence TEXT CHECK (context_sentence IS NULL OR char_length(context_sentence) <= 500),
    stability DOUBLE PRECISION NOT NULL DEFAULT 0.4 CHECK (stability > 0.0 AND stability <= 36500.0),
    difficulty_fsrs DOUBLE PRECISION NOT NULL DEFAULT 5.0 CHECK (difficulty_fsrs BETWEEN 1.0 AND 10.0),
    easiness_factor DOUBLE PRECISION NOT NULL DEFAULT 2.5 CHECK (easiness_factor >= 1.3 AND easiness_factor <= 10.0),
    interval_days INTEGER NOT NULL DEFAULT 0 CHECK (interval_days >= 0),
    repetition INTEGER NOT NULL DEFAULT 0 CHECK (repetition >= 0),
    lapse_count INTEGER NOT NULL DEFAULT 0 CHECK (lapse_count >= 0),
    consecutive_failures SMALLINT NOT NULL DEFAULT 0 CHECK (consecutive_failures >= 0),
    is_leech BOOLEAN NOT NULL DEFAULT FALSE,
    last_reviewed_at TIMESTAMPTZ,
    next_review_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, word)
);

CREATE UNIQUE INDEX idx_vocab_items_user_lower_word
    ON vocab_items (user_id, LOWER(word));

CREATE INDEX idx_vocab_items_user_review
    ON vocab_items (user_id, next_review_at);
CREATE INDEX idx_vocab_items_user_leech
    ON vocab_items (user_id, is_leech)
    WHERE is_leech = TRUE;

CREATE TABLE vocab_lookup_cache (
    normalized_query VARCHAR(120) PRIMARY KEY CHECK (btrim(normalized_query) <> ''),
    lemma VARCHAR(120),
    transcription VARCHAR(120),
    source VARCHAR(32) NOT NULL CHECK (source IN ('yandex_dict', 'wiktionary', 'mymemory')),
    suggestions JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(suggestions) = 'array'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE exercises (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    exercise_type exercise_type NOT NULL,
    topic VARCHAR(64) NOT NULL DEFAULT 'daily',
    question TEXT NOT NULL,
    correct_answer TEXT NOT NULL,
    acceptable_answers JSONB NOT NULL DEFAULT '[]'::jsonb,
    distractors JSONB NOT NULL DEFAULT '[]'::jsonb,
    options JSONB NOT NULL DEFAULT '[]'::jsonb,
    matching_pairs JSONB,
    audio_text TEXT,
    explanation TEXT,
    selection_mode VARCHAR(16) NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
    interest_codes JSONB NOT NULL DEFAULT '[]'::jsonb,
    subtopics JSONB NOT NULL DEFAULT '[]'::jsonb,
    requires_passage BOOLEAN NOT NULL DEFAULT FALSE,
    requires_media BOOLEAN NOT NULL DEFAULT FALSE,
    source_ref TEXT UNIQUE,
    required_morpheme_suffix VARCHAR(32),
    difficulty_elo INTEGER NOT NULL DEFAULT 1000 CHECK (difficulty_elo BETWEEN 100 AND 3000),
    cefr_level cefr_level NOT NULL DEFAULT 'A1',
    CHECK (jsonb_typeof(acceptable_answers) = 'array'),
    CHECK (jsonb_typeof(distractors) = 'array'),
    CHECK (jsonb_typeof(options) = 'array'),
    CHECK (matching_pairs IS NULL OR jsonb_typeof(matching_pairs) = 'array'),
    CHECK (jsonb_typeof(interest_codes) = 'array'),
    CHECK (jsonb_typeof(subtopics) = 'array')
);

CREATE INDEX idx_exercises_difficulty_type
    ON exercises (difficulty_elo, exercise_type);
CREATE INDEX idx_exercises_topic_level
    ON exercises (topic, cefr_level);

CREATE TABLE knowledge_nodes (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    code VARCHAR(64) NOT NULL UNIQUE,
    title VARCHAR(160) NOT NULL,
    cefr_level cefr_level NOT NULL
);

CREATE TABLE knowledge_prerequisites (
    node_id UUID NOT NULL REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
    prerequisite_id UUID NOT NULL REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
    PRIMARY KEY (node_id, prerequisite_id),
    CHECK (node_id <> prerequisite_id)
);

CREATE TABLE user_knowledge_mastery (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    node_id UUID NOT NULL REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
    mastery DOUBLE PRECISION NOT NULL DEFAULT 0.0 CHECK (mastery BETWEEN 0.0 AND 1.0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, node_id)
);

CREATE TABLE exercise_vocab_items (
    exercise_id UUID NOT NULL REFERENCES exercises(id) ON DELETE CASCADE,
    vocab_item_id UUID NOT NULL REFERENCES vocab_items(id) ON DELETE CASCADE,
    PRIMARY KEY (exercise_id, vocab_item_id)
);

CREATE TABLE exercise_knowledge_nodes (
    exercise_id UUID NOT NULL REFERENCES exercises(id) ON DELETE CASCADE,
    node_id UUID NOT NULL REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
    PRIMARY KEY (exercise_id, node_id)
);

CREATE TABLE placement_sessions (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    questions_completed SMALLINT NOT NULL DEFAULT 0 CHECK (questions_completed BETWEEN 0 AND 30),
    total_questions SMALLINT NOT NULL DEFAULT 15 CHECK (total_questions BETWEEN 1 AND 30),
    current_estimated_elo INTEGER NOT NULL DEFAULT 1300 CHECK (current_estimated_elo BETWEEN 100 AND 3000),
    current_target_difficulty INTEGER NOT NULL DEFAULT 1300 CHECK (current_target_difficulty BETWEEN 100 AND 3000),
    answers_history JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(answers_history) = 'array'),
    excluded_types JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(excluded_types) = 'array'),
    is_finished BOOLEAN NOT NULL DEFAULT FALSE,
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE INDEX idx_placement_sessions_user_started
    ON placement_sessions (user_id, started_at DESC);

CREATE TABLE lesson_sessions (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    state lesson_state NOT NULL DEFAULT 'loading',
    current_index SMALLINT NOT NULL DEFAULT 0 CHECK (current_index >= 0),
    remaining_hearts SMALLINT NOT NULL DEFAULT 5 CHECK (remaining_hearts BETWEEN 0 AND 5),
    combo_streak INTEGER NOT NULL DEFAULT 0 CHECK (combo_streak >= 0),
    correct_count SMALLINT NOT NULL DEFAULT 0 CHECK (correct_count >= 0),
    has_used_silence_forgiveness BOOLEAN NOT NULL DEFAULT FALSE,
    freeze_expires_at TIMESTAMPTZ,
    accuracy_ratio DOUBLE PRECISION NOT NULL DEFAULT 0.0 CHECK (accuracy_ratio BETWEEN 0.0 AND 1.0),
    xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (xp_earned >= 0),
    hearts_lost SMALLINT NOT NULL DEFAULT 0 CHECK (hearts_lost >= 0),
    perfect_count SMALLINT NOT NULL DEFAULT 0 CHECK (perfect_count >= 0),
    speaking_correct_count SMALLINT NOT NULL DEFAULT 0 CHECK (speaking_correct_count >= 0)
);

CREATE INDEX idx_lesson_sessions_user_started
    ON lesson_sessions (user_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_lesson_sessions_user_active
    ON lesson_sessions (user_id, started_at DESC)
    WHERE state <> 'completed';

CREATE TABLE lesson_session_items (
    lesson_id UUID NOT NULL REFERENCES lesson_sessions(id) ON DELETE CASCADE,
    slot_index SMALLINT NOT NULL CHECK (slot_index BETWEEN 0 AND 6),
    exercise_id UUID NOT NULL REFERENCES exercises(id) ON DELETE RESTRICT,
    PRIMARY KEY (lesson_id, slot_index)
);

CREATE INDEX idx_lesson_session_items_exercise
    ON lesson_session_items (exercise_id);

CREATE TABLE economy_ledger (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    idempotency_key UUID NOT NULL,
    operation_type economy_operation_type NOT NULL,
    gems_delta INTEGER NOT NULL DEFAULT 0,
    xp_delta INTEGER NOT NULL DEFAULT 0,
    streak_freezes_delta SMALLINT NOT NULL DEFAULT 0,
    reference_entity_type VARCHAR(64),
    reference_entity_id UUID,
    source_device_id VARCHAR(128),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, idempotency_key),
    CHECK (gems_delta <> 0 OR xp_delta <> 0 OR streak_freezes_delta <> 0)
);

CREATE INDEX idx_economy_ledger_user_created
    ON economy_ledger (user_id, created_at DESC);

CREATE OR REPLACE FUNCTION fn_protect_economy_ledger_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        RAISE EXCEPTION 'economy_ledger is strictly append-only; UPDATE is prohibited (row id=%).', OLD.id
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;

    IF TG_OP = 'DELETE' THEN
        IF current_setting('yazykoved.allow_ledger_delete', true) = 'true' THEN
            RETURN OLD;
        END IF;
        RAISE EXCEPTION 'economy_ledger is strictly append-only; direct DELETE is prohibited (row id=%).', OLD.id
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_economy_ledger_immutable
BEFORE UPDATE OR DELETE ON economy_ledger
FOR EACH ROW
EXECUTE FUNCTION fn_protect_economy_ledger_immutability();

CREATE OR REPLACE FUNCTION fn_sync_user_economy_balance()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE users
    SET
        gems = gems + NEW.gems_delta,
        total_xp = total_xp + NEW.xp_delta,
        streak_freezes = streak_freezes + NEW.streak_freezes_delta,
        updated_at = NOW()
    WHERE id = NEW.user_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Target user % not found for economy_ledger insert.', NEW.user_id
            USING ERRCODE = 'foreign_key_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_economy_ledger_sync_balance
AFTER INSERT ON economy_ledger
FOR EACH ROW
EXECUTE FUNCTION fn_sync_user_economy_balance();

CREATE TABLE quests (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    action_type quest_action_type NOT NULL,
    target_amount INTEGER NOT NULL CHECK (target_amount > 0),
    current_amount INTEGER NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
    reward_gems INTEGER NOT NULL DEFAULT 25 CHECK (reward_gems >= 0),
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    reward_claimed BOOLEAN NOT NULL DEFAULT FALSE,
    expires_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT uq_quests_user_action_expires UNIQUE (user_id, action_type, expires_at)
);

CREATE INDEX idx_quests_user_completed
    ON quests (user_id, is_completed, expires_at);
CREATE INDEX IF NOT EXISTS idx_quests_user_expires
    ON quests (user_id, expires_at DESC);

CREATE TABLE leagues (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    tier league_tier NOT NULL,
    promotion_xp_threshold INTEGER NOT NULL DEFAULT 500 CHECK (promotion_xp_threshold >= 0),
    relegation_xp_threshold INTEGER NOT NULL DEFAULT 100 CHECK (relegation_xp_threshold >= 0),
    cycle_ends_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_leagues_tier_cycle_ends
    ON leagues (tier, cycle_ends_at DESC);

CREATE TABLE league_participants (
    league_id UUID NOT NULL REFERENCES leagues(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    weekly_xp INTEGER NOT NULL DEFAULT 0 CHECK (weekly_xp >= 0),
    rank SMALLINT CHECK (rank BETWEEN 1 AND 30),
    zone league_zone NOT NULL DEFAULT 'safe',
    last_activity_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (league_id, user_id)
);

CREATE INDEX idx_league_participants_user
    ON league_participants (user_id);
CREATE INDEX idx_league_participants_ranking
    ON league_participants (league_id, weekly_xp DESC, last_activity_at ASC);

CREATE TABLE crdt_device_watermarks (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id VARCHAR(128) NOT NULL CHECK (btrim(device_id) <> ''),
    xp_applied INTEGER NOT NULL DEFAULT 0 CHECK (xp_applied >= 0),
    gems_applied INTEGER NOT NULL DEFAULT 0 CHECK (gems_applied >= 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, device_id)
);

CREATE TABLE session_presets (
    id VARCHAR(64) PRIMARY KEY,
    title_ru TEXT NOT NULL,
    title_en TEXT NOT NULL,
    session_mode preset_session_mode NOT NULL,
    min_cefr_level cefr_level NOT NULL,
    recommended_for_levels JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(recommended_for_levels) = 'array'),
    interest_codes JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(interest_codes) = 'array'),
    target_duration_minutes SMALLINT NOT NULL CHECK (target_duration_minutes > 0),
    selection_config JSONB NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(selection_config) = 'object')
);

CREATE TABLE reading_passages (
    id VARCHAR(64) PRIMARY KEY,
    source_test_id VARCHAR(64) NOT NULL,
    passage_number SMALLINT NOT NULL CHECK (passage_number > 0),
    title TEXT NOT NULL,
    subtitle TEXT NOT NULL DEFAULT '',
    text TEXT NOT NULL,
    paragraphs JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(paragraphs) = 'array'),
    word_count INTEGER NOT NULL CHECK (word_count > 0),
    estimated_minutes SMALLINT NOT NULL CHECK (estimated_minutes > 0),
    primary_interest VARCHAR(64) NOT NULL,
    interest_codes JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(interest_codes) = 'array'),
    subtopics JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(subtopics) = 'array'),
    cefr_level cefr_level NOT NULL,
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
);

CREATE TABLE reading_question_groups (
    id VARCHAR(64) PRIMARY KEY,
    passage_id VARCHAR(64) NOT NULL REFERENCES reading_passages(id) ON DELETE CASCADE,
    sort_order SMALLINT NOT NULL CHECK (sort_order >= 0),
    question_type VARCHAR(64) NOT NULL,
    selection_mode VARCHAR(16) NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
    instruction TEXT NOT NULL,
    context_title TEXT,
    context_text TEXT,
    has_word_bank BOOLEAN NOT NULL DEFAULT FALSE,
    requires_media BOOLEAN NOT NULL DEFAULT FALSE,
    media_status VARCHAR(32) NOT NULL DEFAULT 'not_required' CHECK (media_status IN ('not_required', 'missing_image_text_only', 'ready')),
    options JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(options) = 'array')
);

CREATE INDEX idx_reading_question_groups_passage
    ON reading_question_groups (passage_id, sort_order);

CREATE TABLE reading_questions (
    id VARCHAR(64) PRIMARY KEY,
    group_id VARCHAR(64) NOT NULL REFERENCES reading_question_groups(id) ON DELETE CASCADE,
    question_number SMALLINT NOT NULL CHECK (question_number > 0),
    text TEXT NOT NULL,
    options JSONB CHECK (options IS NULL OR jsonb_typeof(options) = 'array'),
    correct_answer TEXT NOT NULL,
    correct_answers JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(correct_answers) = 'array'),
    acceptable_answers JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(acceptable_answers) = 'array'),
    explanation TEXT,
    location_in_text TEXT,
    cefr_level cefr_level NOT NULL,
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
);

CREATE INDEX idx_reading_questions_group
    ON reading_questions (group_id, question_number);

CREATE TABLE reading_sessions (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    passage_id VARCHAR(64) NOT NULL REFERENCES reading_passages(id) ON DELETE RESTRICT,
    status VARCHAR(32) NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'completed')),
    total_questions SMALLINT NOT NULL CHECK (total_questions > 0),
    correct_count SMALLINT NOT NULL DEFAULT 0 CHECK (correct_count >= 0),
    accuracy_ratio DOUBLE PRECISION NOT NULL DEFAULT 0.0 CHECK (accuracy_ratio BETWEEN 0.0 AND 1.0),
    xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (xp_earned >= 0),
    duration_seconds INTEGER NOT NULL DEFAULT 0 CHECK (duration_seconds >= 0),
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE INDEX idx_reading_sessions_user_started
    ON reading_sessions (user_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_reading_sessions_user_passage
    ON reading_sessions (user_id, passage_id, status);

CREATE TABLE reading_session_answers (
    session_id UUID NOT NULL REFERENCES reading_sessions(id) ON DELETE CASCADE,
    question_id VARCHAR(64) NOT NULL REFERENCES reading_questions(id) ON DELETE RESTRICT,
    user_answer_json JSONB NOT NULL,
    is_correct BOOLEAN NOT NULL,
    answered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (session_id, question_id)
);

CREATE INDEX idx_reading_session_answers_question
    ON reading_session_answers (question_id);

CREATE TABLE IF NOT EXISTS auth_email_otp_codes (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    purpose VARCHAR(32) NOT NULL CHECK (purpose IN ('verify_email', 'reset_password')),
    code_hash BYTEA NOT NULL,
    attempt_count SMALLINT NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    max_attempts SMALLINT NOT NULL DEFAULT 5 CHECK (max_attempts > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL,
    consumed_at TIMESTAMPTZ,
    CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS idx_auth_email_otp_user_purpose_created
    ON auth_email_otp_codes (user_id, purpose, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_auth_email_otp_expires
    ON auth_email_otp_codes (expires_at);

CREATE TABLE IF NOT EXISTS content_error_reports (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content_kind VARCHAR(32) NOT NULL CHECK (content_kind IN ('exercise', 'reading_passage', 'reading_question')),
    content_id VARCHAR(128) NOT NULL,
    reason VARCHAR(32) NOT NULL CHECK (reason IN ('typo', 'wrong_answer', 'audio_issue', 'unclear_prompt', 'other')),
    comment TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_content_error_reports_content
    ON content_error_reports (content_kind, content_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_content_error_reports_user_created
    ON content_error_reports (user_id, created_at DESC);

CREATE SCHEMA IF NOT EXISTS backend_internal;

CREATE TABLE IF NOT EXISTS backend_internal.mutation_receipts (
    scope TEXT NOT NULL,
    key UUID NOT NULL,
    operation TEXT NOT NULL,
    payload_hash BYTEA NOT NULL,
    response BYTEA NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    expires_at TIMESTAMPTZ,
    PRIMARY KEY (scope, key)
);

CREATE INDEX IF NOT EXISTS idx_backend_internal_mutation_receipts_user_id
    ON backend_internal.mutation_receipts (user_id);
CREATE INDEX IF NOT EXISTS idx_backend_internal_mutation_receipts_expires_at
    ON backend_internal.mutation_receipts (expires_at)
    WHERE expires_at IS NOT NULL;

INSERT INTO knowledge_nodes (id, code, title, cefr_level) VALUES
    ('01900000-0000-7000-8000-000000000001', 'present_simple', 'Present Simple', 'A1'),
    ('01900000-0000-7000-8000-000000000002', 'adverbs_of_frequency', 'Adverbs of Frequency', 'A1'),
    ('01900000-0000-7000-8000-000000000003', 'present_continuous', 'Present Continuous', 'A1'),
    ('01900000-0000-7000-8000-000000000004', 'past_simple', 'Past Simple', 'A2'),
    ('01900000-0000-7000-8000-000000000005', 'past_continuous', 'Past Continuous', 'A2'),
    ('01900000-0000-7000-8000-000000000006', 'present_perfect', 'Present Perfect', 'B1'),
    ('01900000-0000-7000-8000-000000000007', 'past_perfect', 'Past Perfect', 'B2'),
    ('01900000-0000-7000-8000-000000000008', 'conditionals_first', 'First Conditional', 'B1'),
    ('01900000-0000-7000-8000-000000000009', 'conditionals_second', 'Second Conditional', 'B2'),
    ('01900000-0000-7000-8000-000000000010', 'passive_voice', 'Passive Voice', 'B2'),
    ('01900000-0000-7000-8000-000000000011', 'mixed_conditionals', 'Mixed Conditionals', 'C1'),
    ('01900000-0000-7000-8000-000000000012', 'participle_clauses', 'Participle Clauses', 'C1'),
    ('01900000-0000-7000-8000-000000000013', 'inversion_emphasis', 'Inversion & Emphasis', 'C2'),
    ('01900000-0000-7000-8000-000000000014', 'cleft_sentences', 'Cleft Sentences & Subjunctive', 'C2')
ON CONFLICT DO NOTHING;

INSERT INTO knowledge_prerequisites (node_id, prerequisite_id) VALUES
    ('01900000-0000-7000-8000-000000000002', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8000-000000000003', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8000-000000000004', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8000-000000000005', '01900000-0000-7000-8000-000000000004'),
    ('01900000-0000-7000-8000-000000000005', '01900000-0000-7000-8000-000000000003'),
    ('01900000-0000-7000-8000-000000000006', '01900000-0000-7000-8000-000000000004'),
    ('01900000-0000-7000-8000-000000000006', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8000-000000000007', '01900000-0000-7000-8000-000000000004'),
    ('01900000-0000-7000-8000-000000000007', '01900000-0000-7000-8000-000000000006'),
    ('01900000-0000-7000-8000-000000000008', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8000-000000000009', '01900000-0000-7000-8000-000000000004'),
    ('01900000-0000-7000-8000-000000000009', '01900000-0000-7000-8000-000000000008'),
    ('01900000-0000-7000-8000-000000000010', '01900000-0000-7000-8000-000000000004'),
    ('01900000-0000-7000-8000-000000000010', '01900000-0000-7000-8000-000000000006'),
    ('01900000-0000-7000-8000-000000000011', '01900000-0000-7000-8000-000000000009'),
    ('01900000-0000-7000-8000-000000000012', '01900000-0000-7000-8000-000000000010'),
    ('01900000-0000-7000-8000-000000000013', '01900000-0000-7000-8000-000000000011'),
    ('01900000-0000-7000-8000-000000000014', '01900000-0000-7000-8000-000000000012')
ON CONFLICT DO NOTHING;

INSERT INTO exercises (
    id,
    exercise_type,
    topic,
    question,
    correct_answer,
    acceptable_answers,
    distractors,
    options,
    matching_pairs,
    audio_text,
    interest_codes,
    source_ref,
    required_morpheme_suffix,
    difficulty_elo,
    cefr_level
) VALUES
    (
        '01900000-0000-7000-8100-000000000001',
        'matching_pairs',
        'daily',
        'Match the everyday morning actions with their Russian translations.',
        'wake up:просыпаться,breakfast:завтрак,commute:дорога на работу',
        '["wake up:просыпаться,breakfast:завтрак,commute:дорога на работу"]'::jsonb,
        '["dinner:ужин","sleep:спать"]'::jsonb,
        '[]'::jsonb,
        '[{"left":"wake up","right":"просыпаться"},{"left":"breakfast","right":"завтрак"},{"left":"commute","right":"дорога на работу"}]'::jsonb,
        NULL,
        '["daily"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000001',
        NULL,
        700,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000002',
        'multiple_choice',
        'daily',
        'She ___ coffee every morning before work.',
        'drinks',
        '["drinks"]'::jsonb,
        '["drink","drinking","drank"]'::jsonb,
        '["drink","drinking","drank","drinks"]'::jsonb,
        NULL,
        NULL,
        '["daily"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000002',
        's',
        780,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000003',
        'word_order',
        'travel',
        'Arrange the words: always / tickets / online / We / buy',
        'We always buy tickets online',
        '["We always buy tickets online."]'::jsonb,
        '["always","tickets","online","We","buy"]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["travel"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000003',
        NULL,
        850,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000004',
        'fill_blank',
        'travel',
        'The train is ___ at platform four right now.',
        'arriving',
        '["arriving"]'::jsonb,
        '["arrive","arrived","arrives"]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["travel"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000004',
        'ing',
        920,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000005',
        'listening',
        'daily',
        'Type the phrase you hear at the bakery counter.',
        'Two fresh croissants please',
        '["Two fresh croissants, please","Two fresh croissants please."]'::jsonb,
        '["Too fresh croissants please","Two French croissants please"]'::jsonb,
        '[]'::jsonb,
        NULL,
        'Two fresh croissants please',
        '["daily"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000005',
        NULL,
        960,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000006',
        'translation',
        'travel',
        'Translate into English: Где находится ближайшая станция метро?',
        'Where is the nearest subway station?',
        '["Where is the nearest metro station?","Where is the closest subway station?"]'::jsonb,
        '["Where are the nearest subway station?"]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["travel"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000006',
        NULL,
        1000,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000007',
        'speaking',
        'daily',
        'Read aloud: I usually walk to the library after lunch.',
        'I usually walk to the library after lunch',
        '["I usually walk to the library after lunch."]'::jsonb,
        '[]'::jsonb,
        '[]'::jsonb,
        NULL,
        'I usually walk to the library after lunch',
        '["daily"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000007',
        NULL,
        1040,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000008',
        'matching_pairs',
        'travel',
        'Match the airport terms with their meanings.',
        'boarding pass:посадочный талон,luggage:багаж,departure:вылет',
        '["boarding pass:посадочный талон,luggage:багаж,departure:вылет"]'::jsonb,
        '["arrival:прилёт","customs:таможня"]'::jsonb,
        '[]'::jsonb,
        '[{"left":"boarding pass","right":"посадочный талон"},{"left":"luggage","right":"багаж"},{"left":"departure","right":"вылет"}]'::jsonb,
        NULL,
        '["travel"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000008',
        NULL,
        1090,
        'A1'
    ),
    (
        '01900000-0000-7000-8100-000000000009',
        'multiple_choice',
        'culture',
        'Yesterday we ___ the historic gallery in the old town.',
        'visited',
        '["visited"]'::jsonb,
        '["visit","visiting","visits"]'::jsonb,
        '["visit","visiting","visits","visited"]'::jsonb,
        NULL,
        NULL,
        '["culture"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000009',
        'ed',
        1140,
        'A2'
    ),
    (
        '01900000-0000-7000-8100-000000000010',
        'word_order',
        'business',
        'Arrange the words: were / the / reviewing / quarter / They / report',
        'They were reviewing the quarter report',
        '["They were reviewing the quarter report."]'::jsonb,
        '["were","the","reviewing","quarter","They","report"]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["business"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000010',
        'ing',
        1200,
        'A2'
    ),
    (
        '01900000-0000-7000-8100-000000000011',
        'fill_blank',
        'business',
        'Our team has already ___ the updated contract to the client.',
        'sent',
        '["sent"]'::jsonb,
        '["send","sending","sends"]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["business"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000011',
        NULL,
        1260,
        'A2'
    ),
    (
        '01900000-0000-7000-8100-000000000012',
        'listening',
        'travel',
        'Type the announcement you hear regarding the flight gate.',
        'Flight forty two now boards at gate seven',
        '["Flight 42 now boards at gate 7","Flight forty-two now boards at gate seven"]'::jsonb,
        '["Flight twenty two now boards at gate eleven"]'::jsonb,
        '[]'::jsonb,
        NULL,
        'Flight forty two now boards at gate seven',
        '["travel"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000012',
        NULL,
        1320,
        'B1'
    ),
    (
        '01900000-0000-7000-8100-000000000013',
        'translation',
        'business',
        'Translate into English: Если погода улучшится, мы проведём встречу в парке.',
        'If the weather improves, we will hold the meeting in the park.',
        '["If the weather gets better, we will hold the meeting in the park."]'::jsonb,
        '["If the weather will improve, we hold the meeting in the park."]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["business"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000013',
        's',
        1380,
        'B1'
    ),
    (
        '01900000-0000-7000-8100-000000000014',
        'speaking',
        'culture',
        'Read aloud: The exhibition has attracted thousands of visitors since May.',
        'The exhibition has attracted thousands of visitors since May',
        '["The exhibition has attracted thousands of visitors since May."]'::jsonb,
        '[]'::jsonb,
        '[]'::jsonb,
        NULL,
        'The exhibition has attracted thousands of visitors since May',
        '["culture"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000014',
        'ed',
        1440,
        'B1'
    ),
    (
        '01900000-0000-7000-8100-000000000015',
        'matching_pairs',
        'science',
        'Match the scientific concepts with their Russian equivalents.',
        'hypothesis:гипотеза,sample:выборка,catalyst:катализатор',
        '["hypothesis:гипотеза,sample:выборка,catalyst:катализатор"]'::jsonb,
        '["variable:переменная","control:контроль"]'::jsonb,
        '[]'::jsonb,
        '[{"left":"hypothesis","right":"гипотеза"},{"left":"sample","right":"выборка"},{"left":"catalyst","right":"катализатор"}]'::jsonb,
        NULL,
        '["science"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000015',
        NULL,
        1520,
        'B2'
    ),
    (
        '01900000-0000-7000-8100-000000000016',
        'multiple_choice',
        'science',
        'Before the observatory opened, researchers had already ___ the orbital drift.',
        'calculated',
        '["calculated"]'::jsonb,
        '["calculate","calculating","calculates"]'::jsonb,
        '["calculate","calculating","calculates","calculated"]'::jsonb,
        NULL,
        NULL,
        '["science"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000016',
        'ed',
        1600,
        'B2'
    ),
    (
        '01900000-0000-7000-8100-000000000017',
        'word_order',
        'business',
        'Arrange the words: would / had / We / expand / capital / more / if / we',
        'We would expand if we had more capital',
        '["If we had more capital, we would expand."]'::jsonb,
        '["would","had","We","expand","capital","more","if","we"]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["business"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000017',
        NULL,
        1680,
        'B2'
    ),
    (
        '01900000-0000-7000-8100-000000000018',
        'fill_blank',
        'science',
        'The manuscript was carefully ___ by three independent reviewers.',
        'evaluated',
        '["evaluated"]'::jsonb,
        '["evaluate","evaluating","evaluates"]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["science"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000018',
        'ed',
        1780,
        'C1'
    ),
    (
        '01900000-0000-7000-8100-000000000019',
        'listening',
        'culture',
        'Type the curator commentary about the restored fresco.',
        'Pigment layers were preserved despite centuries of humidity',
        '["Pigment layers were preserved despite centuries of humidity."]'::jsonb,
        '["Pigment layers are preserving despite centuries of humidity"]'::jsonb,
        '[]'::jsonb,
        NULL,
        'Pigment layers were preserved despite centuries of humidity',
        '["culture"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000019',
        'ed',
        1880,
        'C1'
    ),
    (
        '01900000-0000-7000-8100-000000000020',
        'translation',
        'science',
        'Translate into English: Эксперимент был бы воспроизведён, если бы исходные параметры сохранились.',
        'The experiment would have been replicated if the baseline parameters had been retained.',
        '["The experiment would be replicated if the original parameters were preserved."]'::jsonb,
        '["The experiment will be replicated if baseline parameters remain."]'::jsonb,
        '[]'::jsonb,
        NULL,
        NULL,
        '["science"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000020',
        'ed',
        2000,
        'C2'
    ),
    (
        '01900000-0000-7000-8100-000000000021',
        'speaking',
        'culture',
        'Read aloud: Subtle shifts in intonation can completely invert pragmatic intent.',
        'Subtle shifts in intonation can completely invert pragmatic intent',
        '["Subtle shifts in intonation can completely invert pragmatic intent."]'::jsonb,
        '[]'::jsonb,
        '[]'::jsonb,
        NULL,
        'Subtle shifts in intonation can completely invert pragmatic intent',
        '["culture"]'::jsonb,
        'schema_yazykoved.sql:01900000-0000-7000-8100-000000000021',
        NULL,
        2100,
        'C2'
    )
ON CONFLICT DO NOTHING;

INSERT INTO exercise_knowledge_nodes (exercise_id, node_id) VALUES
    ('01900000-0000-7000-8100-000000000001', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8100-000000000002', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8100-000000000003', '01900000-0000-7000-8000-000000000002'),
    ('01900000-0000-7000-8100-000000000004', '01900000-0000-7000-8000-000000000003'),
    ('01900000-0000-7000-8100-000000000005', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8100-000000000006', '01900000-0000-7000-8000-000000000001'),
    ('01900000-0000-7000-8100-000000000007', '01900000-0000-7000-8000-000000000002'),
    ('01900000-0000-7000-8100-000000000008', '01900000-0000-7000-8000-000000000003'),
    ('01900000-0000-7000-8100-000000000009', '01900000-0000-7000-8000-000000000004'),
    ('01900000-0000-7000-8100-000000000010', '01900000-0000-7000-8000-000000000005'),
    ('01900000-0000-7000-8100-000000000011', '01900000-0000-7000-8000-000000000006'),
    ('01900000-0000-7000-8100-000000000012', '01900000-0000-7000-8000-000000000003'),
    ('01900000-0000-7000-8100-000000000013', '01900000-0000-7000-8000-000000000008'),
    ('01900000-0000-7000-8100-000000000014', '01900000-0000-7000-8000-000000000006'),
    ('01900000-0000-7000-8100-000000000015', '01900000-0000-7000-8000-000000000006'),
    ('01900000-0000-7000-8100-000000000016', '01900000-0000-7000-8000-000000000007'),
    ('01900000-0000-7000-8100-000000000017', '01900000-0000-7000-8000-000000000009'),
    ('01900000-0000-7000-8100-000000000018', '01900000-0000-7000-8000-000000000010'),
    ('01900000-0000-7000-8100-000000000019', '01900000-0000-7000-8000-000000000010'),
    ('01900000-0000-7000-8100-000000000020', '01900000-0000-7000-8000-000000000009'),
    ('01900000-0000-7000-8100-000000000021', '01900000-0000-7000-8000-000000000010')
ON CONFLICT DO NOTHING;

INSERT INTO leagues (
    id,
    tier,
    promotion_xp_threshold,
    relegation_xp_threshold,
    cycle_ends_at
) VALUES (
    '01900000-0000-7000-8200-000000000001',
    'bronze',
    500,
    100,
    NOW() + INTERVAL '7 days'
)
ON CONFLICT DO NOTHING;

COMMIT;
