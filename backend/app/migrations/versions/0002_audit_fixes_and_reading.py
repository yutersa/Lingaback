from pathlib import Path

import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

from app.infrastructure.db.seed_content import resolve_content_dir, seed_content_from_directory

revision = "0002_audit_fixes_and_reading"
down_revision: str | None = "0001_initial_contract"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
DO $$
BEGIN
    CREATE TYPE user_session_mode AS ENUM ('micro_lesson', 'auto', 'long_reading');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
    CREATE TYPE preset_session_mode AS ENUM ('micro_lesson', 'interest_preset', 'long_reading');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS preferred_session_mode
    user_session_mode NOT NULL DEFAULT 'micro_lesson';

ALTER TABLE users DROP CONSTRAINT IF EXISTS users_display_name_nonblank_check;
ALTER TABLE users ADD CONSTRAINT users_display_name_nonblank_check
    CHECK (btrim(display_name) <> '');
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_native_language_nonblank_check;
ALTER TABLE users ADD CONSTRAINT users_native_language_nonblank_check
    CHECK (btrim(native_language) <> '');
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_target_language_nonblank_check;
ALTER TABLE users ADD CONSTRAINT users_target_language_nonblank_check
    CHECK (btrim(target_language) <> '');

ALTER TABLE user_interests DROP CONSTRAINT IF EXISTS user_interests_interest_code_check;
ALTER TABLE user_interests ADD CONSTRAINT user_interests_interest_code_check
    CHECK (interest_code IN ('daily', 'travel', 'business', 'culture', 'science'));

ALTER TABLE vocab_items DROP CONSTRAINT IF EXISTS vocab_items_word_nonblank_check;
ALTER TABLE vocab_items ADD CONSTRAINT vocab_items_word_nonblank_check
    CHECK (btrim(word) <> '');
ALTER TABLE vocab_items DROP CONSTRAINT IF EXISTS vocab_items_translation_nonblank_check;
ALTER TABLE vocab_items ADD CONSTRAINT vocab_items_translation_nonblank_check
    CHECK (btrim(translation) <> '');
ALTER TABLE vocab_items DROP CONSTRAINT IF EXISTS vocab_items_stability_check;
ALTER TABLE vocab_items ADD CONSTRAINT vocab_items_stability_check
    CHECK (stability > 0.0 AND stability <= 36500.0);
ALTER TABLE vocab_items DROP CONSTRAINT IF EXISTS vocab_items_easiness_factor_check;
ALTER TABLE vocab_items ADD CONSTRAINT vocab_items_easiness_factor_check
    CHECK (easiness_factor >= 1.3 AND easiness_factor <= 10.0);
CREATE UNIQUE INDEX IF NOT EXISTS idx_vocab_items_user_lower_word
    ON vocab_items (user_id, LOWER(word));

ALTER TABLE exercises
    ADD COLUMN IF NOT EXISTS options JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS matching_pairs JSONB,
    ADD COLUMN IF NOT EXISTS audio_text TEXT,
    ADD COLUMN IF NOT EXISTS explanation TEXT,
    ADD COLUMN IF NOT EXISTS selection_mode VARCHAR(16) NOT NULL DEFAULT 'single',
    ADD COLUMN IF NOT EXISTS interest_codes JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS subtopics JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS requires_passage BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS requires_media BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS source_ref TEXT;

DO $$
BEGIN
    ALTER TABLE exercises ADD CONSTRAINT exercises_source_ref_key UNIQUE (source_ref);
EXCEPTION WHEN duplicate_table OR duplicate_object THEN NULL;
END $$;

ALTER TABLE exercises DROP CONSTRAINT IF EXISTS exercises_selection_mode_check;
ALTER TABLE exercises ADD CONSTRAINT exercises_selection_mode_check
    CHECK (selection_mode IN ('single', 'multiple'));

ALTER TABLE placement_sessions
    DROP CONSTRAINT IF EXISTS placement_sessions_questions_completed_check;
ALTER TABLE placement_sessions ADD CONSTRAINT placement_sessions_questions_completed_check
    CHECK (questions_completed BETWEEN 0 AND 30);

ALTER TABLE lesson_sessions
    ADD COLUMN IF NOT EXISTS perfect_count SMALLINT NOT NULL DEFAULT 0 CHECK (perfect_count >= 0),
    ADD COLUMN IF NOT EXISTS speaking_correct_count SMALLINT NOT NULL DEFAULT 0
        CHECK (speaking_correct_count >= 0);

ALTER TABLE economy_ledger DROP CONSTRAINT IF EXISTS economy_ledger_idempotency_key_key;
DO $$
BEGIN
    ALTER TABLE economy_ledger ADD CONSTRAINT economy_ledger_user_id_idempotency_key_key
        UNIQUE (user_id, idempotency_key);
EXCEPTION WHEN duplicate_table OR duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS crdt_device_watermarks (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id VARCHAR(128) NOT NULL CHECK (btrim(device_id) <> ''),
    xp_applied INTEGER NOT NULL DEFAULT 0 CHECK (xp_applied >= 0),
    gems_applied INTEGER NOT NULL DEFAULT 0 CHECK (gems_applied >= 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, device_id)
);

