import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0009_perf_indexes_and_c1_c2_grammar"
down_revision: str | None = "0008_vocab_lookup_cache"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
CREATE INDEX IF NOT EXISTS idx_quests_user_expires
    ON quests (user_id, expires_at DESC);

CREATE INDEX IF NOT EXISTS idx_reading_sessions_user_passage
    ON reading_sessions (user_id, passage_id, status);

CREATE INDEX IF NOT EXISTS idx_lesson_sessions_user_active
    ON lesson_sessions (user_id, started_at DESC)
    WHERE state <> 'completed';

CREATE INDEX IF NOT EXISTS idx_auth_refresh_sessions_expires
    ON auth_refresh_sessions (expires_at);

INSERT INTO knowledge_nodes (id, code, title, cefr_level) VALUES
    ('01900000-0000-7000-8000-000000000011', 'mixed_conditionals', 'Mixed Conditionals', 'C1'),
    ('01900000-0000-7000-8000-000000000012', 'participle_clauses', 'Participle Clauses', 'C1'),
    ('01900000-0000-7000-8000-000000000013', 'inversion_emphasis', 'Inversion & Emphasis', 'C2'),
    (
        '01900000-0000-7000-8000-000000000014',
        'cleft_sentences',
        'Cleft Sentences & Subjunctive',
        'C2'
    )
ON CONFLICT DO NOTHING;

INSERT INTO knowledge_prerequisites (node_id, prerequisite_id) VALUES
    ('01900000-0000-7000-8000-000000000011', '01900000-0000-7000-8000-000000000009'),
    ('01900000-0000-7000-8000-000000000012', '01900000-0000-7000-8000-000000000010'),
    ('01900000-0000-7000-8000-000000000013', '01900000-0000-7000-8000-000000000011'),
    ('01900000-0000-7000-8000-000000000014', '01900000-0000-7000-8000-000000000012')
ON CONFLICT DO NOTHING;
"""


async def _apply(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply)


def downgrade() -> None:
    raise NotImplementedError("Perf indexes and C1-C2 grammar migration cannot be downgraded")
