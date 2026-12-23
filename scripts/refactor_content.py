import argparse
import hashlib
import itertools
import json
import pathlib
import re
import shutil
import sys
from collections import defaultdict
from collections.abc import Mapping
from typing import cast

ROOT = pathlib.Path(__file__).resolve().parent.parent
PARSED_DIR = ROOT / "mobile" / "parsed_tests"
SCHEMA_SQL_PATH = ROOT / "contracts" / "schema_yazykoved.sql"
MICRO_EXPANSION_PATH = ROOT / "scripts" / "micro_expansion.json"
CONTENT_DIR = ROOT / "content"

INTEREST_CODES = ["daily", "travel", "business", "culture", "science"]
CEFR_LEVELS = ["A1", "A2", "B1", "B2", "C1", "C2"]
KNOWLEDGE_NODE_CODES = [
    "present_simple",
    "adverbs_of_frequency",
    "present_continuous",
    "past_simple",
    "past_continuous",
    "present_perfect",
    "past_perfect",
    "conditionals_first",
    "conditionals_second",
    "passive_voice",
]
SESSION_MODES = ["micro_lesson", "interest_preset", "long_reading"]

MAX_MICRO_ITEMS = 25
MAX_MICRO_BYTES = 25600

PASSAGE_TAXONOMY: dict[str, dict[str, object]] = {
    "r01_p1": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "science"],
        "subtopics": ["history", "technology"],
        "cefr_level": "B2",
        "difficulty_elo": 1640,
    },
    "r01_p2": {
        "primary_interest": "science",
        "interest_codes": ["science", "daily"],
        "subtopics": ["conservation", "biology"],
        "cefr_level": "B2",
        "difficulty_elo": 1660,
    },
    "r01_p3": {
        "primary_interest": "travel",
        "interest_codes": ["travel", "culture"],
        "subtopics": ["architecture", "engineering"],
        "cefr_level": "B2",
        "difficulty_elo": 1620,
    },
    "r02_p1": {
        "primary_interest": "science",
        "interest_codes": ["science", "daily"],
        "subtopics": ["neuroscience", "psychology"],
        "cefr_level": "C1",
        "difficulty_elo": 1760,
    },
    "r02_p2": {
        "primary_interest": "science",
        "interest_codes": ["science", "business"],
        "subtopics": ["agriculture", "biology"],
        "cefr_level": "B2",
        "difficulty_elo": 1650,
    },
    "r02_p3": {
        "primary_interest": "travel",
        "interest_codes": ["travel", "culture"],
        "subtopics": ["tourism", "society"],
        "cefr_level": "C1",
        "difficulty_elo": 1780,
    },
    "r03_p1": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "science"],
        "subtopics": ["linguistics", "lexicography"],
        "cefr_level": "C1",
        "difficulty_elo": 1740,
    },
    "r03_p2": {
        "primary_interest": "travel",
        "interest_codes": ["travel", "science"],
        "subtopics": ["architecture", "urban_planning"],
        "cefr_level": "B2",
        "difficulty_elo": 1660,
    },
    "r03_p3": {
        "primary_interest": "business",
        "interest_codes": ["business", "daily"],
        "subtopics": ["economics", "labour"],
        "cefr_level": "C1",
        "difficulty_elo": 1790,
    },
    "r04_p1": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "science"],
        "subtopics": ["materials", "design"],
        "cefr_level": "B2",
        "difficulty_elo": 1680,
    },
    "r04_p2": {
        "primary_interest": "business",
        "interest_codes": ["business", "daily"],
        "subtopics": ["career", "management"],
        "cefr_level": "B2",
        "difficulty_elo": 1670,
    },
    "r04_p3": {
        "primary_interest": "science",
        "interest_codes": ["science"],
        "subtopics": ["ecology", "forestry", "conservation"],
        "cefr_level": "C1",
        "difficulty_elo": 1800,
    },
    "r05_p1": {
        "primary_interest": "science",
        "interest_codes": ["science", "culture"],
        "subtopics": ["aerospace", "history"],
        "cefr_level": "C1",
        "difficulty_elo": 1750,
    },
    "r05_p2": {
        "primary_interest": "daily",
        "interest_codes": ["daily", "science"],
        "subtopics": ["healthcare", "public_health"],
        "cefr_level": "B2",
        "difficulty_elo": 1670,
    },
    "r05_p3": {
        "primary_interest": "science",
        "interest_codes": ["science", "culture"],
        "subtopics": ["philosophy_of_science", "research"],
        "cefr_level": "C1",
        "difficulty_elo": 1840,
    },
    "r06_p1": {
        "primary_interest": "science",
        "interest_codes": ["science"],
        "subtopics": ["ecology", "agriculture", "biology"],
        "cefr_level": "B2",
        "difficulty_elo": 1640,
    },
    "r06_p2": {
        "primary_interest": "business",
        "interest_codes": ["business", "science"],
        "subtopics": ["economics", "agriculture", "environment"],
        "cefr_level": "C1",
        "difficulty_elo": 1820,
    },
    "r06_p3": {
        "primary_interest": "business",
        "interest_codes": ["business", "culture"],
        "subtopics": ["sociology", "management"],
        "cefr_level": "C1",
        "difficulty_elo": 1790,
    },
    "r07_p1": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "travel"],
        "subtopics": ["museums", "anthropology"],
        "cefr_level": "C1",
        "difficulty_elo": 1760,
    },
    "r07_p2": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "science"],
        "subtopics": ["archaeology", "ecology"],
        "cefr_level": "C1",
        "difficulty_elo": 1780,
    },
    "r07_p3": {
        "primary_interest": "daily",
        "interest_codes": ["daily", "science"],
        "subtopics": ["healthcare", "biology", "psychology"],
        "cefr_level": "C1",
        "difficulty_elo": 1740,
    },
    "r08_p1": {
        "primary_interest": "science",
        "interest_codes": ["science", "travel"],
        "subtopics": ["environment", "urban_planning", "transport"],
        "cefr_level": "C1",
        "difficulty_elo": 1750,
    },
    "r08_p2": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "business"],
        "subtopics": ["history", "society"],
        "cefr_level": "C1",
        "difficulty_elo": 1770,
    },
    "r08_p3": {
        "primary_interest": "business",
        "interest_codes": ["business"],
        "subtopics": ["management", "economics"],
        "cefr_level": "C1",
        "difficulty_elo": 1810,
    },
    "r09_p1": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "daily"],
        "subtopics": ["linguistics", "history", "literature"],
        "cefr_level": "B2",
        "difficulty_elo": 1650,
    },
    "r09_p2": {
        "primary_interest": "science",
        "interest_codes": ["science", "daily"],
        "subtopics": ["psychology", "genetics", "behaviour"],
        "cefr_level": "C1",
        "difficulty_elo": 1800,
    },
    "r09_p3": {
        "primary_interest": "science",
        "interest_codes": ["science", "business"],
        "subtopics": ["environment", "economics", "media"],
        "cefr_level": "C1",
        "difficulty_elo": 1810,
    },
    "r10_p1": {
        "primary_interest": "science",
        "interest_codes": ["science", "business"],
        "subtopics": ["chemistry", "materials", "history"],
        "cefr_level": "B2",
        "difficulty_elo": 1660,
    },
    "r10_p2": {
        "primary_interest": "daily",
        "interest_codes": ["daily", "science"],
        "subtopics": ["psychology", "neuroscience"],
        "cefr_level": "B2",
        "difficulty_elo": 1640,
    },
    "r10_p3": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "science"],
        "subtopics": ["linguistics", "history"],
        "cefr_level": "C1",
        "difficulty_elo": 1770,
    },
    "r14_p1": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "science"],
        "subtopics": ["archaeology", "lidar"],
        "cefr_level": "C1",
        "difficulty_elo": 1780,
    },
    "r14_p2": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "travel"],
        "subtopics": ["archaeology", "urban_planning", "linguistics"],
        "cefr_level": "C1",
        "difficulty_elo": 1830,
    },
    "r14_p3": {
        "primary_interest": "culture",
        "interest_codes": ["culture", "science"],
        "subtopics": ["archaeology", "geology"],
        "cefr_level": "C1",
        "difficulty_elo": 1790,
    },
}

