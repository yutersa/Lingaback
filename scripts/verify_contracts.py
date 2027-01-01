import json
import re
import sqlite3
import sys
from pathlib import Path
from typing import Final, cast

import yaml

ROOT: Final[Path] = Path(__file__).resolve().parent.parent
CONTRACTS_DIR: Final[Path] = ROOT / "contracts"

SCHEMA_SQL: Final[Path] = CONTRACTS_DIR / "schema_yazykoved.sql"
CLIENT_SQLITE_SQL: Final[Path] = CONTRACTS_DIR / "client_sqlite_schema.sql"
DRIFT_SCHEMA_FILE: Final[Path] = ROOT / "mobile" / "lib" / "core" / "database" / "schema.drift"
OPENAPI_YAML: Final[Path] = CONTRACTS_DIR / "openapi.yaml"
ERROR_CATALOG_JSON: Final[Path] = CONTRACTS_DIR / "error_catalog.json"
MOBILE_ERROR_CATALOG_JSON: Final[Path] = (
    ROOT / "mobile" / "assets" / "errors" / "error_catalog.json"
)

EXPECTED_PUBLIC_TABLES: Final[frozenset[str]] = frozenset(
    {
        "users",
        "auth_refresh_sessions",
        "auth_email_otp_codes",
        "content_error_reports",
        "user_interests",
        "user_auth_identities",
        "user_push_devices",
        "vocab_items",
        "vocab_lookup_cache",
        "exercises",
        "knowledge_nodes",
        "knowledge_prerequisites",
        "user_knowledge_mastery",
        "exercise_vocab_items",
        "exercise_knowledge_nodes",
        "placement_sessions",
        "lesson_sessions",
        "lesson_session_items",
        "economy_ledger",
        "quests",
        "leagues",
        "league_participants",
        "crdt_device_watermarks",
        "session_presets",
        "reading_passages",
        "reading_question_groups",
        "reading_questions",
        "reading_sessions",
        "reading_session_answers",
    }
)

EXPECTED_INTERNAL_TABLES: Final[frozenset[str]] = frozenset({"backend_internal.mutation_receipts"})

EXPECTED_PG_TRIGGERS: Final[frozenset[str]] = frozenset(
    {
        "trg_economy_ledger_immutable",
        "trg_economy_ledger_sync_balance",
    }
)

REQUIRED_SQL_TOKENS: Final[tuple[str, ...]] = (
    "DEFAULT uuidv7()",
    "CHECK (gems >= 0)",
    "CHECK (total_xp >= 0)",
    "CHECK (hearts BETWEEN 0 AND 5)",
    "CHECK (streak_freezes BETWEEN 0 AND 2)",
    "yazykoved.allow_ledger_delete",
)

FORBIDDEN_SQL_TOKENS: Final[tuple[str, ...]] = (
    "uuid_generate_v7",
    "pgcrypto",
)

EXPECTED_SQLITE_TABLES: Final[frozenset[str]] = frozenset(
    {
        "local_user_profile",
        "local_vocab_items",
        "cached_knowledge_nodes",
        "cached_knowledge_prerequisites",
        "local_knowledge_mastery",
        "cached_exercises",
        "local_lesson_sessions",
        "local_lesson_session_items",
        "cached_quests",
        "cached_league_snapshot",
        "local_crdt_counters",
        "offline_mutation_outbox",
        "cached_presets",
        "cached_reading_passages",
        "cached_reading_groups",
        "cached_reading_questions",
    }
)

EXPECTED_SQLITE_INDEXES: Final[frozenset[str]] = frozenset(
    {
        "idx_local_vocab_due",
        "idx_local_vocab_leech",
        "idx_local_vocab_user_lower_word",
        "idx_local_vocab_sync_status",
        "idx_local_mastery_user",
        "idx_cached_exercises_type_elo",
        "idx_local_lessons_user_state",
        "idx_local_lessons_user_started",
        "idx_cached_quests_user_expires",
        "idx_outbox_pending_schedule",
        "idx_cached_reading_passages_level",
        "idx_cached_reading_groups_passage",
        "idx_cached_reading_questions_group",
    }
)

REQUIRED_SQLITE_PRAGMAS: Final[tuple[str, ...]] = (
    "PRAGMA foreign_keys = ON;",
    "PRAGMA journal_mode = WAL;",
    "PRAGMA synchronous = NORMAL;",
)

