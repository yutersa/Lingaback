import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0004_oauth_and_push_devices"
down_revision: str | None = "0003_user_timezone"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'auth_provider') THEN
        CREATE TYPE auth_provider AS ENUM ('google', 'vk');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'push_platform') THEN
        CREATE TYPE push_platform AS ENUM ('android', 'ios');
    END IF;
END
$$;

ALTER TABLE users ALTER COLUMN password_hash DROP NOT NULL;

CREATE TABLE IF NOT EXISTS user_auth_identities (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider auth_provider NOT NULL,
    provider_subject VARCHAR(255) NOT NULL CHECK (btrim(provider_subject) <> ''),
    provider_email VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (provider, provider_subject),
    UNIQUE (user_id, provider)
);

CREATE INDEX IF NOT EXISTS idx_user_auth_identities_user_id
    ON user_auth_identities (user_id);

CREATE TABLE IF NOT EXISTS user_push_devices (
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

CREATE INDEX IF NOT EXISTS idx_user_push_devices_user_active
    ON user_push_devices (user_id)
    WHERE notifications_enabled = TRUE;
"""


async def _apply(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply)


def downgrade() -> None:
    raise NotImplementedError("OAuth identities and push devices migration cannot be downgraded")