QUESTION_TYPE_ELO_OFFSET: dict[str, int] = {
    "sentence_completion": -80,
    "table_completion": -80,
    "short_answer": -80,
    "flowchart_completion": -80,
    "notes_completion": -60,
    "true_false_not_given": -40,
    "diagram_labelling": -40,
    "matching_names": 0,
    "matching_features": 0,
    "matching_information": 40,
    "summary_completion": 40,
    "multiple_choice": 60,
    "matching_headings": 60,
    "yes_no_not_given": 80,
}

TEXT_ONLY_DIAGRAM_GROUPS = {
    ("reading_03", 1, "7-11"),
    ("reading_04", 1, "6-8"),
}

MISSING_MEDIA_DIAGRAM_GROUPS = {
    ("reading_02", 2, "20-23"),
    ("reading_06", 1, "6-8"),
}

OCR_ANSWER_EXTRA_ALIASES: dict[tuple[str, int], list[str]] = {
    ("reading_04", 37): ["distribution"],
}

PHRASE_SLASH_EXPANSIONS: dict[str, list[str]] = {
    "logging takes place/occurs": ["logging takes place", "logging occurs"],
}

SEED_META: dict[str, dict[str, object]] = {
    "01900000-0000-7000-8100-000000000001": {
        "interest_codes": ["daily"],
        "subtopics": ["morning_routine"],
        "knowledge_node_codes": [],
    },
    "01900000-0000-7000-8100-000000000002": {
        "interest_codes": ["daily"],
        "subtopics": ["morning_routine"],
        "knowledge_node_codes": ["present_simple"],
    },
    "01900000-0000-7000-8100-000000000003": {
        "interest_codes": ["travel", "daily"],
        "subtopics": ["tickets"],
        "knowledge_node_codes": ["present_simple", "adverbs_of_frequency"],
    },
    "01900000-0000-7000-8100-000000000004": {
        "interest_codes": ["travel"],
        "subtopics": ["transport"],
        "knowledge_node_codes": ["present_continuous"],
    },
    "01900000-0000-7000-8100-000000000005": {
        "interest_codes": ["daily"],
        "subtopics": ["food"],
        "knowledge_node_codes": [],
    },
    "01900000-0000-7000-8100-000000000006": {
        "interest_codes": ["travel"],
        "subtopics": ["transport", "directions"],
        "knowledge_node_codes": ["present_simple"],
    },
    "01900000-0000-7000-8100-000000000007": {
        "interest_codes": ["daily"],
        "subtopics": ["routine"],
        "knowledge_node_codes": ["present_simple", "adverbs_of_frequency"],
    },
    "01900000-0000-7000-8100-000000000008": {
        "interest_codes": ["travel"],
        "subtopics": ["airport"],
        "knowledge_node_codes": [],
    },
    "01900000-0000-7000-8100-000000000009": {
        "interest_codes": ["culture", "travel"],
        "subtopics": ["museums"],
        "knowledge_node_codes": ["past_simple"],
    },
    "01900000-0000-7000-8100-000000000010": {
        "interest_codes": ["business"],
        "subtopics": ["reporting"],
        "knowledge_node_codes": ["past_continuous"],
    },
    "01900000-0000-7000-8100-000000000011": {
        "interest_codes": ["business"],
        "subtopics": ["contracts"],
        "knowledge_node_codes": ["present_perfect"],
    },
    "01900000-0000-7000-8100-000000000012": {
        "interest_codes": ["travel"],
        "subtopics": ["airport"],
        "knowledge_node_codes": ["present_simple"],
    },
    "01900000-0000-7000-8100-000000000013": {
        "interest_codes": ["business"],
        "subtopics": ["meetings"],
        "knowledge_node_codes": ["conditionals_first"],
    },
    "01900000-0000-7000-8100-000000000014": {
        "interest_codes": ["culture"],
        "subtopics": ["exhibitions"],
        "knowledge_node_codes": ["present_perfect"],
    },
    "01900000-0000-7000-8100-000000000015": {
        "interest_codes": ["science"],
        "subtopics": ["research"],
        "knowledge_node_codes": [],
    },
    "01900000-0000-7000-8100-000000000016": {
        "interest_codes": ["science"],
        "subtopics": ["astronomy"],
        "knowledge_node_codes": ["past_perfect"],
    },
    "01900000-0000-7000-8100-000000000017": {
        "interest_codes": ["business"],
        "subtopics": ["finance"],
        "knowledge_node_codes": ["conditionals_second"],
    },
    "01900000-0000-7000-8100-000000000018": {
        "interest_codes": ["science"],
        "subtopics": ["research"],
        "knowledge_node_codes": ["passive_voice"],
    },
    "01900000-0000-7000-8100-000000000019": {
        "interest_codes": ["culture"],
        "subtopics": ["art_restoration"],
        "knowledge_node_codes": ["passive_voice"],
    },
    "01900000-0000-7000-8100-000000000020": {
        "interest_codes": ["science"],
        "subtopics": ["research"],
        "knowledge_node_codes": ["passive_voice", "past_perfect"],
    },
    "01900000-0000-7000-8100-000000000021": {
        "interest_codes": ["culture", "science"],
        "subtopics": ["linguistics"],
        "knowledge_node_codes": [],
    },
}

