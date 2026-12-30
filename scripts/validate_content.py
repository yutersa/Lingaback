import hashlib
import importlib
import json
import pathlib
import sys
from collections import defaultdict
from collections.abc import Iterable, Mapping
from typing import Protocol, cast

ROOT = pathlib.Path(__file__).resolve().parent.parent
CONTENT_DIR = ROOT / "content"

EXPECTED_READING_PASSAGES = 42
EXPECTED_READING_GROUPS = 118
EXPECTED_READING_QUESTIONS = 492
EXPECTED_MIN_MICRO_EXERCISES = 600
EXPECTED_MEDIA_UNAVAILABLE_QUESTIONS = 7
EXPECTED_MISSING_TESTS = ["reading_11", "reading_12", "reading_13", "reading_15"]
EXPECTED_TFNG = ["TRUE", "FALSE", "NOT GIVEN"]
EXPECTED_YNNG = ["YES", "NO", "NOT GIVEN"]
MAX_MICRO_ITEMS = 25
MAX_MICRO_BYTES = 30720
LEGACY_SEED_PREFIX = "ex_seed_"
MIN_DL_CHECK_LEN = 5


class _ValidationError(Protocol):
    path: Iterable[str | int]
    message: str


class _Validator(Protocol):
    def iter_errors(self, instance: object) -> Iterable[_ValidationError]: ...


class _ValidatorFactory(Protocol):
    def check_schema(self, schema: Mapping[str, object]) -> None: ...
    def __call__(self, schema: Mapping[str, object]) -> _Validator: ...


def _load_validator_factory() -> _ValidatorFactory:
    module = importlib.import_module("jsonschema")
    return cast("_ValidatorFactory", module.Draft7Validator)


def _as_dict(value: object) -> dict[str, object] | None:
    if not isinstance(value, dict):
        return None
    raw = cast("dict[object, object]", value)
    return {str(k): v for k, v in raw.items()}


def _as_list(value: object) -> list[object]:
    if not isinstance(value, list):
        return []
    return list(cast("list[object]", value))


def _as_str_list(value: object) -> list[str]:
    return [item for item in _as_list(value) if isinstance(item, str)]


def _as_dict_list(value: object) -> list[dict[str, object]]:
    out: list[dict[str, object]] = []
    for item in _as_list(value):
        parsed = _as_dict(item)
        if parsed is not None:
            out.append(parsed)
    return out


def _as_int(value: object, default: int = 0) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        return default
    return value


def _get_nested_dict(parent: Mapping[str, object], key: str) -> dict[str, object]:
    return _as_dict(parent.get(key)) or {}


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def is_blank(value: object) -> bool:
    return not isinstance(value, str) or not value.strip()


def has_control_chars(text: str) -> bool:
    return any(ord(ch) < 32 and ch not in ("\n", "\t") for ch in text)


def _damerau_cell(
    a: str,
    b: str,
    matrix: dict[tuple[int, int], int],
    last_a: int,
    i: int,
    j: int,
    last_b: int,
) -> int:
    cost = 0 if a[i - 1] == b[j - 1] else 1
    delete_cost = matrix[(i, j + 1)] + 1
    insert_cost = matrix[(i + 1, j)] + 1
    sub_cost = matrix[(i, j)] + cost
    swap_cost = matrix[(last_a, last_b)] + (i - last_a - 1) + 1 + (j - last_b - 1)
    return min(delete_cost, insert_cost, sub_cost, swap_cost)


def damerau_levenshtein(a: str, b: str) -> int:
    len_a = len(a)
    len_b = len(b)
    max_dist = len_a + len_b
    matrix: dict[tuple[int, int], int] = {(0, 0): max_dist}
    for i in range(len_a + 1):
        matrix[(i + 1, 0)] = max_dist
        matrix[(i + 1, 1)] = i
    for j in range(len_b + 1):
        matrix[(0, j + 1)] = max_dist
        matrix[(1, j + 1)] = j
    last_seen: dict[str, int] = {}
    for i in range(1, len_a + 1):
        last_b = 0
        for j in range(1, len_b + 1):
            last_a = last_seen.get(b[j - 1], 0)
            matrix[(i + 1, j + 1)] = _damerau_cell(a, b, matrix, last_a, i, j, last_b)
            if a[i - 1] == b[j - 1]:
                last_b = j
        last_seen[a[i - 1]] = i
    return matrix[(len_a + 1, len_b + 1)]


