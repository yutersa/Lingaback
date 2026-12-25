import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0005_placement_excluded_types"
down_revision: str | None = "0004_oauth_and_push_devices"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
ALTER TABLE placement_sessions
    ADD COLUMN IF NOT EXISTS excluded_types JSONB NOT NULL DEFAULT '[]'::jsonb;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'placement_sessions_excluded_types_check'
    ) THEN
        ALTER TABLE placement_sessions
            ADD CONSTRAINT placement_sessions_excluded_types_check
            CHECK (jsonb_typeof(excluded_types) = 'array');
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
    raise NotImplementedError("Placement excluded_types migration cannot be downgraded")