OPTION_PREFIX_RE = re.compile(r"^([A-Z])(?:[\.\):]|\s)\s*(.+)$")
INLINE_SLASH_TOKEN_RE = re.compile(r"\b([A-Za-z]+(?:/[A-Za-z]+)+)\b")
PAREN_RE = re.compile(r"\(([^()]+)\)")
CTRL_CHARS_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
GARBLED_LINE_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
PAGE_BREAK_RE = re.compile(
    r"\n\s*\n\s*(?:Test\s+\d+\s*\n\s*\d+\s*\n|\d+\s*\n\s*Reading\s*\n|Reading\s*\n\s*\d+\s*\n)",
    re.IGNORECASE,
)
LEADING_PDF_HEADER_RE = re.compile(
    r"^(?:\s*(?:Test\s+\d+|\d+|Practice\s+Test\s+\d+|READING_?|Reading|READING\s+PASSAGE\s+\d+|You\s+should\s+spend\s+about\s+20\s+minutes[^\n]*(?:\n[^\n]*below\.?|[^\n]*following\s*\n?\s*pages\.?)?)\s*\n)+",
    re.IGNORECASE,
)
LETTERED_PARA_START_RE = re.compile(
    r"(?m)^([A-J])(?:[ \t]{2,}|\t|[ \t]+(?=[A-Z\"\'\u2018\u201c]))"
)
SECTION_PARA_START_RE = re.compile(r"(?m)^Section[ \t]*([A-J])[ \t]*$")
RUNNING_HEADER_CHUNK_RE = re.compile(
    r"^(?:(?:Practice\s+)?Test\s+\d+|Reading)(?:\s+\d+)?$", re.IGNORECASE
)
TRAILING_PARA_KEY_RE = re.compile(
    r"\s+\d+\s+Paragraph\s+[A-Z](?:\s+\d+\s+Paragraph\s+[A-Z])+(?:\s+Example(?:\s+Answer)?)?\s*$",
    re.IGNORECASE,
)
MATCHING_FEATURE_LINE_RE = re.compile(r"^([A-Z])\s+(.+)$")
PARAGRAPH_RANGE_RE = re.compile(r"\(([A-Z])\s*[-\u2013\u2014]\s*([A-Z])\)")


def _as_dict(value: object) -> dict[str, object]:
    if not isinstance(value, dict):
        raise ValueError("Expected JSON object")
    raw = cast("dict[object, object]", value)
    return {str(k): v for k, v in raw.items()}


def _as_list(value: object) -> list[object]:
    if not isinstance(value, list):
        raise ValueError("Expected JSON array")
    return list(cast("list[object]", value))


def _as_str_list(value: object) -> list[str]:
    if not isinstance(value, list):
        return []
    return [str(item) for item in cast("list[object]", value)]


def _as_dict_list(value: object) -> list[dict[str, object]]:
    return [_as_dict(item) for item in _as_list(value)]


def _as_int(value: object, default: int = 0) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        return default
    return value


def _load_json(path: pathlib.Path) -> object:
    return cast("object", json.loads(path.read_text(encoding="utf-8")))


def serialize_json(data: object) -> bytes:
    return (json.dumps(data, ensure_ascii=False, indent=2, sort_keys=False) + "\n").encode(
        "utf-8"
    )


def write_json(path: pathlib.Path, data: object) -> tuple[str, int]:
    path.parent.mkdir(parents=True, exist_ok=True)
    payload = serialize_json(data)
    path.write_bytes(payload)
    digest = hashlib.sha256(payload).hexdigest()
    return digest, len(payload)


def dedupe_preserve(items: list[str]) -> list[str]:
    seen: set[str] = set()
    out: list[str] = []
    for item in items:
        cleaned = re.sub(r"\s+", " ", item).strip()
        if cleaned and cleaned not in seen:
            seen.add(cleaned)
            out.append(cleaned)
    return out


def cefr_from_elo(elo: int) -> str:
    if elo < 1000:
        return "A1"
    if elo < 1200:
        return "A2"
    if elo < 1400:
        return "B1"
    if elo < 1700:
        return "B2"
    if elo < 1950:
        return "C1"
    return "C2"


def clean_passage_text(raw: str) -> str:
    text = raw.replace("\r\n", "\n").replace("\r", "\n")
    text = re.sub(r"(?<=\w)\x0f(?=\w)", "-", text)
    tail_match = None
    for match in re.finditer(r"\n+[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]", text):
        if len(text) - match.start() <= 160:
            tail_match = match
            break
    if tail_match is not None:
        text = text[: tail_match.start()]
    lines: list[str] = []
    for line in text.split("\n"):
        if len(GARBLED_LINE_RE.findall(line)) >= 2:
            continue
        lines.append(CTRL_CHARS_RE.sub("", line).rstrip())
    text = "\n".join(lines)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def collapse_lines(block: str) -> str:
    return re.sub(r"\s+", " ", block.replace("\n", " ")).strip()


def _find_lettered_sequence(matches: list[re.Match[str]]) -> list[re.Match[str]] | None:
    for i, match in enumerate(matches):
        if match.group(1) != "A":
            continue
        seq = [match]
        expected_ord = ord("B")
        for nxt in matches[i + 1 :]:
            if ord(nxt.group(1)) == expected_ord:
                seq.append(nxt)
                expected_ord += 1
        if len(seq) >= 3:
            return seq
    return None


def extract_sequential_lettered_paragraphs(
    text: str, pattern: re.Pattern[str] = LETTERED_PARA_START_RE
) -> list[dict[str, str]] | None:
    matches = list(pattern.finditer(text))
    if not matches:
        return None
    start_idx = _find_lettered_sequence(matches)
    if start_idx is None:
        return None
    paragraphs: list[dict[str, str]] = []
    for idx, match in enumerate(start_idx):
        body_start = match.end()
        body_end = start_idx[idx + 1].start() if idx + 1 < len(start_idx) else len(text)
        body = collapse_lines(PAGE_BREAK_RE.sub(" ", text[body_start:body_end]))
        if body:
            paragraphs.append({"id": match.group(1), "text": body})
    if paragraphs:
        paragraphs[-1]["text"] = TRAILING_PARA_KEY_RE.sub("", paragraphs[-1]["text"]).strip()
    return paragraphs if len(paragraphs) >= 3 else None