def load_json_bytes(path: pathlib.Path, errors: list[str]) -> tuple[object | None, bytes]:
    if not path.is_file():
        errors.append(f"Missing file: {path.as_posix()}")
        return None, b""
    raw = path.read_bytes()
    try:
        loaded = cast("object", json.loads(raw.decode("utf-8")))
        return loaded, raw
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        errors.append(f"Invalid JSON in {path.as_posix()}: {exc}")
        return None, raw


def validate_with_schema(
    validator: _Validator, data: object, label: str, errors: list[str]
) -> None:
    errs = sorted(validator.iter_errors(data), key=lambda e: [str(p) for p in e.path])
    for err in errs:
        path_str = ".".join(str(p) for p in err.path) or "<root>"
        errors.append(f"Schema error in {label} at {path_str}: {err.message}")


def _load_schema_validator(
    factory: _ValidatorFactory, key: str, rel: str, errors: list[str]
) -> _Validator | None:
    data, _ = load_json_bytes(CONTENT_DIR / rel, errors)
    schema = _as_dict(data)
    if schema is None:
        return None
    try:
        factory.check_schema(schema)
    except Exception as exc:
        errors.append(f"Invalid Draft-07 schema {rel}: {exc}")
        return None
    return factory(schema)


def validate_schemas(
    manifest: Mapping[str, object],
    factory: _ValidatorFactory,
    errors: list[str],
) -> dict[str, _Validator]:
    all_schema_files = sorted(CONTENT_DIR.rglob("*.schema.json"))
    expected_schema_dir = (CONTENT_DIR / "schemas").resolve()
    for path in all_schema_files:
        if path.resolve().parent != expected_schema_dir:
            rel_bad = path.relative_to(ROOT).as_posix()
            errors.append(f"Duplicate/misplaced schema file: {rel_bad}")

    validators: dict[str, _Validator] = {}
    schema_map = _as_dict(manifest.get("schemas"))
    if schema_map is None:
        errors.append("manifest.schemas must be an object")
        return validators

    required_keys = ["manifest", "micro_exercise", "reading_passage", "reading_group", "preset"]
    for key in required_keys:
        rel = schema_map.get(key)
        if not isinstance(rel, str):
            errors.append(f"manifest.schemas missing key: {key}")
            continue
        loaded = _load_schema_validator(factory, key, rel, errors)
        if loaded is not None:
            validators[key] = loaded

    referenced = {
        (CONTENT_DIR / rel).resolve() for rel in schema_map.values() if isinstance(rel, str)
    }
    for path in all_schema_files:
        if path.resolve() not in referenced:
            errors.append(f"Unreferenced schema file: {path.relative_to(CONTENT_DIR).as_posix()}")
    return validators


def check_shard_integrity(
    meta: Mapping[str, object], label: str, errors: list[str]
) -> tuple[object | None, bytes]:
    rel = str(meta.get("path", ""))
    data, raw = load_json_bytes(CONTENT_DIR / rel, errors)
    if data is None:
        return None, raw
    actual_sha = sha256_bytes(raw)
    if meta.get("sha256") != actual_sha:
        errors.append(f"SHA-256 mismatch for {label} ({rel}): {meta.get('sha256')} != {actual_sha}")
    if meta.get("bytes") != len(raw):
        errors.append(f"Byte size mismatch for {label} ({rel}): {meta.get('bytes')} != {len(raw)}")
    return data, raw


def check_unreferenced_files(
    subdir: str, referenced_rel_paths: set[str], errors: list[str]
) -> None:
    target = CONTENT_DIR / subdir
    if not target.exists():
        errors.append(f"Missing directory: content/{subdir}")
        return
    for path in sorted(target.rglob("*.json")):
        rel = path.relative_to(CONTENT_DIR).as_posix()
        if rel not in referenced_rel_paths:
            errors.append(f"Orphan file not listed in manifest.json: content/{rel}")


def _check_option_collisions(ex_id: str, opts: list[str], errors: list[str]) -> None:
    unique_opts = list(dict.fromkeys(opts))
    for i in range(len(unique_opts)):
        first = unique_opts[i]
        if len(first) < MIN_DL_CHECK_LEN:
            continue
        for second in unique_opts[i + 1 :]:
            if len(second) < MIN_DL_CHECK_LEN:
                continue
            if damerau_levenshtein(first.lower(), second.lower()) == 1:
                errors.append(
                    f"{ex_id}: Damerau-Levenshtein==1 collision between {first!r} and {second!r}"
                )