SQLITE_NEGATIVE_PROBES: Final[tuple[tuple[str, str], ...]] = (
    (
        "negative_gems",
        "INSERT INTO local_user_profile "
        "(user_id, email, display_name, last_heart_regen_at_ms, gems, updated_at_ms) "
        "VALUES ('u-1', 'a@b.c', 'A', 1000, -1, 1000);",
    ),
    (
        "hearts_above_max",
        "INSERT INTO local_user_profile "
        "(user_id, email, display_name, last_heart_regen_at_ms, hearts, updated_at_ms) "
        "VALUES ('u-2', 'b@b.c', 'B', 1000, 6, 1000);",
    ),
    (
        "streak_freezes_above_max",
        "INSERT INTO local_user_profile "
        "(user_id, email, display_name, last_heart_regen_at_ms, streak_freezes, updated_at_ms) "
        "VALUES ('u-3', 'c@b.c', 'C', 1000, 3, 1000);",
    ),
    (
        "invalid_cefr_level",
        "INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms) "
        "VALUES ('n-bad', 'bad_code', 'Bad', 'Z9', 1000);",
    ),
    (
        "invalid_exercise_type",
        "INSERT INTO cached_exercises "
        "(id, exercise_type, topic, question, difficulty_elo, cefr_level, updated_at_ms) "
        "VALUES ('e-bad', 'invalid', 'daily', 'Q?', 1000, 'A1', 1000);",
    ),
    (
        "self_referencing_prerequisite",
        "INSERT INTO cached_knowledge_prerequisites (node_id, prerequisite_id) "
        "VALUES ('n-valid', 'n-valid');",
    ),
)

PG_ENUM_TO_OPENAPI_SCHEMA: Final[dict[str, str]] = {
    "cefr_level": "CefrLevel",
    "subscription_tier": "SubscriptionTier",
    "exercise_type": "ExerciseType",
    "lesson_state": "LessonState",
    "quest_action_type": "QuestActionType",
    "league_tier": "LeagueTier",
    "league_zone": "LeagueZone",
    "economy_operation_type": "EconomyOperationType",
    "srs_algorithm_mode": "SrsAlgorithmMode",
    "user_session_mode": "UserSessionMode",
    "preset_session_mode": "PresetSessionMode",
    "auth_provider": "AuthProvider",
    "push_platform": "PushPlatform",
}

PG_ENUM_TO_SQLITE_COLUMNS: Final[dict[str, tuple[str, ...]]] = {
    "cefr_level": ("current_level", "cefr_level", "min_cefr_level"),
    "subscription_tier": ("subscription_tier",),
    "exercise_type": ("exercise_type",),
    "lesson_state": ("state",),
    "quest_action_type": ("action_type",),
    "league_tier": ("tier",),
    "league_zone": ("zone",),
    "srs_algorithm_mode": ("preferred_srs_mode",),
    "user_session_mode": ("preferred_session_mode",),
    "preset_session_mode": ("session_mode",),
}

IDEMPOTENCY_EXEMPT_OPERATIONS: Final[frozenset[str]] = frozenset(
    {
        "loginAccount",
        "oauthLogin",
        "refreshAccessToken",
        "logoutSession",
        "requestEmailVerification",
        "confirmEmailVerification",
        "requestPasswordReset",
        "confirmPasswordReset",
    }
)

HTTP_METHODS: Final[frozenset[str]] = frozenset({"get", "post", "put", "patch", "delete"})
MUTATING_METHODS: Final[frozenset[str]] = frozenset({"post", "put", "patch", "delete"})
EXPECTED_OPENAPI_PATHS: Final[int] = 47
EXPECTED_OPENAPI_OPERATIONS: Final[int] = 51
MIN_ERROR_CODES: Final[int] = 41
REQUIRED_ERROR_FIELDS: Final[frozenset[str]] = frozenset(
    {
        "code",
        "http_status",
        "domain",
        "retryable",
        "client_action",
        "description_en",
        "ui_message_ru",
        "ui_message_en",
    }
)


def _as_dict(value: object) -> dict[str, object] | None:
    if not isinstance(value, dict):
        return None
    raw = cast(dict[object, object], value)
    return {str(k): v for k, v in raw.items()}