def split_paragraphs(cleaned_text: str) -> list[dict[str, str]]:
    lettered = extract_sequential_lettered_paragraphs(cleaned_text, SECTION_PARA_START_RE)
    if lettered is None:
        lettered = extract_sequential_lettered_paragraphs(cleaned_text, LETTERED_PARA_START_RE)
    if lettered is not None:
        return lettered
    body = LEADING_PDF_HEADER_RE.sub("", cleaned_text).strip()
    body = PAGE_BREAK_RE.sub(" ", body)
    chunks = [collapse_lines(chunk) for chunk in re.split(r"\n\s*\n+", body)]
    paragraphs: list[dict[str, str]] = []
    for chunk in chunks:
        if not chunk:
            continue
        if re.fullmatch(r"[\d\W_]+", chunk):
            continue
        if RUNNING_HEADER_CHUNK_RE.fullmatch(chunk):
            continue
        paragraphs.append({"id": f"P{len(paragraphs) + 1}", "text": chunk})
    if paragraphs:
        paragraphs[-1]["text"] = TRAILING_PARA_KEY_RE.sub("", paragraphs[-1]["text"]).strip()
    if not paragraphs:
        fallback = collapse_lines(cleaned_text)
        return [{"id": "P1", "text": fallback}]
    return paragraphs


def expand_inline_slashes(phrase: str) -> list[str]:
    if phrase in PHRASE_SLASH_EXPANSIONS:
        return PHRASE_SLASH_EXPANSIONS[phrase]
    matches = list(INLINE_SLASH_TOKEN_RE.finditer(phrase))
    if not matches:
        return [phrase]
    parts: list[str] = []
    choices_list: list[list[str]] = []
    cursor = 0
    for match in matches:
        parts.append(phrase[cursor : match.start()])
        choices_list.append([p.strip() for p in match.group(1).split("/") if p.strip()])
        cursor = match.end()
    parts.append(phrase[cursor:])
    expanded: list[str] = []
    for combo in itertools.product(*choices_list):
        rebuilt: list[str] = []
        for idx, static in enumerate(parts):
            rebuilt.append(static)
            if idx < len(combo):
                rebuilt.append(combo[idx])
        expanded.append(re.sub(r"\s+", " ", "".join(rebuilt)).strip())
    return dedupe_preserve(expanded)


def expand_parentheses(phrase: str) -> list[str]:
    matches = list(PAREN_RE.finditer(phrase))
    if not matches:
        return [phrase]
    parts: list[str] = []
    choices_list: list[list[str]] = []
    cursor = 0
    for match in matches:
        parts.append(phrase[cursor : match.start()])
        inner = match.group(1).strip()
        choices_list.append([inner, ""])
        cursor = match.end()
    parts.append(phrase[cursor:])
    expanded: list[str] = []
    for combo in itertools.product(*choices_list):
        rebuilt: list[str] = []
        for idx, static in enumerate(parts):
            rebuilt.append(static)
            if idx < len(combo):
                rebuilt.append(combo[idx])
        cleaned = re.sub(r"\s+", " ", "".join(rebuilt)).strip()
        if cleaned:
            expanded.append(cleaned)
    return dedupe_preserve(expanded)


def normalize_text_answer(raw: str, test_id: str, question_number: int) -> tuple[str, list[str]]:
    segments = [seg.strip() for seg in raw.split("//") if seg.strip()]
    variants: list[str] = []
    for seg in segments:
        if seg in PHRASE_SLASH_EXPANSIONS:
            variants.extend(PHRASE_SLASH_EXPANSIONS[seg])
            continue
        for p_variant in expand_parentheses(seg):
            variants.extend(expand_inline_slashes(p_variant))
    extra = OCR_ANSWER_EXTRA_ALIASES.get((test_id, question_number), [])
    variants.extend(extra)
    deduped = dedupe_preserve(variants)
    if not deduped:
        raise ValueError(f"Empty normalized answer for {test_id} q{question_number}: {raw!r}")
    return deduped[0], deduped


def strip_option_prefix(option: str) -> tuple[str | None, str]:
    cleaned = re.sub(r"\s+", " ", option).strip()
    match = OPTION_PREFIX_RE.match(cleaned)
    if not match:
        return None, cleaned
    return match.group(1), match.group(2).strip()


def resolve_mc_options_and_map(raw_options: list[str]) -> tuple[list[str], dict[str, str]]:
    clean_options: list[str] = []
    letter_map: dict[str, str] = {}
    for opt in raw_options:
        letter, body = strip_option_prefix(opt)
        if letter is not None:
            letter_map[letter] = body
        clean_options.append(body)
    return clean_options, letter_map


def parse_matching_features_from_instruction(instruction: str) -> list[str]:
    lines = [line.strip() for line in instruction.splitlines() if line.strip()]
    parsed: list[str] = []
    expected_ord: int | None = None
    for line in lines:
        if line.lower().startswith("write "):
            break
        match = MATCHING_FEATURE_LINE_RE.match(line)
        if not match:
            if parsed:
                break
            continue
        letter = match.group(1)
        if expected_ord is None and letter == "A":
            expected_ord = ord("A")
        if expected_ord is not None and ord(letter) == expected_ord:
            parsed.append(f"{letter} {match.group(2).strip()}")
            expected_ord += 1
        elif parsed:
            break
    return parsed


def parse_matching_information_range(instruction: str) -> list[str]:
    match = PARAGRAPH_RANGE_RE.search(instruction)
    if not match:
        return []
    start_ord = ord(match.group(1))
    end_ord = ord(match.group(2))
    if end_ord <= start_ord:
        return []
    return [chr(code) for code in range(start_ord, end_ord + 1)]


def _skip_ws(block: str, pos: int) -> int:
    n = len(block)
    while pos < n and block[pos].isspace():
        pos += 1
    return pos


def _read_sql_quoted(block: str, pos: int) -> tuple[str, int]:
    n = len(block)
    pos += 1
    chars: list[str] = []
    while pos < n:
        if block[pos] == "'":
            if pos + 1 < n and block[pos + 1] == "'":
                chars.append("'")
                pos += 2
                continue
            pos += 1
            break
        chars.append(block[pos])
        pos += 1
    while pos < n and block[pos] not in (",", ")"):
        pos += 1
    return "".join(chars), pos


def _read_sql_value(block: str, pos: int) -> tuple[str | int | None, int]:
    pos = _skip_ws(block, pos)
    if pos < len(block) and block[pos] == "'":
        return _read_sql_quoted(block, pos)
    token_start = pos
    while pos < len(block) and block[pos] not in (",", ")"):
        pos += 1
    token = block[token_start:pos].strip()
    if token.upper() == "NULL":
        return None, pos
    return int(token), pos


def _read_sql_tuple(block: str, pos: int) -> tuple[list[str | int | None], int]:
    pos += 1
    row: list[str | int | None] = []
    n = len(block)
    while pos < n:
        value, pos = _read_sql_value(block, pos)
        row.append(value)
        pos = _skip_ws(block, pos)
        if pos < n and block[pos] == ",":
            pos += 1
            continue
        if pos < n and block[pos] == ")":
            pos += 1
            break
    return row, pos