def _validate_choice_options(
    ex_id: str,
    ex_type: str,
    item: Mapping[str, object],
    ca: str,
    errors: list[str],
) -> None:
    raw_opts = item.get("options")
    opts = _as_str_list(raw_opts)
    distractors = _as_str_list(item.get("distractors"))
    is_legacy = ex_id.startswith(LEGACY_SEED_PREFIX)
    min_count = 2 if is_legacy else 4
    if not isinstance(raw_opts, list) or len(opts) < min_count:
        errors.append(f"{ex_id}: {ex_type} requires >= {min_count} options")
        return
    if len(set(opts)) != len(opts):
        errors.append(f"{ex_id}: {ex_type} options must be distinct")
    if ca not in opts:
        errors.append(f"{ex_id}: correct_answer not in options")
    expected_dist = [opt for opt in opts if opt != ca]
    if distractors != expected_dist:
        errors.append(f"{ex_id}: distractors mismatch options minus correct_answer")
    if not is_legacy:
        _check_option_collisions(ex_id, opts, errors)


def _validate_matching_pairs(ex_id: str, item: Mapping[str, object], errors: list[str]) -> None:
    pairs = _as_dict_list(item.get("matching_pairs"))
    if len(pairs) < 2:
        errors.append(f"{ex_id}: matching_pairs requires >= 2 pairs")
    for pair in pairs:
        if is_blank(pair.get("left")) or is_blank(pair.get("right")):
            errors.append(f"{ex_id}: blank left/right in matching_pairs")
    if _as_list(item.get("distractors")):
        errors.append(f"{ex_id}: matching_pairs must not mix pairs into distractors")


def _validate_micro_type_rules(
    ex_id: str, item: Mapping[str, object], ca: str, errors: list[str]
) -> None:
    ex_type = str(item.get("exercise_type", ""))
    has_choice_opts = ex_type == "multiple_choice" or (
        ex_type == "fill_blank" and item.get("options") is not None
    )
    if has_choice_opts:
        _validate_choice_options(ex_id, ex_type, item, ca, errors)
    elif ex_type == "matching_pairs":
        _validate_matching_pairs(ex_id, item, errors)
    elif ex_type == "listening" and is_blank(item.get("audio_text")):
        errors.append(f"{ex_id}: listening requires non-blank audio_text")
    elif (
        ex_type == "speaking"
        and not ex_id.startswith(LEGACY_SEED_PREFIX)
        and is_blank(item.get("audio_text"))
    ):
        errors.append(f"{ex_id}: speaking requires non-blank audio_text")


def _validate_micro_taxonomy(
    ex_id: str,
    item: Mapping[str, object],
    meta: Mapping[str, object],
    rel: str,
    interests: set[str],
    cefrs: set[str],
    nodes: set[str],
    errors: list[str],
) -> None:
    primary = item.get("primary_interest")
    if primary != meta.get("interest_code"):
        errors.append(f"{ex_id}: primary_interest does not match shard {rel}")
    if item.get("cefr_level") != meta.get("cefr_level"):
        errors.append(f"{ex_id}: cefr_level does not match shard {rel}")
    if primary not in interests:
        errors.append(f"{ex_id}: unknown primary_interest {primary!r}")
    if primary not in _as_str_list(item.get("interest_codes")):
        errors.append(f"{ex_id}: primary_interest missing from interest_codes")
    if item.get("cefr_level") not in cefrs:
        errors.append(f"{ex_id}: unknown cefr_level {item.get('cefr_level')!r}")
    for node in _as_str_list(item.get("knowledge_node_codes")):
        if node not in nodes:
            errors.append(f"{ex_id}: unknown knowledge_node_code {node!r}")


def _validate_micro_item_common(
    ex_id: str,
    item: Mapping[str, object],
    meta: Mapping[str, object],
    rel: str,
    interests: set[str],
    cefrs: set[str],
    nodes: set[str],
    errors: list[str],
) -> str:
    _validate_micro_taxonomy(ex_id, item, meta, rel, interests, cefrs, nodes, errors)
    if is_blank(item.get("question")):
        errors.append(f"{ex_id}: blank question")
    ca_raw = item.get("correct_answer")
    ca = ca_raw if isinstance(ca_raw, str) else ""
    if is_blank(ca_raw):
        errors.append(f"{ex_id}: blank correct_answer")
    elif "//" in ca:
        errors.append(f"{ex_id}: unexpanded '//' in correct_answer: {ca!r}")
    for acc in _as_str_list(item.get("acceptable_answers")):
        if is_blank(acc) or "//" in acc:
            errors.append(f"{ex_id}: invalid acceptable_answer: {acc!r}")
    return ca


