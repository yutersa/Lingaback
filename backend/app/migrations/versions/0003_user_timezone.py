import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0003_user_timezone"
down_revision: str | None = "0002_audit_fixes_and_reading"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
ALTER TABLE users
    ADD COLUMN IF NOT EXISTS timezone VARCHAR(64) NOT NULL DEFAULT 'UTC';

ALTER TABLE users DROP CONSTRAINT IF EXISTS users_timezone_check;
ALTER TABLE users ADD CONSTRAINT users_timezone_check
    CHECK (btrim(timezone) <> '' AND char_length(timezone) <= 64);
"""


async def _apply(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply)


def downgrade() -> None:
    raise NotImplementedError("User timezone column cannot be downgraded cleanly")
