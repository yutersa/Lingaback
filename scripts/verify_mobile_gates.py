import argparse
import json
import re
import sys
from collections.abc import Callable
from pathlib import Path
from typing import Final, cast

import yaml

PACKAGE_PREFIX: Final[str] = "package:yazykoved_mobile/"
MIN_DART_SDK: Final[tuple[int, int, int]] = (3, 14, 0)
EXPECTED_OPENAPI_PATHS: Final[int] = 38
EXPECTED_OPENAPI_OPERATIONS: Final[int] = 41
MIN_ERROR_CODES: Final[int] = 41
EXPECTED_CLIENT_ACTION_COUNT: Final[int] = 6
HTTP_METHODS: Final[frozenset[str]] = frozenset({"get", "post", "put", "patch", "delete"})

REQUIRED_PACKAGES: Final[frozenset[str]] = frozenset(
    {
        "flutter_bloc",
        "go_router",
        "dio",
        "drift",
        "drift_flutter",
        "flutter_secure_storage",
        "intl",
        "phosphor_flutter",
        "uuid",
        "lingua_math_core",
    }
)

FORBIDDEN_PACKAGES: Final[frozenset[str]] = frozenset(
    {
        "freezed",
        "freezed_annotation",
        "json_serializable",
        "json_annotation",
        "auto_route",
        "auto_route_generator",
        "retrofit",
        "retrofit_generator",
        "injectable",
        "injectable_generator",
        "riverpod",
        "flutter_riverpod",
        "hooks_riverpod",
        "riverpod_generator",
        "get",
        "get_it",
        "mobx",
        "flutter_mobx",
        "hive",
        "hive_flutter",
        "isar",
        "isar_flutter_libs",
        "objectbox",
        "sqflite",
        "sqflite_common_ffi",
        "mockito",
        "mocktail",
        "flutter_map",
        "geolocator",
        "health",
        "pedometer",
        "import_lint",
    }
)

FORBIDDEN_PLATFORM_DIRS: Final[tuple[str, ...]] = ("macos", "windows", "linux", "web")

MANDATORY_RUNTIME_FILES: Final[tuple[str, ...]] = (
    "core/database/app_database.dart",
    "core/database/schema.drift",
    "core/database/outbox_dispatcher.dart",
    "core/router/app_router.dart",
    "core/error/error_banner_presenter.dart",
)

DOMAIN_FORBIDDEN_PREFIXES: Final[tuple[str, ...]] = (
    "package:flutter/",
    "package:dio/",
    "package:drift/",
    "package:drift_flutter/",
    "package:flutter_secure_storage/",
    "package:go_router/",
    "package:sqlite3/",
    f"{PACKAGE_PREFIX}core/database/",
    f"{PACKAGE_PREFIX}core/network/",
    f"{PACKAGE_PREFIX}core/security/",
)

PRESENTATION_FORBIDDEN_PREFIXES: Final[tuple[str, ...]] = (
    "package:dio/",
    "package:drift/",
    "package:drift_flutter/",
    "package:flutter_secure_storage/",
    "package:sqlite3/",
    f"{PACKAGE_PREFIX}core/database/",
    f"{PACKAGE_PREFIX}core/network/",
)

BANNED_UI_EFFECTS: Final[tuple[tuple[str, re.Pattern[str]], ...]] = (
    ("BoxShadow(", re.compile(r"\bBoxShadow\s*\(")),
    ("LinearGradient(", re.compile(r"\bLinearGradient\s*\(")),
    ("RadialGradient(", re.compile(r"\bRadialGradient\s*\(")),
    ("BackdropFilter(", re.compile(r"\bBackdropFilter\s*\(")),
)