def validate_micro_shards(
    manifest: Mapping[str, object],
    validator: _Validator,
    interests: set[str],
    cefrs: set[str],
    nodes: set[str],
    seen_ids: set[str],
    errors: list[str],
) -> tuple[int, int]:
    shards = _as_dict_list(_get_nested_dict(manifest, "shards").get("micro"))
    referenced: set[str] = set()
    seen_sources: set[str] = set()
    total_items = 0

    for meta in shards:
        rel = str(meta.get("path", ""))
        referenced.add(rel)
        data, raw = check_shard_integrity(meta, f"micro:{rel}", errors)
        if data is None:
            continue
        if len(raw) > MAX_MICRO_BYTES:
            errors.append(f"Micro shard exceeds {MAX_MICRO_BYTES} bytes: {rel} ({len(raw)})")
        validate_with_schema(validator, data, rel, errors)
        items = _as_dict_list(data)
        if len(items) > MAX_MICRO_ITEMS:
            errors.append(f"Micro shard exceeds {MAX_MICRO_ITEMS} items: {rel} ({len(items)})")
        if meta.get("item_count") != len(items):
            manifest_count = meta.get("item_count")
            errors.append(
                f"Micro item_count mismatch in {rel}: manifest={manifest_count} actual={len(items)}"
            )
        for item in items:
            total_items += 1
            ex_id = str(item.get("id", ""))
            source = str(item.get("source", ""))
            if ex_id in seen_ids:
                errors.append(f"Duplicate id: {ex_id}")
            seen_ids.add(ex_id)
            if source in seen_sources:
                errors.append(f"{ex_id}: duplicate source {source!r}")
            seen_sources.add(source)
            ca = _validate_micro_item_common(
                ex_id, item, meta, rel, interests, cefrs, nodes, errors
            )
            _validate_micro_type_rules(ex_id, item, ca, errors)

    check_unreferenced_files("micro", referenced, errors)
    return len(shards), total_items


def _validate_passage_paragraphs(
    pid: str, data: Mapping[str, object], errors: list[str]
) -> None:
    para_ids: set[str] = set()
    for para in _as_dict_list(data.get("paragraphs")):
        para_id = para.get("id")
        para_txt = para.get("text")
        if is_blank(para_id) or is_blank(para_txt):
            errors.append(f"{pid}: blank paragraph id or text")
        elif has_control_chars(str(para_txt)):
            errors.append(f"{pid}: control characters in paragraph {para_id}")
        if str(para_id) in para_ids:
            errors.append(f"{pid}: duplicate paragraph id {para_id}")
        para_ids.add(str(para_id))


def _validate_passage_taxonomy_and_text(
    pid: str,
    data: Mapping[str, object],
    meta: Mapping[str, object],
    interests: set[str],
    cefrs: set[str],
    errors: list[str],
) -> None:
    if data.get("primary_interest") != meta.get("primary_interest"):
        errors.append(f"{pid}: manifest primary_interest mismatch")
    if data.get("cefr_level") != meta.get("cefr_level"):
        errors.append(f"{pid}: manifest cefr_level mismatch")
    if data.get("primary_interest") not in interests:
        errors.append(f"{pid}: unknown primary_interest {data.get('primary_interest')!r}")
    if data.get("primary_interest") not in _as_str_list(data.get("interest_codes")):
        errors.append(f"{pid}: primary_interest missing from interest_codes")
    if data.get("cefr_level") not in cefrs:
        errors.append(f"{pid}: unknown cefr_level {data.get('cefr_level')!r}")
    p_text = data.get("text")
    if is_blank(p_text):
        errors.append(f"{pid}: blank text")
    elif has_control_chars(str(p_text)):
        errors.append(f"{pid}: control characters found in text")
    if is_blank(data.get("title")):
        errors.append(f"{pid}: blank title")


def _validate_single_passage(
    meta: Mapping[str, object],
    validator: _Validator,
    interests: set[str],
    cefrs: set[str],
    seen_ids: set[str],
    errors: list[str],
) -> tuple[str, dict[str, object]] | None:
    rel = str(meta.get("path", ""))
    raw_data, _ = check_shard_integrity(meta, f"passage:{rel}", errors)
    if raw_data is None:
        return None
    validate_with_schema(validator, raw_data, rel, errors)
    data = _as_dict(raw_data)
    if data is None:
        return None
    pid = str(data.get("id", ""))
    if pid != meta.get("id"):
        errors.append(f"Passage id mismatch in {rel}: {pid} != {meta.get('id')}")
    if pid in seen_ids:
        errors.append(f"Duplicate id: {pid}")
    seen_ids.add(pid)
    _validate_passage_taxonomy_and_text(pid, data, meta, interests, cefrs, errors)
    _validate_passage_paragraphs(pid, data, errors)
    return pid, data