def _as_list(value: object) -> list[object] | None:
    if not isinstance(value, list):
        return None
    return cast(list[object], value)


def _strip_sql_comments(sql: str) -> str:
    return re.sub(r"--[^\n]*", "", sql)


def _strip_pragmas(sql: str) -> str:
    lines = [
        line
        for line in sql.splitlines()
        if not re.match(r"^\s*PRAGMA\s+[^;]+;\s*$", line, re.IGNORECASE)
    ]
    return "\n".join(lines).strip()


def _normalize_ddl(sql: str) -> str:
    return re.sub(r"\s+", " ", sql).strip()


def _parse_pg_enums(clean_sql: str) -> dict[str, list[str]]:
    pattern = re.compile(
        r"CREATE\s+TYPE\s+([a-z0-9_]+)\s+AS\s+ENUM\s*\(([^)]+)\)\s*;",
        re.IGNORECASE | re.DOTALL,
    )
    enums: dict[str, list[str]] = {}
    for match in pattern.finditer(clean_sql):
        enum_name = match.group(1).lower()
        values = [v.strip().strip("'") for v in match.group(2).split(",") if v.strip()]
        enums[enum_name] = values
    return enums


def _parse_sqlite_enum_checks(sql: str) -> dict[str, list[list[str]]]:
    pattern = re.compile(
        r"CHECK\s*\(\s*([a-z0-9_]+)\s+IN\s*\(([^)]+)\)\s*\)",
        re.IGNORECASE | re.DOTALL,
    )
    checks: dict[str, list[list[str]]] = {}
    for match in pattern.finditer(sql):
        col_name = match.group(1).lower()
        raw_vals = [v.strip() for v in match.group(2).split(",") if v.strip()]
        if not all(v.startswith("'") and v.endswith("'") for v in raw_vals):
            continue
        values = [v[1:-1] for v in raw_vals]
        checks.setdefault(col_name, []).append(values)
    return checks


def _check_sql_tables(clean_sql: str) -> str | None:
    found = set(
        re.findall(
            r"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?([a-z0-9_.]+)\s*\(",
            clean_sql,
            re.IGNORECASE,
        )
    )
    expected = EXPECTED_PUBLIC_TABLES | EXPECTED_INTERNAL_TABLES
    missing = expected - found
    extra = found - expected
    if missing or extra:
        return f"Table mismatch: missing={sorted(missing)}, extra={sorted(extra)}"
    return None


def verify_postgres_schema() -> tuple[bool, str, dict[str, list[str]]]:
    if not SCHEMA_SQL.exists():
        return False, f"Missing {SCHEMA_SQL}", {}

    clean_sql = _strip_sql_comments(SCHEMA_SQL.read_text(encoding="utf-8"))
    table_err = _check_sql_tables(clean_sql)
    if table_err is not None:
        return False, table_err, {}

    pg_enums = _parse_pg_enums(clean_sql)
    expected_enums = set(PG_ENUM_TO_OPENAPI_SCHEMA.keys())
    if set(pg_enums.keys()) != expected_enums:
        missing_e = sorted(expected_enums - set(pg_enums.keys()))
        extra_e = sorted(set(pg_enums.keys()) - expected_enums)
        return False, f"ENUM mismatch: missing={missing_e}, extra={extra_e}", {}

    found_triggers = set(re.findall(r"CREATE\s+TRIGGER\s+([a-z0-9_]+)", clean_sql, re.IGNORECASE))
    missing_triggers = EXPECTED_PG_TRIGGERS - found_triggers
    if missing_triggers:
        return False, f"Missing triggers: {sorted(missing_triggers)}", {}

    for token in REQUIRED_SQL_TOKENS:
        if token not in clean_sql:
            return False, f"Missing required SQL invariant: {token}", {}

    for forbidden in FORBIDDEN_SQL_TOKENS:
        if forbidden in clean_sql:
            return False, f"Legacy SQL token forbidden on PostgreSQL 19: {forbidden}", {}

    return (
        True,
        f"PostgreSQL 19 DDL valid ({len(EXPECTED_PUBLIC_TABLES)} public tables + "
        f"{len(EXPECTED_INTERNAL_TABLES)} internal table, {len(pg_enums)} ENUMs, "
        f"{len(found_triggers)} triggers)",
        pg_enums,
    )


