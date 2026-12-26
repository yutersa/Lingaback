import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0007_phase_bc_features"
down_revision: str | None = "0006_security_and_quest_guards"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
ALTER TABLE vocab_items
    ADD COLUMN IF NOT EXISTS context_sentence TEXT;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'vocab_items_context_sentence_check'
    ) THEN
        ALTER TABLE vocab_items
            ADD CONSTRAINT vocab_items_context_sentence_check
            CHECK (context_sentence IS NULL OR char_length(context_sentence) <= 500);
    END IF;
END
$$;

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS last_streak_push_date DATE;

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS last_srs_push_date DATE;

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS vocab_practice_date DATE;

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS vocab_reviews_today SMALLINT NOT NULL DEFAULT 0;

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS vocab_hearts_earned_today SMALLINT NOT NULL DEFAULT 0;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'users_vocab_reviews_today_check'
    ) THEN
        ALTER TABLE users
            ADD CONSTRAINT users_vocab_reviews_today_check
            CHECK (vocab_reviews_today >= 0);
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'users_vocab_hearts_earned_today_check'
    ) THEN
        ALTER TABLE users
            ADD CONSTRAINT users_vocab_hearts_earned_today_check
            CHECK (vocab_hearts_earned_today >= 0);
    END IF;
END
$$;
"""


async def _apply(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply)


def downgrade() -> None:
    raise NotImplementedError("Phase B/C features migration cannot be downgraded")