def parse_sql_values_rows(sql_text: str) -> list[dict[str, str | int | None]]:
    marker = "INSERT INTO exercises ("
    start = sql_text.index(marker) + len(marker)
    cols_end = sql_text.index(")", start)
    columns = [col.strip() for col in sql_text[start:cols_end].split(",") if col.strip()]
    values_pos = sql_text.index("VALUES", cols_end) + len("VALUES")
    end_pos = sql_text.index("ON CONFLICT DO NOTHING;", values_pos)
    block = sql_text[values_pos:end_pos]
    rows: list[dict[str, str | int | None]] = []
    pos = 0
    while pos < len(block):
        if block[pos] != "(":
            pos += 1
            continue
        values, pos = _read_sql_tuple(block, pos)
        if values:
            if len(values) != len(columns):
                raise ValueError(
                    f"SQL row column count mismatch: expected {len(columns)}, got {len(values)}"
                )
            rows.append(dict(zip(columns, values, strict=True)))
    return rows


def _parse_json_str_list(raw: str) -> list[str]:
    parsed = cast("object", json.loads(raw))
    return _as_str_list(parsed)


def _apply_seed_type_fields(
    ex_type: str,
    idx: int,
    correct_answer: str,
    raw_distractors: list[str],
) -> tuple[list[str] | None, list[str], list[dict[str, str]] | None, str | None]:
    if ex_type in {"multiple_choice", "fill_blank"}:
        base_opts = dedupe_preserve([correct_answer, *raw_distractors])
        shift = idx % len(base_opts)
        options = base_opts[shift:] + base_opts[:shift]
        return options, [o for o in options if o != correct_answer], None, None
    if ex_type == "matching_pairs":
        pairs: list[dict[str, str]] = []
        for entry in correct_answer.split(","):
            left, right = entry.split(":", 1)
            pairs.append({"left": left.strip(), "right": right.strip()})
        return None, [], pairs, None
    if ex_type == "word_order":
        return [x.strip() for x in raw_distractors if x.strip()], [], None, None
    if ex_type == "listening":
        return None, dedupe_preserve(raw_distractors), None, correct_answer
    if ex_type == "speaking":
        return None, [], None, correct_answer
    if ex_type == "translation":
        return None, dedupe_preserve(raw_distractors), None, None
    raise ValueError(f"Unsupported exercise_type in seed SQL: {ex_type}")


def _build_seed_exercise_entry(idx: int, row: Mapping[str, str | int | None]) -> dict[str, object]:
    ex_uuid = str(row["id"])
    ex_type = str(row["exercise_type"])
    topic = str(row["topic"])
    question = str(row["question"]).strip()
    correct_answer = str(row["correct_answer"]).strip()
    raw_acceptable = _parse_json_str_list(str(row["acceptable_answers"]))
    raw_distractors = _parse_json_str_list(str(row["distractors"]))
    morpheme_raw = row["required_morpheme_suffix"]
    morpheme = None if morpheme_raw is None else str(morpheme_raw)
    elo_raw = row["difficulty_elo"]
    difficulty_elo = int(elo_raw) if elo_raw is not None else 1000
    cefr_level = str(row["cefr_level"])
    meta = SEED_META[ex_uuid]
    short_num = ex_uuid.rsplit("-", 1)[-1][-2:]
    acceptable = dedupe_preserve([correct_answer, *raw_acceptable])
    options, distractors, matching_pairs, audio_text = _apply_seed_type_fields(
        ex_type, idx, correct_answer, raw_distractors
    )
    return {
        "id": f"ex_seed_{short_num}",
        "source": f"schema_yazykoved.sql:{ex_uuid}",
        "exercise_type": ex_type,
        "primary_interest": topic,
        "interest_codes": _as_str_list(meta["interest_codes"]),
        "subtopics": _as_str_list(meta["subtopics"]),
        "knowledge_node_codes": _as_str_list(meta["knowledge_node_codes"]),
        "cefr_level": cefr_level,
        "difficulty_elo": difficulty_elo,
        "question": question,
        "options": options,
        "correct_answer": correct_answer,
        "acceptable_answers": acceptable,
        "distractors": distractors,
        "matching_pairs": matching_pairs,
        "audio_text": audio_text,
        "required_morpheme_suffix": morpheme,
        "explanation": None,
        "requires_passage": False,
        "requires_media": False,
    }


def build_seed_micro_exercises() -> list[dict[str, object]]:
    sql_text = SCHEMA_SQL_PATH.read_text(encoding="utf-8")
    rows = parse_sql_values_rows(sql_text)
    if len(rows) != 21:
        raise ValueError(f"Expected 21 seed exercises in schema_yazykoved.sql, found {len(rows)}")
    return [_build_seed_exercise_entry(idx, row) for idx, row in enumerate(rows)]


def load_expansion_micro_exercises(
    seed_exercises: list[dict[str, object]],
) -> list[dict[str, object]]:
    if not MICRO_EXPANSION_PATH.is_file():
        return []
    raw_items = _as_dict_list(_load_json(MICRO_EXPANSION_PATH))
    seen_ids = {str(ex["id"]) for ex in seed_exercises}
    seen_sources = {str(ex["source"]) for ex in seed_exercises}
    for item in raw_items:
        ex_id = str(item.get("id", ""))
        source = str(item.get("source", ""))
        if not ex_id or ex_id in seen_ids:
            raise ValueError(f"Invalid or duplicate expansion exercise id: {ex_id!r}")
        if not source or source in seen_sources:
            raise ValueError(f"Invalid or duplicate expansion exercise source: {source!r}")
        elo = _as_int(item.get("difficulty_elo"), 0)
        expected_cefr = cefr_from_elo(elo)
        if str(item.get("cefr_level", "")) != expected_cefr:
            raise ValueError(
                f"{ex_id}: cefr_level={item.get('cefr_level')!r} does not match Elo {elo}"
            )
        seen_ids.add(ex_id)
        seen_sources.add(source)
    return raw_items


def reading_source_files() -> list[pathlib.Path]:
    primary = sorted((PARSED_DIR / "reading").glob("reading_*.json"))
    supp = sorted((PARSED_DIR / "generated_tests" / "reading").glob("reading_*.json"))
    return primary + supp


def short_reading_id(test_id: str) -> str:
    match = re.fullmatch(r"reading_(\d{2})", test_id)
    if not match:
        raise ValueError(f"Unexpected test_id format: {test_id}")
    return f"r{match.group(1)}"


