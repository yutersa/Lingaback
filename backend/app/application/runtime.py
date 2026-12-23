from typing import cast
from uuid import UUID

import asyncpg
import asyncpg.pool

from app.config import Settings
from app.errors import CatalogException
from app.infrastructure.db.idempotency import purge_expired_receipts as _purge_expired_receipts
from app.infrastructure.db.pool import DbConnection, DbPool, create_pool
from app.infrastructure.db.repositories import auth_repo

type AppDbPool = DbPool
type AppDbConnection = DbConnection


def is_database_pool(obj: object) -> bool:
    return isinstance(obj, asyncpg.Pool)


async def open_database_pool(settings: Settings) -> AppDbPool:
    try:
        return await create_pool(settings)
    except (asyncpg.PostgresError, TimeoutError, OSError) as exc:
        raise CatalogException("DATABASE_UNAVAILABLE") from exc


async def close_database_pool(pool: object) -> None:
    if isinstance(pool, asyncpg.Pool):
        await pool.close()


async def acquire_database_connection(
    pool: AppDbPool,
    *,
    timeout_seconds: float,
) -> AppDbConnection:
    try:
        return await pool.acquire(timeout=timeout_seconds)
    except (asyncpg.PostgresError, TimeoutError, OSError) as exc:
        raise CatalogException("DATABASE_UNAVAILABLE") from exc


async def release_database_connection(
    pool: AppDbPool,
    conn: AppDbConnection,
) -> None:
    await pool.release(cast("asyncpg.pool.PoolConnectionProxy", conn))


async def ping_database(pool: AppDbPool, *, timeout_seconds: float) -> None:
    try:
        async with pool.acquire(timeout=timeout_seconds) as conn:
            await conn.fetchval("SELECT 1", timeout=timeout_seconds)
    except (asyncpg.PostgresError, TimeoutError, OSError) as exc:
        raise CatalogException("DATABASE_UNAVAILABLE") from exc


async def purge_expired_receipts(pool: object, *, timeout_seconds: float) -> None:
    if not isinstance(pool, asyncpg.Pool):
        return
    typed_pool = cast("DbPool", pool)
    conn = await typed_pool.acquire(timeout=timeout_seconds)
    try:
        await _purge_expired_receipts(conn)
    finally:
        await typed_pool.release(conn)


async def is_session_active(
    conn: AppDbConnection,
    *,
    session_id: UUID,
    user_id: UUID,
) -> bool:
    return await auth_repo.is_session_active(conn, session_id=session_id, user_id=user_id)