def _validate_single_selection(
    q_id: str,
    q_type: str,
    q: Mapping[str, object],
    eff_opts: list[str] | None,
    errors: list[str],
) -> None:
    ca = q.get("correct_answer")
    if is_blank(ca):
        errors.append(f"{q_id}: blank correct_answer")
    elif isinstance(ca, str) and "//" in ca:
        errors.append(f"{q_id}: unexpanded '//' in correct_answer: {ca!r}")
    if q_type not in {"true_false_not_given", "yes_no_not_given", "multiple_choice"}:
        return
    if eff_opts is None or len(eff_opts) < 2:
        errors.append(f"{q_id}: {q_type} missing effective options")
    elif ca not in eff_opts:
        errors.append(f"{q_id}: correct_answer {ca!r} not in options")


def _validate_multi_selection(
    q_id: str,
    q: Mapping[str, object],
    eff_opts: list[str] | None,
    errors: list[str],
) -> None:
    if q.get("correct_answer") is not None:
        errors.append(f"{q_id}: multi-select question should have null correct_answer")
    raw_cas = q.get("correct_answers")
    cas = _as_str_list(raw_cas)
    if not isinstance(raw_cas, list) or len(cas) < 2:
        errors.append(f"{q_id}: multi-select requires >= 2 correct_answers")
        return
    for item in cas:
        if is_blank(item) or "//" in item:
            errors.append(f"{q_id}: invalid item in correct_answers: {item!r}")
        if eff_opts is not None and item not in eff_opts:
            errors.append(f"{q_id}: correct_answers item {item!r} not in options")


def _validate_reading_question(
    q: Mapping[str, object],
    q_type: str,
    sel_mode: str,
    g_opts: list[str] | None,
    cefrs: set[str],
    seen_ids: set[str],
    errors: list[str],
) -> int:
    q_id = str(q.get("id", ""))
    if q_id in seen_ids:
        errors.append(f"Duplicate id: {q_id}")
    seen_ids.add(q_id)
    if is_blank(q.get("text")):
        errors.append(f"{q_id}: blank question text")
    if q.get("cefr_level") not in cefrs:
        errors.append(f"{q_id}: unknown cefr_level {q.get('cefr_level')!r}")
    eff_opts = _as_str_list(q.get("options")) if q.get("options") is not None else g_opts
    if sel_mode == "single":
        _validate_single_selection(q_id, q_type, q, eff_opts, errors)
    elif sel_mode == "multiple":
        _validate_multi_selection(q_id, q, eff_opts, errors)
    else:
        errors.append(f"{q_id}: unknown selection_mode {sel_mode!r}")
    for acc in _as_str_list(q.get("acceptable_answers")):
        if is_blank(acc) or "//" in acc:
            errors.append(f"{q_id}: invalid acceptable_answer: {acc!r}")
    return _as_int(q.get("question_number"))


def _validate_group_header(
    gid: str,
    pid: str,
    data: Mapping[str, object],
    meta: Mapping[str, object],
    errors: list[str],
) -> tuple[str, str, str, list[str] | None]:
    q_type = str(data.get("question_type", ""))
    if q_type != meta.get("question_type"):
        errors.append(f"{gid}: manifest question_type mismatch")
    media_status = str(data.get("media_status", ""))
    if media_status != meta.get("media_status"):
        errors.append(f"{gid}: manifest media_status mismatch")
    if data.get("requires_media") != (media_status != "not_required"):
        errors.append(f"{gid}: inconsistent requires_media vs media_status")
    if is_blank(data.get("instruction")):
        errors.append(f"{gid}: blank instruction")
    g_opts = _as_str_list(data.get("options")) if data.get("options") is not None else None
    if q_type == "true_false_not_given" and g_opts != EXPECTED_TFNG:
        errors.append(f"{gid}: true_false_not_given options must equal {EXPECTED_TFNG}")
    if q_type == "yes_no_not_given" and g_opts != EXPECTED_YNNG:
        errors.append(f"{gid}: yes_no_not_given options must equal {EXPECTED_YNNG}")
    sel_mode = str(data.get("selection_mode", ""))
    return q_type, media_status, sel_mode, g_opts