def _classify_diagram_group(
    raw_qtype: str,
    triple: tuple[str, int, str],
) -> tuple[str, bool, str]:
    if raw_qtype != "diagram_labelling":
        return raw_qtype, False, "not_required"
    if triple in TEXT_ONLY_DIAGRAM_GROUPS:
        return "sentence_completion", False, "not_required"
    if triple in MISSING_MEDIA_DIAGRAM_GROUPS:
        return raw_qtype, True, "missing_image_text_only"
    raise ValueError(f"Unclassified diagram_labelling group: {triple}")


def _resolve_group_options(
    group_id: str,
    q_type: str,
    instruction: str,
    raw_group_opts: object,
) -> tuple[list[str] | None, dict[str, str]]:
    parsed_raw = _as_str_list(raw_group_opts)
    group_options: list[str] | None = dedupe_preserve(parsed_raw) if parsed_raw else None
    if q_type == "true_false_not_given":
        return ["TRUE", "FALSE", "NOT GIVEN"], {}
    if q_type == "yes_no_not_given":
        return ["YES", "NO", "NOT GIVEN"], {}
    if q_type == "matching_features" and not group_options:
        parsed_opts = parse_matching_features_from_instruction(instruction)
        if len(parsed_opts) < 2:
            raise ValueError(f"Failed to parse matching_features options for {group_id}")
        return parsed_opts, {}
    if q_type == "matching_information" and not group_options:
        parsed_range = parse_matching_information_range(instruction)
        if len(parsed_range) < 2:
            raise ValueError(f"Failed to parse matching_information options for {group_id}")
        return parsed_range, {}
    if q_type == "multiple_choice" and group_options:
        return resolve_mc_options_and_map(group_options)
    return group_options, {}


def _optional_clean_str(value: object) -> str | None:
    if not isinstance(value, str):
        return None
    stripped = value.strip()
    return stripped or None


def _resolve_question_options(
    q_type: str,
    q_opts_raw: object,
    group_letter_map: Mapping[str, str],
) -> tuple[list[str] | None, dict[str, str]]:
    raw_strs = _as_str_list(q_opts_raw)
    if not raw_strs:
        return None, dict(group_letter_map)
    if q_type == "multiple_choice":
        return resolve_mc_options_and_map(raw_strs)
    return dedupe_preserve(raw_strs), dict(group_letter_map)


def _apply_reading_answer(
    q_obj: dict[str, object],
    q_id: str,
    q_type: str,
    selection_mode: str,
    raw_ca: object,
    q_letter_map: Mapping[str, str],
    test_id: str,
    q_num: int,
) -> None:
    if selection_mode == "multiple":
        if not isinstance(raw_ca, list):
            raise ValueError(f"Expected list answer in multi group {q_id}")
        resolved_list: list[str] = []
        for item in _as_str_list(cast("object", raw_ca)):
            key = item.strip()
            if key not in q_letter_map:
                raise ValueError(f"Unmatched MC option key {key!r} for {q_id}")
            resolved_list.append(q_letter_map[key])
        q_obj["correct_answer"] = None
        q_obj["correct_answers"] = resolved_list
        q_obj["acceptable_answers"] = resolved_list
        return
    if q_type == "multiple_choice":
        key = str(raw_ca).strip()
        if key not in q_letter_map:
            raise ValueError(f"Unmatched MC option key {key!r} for {q_id}")
        resolved = q_letter_map[key]
        q_obj["correct_answer"] = resolved
        q_obj["acceptable_answers"] = [resolved]
        return
    if q_type in {"true_false_not_given", "yes_no_not_given"}:
        norm = re.sub(r"\s+", " ", str(raw_ca)).strip().upper()
        q_obj["correct_answer"] = norm
        q_obj["acceptable_answers"] = [norm]
        return
    primary_ans, acceptable = normalize_text_answer(str(raw_ca), test_id, q_num)
    q_obj["correct_answer"] = primary_ans
    q_obj["acceptable_answers"] = acceptable


def _build_reading_question(
    q_raw: Mapping[str, object],
    r_prefix: str,
    test_id: str,
    q_type: str,
    selection_mode: str,
    group_letter_map: Mapping[str, str],
    q_cefr: str,
    q_elo: int,
) -> dict[str, object]:
    q_num = _as_int(q_raw.get("question_number"))
    q_id = f"{r_prefix}_q{q_num:02d}"
    q_text = re.sub(r"\s+", " ", str(q_raw.get("text", ""))).strip()
    q_options, q_letter_map = _resolve_question_options(
        q_type, q_raw.get("options"), group_letter_map
    )
    q_obj: dict[str, object] = {
        "id": q_id,
        "question_number": q_num,
        "text": q_text,
        "options": q_options,
        "correct_answer": None,
        "acceptable_answers": [],
        "explanation": _optional_clean_str(q_raw.get("explanation")),
        "location_in_text": _optional_clean_str(q_raw.get("location_in_text")),
        "cefr_level": q_cefr,
        "difficulty_elo": q_elo,
    }
    _apply_reading_answer(
        q_obj,
        q_id,
        q_type,
        selection_mode,
        q_raw.get("correct_answer"),
        q_letter_map,
        test_id,
        q_num,
    )
    return q_obj


def _build_reading_group(
    g_raw: Mapping[str, object],
    test_id: str,
    r_prefix: str,
    p_num: int,
    passage_id: str,
    g_idx: int,
    base_elo: int,
) -> tuple[dict[str, object], int]:
    group_id = f"{passage_id}_g{g_idx:02d}"
    source_group_id = str(g_raw.get("group_id", ""))
    q_range = str(g_raw.get("question_range", ""))
    raw_qtype = str(g_raw.get("question_type", ""))
    instruction = str(g_raw.get("instruction", "")).strip()
    q_type, requires_media, media_status = _classify_diagram_group(
        raw_qtype, (test_id, p_num, source_group_id)
    )
    group_options, group_letter_map = _resolve_group_options(
        group_id, q_type, instruction, g_raw.get("options")
    )
    word_bank_types = {
        "summary_completion",
        "sentence_completion",
        "short_answer",
        "table_completion",
        "flowchart_completion",
        "notes_completion",
        "diagram_labelling",
    }
    has_word_bank = q_type in word_bank_types and group_options is not None
    raw_questions = _as_dict_list(g_raw.get("questions"))
    is_multi = any(isinstance(q.get("correct_answer"), list) for q in raw_questions)
    selection_mode = "multiple" if is_multi else "single"
    q_elo = max(100, min(3000, base_elo + QUESTION_TYPE_ELO_OFFSET.get(q_type, 0)))
    q_cefr = cefr_from_elo(q_elo)
    questions_out = [
        _build_reading_question(
            q_raw, r_prefix, test_id, q_type, selection_mode, group_letter_map, q_cefr, q_elo
        )
        for q_raw in raw_questions
    ]
    media_q = len(questions_out) if media_status == "missing_image_text_only" else 0
    group_obj: dict[str, object] = {
        "id": group_id,
        "passage_id": passage_id,
        "source_group_id": source_group_id,
        "question_range": q_range,
        "question_type": q_type,
        "selection_mode": selection_mode,
        "instruction": instruction,
        "context_title": g_raw.get("context_title") or None,
        "context_text": g_raw.get("context_text") or None,
        "has_word_bank": has_word_bank,
        "requires_media": requires_media,
        "media_status": media_status,
        "options": group_options,
        "questions": questions_out,
    }
    return group_obj, media_q