def _check_sqlite_drift_parity(sqlite_raw: str, drift_raw: str) -> str | None:
    if re.search(r"^\s*PRAGMA\s+", drift_raw, re.IGNORECASE | re.MULTILINE):
        return "schema.drift must not contain top-level PRAGMA statements"
    for pragma in REQUIRED_SQLITE_PRAGMAS:
        if pragma not in sqlite_raw:
            return f"client_sqlite_schema.sql missing required pragma: {pragma}"
    sqlite_body = _strip_pragmas(sqlite_raw)
    drift_body = drift_raw.strip()
    if sqlite_body != drift_body or _normalize_ddl(sqlite_body) != _normalize_ddl(drift_body):
        return "DDL drift detected between contracts/client_sqlite_schema.sql and schema.drift"
    return None


def _run_sqlite_negative_probes(conn: sqlite3.Connection) -> str | None:
    conn.execute(
        "INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms) "
        "VALUES ('n-valid', 'valid_code', 'Valid', 'A1', 1000);"
    )
    for probe_name, sql_stmt in SQLITE_NEGATIVE_PROBES:
        try:
            conn.execute(sql_stmt)
        except sqlite3.IntegrityError:
            continue
        return f"SQLite CHECK probe '{probe_name}' unexpectedly succeeded"
    return None


def _inspect_sqlite_objects(conn: sqlite3.Connection) -> str | None:
    tables = frozenset(
        str(row[0])
        for row in conn.execute(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%';"
        ).fetchall()
    )
    if tables != EXPECTED_SQLITE_TABLES:
        missing = sorted(EXPECTED_SQLITE_TABLES - tables)
        extra = sorted(tables - EXPECTED_SQLITE_TABLES)
        return f"SQLite table mismatch: missing={missing}, extra={extra}"

    indexes = frozenset(
        str(row[0])
        for row in conn.execute(
            "SELECT name FROM sqlite_master "
            "WHERE type = 'index' AND name NOT LIKE 'sqlite_autoindex_%';"
        ).fetchall()
    )
    if indexes != EXPECTED_SQLITE_INDEXES:
        missing_idx = sorted(EXPECTED_SQLITE_INDEXES - indexes)
        extra_idx = sorted(indexes - EXPECTED_SQLITE_INDEXES)
        return f"SQLite index mismatch: missing={missing_idx}, extra={extra_idx}"

    fk_violations = conn.execute("PRAGMA foreign_key_check;").fetchall()
    if fk_violations:
        return f"PRAGMA foreign_key_check failed: {fk_violations}"
    return None


def verify_sqlite_schema() -> tuple[bool, str, dict[str, list[list[str]]]]:
    if not CLIENT_SQLITE_SQL.exists():
        return False, f"Missing {CLIENT_SQLITE_SQL}", {}
    if not DRIFT_SCHEMA_FILE.exists():
        return False, f"Missing {DRIFT_SCHEMA_FILE}", {}

    sqlite_raw = CLIENT_SQLITE_SQL.read_text(encoding="utf-8")
    drift_raw = DRIFT_SCHEMA_FILE.read_text(encoding="utf-8")
    parity_err = _check_sqlite_drift_parity(sqlite_raw, drift_raw)
    if parity_err is not None:
        return False, parity_err, {}

    conn = sqlite3.connect(":memory:")
    try:
        conn.executescript(sqlite_raw)
        obj_err = _inspect_sqlite_objects(conn)
        if obj_err is not None:
            return False, obj_err, {}
        probe_err = _run_sqlite_negative_probes(conn)
        if probe_err is not None:
            return False, probe_err, {}
    except sqlite3.Error as exc:
        return False, f"SQLite execution error: {exc}", {}
    finally:
        conn.close()

    sqlite_checks = _parse_sqlite_enum_checks(sqlite_raw)
    return (
        True,
        f"SQLite 3 + Drift schema valid ({len(EXPECTED_SQLITE_TABLES)} tables, "
        f"{len(EXPECTED_SQLITE_INDEXES)} indexes, {len(SQLITE_NEGATIVE_PROBES)} negative probes, "
        "1:1 schema.drift parity)",
        sqlite_checks,
    )


