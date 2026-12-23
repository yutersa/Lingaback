import asyncio

from alembic import context
from sqlalchemy import Connection, pool, text
from sqlalchemy.engine import make_url
from sqlalchemy.ext.asyncio import create_async_engine

from app.config import load_settings
from app.infrastructure.db.pool import split_sqlalchemy_asyncpg_dsn


def run_migrations(connection: Connection) -> None:
    with connection.begin():
        connection.execute(text("SELECT pg_advisory_xact_lock(794190262001)"))
        context.configure(connection=connection)
        with context.begin_transaction():
            context.run_migrations()


async def migrate() -> None:
    raw_dsn = load_settings().effective_migration_database_url
    clean_dsn, connect_args = split_sqlalchemy_asyncpg_dsn(raw_dsn)
    dsn = make_url(clean_dsn).set(drivername="postgresql+asyncpg")
    engine = create_async_engine(dsn, poolclass=pool.NullPool, connect_args=connect_args)
    try:
        async with engine.connect() as connection:
            await connection.run_sync(run_migrations)
    finally:
        await engine.dispose()


if context.is_offline_mode():
    raise RuntimeError("Yazykoved migrations require a live PostgreSQL database")

asyncio.run(migrate())