def _build_reading_passage(
    p_raw: Mapping[str, object],
    test_id: str,
    r_prefix: str,
) -> tuple[dict[str, object], list[dict[str, object]], int]:
    p_num = _as_int(p_raw.get("passage_number"))
    passage_id = f"{r_prefix}_p{p_num}"
    tax = PASSAGE_TAXONOMY[passage_id]
    cleaned_text = clean_passage_text(str(p_raw.get("text", "")))
    paragraphs = split_paragraphs(cleaned_text)
    base_elo = _as_int(tax["difficulty_elo"])
    groups_out: list[dict[str, object]] = []
    group_ids: list[str] = []
    media_q_total = 0
    for g_idx, g_raw in enumerate(_as_dict_list(p_raw.get("question_groups")), start=1):
        group_obj, media_q = _build_reading_group(
            g_raw, test_id, r_prefix, p_num, passage_id, g_idx, base_elo
        )
        groups_out.append(group_obj)
        group_ids.append(str(group_obj["id"]))
        media_q_total += media_q
    passage_obj: dict[str, object] = {
        "id": passage_id,
        "source_test_id": test_id,
        "passage_number": p_num,
        "title": str(p_raw.get("title", "")).strip(),
        "subtitle": str(p_raw.get("subtitle") or "").strip(),
        "text": cleaned_text,
        "paragraphs": paragraphs,
        "word_count": len(cleaned_text.split()),
        "estimated_minutes": 20,
        "primary_interest": str(tax["primary_interest"]),
        "interest_codes": _as_str_list(tax["interest_codes"]),
        "subtopics": _as_str_list(tax["subtopics"]),
        "cefr_level": str(tax["cefr_level"]),
        "difficulty_elo": base_elo,
        "group_ids": group_ids,
        "session_modes": ["long_reading"],
    }
    return passage_obj, groups_out, media_q_total


def build_reading_artifacts() -> tuple[
    list[dict[str, object]],
    list[dict[str, object]],
    list[str],
    list[str],
    int,
]:
    passages_out: list[dict[str, object]] = []
    groups_out: list[dict[str, object]] = []
    included_sources: list[str] = []
    present_numbers: set[int] = set()
    media_unavailable_questions = 0

    for src_path in reading_source_files():
        included_sources.append(src_path.relative_to(PARSED_DIR).as_posix())
        raw = _as_dict(_load_json(src_path))
        test_id = str(raw["test_id"])
        r_prefix = short_reading_id(test_id)
        present_numbers.add(int(r_prefix[1:]))
        for p_raw in _as_dict_list(raw["passages"]):
            passage_obj, p_groups, media_q = _build_reading_passage(p_raw, test_id, r_prefix)
            passages_out.append(passage_obj)
            groups_out.extend(p_groups)
            media_unavailable_questions += media_q

    missing_reading_tests = [
        f"reading_{num:02d}" for num in range(1, 16) if num not in present_numbers
    ]
    return (
        passages_out,
        groups_out,
        included_sources,
        missing_reading_tests,
        media_unavailable_questions,
    )


def chunk_micro_shard(items: list[dict[str, object]]) -> list[list[dict[str, object]]]:
    chunks: list[list[dict[str, object]]] = []
    current: list[dict[str, object]] = []
    for item in items:
        candidate = [*current, item]
        if current and (
            len(candidate) > MAX_MICRO_ITEMS or len(serialize_json(candidate)) > MAX_MICRO_BYTES
        ):
            chunks.append(current)
            current = [item]
        else:
            current = candidate
    if current:
        chunks.append(current)
    return chunks


def clear_generated_dirs(micro_only: bool = False) -> None:
    targets = ("micro",) if micro_only else ("micro", "reading/passages", "reading/groups")
    for rel in targets:
        target = CONTENT_DIR / rel
        if target.exists():
            shutil.rmtree(target)
        target.mkdir(parents=True, exist_ok=True)


def _write_micro_shards(micro_exercises: list[dict[str, object]]) -> list[dict[str, object]]:
    grouped_micro: dict[tuple[str, str], list[dict[str, object]]] = defaultdict(list)
    for ex in micro_exercises:
        key = (str(ex["primary_interest"]), str(ex["cefr_level"]))
        grouped_micro[key].append(ex)

    micro_shards_meta: list[dict[str, object]] = []
    for interest in INTEREST_CODES:
        for cefr in CEFR_LEVELS:
            items = grouped_micro.get((interest, cefr), [])
            if not items:
                continue
            items_sorted = sorted(items, key=lambda item: str(item["id"]))
            chunks = chunk_micro_shard(items_sorted)
            for idx, chunk in enumerate(chunks, start=1):
                fname = f"{cefr}.json" if len(chunks) == 1 else f"{cefr}_{idx:02d}.json"
                shard_path = CONTENT_DIR / "micro" / interest / fname
                digest, size = write_json(shard_path, chunk)
                micro_shards_meta.append(
                    {
                        "path": shard_path.relative_to(CONTENT_DIR).as_posix(),
                        "sha256": digest,
                        "bytes": size,
                        "item_count": len(chunk),
                        "interest_code": interest,
                        "cefr_level": cefr,
                    }
                )
    return micro_shards_meta


