import json
from urllib.parse import parse_qsl, urlencode, urlsplit, urlunsplit

import asyncpg
import asyncpg.pool

from app.config import Settings

type DbPool = asyncpg.Pool
type DbConnection = asyncpg.Connection | asyncpg.pool.PoolConnectionProxy

_ASYNCPG_UNSUPPORTED_URI_PARAMS = frozenset({"channel_binding"})


def sanitize_asyncpg_dsn(dsn: str) -> str:
    parts = urlsplit(dsn)
    if not parts.query:
        return dsn
    filtered = [
        (key, value)
        for key, value in parse_qsl(parts.query, keep_blank_values=True)
        if key.lower() not in _ASYNCPG_UNSUPPORTED_URI_PARAMS
    ]
    return urlunsplit((parts.scheme, parts.netloc, parts.path, urlencode(filtered), parts.fragment))


def split_sqlalchemy_asyncpg_dsn(dsn: str) -> tuple[str, dict[str, object]]:
    cleaned = sanitize_asyncpg_dsn(dsn)
    parts = urlsplit(cleaned)
    query_pairs = parse_qsl(parts.query, keep_blank_values=True)
    connect_args: dict[str, object] = {}
    remaining: list[tuple[str, str]] = []
    for key, value in query_pairs:
        if key.lower() == "sslmode":
            connect_args["ssl"] = False if value.lower() == "disable" else value.lower()
        else:
            remaining.append((key, value))
    host = (parts.hostname or "").lower()
    if "-pooler" in host:
        connect_args["statement_cache_size"] = 0
    rebuilt = urlunsplit(
        (parts.scheme, parts.netloc, parts.path, urlencode(remaining), parts.fragment)
    )
    return rebuilt, connect_args


async def configure_connection(conn: asyncpg.Connection) -> None:
    await conn.set_type_codec(
        "json",
        encoder=json.dumps,
        decoder=json.loads,
        schema="pg_catalog",
    )
    await conn.set_type_codec(
        "jsonb",
        encoder=json.dumps,
        decoder=json.loads,
        schema="pg_catalog",
    )


async def create_pool(settings: Settings) -> DbPool:
    return await asyncpg.create_pool(
        dsn=sanitize_asyncpg_dsn(settings.database_url),
        min_size=settings.db_pool_min_size,
        max_size=settings.db_pool_max_size,
        timeout=settings.db_connect_timeout_seconds,
        command_timeout=settings.db_command_timeout_seconds,
        max_inactive_connection_lifetime=settings.db_max_inactive_connection_lifetime_seconds,
        statement_cache_size=settings.effective_statement_cache_size,
        init=configure_connection,
    )