def _validate_single_group(
    meta: Mapping[str, object],
    validator: _Validator,
    passages_by_id: Mapping[str, dict[str, object]],
    cefrs: set[str],
    seen_ids: set[str],
    groups_by_passage: dict[str, list[str]],
    q_count_by_passage: dict[str, int],
    q_nums_by_test: dict[str, list[int]],
    media_unavailable_groups: list[str],
    errors: list[str],
) -> tuple[int, int]:
    rel = str(meta.get("path", ""))
    raw_data, _ = check_shard_integrity(meta, f"group:{rel}", errors)
    if raw_data is None:
        return 0, 0
    validate_with_schema(validator, raw_data, rel, errors)
    data = _as_dict(raw_data)
    if data is None:
        return 0, 0
    gid = str(data.get("id", ""))
    pid = str(data.get("passage_id", ""))
    if gid != meta.get("id"):
        errors.append(f"Group id mismatch in {rel}: {gid} != {meta.get('id')}")
    if pid != meta.get("passage_id"):
        errors.append(f"Group passage_id mismatch in {rel}: {pid} != {meta.get('passage_id')}")
    if gid in seen_ids:
        errors.append(f"Duplicate id: {gid}")
    seen_ids.add(gid)
    if pid not in passages_by_id:
        errors.append(f"{gid}: references unknown passage_id {pid}")
        return 0, 0
    groups_by_passage[pid].append(gid)
    source_test_id = str(passages_by_id[pid].get("source_test_id", ""))
    q_type, media_status, sel_mode, g_opts = _validate_group_header(gid, pid, data, meta, errors)
    questions = _as_dict_list(data.get("questions"))
    if meta.get("question_count") != len(questions):
        manifest_q = meta.get("question_count")
        errors.append(f"{gid}: manifest question_count={manifest_q} actual={len(questions)}")
    media_q = 0
    if media_status == "missing_image_text_only":
        media_unavailable_groups.append(gid)
        media_q = len(questions)
    for q in questions:
        q_num = _validate_reading_question(q, q_type, sel_mode, g_opts, cefrs, seen_ids, errors)
        q_count_by_passage[pid] += 1
        q_nums_by_test[source_test_id].append(q_num)
    return len(questions), media_q


def _check_passage_group_totals(
    manifest: Mapping[str, object],
    passage_metas: list[dict[str, object]],
    passages_by_id: Mapping[str, dict[str, object]],
    groups_by_passage: Mapping[str, list[str]],
    q_count_by_passage: Mapping[str, int],
    q_nums_by_test: Mapping[str, list[int]],
    media_unavailable_groups: list[str],
    errors: list[str],
) -> None:
    meta_by_id = {str(m.get("id", "")): m for m in passage_metas}
    for pid, p_data in passages_by_id.items():
        declared = _as_str_list(p_data.get("group_ids"))
        actual = sorted(groups_by_passage.get(pid, []))
        if sorted(declared) != actual:
            errors.append(f"{pid}: group_ids mismatch declared={declared} actual={actual}")
        manifest_meta = meta_by_id.get(pid)
        actual_q = q_count_by_passage.get(pid, 0)
        if manifest_meta is not None and manifest_meta.get("question_count") != actual_q:
            manifest_q = manifest_meta.get("question_count")
            errors.append(f"{pid}: manifest question_count={manifest_q} actual={actual_q}")
    for test_id, nums in sorted(q_nums_by_test.items()):
        sorted_nums = sorted(nums)
        if len(sorted_nums) != len(set(sorted_nums)):
            errors.append(f"{test_id}: duplicate question_number entries")
        if sorted_nums != list(range(1, len(sorted_nums) + 1)):
            errors.append(f"{test_id}: non-continuous question numbering")
    source_notes = _get_nested_dict(manifest, "source_notes")
    declared_unavailable = sorted(_as_str_list(source_notes.get("media_unavailable_groups")))
    if sorted(media_unavailable_groups) != declared_unavailable:
        errors.append(
            f"media_unavailable_groups mismatch: manifest={declared_unavailable} "
            f"actual={sorted(media_unavailable_groups)}"
        )


