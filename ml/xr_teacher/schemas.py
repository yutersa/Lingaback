import hashlib
import json
import re
from typing import Final

CEFR_LEVELS: Final[tuple[str, ...]] = ("A1", "A2", "B1", "B2", "C1", "C2")

GRAMMAR_NODE_CODES: Final[tuple[str, ...]] = (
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
)

GRAMMAR_NODE_TITLES: Final[dict[str, str]] = {
    "present_simple": "Present Simple",
    "adverbs_of_frequency": "Adverbs of Frequency",
    "present_continuous": "Present Continuous",
    "past_simple": "Past Simple",
    "past_continuous": "Past Continuous",
    "present_perfect": "Present Perfect",
    "past_perfect": "Past Perfect",
    "conditionals_first": "First Conditional",
    "conditionals_second": "Second Conditional",
    "passive_voice": "Passive Voice",
}

VALID_TRACKS: Final[tuple[str, ...]] = (
    "grammar_explainer",
    "vocab_coach",
    "reading_coach",
    "xr_scene_coach",
    "speaking_coach",
    "grammar_node_drill",
)

VALID_ROLES: Final[frozenset[str]] = frozenset({"system", "user", "assistant"})

FORBIDDEN_JARGON_RE: Final[re.Pattern[str]] = re.compile(
    r"(?<![A-Za-z0-9_])(fsrs|sm-2|sm2|elo|crdt|leitner|irt)(?![A-Za-z0-9_])",
    re.IGNORECASE,
)

CYRILLIC_RE: Final[re.Pattern[str]] = re.compile(r"[А-Яа-яЁё]")
LATIN_RE: Final[re.Pattern[str]] = re.compile(r"[A-Za-z]")
TOOL_CALL_BLOCK_RE: Final[re.Pattern[str]] = re.compile(
    r"```tool_call\s*\n(.*?)\n```",
    re.DOTALL,
)

SYSTEM_PROMPT_XR_TEACHER: Final[str] = (
    "You are Yazykoved XR Teacher, a calm and practical English tutor for "
    "Russian-speaking learners. Strictly match your English vocabulary and "
    "sentence length to the learner CEFR level (A1-C2). Keep spoken replies "
    "concise (1-3 English sentences plus a brief Russian explanation when "
    "clarifying grammar or vocabulary). Use plain Russian explanations without "
    "internal scoring or scheduling jargon. Emit a fenced ```tool_call JSON "
    "block ONLY when the learner asks to save a word (save_vocab_word), makes "
    "a grammar mistake mapped to a curriculum topic (log_grammar_hint), or "
    "needs to repeat unclear spoken English (suggest_speaking_retry). Never "
    "emit a tool call when the learner only asks a general question or responds "
    "fluently without saving words."
)

XR_TEACHER_TOOLS: Final[list[dict[str, object]]] = [
    {
        "type": "function",
        "function": {
            "name": "save_vocab_word",
            "description": (
                "Save an English word or phrase with its Russian translation "
                "and optional context sentence."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "word": {"type": "string", "minLength": 1, "maxLength": 120},
                    "translation": {"type": "string", "minLength": 1, "maxLength": 200},
                    "context_sentence": {
                        "type": ["string", "null"],
                        "maxLength": 500,
                    },
                },
                "required": ["word", "translation"],
                "additionalProperties": False,
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "log_grammar_hint",
            "description": (
                "Record a grammar topic where the learner made a mistake for "
                "targeted follow-up practice."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "topic_code": {
                        "type": "string",
                        "enum": list(GRAMMAR_NODE_CODES),
                    },
                    "mistake_summary": {
                        "type": "string",
                        "minLength": 3,
                        "maxLength": 240,
                    },
                },
                "required": ["topic_code", "mistake_summary"],
                "additionalProperties": False,
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "suggest_speaking_retry",
            "description": (
                "Prompt the learner to repeat a short English phrase with "
                "optional slow playback."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "target_phrase": {
                        "type": "string",
                        "minLength": 1,
                        "maxLength": 240,
                    },
                    "slow_mode": {"type": "boolean"},
                },
                "required": ["target_phrase", "slow_mode"],
                "additionalProperties": False,
            },
        },
    },
]

_VALID_TOOL_NAMES: Final[frozenset[str]] = frozenset(
    {"save_vocab_word", "log_grammar_hint", "suggest_speaking_retry"}
)


def format_tool_call_block(name: str, arguments: dict[str, object]) -> str:
    payload = {"name": name, "arguments": arguments}
    return "```tool_call\n" + json.dumps(payload, ensure_ascii=False) + "\n```"


def strip_tool_call_blocks(text: str) -> str:
    return TOOL_CALL_BLOCK_RE.sub("", text).strip()


def extract_tool_calls(text: str) -> tuple[list[dict[str, object]], list[str]]:
    calls: list[dict[str, object]] = []
    errors: list[str] = []
    for raw_block in TOOL_CALL_BLOCK_RE.findall(text):
        cleaned = raw_block.strip()
        try:
            parsed: object = json.loads(cleaned)
        except ValueError as exc:
            errors.append(f"invalid_tool_call_json:{exc}")
            continue
        if not isinstance(parsed, dict):
            errors.append("tool_call_not_object")
            continue
        calls.append({str(k): v for k, v in parsed.items()})
    if "```tool_call" in text and not calls and not errors:
        errors.append("unclosed_tool_call_block")
    return calls, errors


