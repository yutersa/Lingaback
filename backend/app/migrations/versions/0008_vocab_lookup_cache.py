import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0008_vocab_lookup_cache"
down_revision: str | None = "0007_phase_bc_features"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
CREATE TABLE IF NOT EXISTS vocab_lookup_cache (
    normalized_query VARCHAR(120) PRIMARY KEY CHECK (btrim(normalized_query) <> ''),
    lemma VARCHAR(120),
    transcription VARCHAR(120),
    source VARCHAR(32) NOT NULL CHECK (source IN ('yandex_dict', 'wiktionary', 'mymemory')),
    suggestions JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(suggestions) = 'array'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
"""


async def _apply(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply)


def downgrade() -> None:
    raise NotImplementedError("Vocab lookup cache migration cannot be downgraded")