def validate_passages_and_groups(
    manifest: Mapping[str, object],
    passage_validator: _Validator,
    group_validator: _Validator,
    interests: set[str],
    cefrs: set[str],
    seen_ids: set[str],
    errors: list[str],
) -> tuple[int, int, int, int]:
    shards = _get_nested_dict(manifest, "shards")
    passage_metas = _as_dict_list(shards.get("reading_passages"))
    group_metas = _as_dict_list(shards.get("reading_groups"))
    passages_by_id: dict[str, dict[str, object]] = {}
    referenced_passages: set[str] = set()
    referenced_groups: set[str] = set()
    for meta in passage_metas:
        referenced_passages.add(str(meta.get("path", "")))
        parsed = _validate_single_passage(
            meta, passage_validator, interests, cefrs, seen_ids, errors
        )
        if parsed is not None:
            passages_by_id[parsed[0]] = parsed[1]

    groups_by_passage: dict[str, list[str]] = defaultdict(list)
    q_count_by_passage: dict[str, int] = defaultdict(int)
    q_nums_by_test: dict[str, list[int]] = defaultdict(list)
    media_unavailable_groups: list[str] = []
    total_questions = 0
    media_unavailable_questions = 0

    for meta in group_metas:
        referenced_groups.add(str(meta.get("path", "")))
        q_cnt, m_cnt = _validate_single_group(
            meta,
            group_validator,
            passages_by_id,
            cefrs,
            seen_ids,
            groups_by_passage,
            q_count_by_passage,
            q_nums_by_test,
            media_unavailable_groups,
            errors,
        )
        total_questions += q_cnt
        media_unavailable_questions += m_cnt

    _check_passage_group_totals(
        manifest,
        passage_metas,
        passages_by_id,
        groups_by_passage,
        q_count_by_passage,
        q_nums_by_test,
        media_unavailable_groups,
        errors,
    )
    check_unreferenced_files("reading/passages", referenced_passages, errors)
    check_unreferenced_files("reading/groups", referenced_groups, errors)
    return len(passage_metas), len(group_metas), total_questions, media_unavailable_questions


def _validate_preset_taxonomy(
    preset_id: str,
    data: Mapping[str, object],
    meta: Mapping[str, object],
    interests: set[str],
    cefrs: set[str],
    session_modes: set[str],
    errors: list[str],
) -> list[str]:
    if data.get("session_mode") != meta.get("session_mode"):
        errors.append(f"{preset_id}: manifest session_mode mismatch")
    if data.get("session_mode") not in session_modes:
        errors.append(f"{preset_id}: unknown session_mode {data.get('session_mode')!r}")
    if data.get("min_cefr_level") not in cefrs:
        errors.append(f"{preset_id}: unknown min_cefr_level")
    for lvl in _as_str_list(data.get("recommended_for_levels")):
        if lvl not in cefrs:
            errors.append(f"{preset_id}: unknown recommended level {lvl!r}")
    preset_interests = _as_str_list(data.get("interest_codes"))
    for code in preset_interests:
        if code not in interests:
            errors.append(f"{preset_id}: unknown interest_code {code!r}")
    return preset_interests


def _validate_preset_selection(
    preset_id: str,
    data: Mapping[str, object],
    preset_interests: list[str],
    errors: list[str],
) -> None:
    sel = _as_dict(data.get("item_selection"))
    if sel is None:
        return
    focus = sel.get("focus_interest")
    if focus is not None and focus not in preset_interests:
        errors.append(f"{preset_id}: focus_interest {focus!r} not in interest_codes")
    excluded = _as_str_list(sel.get("exclude_media_status"))
    if sel.get("kind") == "reading_passage" and "missing_image_text_only" not in excluded:
        errors.append(f"{preset_id}: reading_passage preset must exclude missing_image_text_only")


def _validate_single_preset(
    meta: Mapping[str, object],
    validator: _Validator,
    interests: set[str],
    cefrs: set[str],
    session_modes: set[str],
    seen_ids: set[str],
    errors: list[str],
) -> None:
    rel = str(meta.get("path", ""))
    raw_data, _ = check_shard_integrity(meta, f"preset:{rel}", errors)
    if raw_data is None:
        return
    validate_with_schema(validator, raw_data, rel, errors)
    data = _as_dict(raw_data)
    if data is None:
        return
    preset_id = str(data.get("id", ""))
    if preset_id != meta.get("id"):
        errors.append(f"Preset id mismatch in {rel}: {preset_id} != {meta.get('id')}")
    if preset_id in seen_ids:
        errors.append(f"Duplicate id: {preset_id}")
    seen_ids.add(preset_id)
    preset_interests = _validate_preset_taxonomy(
        preset_id, data, meta, interests, cefrs, session_modes, errors
    )
    _validate_preset_selection(preset_id, data, preset_interests, errors)


def validate_presets(
    manifest: Mapping[str, object],
    validator: _Validator,
    interests: set[str],
    cefrs: set[str],
    session_modes: set[str],
    seen_ids: set[str],
    errors: list[str],
) -> int:
    preset_metas = _as_dict_list(_get_nested_dict(manifest, "shards").get("presets"))
    referenced: set[str] = set()
    for meta in preset_metas:
        referenced.add(str(meta.get("path", "")))
        _validate_single_preset(meta, validator, interests, cefrs, session_modes, seen_ids, errors)
    check_unreferenced_files("presets", referenced, errors)
    return len(preset_metas)