CREATE TABLE IF NOT EXISTS session_presets (
    id VARCHAR(64) PRIMARY KEY,
    title_ru TEXT NOT NULL,
    title_en TEXT NOT NULL,
    session_mode preset_session_mode NOT NULL,
    min_cefr_level cefr_level NOT NULL,
    recommended_for_levels JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(recommended_for_levels) = 'array'),
    interest_codes JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(interest_codes) = 'array'),
    target_duration_minutes SMALLINT NOT NULL CHECK (target_duration_minutes > 0),
    selection_config JSONB NOT NULL DEFAULT '{}'::jsonb
        CHECK (jsonb_typeof(selection_config) = 'object')
);

CREATE TABLE IF NOT EXISTS reading_passages (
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
    interest_codes JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(interest_codes) = 'array'),
    subtopics JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(subtopics) = 'array'),
    cefr_level cefr_level NOT NULL,
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
);

CREATE TABLE IF NOT EXISTS reading_question_groups (
    id VARCHAR(64) PRIMARY KEY,
    passage_id VARCHAR(64) NOT NULL REFERENCES reading_passages(id) ON DELETE CASCADE,
    sort_order SMALLINT NOT NULL CHECK (sort_order >= 0),
    question_type VARCHAR(64) NOT NULL,
    selection_mode VARCHAR(16) NOT NULL DEFAULT 'single'
        CHECK (selection_mode IN ('single', 'multiple')),
    instruction TEXT NOT NULL,
    context_title TEXT,
    context_text TEXT,
    has_word_bank BOOLEAN NOT NULL DEFAULT FALSE,
    requires_media BOOLEAN NOT NULL DEFAULT FALSE,
    media_status VARCHAR(32) NOT NULL DEFAULT 'not_required'
        CHECK (media_status IN ('not_required', 'missing_image_text_only', 'ready')),
    options JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(options) = 'array')
);

CREATE INDEX IF NOT EXISTS idx_reading_question_groups_passage
    ON reading_question_groups (passage_id, sort_order);

CREATE TABLE IF NOT EXISTS reading_questions (
    id VARCHAR(64) PRIMARY KEY,
    group_id VARCHAR(64) NOT NULL REFERENCES reading_question_groups(id) ON DELETE CASCADE,
    question_number SMALLINT NOT NULL CHECK (question_number > 0),
    text TEXT NOT NULL,
    options JSONB CHECK (options IS NULL OR jsonb_typeof(options) = 'array'),
    correct_answer TEXT NOT NULL,
    correct_answers JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(correct_answers) = 'array'),
    acceptable_answers JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(acceptable_answers) = 'array'),
    explanation TEXT,
    location_in_text TEXT,
    cefr_level cefr_level NOT NULL,
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
);

CREATE INDEX IF NOT EXISTS idx_reading_questions_group
    ON reading_questions (group_id, question_number);

CREATE TABLE IF NOT EXISTS reading_sessions (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    passage_id VARCHAR(64) NOT NULL REFERENCES reading_passages(id) ON DELETE RESTRICT,
    status VARCHAR(32) NOT NULL DEFAULT 'in_progress'
        CHECK (status IN ('in_progress', 'completed')),
    total_questions SMALLINT NOT NULL CHECK (total_questions > 0),
    correct_count SMALLINT NOT NULL DEFAULT 0 CHECK (correct_count >= 0),
    accuracy_ratio DOUBLE PRECISION NOT NULL DEFAULT 0.0 CHECK (accuracy_ratio BETWEEN 0.0 AND 1.0),
    xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (xp_earned >= 0),
    duration_seconds INTEGER NOT NULL DEFAULT 0 CHECK (duration_seconds >= 0),
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_reading_sessions_user_started
    ON reading_sessions (user_id, started_at DESC);

CREATE TABLE IF NOT EXISTS reading_session_answers (
    session_id UUID NOT NULL REFERENCES reading_sessions(id) ON DELETE CASCADE,
    question_id VARCHAR(64) NOT NULL REFERENCES reading_questions(id) ON DELETE RESTRICT,
    user_answer_json JSONB NOT NULL,
    is_correct BOOLEAN NOT NULL,
    answered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (session_id, question_id)
);

CREATE INDEX IF NOT EXISTS idx_lesson_session_items_exercise
    ON lesson_session_items (exercise_id);

CREATE INDEX IF NOT EXISTS idx_leagues_tier_cycle_ends
    ON leagues (tier, cycle_ends_at DESC);

CREATE INDEX IF NOT EXISTS idx_reading_session_answers_question
    ON reading_session_answers (question_id);
"""


async def _apply_and_seed(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)
    content_dir: Path = resolve_content_dir()
    await seed_content_from_directory(connection, content_dir)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply_and_seed)


def downgrade() -> None:
    raise NotImplementedError("Audit and reading schema cannot be downgraded cleanly")
