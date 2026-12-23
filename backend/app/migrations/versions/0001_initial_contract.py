from pathlib import Path

import asyncpg
from alembic import op
from sqlalchemy.engine import AdaptedConnection

revision = "0001_initial_contract"
down_revision: str | None = None
branch_labels: tuple[str, ...] | None = None
depends_on: tuple[str, ...] | None = None


def _extract_ddl() -> str:
    schema_candidates = (
        Path("/contracts/schema_yazykoved.sql"),
        Path(__file__).resolve().parents[4] / "contracts" / "schema_yazykoved.sql",
    )
    schema = next(path for path in schema_candidates if path.is_file())
    content = schema.read_text(encoding="utf-8").strip()
    if content.startswith("BEGIN;\n"):
        statements = content.removeprefix("BEGIN;\n")
    else:
        before, begin, rest = content.partition("\nBEGIN;\n")
        if not begin:
            raise RuntimeError("Expected initial schema to be wrapped in BEGIN/COMMIT")
        statements = before + "\n" + rest
    if not statements.endswith("\nCOMMIT;"):
        raise RuntimeError("Expected initial schema to end with COMMIT;")
    return statements.removesuffix("\nCOMMIT;")


async def _apply_initial_schema(connection: asyncpg.Connection, ddl: str) -> None:
    users_table = await connection.fetchval("SELECT to_regclass('public.users')")
    if users_table is not None:
        return
    await connection.execute(ddl)


def upgrade() -> None:
    ddl = _extract_ddl()
    adapter = op.get_bind().connection.dbapi_connection
    if not isinstance(adapter, AdaptedConnection):
        raise RuntimeError("Yazykoved migrations require the asyncpg adapter")
    adapter.run_async(lambda connection: _apply_initial_schema(connection, ddl))


def downgrade() -> None:
    raise NotImplementedError("The initial Yazykoved schema cannot be downgraded without data loss")