def _check_manifest_counts(
    manifest_data: Mapping[str, object],
    actual_counts: Mapping[str, int],
    errors: list[str],
) -> None:
    counts = _get_nested_dict(manifest_data, "counts")
    for key, actual in actual_counts.items():
        if counts.get(key) != actual:
            errors.append(
                f"manifest.counts.{key} mismatch: manifest={counts.get(key)} actual={actual}"
            )
    if actual_counts["reading_passages"] != EXPECTED_READING_PASSAGES:
        actual = actual_counts["reading_passages"]
        errors.append(f"Expected {EXPECTED_READING_PASSAGES} reading passages, got {actual}")
    if actual_counts["reading_groups"] != EXPECTED_READING_GROUPS:
        actual = actual_counts["reading_groups"]
        errors.append(f"Expected {EXPECTED_READING_GROUPS} reading groups, got {actual}")
    if actual_counts["reading_questions"] != EXPECTED_READING_QUESTIONS:
        actual = actual_counts["reading_questions"]
        errors.append(f"Expected {EXPECTED_READING_QUESTIONS} reading questions, got {actual}")
    if actual_counts["micro_exercises"] < EXPECTED_MIN_MICRO_EXERCISES:
        actual = actual_counts["micro_exercises"]
        errors.append(f"Expected >= {EXPECTED_MIN_MICRO_EXERCISES} micro exercises, got {actual}")
    if actual_counts["reading_questions_media_unavailable"] != EXPECTED_MEDIA_UNAVAILABLE_QUESTIONS:
        actual = actual_counts["reading_questions_media_unavailable"]
        errors.append(
            f"Expected {EXPECTED_MEDIA_UNAVAILABLE_QUESTIONS} media-unavailable questions, "
            f"got {actual}"
        )
    source_notes = _get_nested_dict(manifest_data, "source_notes")
    missing_tests = _as_str_list(source_notes.get("missing_reading_tests"))
    if sorted(missing_tests) != EXPECTED_MISSING_TESTS:
        errors.append(
            f"missing_reading_tests mismatch: expected={EXPECTED_MISSING_TESTS} "
            f"actual={missing_tests}"
        )


def _print_errors(errors: list[str]) -> int:
    print(f"VALIDATION FAILED ({len(errors)} error(s)):")
    for err in errors:
        print(f"  - {err}")
    return 1


def main() -> int:
    errors: list[str] = []
    manifest_raw_obj, manifest_raw = load_json_bytes(CONTENT_DIR / "manifest.json", errors)
    manifest_data = _as_dict(manifest_raw_obj)
    if manifest_data is None:
        return _print_errors(errors)

    factory = _load_validator_factory()
    validators = validate_schemas(manifest_data, factory, errors)
    if "manifest" in validators:
        validate_with_schema(validators["manifest"], manifest_data, "manifest.json", errors)
    required_validators = {"micro_exercise", "reading_passage", "reading_group", "preset"}
    if not required_validators.issubset(validators):
        return _print_errors(errors)

    taxonomy = _get_nested_dict(manifest_data, "taxonomy")
    interests = set(_as_str_list(taxonomy.get("interest_codes")))
    cefrs = set(_as_str_list(taxonomy.get("cefr_levels")))
    nodes = set(_as_str_list(taxonomy.get("knowledge_node_codes")))
    session_modes = set(_as_str_list(taxonomy.get("session_modes")))
    seen_ids: set[str] = set()

    micro_shards, micro_items = validate_micro_shards(
        manifest_data, validators["micro_exercise"], interests, cefrs, nodes, seen_ids, errors
    )
    passage_count, group_count, question_count, media_unavail_q = validate_passages_and_groups(
        manifest_data,
        validators["reading_passage"],
        validators["reading_group"],
        interests,
        cefrs,
        seen_ids,
        errors,
    )
    preset_count = validate_presets(
        manifest_data, validators["preset"], interests, cefrs, session_modes, seen_ids, errors
    )
    actual_counts = {
        "micro_exercises": micro_items,
        "micro_shards": micro_shards,
        "reading_passages": passage_count,
        "reading_groups": group_count,
        "reading_questions": question_count,
        "reading_questions_media_unavailable": media_unavail_q,
        "presets": preset_count,
    }
    _check_manifest_counts(manifest_data, actual_counts, errors)
    if errors:
        return _print_errors(errors)

    print(
        f"VALIDATION OK: micro={micro_items} ({micro_shards} shards), "
        f"passages={passage_count}, groups={group_count}, "
        f"questions={question_count} (media_unavailable={media_unavail_q}), "
        f"presets={preset_count}, unique_ids={len(seen_ids)}"
    )
    print(f"Manifest SHA-256: {sha256_bytes(manifest_raw)} ({len(manifest_raw)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
