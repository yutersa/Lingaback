import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0011_content_error_reports"
down_revision: str | None = "0010_email_otp_codes"
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None

_IDEMPOTENT_DDL = """
CREATE TABLE IF NOT EXISTS content_error_reports (
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content_kind VARCHAR(32) NOT NULL CHECK (
        content_kind IN ('exercise', 'reading_passage', 'reading_question')
    ),
    content_id VARCHAR(128) NOT NULL,
    reason VARCHAR(32) NOT NULL CHECK (
        reason IN ('typo', 'wrong_answer', 'audio_issue', 'unclear_prompt', 'other')
    ),
    comment TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_content_error_reports_content
    ON content_error_reports (content_kind, content_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_content_error_reports_user_created
    ON content_error_reports (user_id, created_at DESC);
"""


async def _apply(connection: asyncpg.Connection) -> None:
    await connection.execute(_IDEMPOTENT_DDL)


def upgrade() -> None:
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(_apply)


def downgrade() -> None:
    raise NotImplementedError("Content error reports migration cannot be downgraded")