def _validate_save_vocab_args(args: dict[str, object]) -> list[str]:
    errors: list[str] = []
    extra = set(args.keys()) - {"word", "translation", "context_sentence"}
    if extra:
        errors.append(f"save_vocab_word_extra_keys:{sorted(extra)}")
    word = args.get("word")
    if not isinstance(word, str) or not word.strip() or len(word) > 120:
        errors.append("save_vocab_word_invalid_word")
    translation = args.get("translation")
    if (
        not isinstance(translation, str)
        or not translation.strip()
        or len(translation) > 200
        or not CYRILLIC_RE.search(translation)
    ):
        errors.append("save_vocab_word_invalid_translation")
    ctx = args.get("context_sentence")
    if ctx is not None and (not isinstance(ctx, str) or len(ctx) > 500):
        errors.append("save_vocab_word_invalid_context")
    return errors


def _validate_log_grammar_args(args: dict[str, object]) -> list[str]:
    errors: list[str] = []
    extra = set(args.keys()) - {"topic_code", "mistake_summary"}
    if extra:
        errors.append(f"log_grammar_hint_extra_keys:{sorted(extra)}")
    topic_code = args.get("topic_code")
    if not isinstance(topic_code, str) or topic_code not in GRAMMAR_NODE_CODES:
        errors.append("log_grammar_hint_invalid_topic_code")
    summary = args.get("mistake_summary")
    if not isinstance(summary, str) or len(summary.strip()) < 3 or len(summary) > 240:
        errors.append("log_grammar_hint_invalid_summary")
    return errors


def _validate_speaking_retry_args(args: dict[str, object]) -> list[str]:
    errors: list[str] = []
    extra = set(args.keys()) - {"target_phrase", "slow_mode"}
    if extra:
        errors.append(f"suggest_speaking_retry_extra_keys:{sorted(extra)}")
    phrase = args.get("target_phrase")
    if not isinstance(phrase, str) or not phrase.strip() or len(phrase) > 240:
        errors.append("suggest_speaking_retry_invalid_phrase")
    slow_mode = args.get("slow_mode")
    if not isinstance(slow_mode, bool):
        errors.append("suggest_speaking_retry_invalid_slow_mode")
    return errors


def validate_tool_call(call: dict[str, object]) -> list[str]:
    name = call.get("name")
    if not isinstance(name, str) or name not in _VALID_TOOL_NAMES:
        return [f"unknown_tool_name:{name}"]
    raw_args = call.get("arguments")
    if not isinstance(raw_args, dict):
        return [f"missing_tool_arguments:{name}"]
    args = {str(k): v for k, v in raw_args.items()}
    if name == "save_vocab_word":
        return _validate_save_vocab_args(args)
    if name == "log_grammar_hint":
        return _validate_log_grammar_args(args)
    return _validate_speaking_retry_args(args)


def contains_forbidden_jargon(text: str) -> list[str]:
    return sorted({match.group(1).lower() for match in FORBIDDEN_JARGON_RE.finditer(text)})


def compute_example_fingerprint(messages: list[dict[str, str]]) -> str:
    canonical = "\n".join(
        f"{m.get('role', '').strip()}:{re.sub(r'\\s+', ' ', m.get('content', '').strip()).lower()}"
        for m in messages
        if m.get("role") != "system"
    )
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()[:16]


def _validate_message_item(idx: int, item: object) -> tuple[str | None, list[str]]:
    if not isinstance(item, dict):
        return None, [f"message_not_dict:{idx}"]
    role = item.get("role")
    content = item.get("content")
    if not isinstance(role, str) or role not in VALID_ROLES:
        return None, [f"invalid_role:{idx}:{role}"]
    if not isinstance(content, str) or not content.strip():
        return None, [f"empty_content:{idx}"]
    errors: list[str] = []
    if role in ("system", "assistant"):
        jargon = contains_forbidden_jargon(content)
        if jargon:
            errors.append(f"forbidden_jargon:{idx}:{','.join(jargon)}")
    if role == "assistant":
        calls, parse_errors = extract_tool_calls(content)
        errors.extend(parse_errors)
        for call in calls:
            errors.extend(validate_tool_call(call))
    return role, errors


def _validate_metadata_fields(record: dict[str, object]) -> list[str]:
    errors: list[str] = []
    for field in ("id", "source_group_id", "track", "cefr_level"):
        val = record.get(field)
        if not isinstance(val, str) or not val.strip():
            errors.append(f"missing_field:{field}")
    track = record.get("track")
    if isinstance(track, str) and track not in VALID_TRACKS:
        errors.append(f"invalid_track:{track}")
    cefr = record.get("cefr_level")
    if isinstance(cefr, str) and cefr not in CEFR_LEVELS:
        errors.append(f"invalid_cefr:{cefr}")
    return errors


def validate_example_record(record: dict[str, object]) -> list[str]:
    errors = _validate_metadata_fields(record)
    messages = record.get("messages")
    if not isinstance(messages, list) or len(messages) < 3:
        errors.append("invalid_messages_length")
        return errors
    roles: list[str] = []
    for idx, item in enumerate(messages):
        role, item_errors = _validate_message_item(idx, item)
        errors.extend(item_errors)
        if role is not None:
            roles.append(role)
    if not roles or roles[0] != "system" or roles[-1] != "assistant":
        errors.append("invalid_role_boundaries")
    if "user" not in roles:
        errors.append("missing_user_turn")
    return errors