def _collect_refs_and_nullables(
    node: object,
    refs: list[str],
    nullables: list[str],
    path: str = "",
) -> None:
    node_dict = _as_dict(node)
    if node_dict is not None:
        for key, value in node_dict.items():
            if key == "$ref" and isinstance(value, str):
                refs.append(value)
            if key == "nullable":
                nullables.append(path)
            _collect_refs_and_nullables(value, refs, nullables, f"{path}.{key}")
        return
    node_list = _as_list(node)
    if node_list is not None:
        for idx, item in enumerate(node_list):
            _collect_refs_and_nullables(item, refs, nullables, f"{path}[{idx}]")


def _resolve_json_pointer(doc: dict[str, object], ref: str) -> bool:
    if not ref.startswith("#/"):
        return False
    curr: object = doc
    for part in ref[2:].split("/"):
        unescaped = part.replace("~1", "/").replace("~0", "~")
        curr_dict = _as_dict(curr)
        if curr_dict is None or unescaped not in curr_dict:
            return False
        curr = curr_dict[unescaped]
    return True


def _has_idempotency_header(op: dict[str, object]) -> bool:
    params = _as_list(op.get("parameters"))
    if params is None:
        return False
    for param in params:
        param_dict = _as_dict(param)
        if param_dict is None:
            continue
        if (
            param_dict.get("$ref") == "#/components/parameters/IdempotencyKeyHeader"
            or param_dict.get("name") == "Idempotency-Key"
        ):
            return True
    return False


def _validate_operation(
    path_str: str,
    method: str,
    op: object,
    operation_ids: set[str],
) -> str | None:
    op_dict = _as_dict(op)
    if op_dict is None:
        return f"Operation {method.upper()} {path_str} must be an object"
    op_id = op_dict.get("operationId")
    if not isinstance(op_id, str) or not op_id:
        return f"Missing operationId on {method.upper()} {path_str}"
    if op_id in operation_ids:
        return f"Duplicate operationId '{op_id}'"
    operation_ids.add(op_id)
    if (
        method in MUTATING_METHODS
        and op_id not in IDEMPOTENCY_EXEMPT_OPERATIONS
        and not _has_idempotency_header(op_dict)
    ):
        return f"Mutating endpoint {method.upper()} {path_str} ({op_id}) missing Idempotency-Key"
    return None


def _validate_openapi_paths(paths: dict[str, object]) -> tuple[str | None, int]:
    if len(paths) != EXPECTED_OPENAPI_PATHS:
        return f"Expected {EXPECTED_OPENAPI_PATHS} OpenAPI paths, found {len(paths)}", 0
    operation_ids: set[str] = set()
    for path_str, path_item in paths.items():
        path_dict = _as_dict(path_item)
        if path_dict is None:
            return f"Path item '{path_str}' must be an object", 0
        for method_raw, op in path_dict.items():
            method = method_raw.lower()
            if method not in HTTP_METHODS:
                continue
            err = _validate_operation(path_str, method, op, operation_ids)
            if err is not None:
                return err, 0
    if len(operation_ids) != EXPECTED_OPENAPI_OPERATIONS:
        return (
            f"Expected {EXPECTED_OPENAPI_OPERATIONS} operations, found {len(operation_ids)}",
            len(operation_ids),
        )
    return None, len(operation_ids)


def verify_openapi_contract() -> tuple[bool, str, dict[str, object]]:
    if not OPENAPI_YAML.exists():
        return False, f"Missing {OPENAPI_YAML}", {}
    loaded: object = yaml.safe_load(OPENAPI_YAML.read_text(encoding="utf-8"))
    data = _as_dict(loaded)
    if data is None:
        return False, "OpenAPI root must be a mapping", {}
    if str(data.get("openapi", "")) != "3.1.0":
        return False, f"Expected OpenAPI 3.1.0, found {data.get('openapi')}", {}

    refs: list[str] = []
    nullables: list[str] = []
    _collect_refs_and_nullables(data, refs, nullables)
    if nullables:
        return False, f"Forbidden OpenAPI 3.0 'nullable' keyword at: {nullables[:5]}", {}
    broken_refs = [r for r in refs if not _resolve_json_pointer(data, r)]
    if broken_refs:
        return False, f"Broken $ref pointers: {broken_refs}", {}

    paths = _as_dict(data.get("paths"))
    if paths is None:
        return False, "OpenAPI paths missing or invalid", {}
    path_err, op_count = _validate_openapi_paths(paths)
    if path_err is not None:
        return False, path_err, {}

    return (
        True,
        f"OpenAPI 3.1.0 valid ({len(paths)} paths, {op_count} operations, {len(refs)} $refs)",
        data,
    )


