import json
from typing import Final, cast

import asyncpg
import yaml
from fastapi import FastAPI

from app.api.errors import ErrorCatalog
from app.config import Settings
from app.infrastructure.db.pool import sanitize_asyncpg_dsn, split_sqlalchemy_asyncpg_dsn
from tests.integration.conftest import CONTRACTS_DIR, has_cyrillic

HTTP_METHODS: Final[frozenset[str]] = frozenset({"get", "post", "put", "patch", "delete"})


def _extract_path_operations(paths_obj: object) -> set[tuple[str, str]]:
    assert isinstance(paths_obj, dict)
    paths = cast(dict[object, object], paths_obj)
    operations: set[tuple[str, str]] = set()
    for path_str, path_item in paths.items():
        if not isinstance(path_item, dict):
            continue
        methods = cast(dict[object, object], path_item)
        for method_raw in methods:
            method = str(method_raw).lower()
            if method in HTTP_METHODS:
                operations.add((str(path_str), method))
    return operations


async def test_live_fastapi_openapi_matches_contract_paths_and_methods(
    live_app: FastAPI,
) -> None:
    contract_raw: object = yaml.safe_load(
        (CONTRACTS_DIR / "openapi.yaml").read_text(encoding="utf-8")
    )
    assert isinstance(contract_raw, dict)
    contract_doc = cast(dict[object, object], contract_raw)
    contract_ops = _extract_path_operations(contract_doc.get("paths"))
    assert len(contract_ops) == 41

    live_schema = live_app.openapi()
    live_ops = _extract_path_operations(live_schema.get("paths"))

    missing = sorted(contract_ops - live_ops)
    extra = sorted(live_ops - contract_ops)
    assert not missing, f"Missing OpenAPI operations in live FastAPI app: {missing}"
    assert not extra, f"Undocumented operations in live FastAPI app: {extra}"


async def test_error_catalog_loads_every_contract_code_into_app_state(
    live_app: FastAPI,
) -> None:
    catalog_raw: object = json.loads(
        (CONTRACTS_DIR / "error_catalog.json").read_text(encoding="utf-8")
    )
    assert isinstance(catalog_raw, dict)
    catalog_doc = cast(dict[object, object], catalog_raw)
    errors_raw = catalog_doc["errors"]
    assert isinstance(errors_raw, dict)
    contract_errors = cast(dict[object, object], errors_raw)
    assert len(contract_errors) >= 41

    loaded: object = getattr(live_app.state, "error_catalog", None)
    assert isinstance(loaded, ErrorCatalog)

    for code_raw, expected_raw in contract_errors.items():
        code = str(code_raw)
        assert isinstance(expected_raw, dict)
        expected = cast(dict[object, object], expected_raw)
        assert code in loaded, f"Error code {code} missing from app.state.error_catalog"
        entry = loaded[code]
        assert entry.code == expected["code"]
        assert entry.http_status == expected["http_status"]
        assert entry.domain == expected["domain"]
        assert entry.retryable is expected["retryable"]
        assert entry.client_action == expected["client_action"]
        assert entry.ui_message_ru == expected["ui_message_ru"]
        assert has_cyrillic(entry.ui_message_ru)


async def test_postgres_19_native_uuidv7_and_neon_dsn_compatibility(
    db_conn: asyncpg.Connection,
) -> None:
    version_num: int = await db_conn.fetchval("SELECT current_setting('server_version_num')::int")
    assert version_num >= 190000

    generated_ver: int = await db_conn.fetchval("SELECT uuid_extract_version(uuidv7())")
    assert generated_ver == 7

    pooled_neon = (
        "postgresql://user:pass@ep-cool-pooler.eu-central-1.aws.neon.tech/neondb"
        "?sslmode=require&channel_binding=require"
    )
    direct_neon = "postgresql://user:pass@ep-cool.eu-central-1.aws.neon.tech/neondb?sslmode=require"
    assert "channel_binding" not in sanitize_asyncpg_dsn(pooled_neon)
    assert "sslmode=require" in sanitize_asyncpg_dsn(pooled_neon)

    sa_dsn, sa_connect_args = split_sqlalchemy_asyncpg_dsn(pooled_neon)
    assert "sslmode" not in sa_dsn
    assert "channel_binding" not in sa_dsn
    assert sa_connect_args["ssl"] == "require"
    assert sa_connect_args["statement_cache_size"] == 0

    pooled_settings = Settings(
        database_url=pooled_neon,
        migration_database_url=direct_neon,
        db_pool_min_size=0,
    )
    assert pooled_settings.effective_statement_cache_size == 0
    assert pooled_settings.effective_migration_database_url == direct_neon

    direct_settings = Settings(database_url=direct_neon, db_statement_cache_size=None)
    assert direct_settings.effective_statement_cache_size == 100
    assert direct_settings.effective_migration_database_url == direct_neon