BANNED_UI_JARGON: Final[tuple[tuple[str, re.Pattern[str]], ...]] = (
    ("FSRS", re.compile(r"\bFSRS\b", re.IGNORECASE)),
    ("SM-2", re.compile(r"\bSM-2\b", re.IGNORECASE)),
    ("R(t,S)", re.compile(r"R\(\s*t\s*,\s*S\s*\)", re.IGNORECASE)),
    ("Elo", re.compile(r"\bElo\b", re.IGNORECASE)),
    ("DAG", re.compile(r"\bDAG\b", re.IGNORECASE)),
    ("пререквизит", re.compile(r"пререквизит", re.IGNORECASE)),
    ("пиявк", re.compile(r"пиявк", re.IGNORECASE)),
    ("leech", re.compile(r"\bleech\b", re.IGNORECASE)),
    ("CAT-тест", re.compile(r"CAT-тест", re.IGNORECASE)),
    ("Каскад 1", re.compile(r"Каскад\s*1", re.IGNORECASE)),
    ("CRDT", re.compile(r"\bCRDT\b", re.IGNORECASE)),
    ("outbox", re.compile(r"\boutbox\b", re.IGNORECASE)),
    ("economy_ledger", re.compile(r"economy_ledger", re.IGNORECASE)),
    ("FSM", re.compile(r"\bFSM\b", re.IGNORECASE)),
    ("автомат Мили", re.compile(r"автомат\s+Мили", re.IGNORECASE)),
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


def _load_yaml_dict(path: Path) -> tuple[dict[str, object] | None, str | None]:
    if not path.is_file():
        return None, f"Missing file: {path}"
    try:
        loaded: object = yaml.safe_load(path.read_text(encoding="utf-8"))
    except yaml.YAMLError as exc:
        return None, f"YAML parse error in {path}: {exc}"
    parsed = _as_dict(loaded)
    if parsed is None:
        return None, f"Expected YAML mapping in {path}"
    return parsed, None


def _parse_min_semver(constraint: object) -> tuple[int, int, int] | None:
    if not isinstance(constraint, str):
        return None
    text = constraint.strip()
    if not text or text == "any":
        return None
    versions: list[tuple[int, int, int]] = []
    for token in text.replace(",", " ").split():
        if token.startswith("<"):
            continue
        match = re.match(r"^(?:>=|\^)?(\d+)\.(\d+)(?:\.(\d+))?", token)
        if match:
            versions.append((int(match.group(1)), int(match.group(2)), int(match.group(3) or "0")))
    return max(versions) if versions else None


def _is_generated_dart(path: Path) -> bool:
    name = path.name
    posix = path.as_posix()
    return name.endswith(".g.dart") or name.endswith(".drift.dart") or "/l10n/generated/" in posix


def _iter_dart_files(directory: Path) -> list[Path]:
    if not directory.is_dir():
        return []
    return [p for p in sorted(directory.rglob("*.dart")) if not _is_generated_dart(p)]


def _line_number_at(text: str, offset: int) -> int:
    return text[:offset].count("\n") + 1


def _skip_block_comment(source: str, idx: int, out: list[str]) -> int:
    depth = 1
    idx += 2
    n = len(source)
    while idx < n and depth > 0:
        if source.startswith("/*", idx):
            depth += 1
            idx += 2
        elif source.startswith("*/", idx):
            depth -= 1
            idx += 2
        else:
            if source[idx] == "\n":
                out.append("\n")
            idx += 1
    return idx


def _detect_string_start(source: str, idx: int) -> tuple[bool, int] | None:
    n = len(source)
    if source[idx] == "r" and idx + 1 < n and source[idx + 1] in ("'", '"'):
        prev = source[idx - 1] if idx > 0 else " "
        if not (prev.isalnum() or prev == "_"):
            return True, idx + 1
    if source[idx] in ("'", '"'):
        return False, idx
    return None


def _consume_string(
    source: str,
    idx: int,
    delim: str,
    is_raw: bool,
    strip_strings: bool,
    out: list[str],
) -> tuple[int, str]:
    n = len(source)
    is_triple = len(delim) == 3
    buf: list[str] = []
    while idx < n:
        if source.startswith(delim, idx):
            out.append(delim)
            return idx + len(delim), "".join(buf)
        ch = source[idx]
        if not is_triple and ch == "\n":
            out.append("\n")
            return idx + 1, "".join(buf)
        if not is_raw and ch == "\\" and idx + 1 < n:
            pair = source[idx : idx + 2]
            buf.append(pair)
            out.append("\n" if pair[1] == "\n" else ("  " if strip_strings else pair))
            idx += 2
            continue
        buf.append(ch)
        out.append("\n" if ch == "\n" else (" " if strip_strings else ch))
        idx += 1
    return idx, "".join(buf)


def _scan_dart(source: str, strip_strings: bool) -> tuple[str, list[tuple[int, str]]]:
    out: list[str] = []
    strings: list[tuple[int, str]] = []
    idx = 0
    n = len(source)
    while idx < n:
        if source.startswith("//", idx):
            while idx < n and source[idx] != "\n":
                idx += 1
            continue
        if source.startswith("/*", idx):
            idx = _skip_block_comment(source, idx, out)
            continue
        detected = _detect_string_start(source, idx)
        if detected is not None:
            is_raw, str_start = detected
            quote = source[str_start]
            delim = quote * 3 if source.startswith(quote * 3, str_start) else quote
            line_no = _line_number_at(source, idx)
            out.append(source[idx : str_start + len(delim)])
            idx, literal = _consume_string(
                source, str_start + len(delim), delim, is_raw, strip_strings, out
            )
            strings.append((line_no, literal))
            continue
        out.append(source[idx])
        idx += 1
    return "".join(out), strings


def _resolve_dart_import(raw_import: str, file_rel_to_lib: Path) -> str:
    if raw_import.startswith("package:") or raw_import.startswith("dart:"):
        return raw_import
    combined = (Path("pkg_root") / file_rel_to_lib.parent / raw_import).as_posix()
    parts: list[str] = []
    for part in combined.split("/"):
        if part in ("", "."):
            continue
        if part == "..":
            if parts and parts[-1] != "pkg_root":
                parts.pop()
        else:
            parts.append(part)
    if parts and parts[0] == "pkg_root":
        parts = parts[1:]
    return PACKAGE_PREFIX + "/".join(parts)


def _check_analyzer_excludes(exclude_strs: list[str]) -> list[str]:
    errors: list[str] = []
    if not any(item.endswith(".g.dart") for item in exclude_strs):
        errors.append("analyzer.exclude must exclude '*.g.dart'")
    if not any(item.endswith(".drift.dart") for item in exclude_strs):
        errors.append("analyzer.exclude must exclude '*.drift.dart'")
    if not any("l10n/generated" in item for item in exclude_strs):
        errors.append("analyzer.exclude must exclude 'lib/l10n/generated/**'")
    return errors


def _check_analysis_options(mobile_dir: Path) -> list[str]:
    data, err = _load_yaml_dict(mobile_dir / "analysis_options.yaml")
    if err is not None or data is None:
        return [err or "Invalid mobile/analysis_options.yaml"]

    errors: list[str] = []
    if data.get("include") != "package:lint/strict.yaml":
        errors.append("mobile/analysis_options.yaml must include 'package:lint/strict.yaml'")

    plugins = data.get("plugins")
    if "import_lint" in data or (isinstance(plugins, dict) and "import_lint" in plugins):
        errors.append("mobile/analysis_options.yaml must not enable import_lint")
    if isinstance(plugins, dict) and "dart_code_linter" in plugins:
        errors.append("mobile/analysis_options.yaml must not enable dart_code_linter")

    analyzer = _as_dict(data.get("analyzer"))
    if analyzer is None:
        return [*errors, "mobile/analysis_options.yaml missing analyzer section"]

    lang = _as_dict(analyzer.get("language"))
    for flag in ("strict-casts", "strict-inference", "strict-raw-types"):
        if lang is None or lang.get(flag) is not True:
            errors.append(f"analyzer.language.{flag} must be true")

    excludes = _as_list(analyzer.get("exclude")) or []
    errors.extend(_check_analyzer_excludes([str(item) for item in excludes]))
    return errors


def _check_l10n_yaml(mobile_dir: Path) -> list[str]:
    data, err = _load_yaml_dict(mobile_dir / "l10n.yaml")
    if err is not None or data is None:
        return [err or "Invalid mobile/l10n.yaml"]

    errors: list[str] = []
    if str(data.get("arb-dir", "")) != "lib/l10n":
        errors.append("mobile/l10n.yaml must set arb-dir: lib/l10n")
    if str(data.get("output-dir", "")) != "lib/l10n/generated":
        errors.append("mobile/l10n.yaml must set output-dir: lib/l10n/generated")
    if data.get("nullable-getter") is not False:
        errors.append("mobile/l10n.yaml must set nullable-getter: false")
    if data.get("synthetic-package") is True:
        errors.append("mobile/l10n.yaml must not enable deprecated synthetic-package")
    return errors


def _check_build_yaml(mobile_dir: Path) -> list[str]:
    data, err = _load_yaml_dict(mobile_dir / "build.yaml")
    if err is not None or data is None:
        return [err or "Invalid mobile/build.yaml"]

    targets = _as_dict(data.get("targets"))
    default_target = _as_dict(targets.get("$default")) if targets is not None else None
    builders = _as_dict(default_target.get("builders")) if default_target is not None else None
    drift_dev = _as_dict(builders.get("drift_dev")) if builders is not None else None
    generate_for = _as_dict(drift_dev.get("generate_for")) if drift_dev is not None else None
    includes = _as_list(generate_for.get("include")) if generate_for is not None else None

    if includes is None or "lib/core/database/**" not in [str(item) for item in includes]:
        return ["mobile/build.yaml must scope drift_dev to lib/core/database/**"]
    return []


def _check_lingua_math_dep(deps: dict[str, object]) -> list[str]:
    dep = _as_dict(deps.get("lingua_math_core"))
    if dep is None:
        return ["mobile/pubspec.yaml must declare lingua_math_core as a path dependency"]
    path_val = str(dep.get("path", "")).replace("\\", "/").strip()
    if "lungua_mathTools" in path_val:
        return [f"lingua_math_core path must never escape to lungua_mathTools: {path_val}"]
    if path_val != "../packages/lingua_math_core":
        return [
            f"lingua_math_core path must be '../packages/lingua_math_core' (found: {path_val!r})"
        ]
    return []


def _check_pubspec(pubspec_path: Path) -> list[str]:
    data, err = _load_yaml_dict(pubspec_path)
    if err is not None or data is None:
        return [err or "Invalid mobile/pubspec.yaml"]

    errors: list[str] = []
    env = _as_dict(data.get("environment"))
    sdk_spec = env.get("sdk") if env is not None else None
    min_sdk = _parse_min_semver(sdk_spec)
    if min_sdk is None or min_sdk < MIN_DART_SDK:
        errors.append(f"environment.sdk lower bound must be >= 3.14.0 (found: {sdk_spec!r})")

    deps = _as_dict(data.get("dependencies")) or {}
    dev_deps = _as_dict(data.get("dev_dependencies")) or {}
    for pkg in sorted(REQUIRED_PACKAGES):
        if pkg not in deps:
            errors.append(f"Missing required dependency in mobile/pubspec.yaml: {pkg}")
    if "lingua_math_core" in deps:
        errors.extend(_check_lingua_math_dep(deps))

    all_deps = set(deps.keys()) | set(dev_deps.keys())
    for forbidden in sorted(FORBIDDEN_PACKAGES & all_deps):
        errors.append(f"Forbidden package in mobile/pubspec.yaml: {forbidden}")
    flutter_cfg = _as_dict(data.get("flutter"))
    if flutter_cfg is None or flutter_cfg.get("generate") is not True:
        errors.append("mobile/pubspec.yaml must set flutter.generate: true for gen-l10n")
    return errors


def verify_pubspec_and_tooling(root: Path) -> tuple[str, list[str]]:
    mobile_dir = root / "mobile"
    errors: list[str] = []
    errors.extend(_check_analysis_options(mobile_dir))
    errors.extend(_check_build_yaml(mobile_dir))
    errors.extend(_check_l10n_yaml(mobile_dir))

    drift_file = mobile_dir / "lib" / "core" / "database" / "schema.drift"
    if not drift_file.is_file() or not drift_file.read_text(encoding="utf-8").strip():
        errors.append("Missing or empty mobile/lib/core/database/schema.drift")

    for dirname in FORBIDDEN_PLATFORM_DIRS:
        if (mobile_dir / dirname).exists():
            errors.append(f"Forbidden desktop/web runner directory exists: mobile/{dirname}")

    pubspec_path = mobile_dir / "pubspec.yaml"
    notes: list[str] = []
    if pubspec_path.is_file():
        errors.extend(_check_pubspec(pubspec_path))
    else:
        notes.append("mobile/pubspec.yaml not bootstrapped yet; tooling checks passed")

    if errors:
        return "FAIL", errors
    return "PASS", notes


def _classify_layer(rel_lib_posix: str) -> str | None:
    if re.search(r"(?:^|/)domain/", rel_lib_posix):
        return "domain"
    if re.search(r"(?:^|/)presentation/", rel_lib_posix):
        return "presentation"
    if re.search(r"(?:^|/)data/", rel_lib_posix):
        return "data"
    return None


def _is_layer_import_forbidden(layer: str, resolved: str) -> bool:
    if layer == "domain":
        return any(resolved.startswith(p) for p in DOMAIN_FORBIDDEN_PREFIXES) or bool(
            re.search(r"/(?:data|presentation)/", resolved)
        )
    if layer == "presentation":
        return any(resolved.startswith(p) for p in PRESENTATION_FORBIDDEN_PREFIXES) or bool(
            re.search(r"/data/", resolved)
        )
    if layer == "data":
        return bool(re.search(r"/presentation/", resolved))
    return False


def verify_clean_architecture_imports(root: Path) -> tuple[str, list[str]]:
    mobile_dir = root / "mobile"
    lib_dir = mobile_dir / "lib"
    lib_files = _iter_dart_files(lib_dir)
    if not lib_files:
        return "SKIP", ["No .dart files found under mobile/lib"]

    errors: list[str] = []
    import_rx = re.compile(r"^\s*import\s+['\"]([^'\"]+)['\"]", re.MULTILINE)
    for dart_file in lib_files:
        rel_lib = dart_file.relative_to(lib_dir)
        layer = _classify_layer(rel_lib.as_posix())
        if layer is None:
            continue
        comment_free, _ = _scan_dart(dart_file.read_text(encoding="utf-8"), strip_strings=False)
        rel = dart_file.relative_to(mobile_dir).as_posix()
        for match in import_rx.finditer(comment_free):
            resolved = _resolve_dart_import(match.group(1), rel_lib)
            if _is_layer_import_forbidden(layer, resolved):
                line_no = _line_number_at(comment_free, match.start())
                errors.append(f"{layer} layer violation '{resolved}' in {rel}:{line_no}")

    return ("PASS" if not errors else "FAIL"), errors


def verify_mandatory_runtime_files(root: Path) -> tuple[str, list[str]]:
    lib_dir = root / "mobile" / "lib"
    if not _iter_dart_files(lib_dir):
        return "SKIP", ["No .dart files found under mobile/lib"]

    errors: list[str] = []
    for rel_path in MANDATORY_RUNTIME_FILES:
        if not (lib_dir / rel_path).is_file():
            errors.append(f"Missing mandatory runtime file: mobile/lib/{rel_path}")

    app_db_path = lib_dir / "core" / "database" / "app_database.dart"
    if app_db_path.is_file():
        content = app_db_path.read_text(encoding="utf-8")
        if not re.search(r"PRAGMA\s+foreign_keys\s*=\s*ON", content, re.IGNORECASE):
            errors.append("app_database.dart must enable 'PRAGMA foreign_keys = ON'")
        if not re.search(r"\bWAL\b", content, re.IGNORECASE):
            errors.append("app_database.dart must configure SQLite WAL journal mode")

    return ("PASS" if not errors else "FAIL"), errors


def _check_common_hygiene(rel: str, raw: str, stripped: str) -> list[str]:
    errors: list[str] = []
    for match in re.finditer(r"//\s*ignore(?:_for_file)?\s*:", raw):
        errors.append(f"Banned lint suppression in {rel}:{_line_number_at(raw, match.start())}")
    for match in re.finditer(r"\b(?:TODO|FIXME)\b", raw):
        line_no = _line_number_at(raw, match.start())
        errors.append(f"Forbidden stub marker '{match.group(0)}' in {rel}:{line_no}")
    for match in re.finditer(r"\bUnimplementedError\b", stripped):
        errors.append(
            f"Forbidden UnimplementedError in {rel}:{_line_number_at(stripped, match.start())}"
        )
    for match in re.finditer(r"(?<![A-Za-z0-9_.])print\s*\(", stripped):
        errors.append(f"Forbidden raw print( in {rel}:{_line_number_at(stripped, match.start())}")
    return errors


def _check_presentation_hygiene(
    rel: str,
    stripped: str,
    strings: list[tuple[int, str]],
) -> list[str]:
    errors: list[str] = []
    for label, pattern in BANNED_UI_EFFECTS:
        for match in pattern.finditer(stripped):
            line_no = _line_number_at(stripped, match.start())
            errors.append(f"Forbidden decorative UI effect '{label}' in {rel}:{line_no}")
    for line_no, literal in strings:
        for label, pattern in BANNED_UI_JARGON:
            if pattern.search(literal):
                errors.append(f"Banned algorithmic jargon '{label}' in UI string {rel}:{line_no}")
    return errors


def _check_lib_hygiene(
    rel: str,
    rel_lib_posix: str,
    stripped: str,
    strings: list[tuple[int, str]],
) -> list[str]:
    errors: list[str] = []
    for match in re.finditer(r"\bSnackBar\s*\(", stripped):
        line_no = _line_number_at(stripped, match.start())
        errors.append(f"Forbidden raw SnackBar( in {rel}:{line_no}")
    for line_no, literal in strings:
        if re.search(r"\b(?:localhost|127\.0\.0\.1)\b", literal, re.IGNORECASE):
            errors.append(f"Hardcoded local host address in {rel}:{line_no}")
    if _classify_layer(rel_lib_posix) == "presentation":
        errors.extend(_check_presentation_hygiene(rel, stripped, strings))
    return errors


def _check_arb_ui_jargon(mobile_dir: Path) -> list[str]:
    l10n_dir = mobile_dir / "lib" / "l10n"
    if not l10n_dir.is_dir():
        return []
    errors: list[str] = []
    for arb_file in sorted(l10n_dir.glob("*.arb")):
        loaded: object = json.loads(arb_file.read_text(encoding="utf-8"))
        doc = _as_dict(loaded)
        if doc is None:
            errors.append(f"Invalid JSON object in {arb_file.relative_to(mobile_dir).as_posix()}")
            continue
        rel = arb_file.relative_to(mobile_dir).as_posix()
        for key, value in doc.items():
            if key.startswith("@") or not isinstance(value, str):
                continue
            for label, pattern in BANNED_UI_JARGON:
                if pattern.search(value):
                    errors.append(f"Banned algorithmic jargon '{label}' in {rel} key '{key}'")
    return errors


def verify_static_hygiene_and_ui_copy(root: Path) -> tuple[str, list[str]]:
    mobile_dir = root / "mobile"
    lib_dir = mobile_dir / "lib"
    lib_files = _iter_dart_files(lib_dir)
    test_files = _iter_dart_files(mobile_dir / "test")
    arb_errors = _check_arb_ui_jargon(mobile_dir)
    if not lib_files and not test_files and not arb_errors:
        return "SKIP", ["No .dart files found under mobile/lib or mobile/test"]

    errors: list[str] = list(arb_errors)
    for dart_file in lib_files + test_files:
        raw = dart_file.read_text(encoding="utf-8")
        stripped, strings = _scan_dart(raw, strip_strings=True)
        rel = dart_file.relative_to(mobile_dir).as_posix()
        errors.extend(_check_common_hygiene(rel, raw, stripped))
        if dart_file.is_relative_to(lib_dir):
            rel_lib_posix = dart_file.relative_to(lib_dir).as_posix()
            errors.extend(_check_lib_hygiene(rel, rel_lib_posix, stripped, strings))

    return ("PASS" if not errors else "FAIL"), errors


def _count_openapi_paths_and_ops(openapi_path: Path) -> tuple[int, int, str | None]:
    doc, err = _load_yaml_dict(openapi_path)
    if err is not None or doc is None:
        return 0, 0, err or "Invalid OpenAPI document"
    paths = _as_dict(doc.get("paths"))
    if paths is None:
        return 0, 0, "OpenAPI document missing paths mapping"
    op_count = 0
    for path_item in paths.values():
        item_dict = _as_dict(path_item)
        if item_dict is None:
            continue
        op_count += sum(1 for method in item_dict if method.lower() in HTTP_METHODS)
    return len(paths), op_count, None


def _check_error_actions_in_mobile(lib_dir: Path, actions: list[str]) -> list[str]:
    if not _iter_dart_files(lib_dir):
        return []
    error_files = _iter_dart_files(lib_dir / "core" / "error")
    if not error_files:
        return ["Missing Dart files under mobile/lib/core/error/ to handle client_action tokens"]
    combined = "\n".join(path.read_text(encoding="utf-8") for path in error_files)
    return [
        f"client_action '{action}' is not handled under mobile/lib/core/error/"
        for action in actions
        if action not in combined
    ]


def verify_error_catalog_and_openapi_parity(root: Path) -> tuple[str, list[str]]:
    errors: list[str] = []
    catalog_path = root / "contracts" / "error_catalog.json"
    if not catalog_path.is_file():
        return "FAIL", [f"Missing {catalog_path}"]

    loaded_catalog: object = json.loads(catalog_path.read_text(encoding="utf-8"))
    catalog = _as_dict(loaded_catalog)
    if catalog is None:
        return "FAIL", ["contracts/error_catalog.json must be a JSON object"]

    actions_raw = _as_list(catalog.get("allowed_client_actions")) or []
    actions = [str(item) for item in actions_raw]
    catalog_errors = _as_dict(catalog.get("errors")) or {}
    if len(catalog_errors) < MIN_ERROR_CODES:
        errors.append(
            f"Expected >= {MIN_ERROR_CODES} error codes in catalog, found {len(catalog_errors)}"
        )
    if len(actions) != EXPECTED_CLIENT_ACTION_COUNT:
        errors.append(
            f"Expected {EXPECTED_CLIENT_ACTION_COUNT} allowed_client_actions, found {len(actions)}"
        )

    path_count, op_count, oa_err = _count_openapi_paths_and_ops(root / "contracts" / "openapi.yaml")
    if oa_err is not None:
        errors.append(oa_err)
    else:
        if path_count != EXPECTED_OPENAPI_PATHS:
            errors.append(f"Expected {EXPECTED_OPENAPI_PATHS} OpenAPI paths, found {path_count}")
        if op_count != EXPECTED_OPENAPI_OPERATIONS:
            errors.append(
                f"Expected {EXPECTED_OPENAPI_OPERATIONS} OpenAPI operations, found {op_count}"
            )

    errors.extend(_check_error_actions_in_mobile(root / "mobile" / "lib", actions))
    return ("PASS" if not errors else "FAIL"), errors


def verify_zero_banned_test_mocks(root: Path) -> tuple[str, list[str]]:
    mobile_dir = root / "mobile"
    test_files = _iter_dart_files(mobile_dir / "test")
    if not test_files:
        return "SKIP", ["No .dart files found under mobile/test"]

    errors: list[str] = []
    banned_patterns: Final[tuple[tuple[str, re.Pattern[str]], ...]] = (
        ("mockito", re.compile(r"\bmockito\b")),
        ("mocktail", re.compile(r"\bmocktail\b")),
        ("when(", re.compile(r"(?<![A-Za-z0-9_.])when\s*\(")),
        ("verify(", re.compile(r"(?<![A-Za-z0-9_.])verify\s*\(")),
    )
    for test_file in test_files:
        raw = test_file.read_text(encoding="utf-8")
        comment_free, _ = _scan_dart(raw, strip_strings=False)
        stripped, _ = _scan_dart(raw, strip_strings=True)
        rel = test_file.relative_to(mobile_dir).as_posix()
        for label, pattern in banned_patterns:
            target = comment_free if label in ("mockito", "mocktail") else stripped
            for match in pattern.finditer(target):
                line_no = _line_number_at(target, match.start())
                errors.append(f"Forbidden test mock usage '{label}' in {rel}:{line_no}")

    return ("PASS" if not errors else "FAIL"), errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Yazykoved mobile CI verification gates")
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="Repository root directory",
    )
    args = parser.parse_args()
    root = cast(Path, args.root).resolve()

    gates: tuple[tuple[str, Callable[[Path], tuple[str, list[str]]]], ...] = (
        ("1. Tooling, Drift Schema & pubspec.yaml", verify_pubspec_and_tooling),
        ("2. Clean Architecture Import Boundaries", verify_clean_architecture_imports),
        ("3. Mandatory Runtime Files & SQLite Pragmas", verify_mandatory_runtime_files),
        ("4. Static Hygiene & UI Copy Guard", verify_static_hygiene_and_ui_copy),
        ("5. Error Catalog & OpenAPI Parity", verify_error_catalog_and_openapi_parity),
        ("6. Zero Banned Test Mocks", verify_zero_banned_test_mocks),
    )

    has_failure = False
    for title, gate_fn in gates:
        status, details = gate_fn(root)
        print(f"[{status}] {title}")
        for item in details:
            prefix = "  -" if status == "SKIP" else "  *"
            print(f"{prefix} {item}")
        if status == "FAIL":
            has_failure = True

    if has_failure:
        print("Result: MOBILE VERIFICATION GATES FAILED")
        return 1
    print("Result: ALL ACTIVE MOBILE VERIFICATION GATES PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