def _validate_error_entry(
    code: str,
    detail: object,
    allowed_actions: set[str],
) -> tuple[str | None, str]:
    detail_dict = _as_dict(detail)
    if detail_dict is None:
        return f"Error '{code}' must be an object", ""
    missing = REQUIRED_ERROR_FIELDS - set(detail_dict.keys())
    if missing:
        return f"Error '{code}' missing fields: {sorted(missing)}", ""
    if detail_dict["code"] != code:
        return f"Error key '{code}' does not match inner code '{detail_dict['code']}'", ""
    action = detail_dict["client_action"]
    if not isinstance(action, str) or action not in allowed_actions:
        return f"Error '{code}' has invalid client_action '{action}'", ""
    status = detail_dict["http_status"]
    if isinstance(status, bool) or not isinstance(status, int) or not (400 <= status <= 599):
        return f"Error '{code}' has invalid http_status: {status}", ""
    if not isinstance(detail_dict["retryable"], bool):
        return f"Error '{code}' retryable must be boolean", ""
    desc = detail_dict["description_en"]
    ui_ru = detail_dict["ui_message_ru"]
    ui_en = detail_dict["ui_message_en"]
    has_desc = isinstance(desc, str) and bool(desc.strip())
    has_ui_ru = isinstance(ui_ru, str) and bool(ui_ru.strip())
    has_ui_en = isinstance(ui_en, str) and bool(ui_en.strip())
    if not has_desc or not has_ui_ru or not has_ui_en:
        return f"Error '{code}' has empty description_en, ui_message_ru, or ui_message_en", ""
    return None, str(detail_dict["domain"])


def _check_mobile_error_catalog_mirror(canonical_text: str) -> str | None:
    if not MOBILE_ERROR_CATALOG_JSON.exists():
        return f"Missing mobile mirror {MOBILE_ERROR_CATALOG_JSON}"
    mirror_text = MOBILE_ERROR_CATALOG_JSON.read_text(encoding="utf-8")
    if mirror_text != canonical_text:
        return (
            "Drift detected between contracts/error_catalog.json and "
            "mobile/assets/errors/error_catalog.json"
        )
    return None


def verify_error_catalog() -> tuple[bool, str, dict[str, object]]:
    if not ERROR_CATALOG_JSON.exists():
        return False, f"Missing {ERROR_CATALOG_JSON}", {}
    canonical_text = ERROR_CATALOG_JSON.read_text(encoding="utf-8")
    mirror_err = _check_mobile_error_catalog_mirror(canonical_text)
    if mirror_err is not None:
        return False, mirror_err, {}
    loaded: object = json.loads(canonical_text)
    data = _as_dict(loaded)
    if data is None:
        return False, "Error catalog root must be an object", {}
    actions_raw = _as_list(data.get("allowed_client_actions"))
    errors_raw = _as_dict(data.get("errors"))
    if actions_raw is None or errors_raw is None:
        return False, "Error catalog missing allowed_client_actions or errors", {}
    allowed_actions = {str(item) for item in actions_raw}
    if len(errors_raw) < MIN_ERROR_CODES:
        return False, f"Expected >= {MIN_ERROR_CODES} error codes, found {len(errors_raw)}", {}

    domains: set[str] = set()
    for raw_code, detail in errors_raw.items():
        err, domain = _validate_error_entry(raw_code, detail, allowed_actions)
        if err is not None:
            return False, err, {}
        domains.add(domain)

    return (
        True,
        f"Error catalog valid ({len(errors_raw)} error codes across {len(domains)} domains, "
        "1:1 mobile asset mirror)",
        data,
    )


def _get_openapi_schemas(openapi_doc: dict[str, object]) -> dict[str, object]:
    components = _as_dict(openapi_doc.get("components"))
    if components is None:
        return {}
    schemas = _as_dict(components.get("schemas"))
    return schemas if schemas is not None else {}


