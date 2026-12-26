import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0006_security_and_quest_guards"
down_revision: str | None = "0005_placement_excluded_types"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
ALTER TABLE users
    ADD COLUMN IF NOT EXISTS email_verified_at TIMESTAMPTZ;

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS timezone_updated_at TIMESTAMPTZ;

UPDATE users
SET email_verified_at = created_at
WHERE email_verified_at IS NULL
  AND id IN (SELECT user_id FROM user_auth_identities);

DELETE FROM quests
WHERE id IN (
    SELECT id
    FROM (
        SELECT
            id,
            ROW_NUMBER() OVER (
                PARTITION BY user_id, action_type, expires_at
                ORDER BY reward_claimed DESC, is_completed DESC, current_amount DESC, id ASC
            ) AS rn
        FROM quests
    ) ranked
    WHERE ranked.rn > 1
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_quests_user_action_expires
    ON quests (user_id, action_type, expires_at);
"""


async def _apply(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply)


def downgrade() -> None:
    raise NotImplementedError("Security and quest guards migration cannot be downgraded")