def _write_reading_shards(
    passages: list[dict[str, object]],
    groups: list[dict[str, object]],
) -> tuple[list[dict[str, object]], list[dict[str, object]], list[str]]:
    group_counts_by_passage: dict[str, int] = defaultdict(int)
    media_unavailable_group_ids: list[str] = []
    group_shards_meta: list[dict[str, object]] = []
    for group in sorted(groups, key=lambda g: str(g["id"])):
        gid = str(group["id"])
        pid = str(group["passage_id"])
        q_count = len(_as_list(group["questions"]))
        group_counts_by_passage[pid] += q_count
        media_status = str(group["media_status"])
        if media_status == "missing_image_text_only":
            media_unavailable_group_ids.append(gid)
        g_path = CONTENT_DIR / "reading" / "groups" / f"{gid}.json"
        digest, size = write_json(g_path, group)
        group_shards_meta.append(
            {
                "path": g_path.relative_to(CONTENT_DIR).as_posix(),
                "id": gid,
                "passage_id": pid,
                "sha256": digest,
                "bytes": size,
                "question_type": str(group["question_type"]),
                "question_count": q_count,
                "media_status": media_status,
            }
        )

    passage_shards_meta: list[dict[str, object]] = []
    for passage in sorted(passages, key=lambda p: str(p["id"])):
        pid = str(passage["id"])
        p_path = CONTENT_DIR / "reading" / "passages" / f"{pid}.json"
        digest, size = write_json(p_path, passage)
        passage_shards_meta.append(
            {
                "path": p_path.relative_to(CONTENT_DIR).as_posix(),
                "id": pid,
                "sha256": digest,
                "bytes": size,
                "primary_interest": str(passage["primary_interest"]),
                "cefr_level": str(passage["cefr_level"]),
                "question_count": group_counts_by_passage[pid],
            }
        )
    return passage_shards_meta, group_shards_meta, media_unavailable_group_ids


def _load_preset_shards() -> list[dict[str, object]]:
    preset_shards_meta: list[dict[str, object]] = []
    for preset_path in sorted((CONTENT_DIR / "presets").glob("*.json")):
        payload = preset_path.read_bytes()
        preset_data = _as_dict(cast("object", json.loads(payload.decode("utf-8"))))
        preset_shards_meta.append(
            {
                "path": preset_path.relative_to(CONTENT_DIR).as_posix(),
                "id": str(preset_data["id"]),
                "sha256": hashlib.sha256(payload).hexdigest(),
                "bytes": len(payload),
                "session_mode": str(preset_data["session_mode"]),
            }
        )
    return preset_shards_meta


def _build_micro_exercises() -> list[dict[str, object]]:
    seed_exercises = build_seed_micro_exercises()
    expansion_exercises = load_expansion_micro_exercises(seed_exercises)
    return [*seed_exercises, *expansion_exercises]


def _include_expansion_source(sources: list[str]) -> list[str]:
    marker = "scripts/micro_expansion.json"
    if not MICRO_EXPANSION_PATH.is_file() or marker in sources:
        return sources
    if sources and sources[0].startswith("contracts/schema_yazykoved.sql"):
        return [sources[0], marker, *sources[1:]]
    return [marker, *sources]


def _run_micro_only() -> int:
    manifest_path = CONTENT_DIR / "manifest.json"
    manifest = _as_dict(_load_json(manifest_path))
    micro_exercises = _build_micro_exercises()
    clear_generated_dirs(micro_only=True)
    micro_shards_meta = _write_micro_shards(micro_exercises)

    source_notes = _as_dict(manifest["source_notes"])
    included = _include_expansion_source(_as_str_list(source_notes["included_sources"]))
    source_notes["included_sources"] = included
    manifest["source_notes"] = source_notes

    counts = _as_dict(manifest["counts"])
    counts["micro_exercises"] = len(micro_exercises)
    counts["micro_shards"] = len(micro_shards_meta)
    manifest["counts"] = counts

    shards = _as_dict(manifest["shards"])
    shards["micro"] = micro_shards_meta
    manifest["shards"] = shards

    manifest_sha, manifest_bytes = write_json(manifest_path, manifest)
    print(
        f"Updated content/micro/: micro={len(micro_exercises)} ({len(micro_shards_meta)} shards), "
        f"passages={counts['reading_passages']}, groups={counts['reading_groups']}, "
        f"questions={counts['reading_questions']}, presets={counts['presets']}"
    )
    print(f"Manifest: content/manifest.json ({manifest_bytes} bytes, sha256={manifest_sha})")
    return 0


def _run_full() -> int:
    micro_exercises = _build_micro_exercises()
    (
        passages,
        groups,
        included_sources,
        missing_reading_tests,
        media_unavailable_questions,
    ) = build_reading_artifacts()
    clear_generated_dirs(micro_only=False)
    micro_shards_meta = _write_micro_shards(micro_exercises)
    passage_shards_meta, group_shards_meta, media_unavailable_group_ids = _write_reading_shards(
        passages, groups
    )
    preset_shards_meta = _load_preset_shards()
    total_questions = sum(_as_int(g["question_count"]) for g in group_shards_meta)
    all_sources = _include_expansion_source(
        ["contracts/schema_yazykoved.sql:552-926", *included_sources]
    )
    manifest: dict[str, object] = {
        "schema_version": "1.0.0",
        "dataset_version": "1.0.0",
        "source_notes": {
            "included_sources": all_sources,
            "excluded_sources": [
                "writing/writing_01..10.json",
                "generated_tests/writing/writing_11..15.json",
            ],
            "missing_reading_tests": missing_reading_tests,
            "media_unavailable_groups": sorted(media_unavailable_group_ids),
        },
        "taxonomy": {
            "interest_codes": INTEREST_CODES,
            "cefr_levels": CEFR_LEVELS,
            "knowledge_node_codes": KNOWLEDGE_NODE_CODES,
            "session_modes": SESSION_MODES,
        },
        "counts": {
            "micro_exercises": len(micro_exercises),
            "micro_shards": len(micro_shards_meta),
            "reading_passages": len(passage_shards_meta),
            "reading_groups": len(group_shards_meta),
            "reading_questions": total_questions,
            "reading_questions_media_unavailable": media_unavailable_questions,
            "presets": len(preset_shards_meta),
        },
        "schemas": {
            "manifest": "schemas/manifest.schema.json",
            "micro_exercise": "schemas/micro_exercise.schema.json",
            "reading_passage": "schemas/reading_passage.schema.json",
            "reading_group": "schemas/reading_group.schema.json",
            "preset": "schemas/preset.schema.json",
        },
        "shards": {
            "micro": micro_shards_meta,
            "reading_passages": passage_shards_meta,
            "reading_groups": group_shards_meta,
            "presets": preset_shards_meta,
        },
    }
    manifest_sha, manifest_bytes = write_json(CONTENT_DIR / "manifest.json", manifest)
    print(
        f"Generated content/: micro={len(micro_exercises)} ({len(micro_shards_meta)} shards), "
        f"passages={len(passage_shards_meta)}, groups={len(group_shards_meta)}, "
        f"questions={total_questions} (media_unavailable={media_unavailable_questions}), "
        f"presets={len(preset_shards_meta)}"
    )
    print(f"Manifest: content/manifest.json ({manifest_bytes} bytes, sha256={manifest_sha})")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Build content shards and manifest.json")
    parser.add_argument("--micro-only", action="store_true")
    args = parser.parse_args()
    if bool(args.micro_only):
        return _run_micro_only()
    return _run_full()


if __name__ == "__main__":
    sys.exit(main())