def _get_error_examples(schemas: dict[str, object]) -> list[str]:
    err_schema = _as_dict(schemas.get("ErrorResponse"))
    if err_schema is None:
        return []
    props = _as_dict(err_schema.get("properties"))
    if props is None:
        return []
    err_code = _as_dict(props.get("error_code"))
    if err_code is None:
        return []
    examples = _as_list(err_code.get("examples"))
    if examples is None:
        return []
    return [str(item) for item in examples]


def _verify_sqlite_enum_parity(
    pg_enums: dict[str, list[str]],
    sqlite_checks: dict[str, list[list[str]]],
) -> str | None:
    for pg_enum_name, sqlite_cols in PG_ENUM_TO_SQLITE_COLUMNS.items():
        pg_values = pg_enums.get(pg_enum_name, [])
        for col_name in sqlite_cols:
            occurrences = sqlite_checks.get(col_name)
            if not occurrences:
                return f"SQLite CHECK missing for PG ENUM '{pg_enum_name}' column '{col_name}'"
            for sql_values in occurrences:
                if sql_values != pg_values:
                    return (
                        f"SQLite ENUM drift on '{col_name}': "
                        f"PG {pg_enum_name}={pg_values} vs SQLite={sql_values}"
                    )
    return None


def verify_cross_contract_parity(
    pg_enums: dict[str, list[str]],
    sqlite_checks: dict[str, list[list[str]]],
    openapi_doc: dict[str, object],
    error_catalog: dict[str, object],
) -> tuple[bool, str]:
    schemas = _get_openapi_schemas(openapi_doc)
    for pg_enum_name, oa_schema_name in PG_ENUM_TO_OPENAPI_SCHEMA.items():
        pg_values = pg_enums.get(pg_enum_name, [])
        oa_schema = _as_dict(schemas.get(oa_schema_name))
        oa_values = oa_schema.get("enum") if oa_schema is not None else None
        if pg_values != oa_values:
            return (
                False,
                f"ENUM drift: {pg_enum_name}={pg_values} vs {oa_schema_name}={oa_values}",
            )

    sqlite_err = _verify_sqlite_enum_parity(pg_enums, sqlite_checks)
    if sqlite_err is not None:
        return False, sqlite_err

    errors_raw = _as_dict(error_catalog.get("errors"))
    catalog_codes: set[str] = set(errors_raw.keys()) if errors_raw is not None else set()
    examples = _get_error_examples(schemas)
    if not examples:
        return False, "OpenAPI ErrorResponse.error_code must declare examples"
    for example_code in examples:
        if example_code not in catalog_codes:
            return False, f"OpenAPI ErrorResponse example '{example_code}' not in error_catalog"

    return (
        True,
        f"100% parity verified ({len(PG_ENUM_TO_OPENAPI_SCHEMA)} PG<->OpenAPI ENUMs, "
        f"{len(PG_ENUM_TO_SQLITE_COLUMNS)} PG<->SQLite ENUMs, "
        f"{len(examples)} ErrorResponse examples)",
    )


def main() -> int:
    pg_ok, pg_msg, pg_enums = verify_postgres_schema()
    print(f"[{'PASS' if pg_ok else 'FAIL'}] 1. PostgreSQL 19 DDL: {pg_msg}")

    sq_ok, sq_msg, sqlite_checks = verify_sqlite_schema()
    print(f"[{'PASS' if sq_ok else 'FAIL'}] 2. Client SQLite & Drift Schema: {sq_msg}")

    oa_ok, oa_msg, openapi_doc = verify_openapi_contract()
    print(f"[{'PASS' if oa_ok else 'FAIL'}] 3. OpenAPI 3.1.0 Contract: {oa_msg}")

    ec_ok, ec_msg, error_catalog = verify_error_catalog()
    print(f"[{'PASS' if ec_ok else 'FAIL'}] 4. Error Catalog JSON: {ec_msg}")

    all_passed = pg_ok and sq_ok and oa_ok and ec_ok
    if all_passed:
        parity_ok, parity_msg = verify_cross_contract_parity(
            pg_enums, sqlite_checks, openapi_doc, error_catalog
        )
        print(f"[{'PASS' if parity_ok else 'FAIL'}] 5. Cross-Contract Parity: {parity_msg}")
        all_passed = all_passed and parity_ok

    if all_passed:
        print("Result: ALL CONTRACT CHECKS PASSED")
        return 0
    print("Result: CONTRACT VERIFICATION FAILED")
    return 1


if __name__ == "__main__":
    sys.exit(main())
