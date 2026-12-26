import argparse
import gzip
import hashlib
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Final

if str(Path(__file__).resolve().parents[2]) not in sys.path:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from ml.xr_teacher.curated_v2 import (
    POLYSEMY_WORDS,
    build_freeform_qa_records,
    build_ood_holdout_records,
    build_polysemy_records,
    build_pronunciation_records,
)
from ml.xr_teacher.schemas import (
    CEFR_LEVELS,
    CYRILLIC_RE,
    GRAMMAR_NODE_CODES,
    GRAMMAR_NODE_TITLES,
    SYSTEM_PROMPT_XR_TEACHER,
    VALID_TRACKS,
    compute_example_fingerprint,
    contains_forbidden_jargon,
    extract_tool_calls,
    format_tool_call_block,
    validate_example_record,
)
from ml.xr_teacher.xr_scenarios import (
    GRAMMAR_NODE_DRILLS,
    XR_OBJECT_ITEMS,
    GrammarNodeDrillSpec,
    XrObjectItem,
)

_SENTENCE_SPLIT_RE: Final[re.Pattern[str]] = re.compile(r"(?<=[.!?])\s+")
_WORD_RE: Final[re.Pattern[str]] = re.compile(r"\b[A-Za-z]{5,18}\b")
_STOPWORDS: Final[frozenset[str]] = frozenset(
    {
        "about",
        "above",
        "after",
        "again",
        "against",
        "almost",
        "alone",
        "along",
        "already",
        "always",
        "among",
        "another",
        "around",
        "because",
        "before",
        "began",
        "begin",
        "behind",
        "being",
        "below",
        "between",
        "called",
        "cannot",
        "could",
        "during",
        "early",
        "either",
        "enough",
        "every",
        "first",
        "found",
        "great",
        "having",
        "however",
        "known",
        "large",
        "later",
        "least",
        "might",
        "never",
        "often",
        "other",
        "others",
        "people",
        "place",
        "point",
        "quite",
        "rather",
        "really",
        "second",
        "several",
        "should",
        "since",
        "small",
        "still",
        "study",
        "their",
        "there",
        "these",
        "thing",
        "things",
        "think",
        "those",
        "though",
        "three",
        "through",
        "today",
        "under",
        "until",
        "using",
        "water",
        "where",
        "which",
        "while",
        "whose",
        "within",
        "without",
        "world",
        "would",
        "years",
        "young",
    }
)
_OCR_GLITCH_TOKENS: Final[tuple[str, ...]] = (
    "implemenred",
    "dritain",
    "specrrometer",
    "answer sheet",
    "boxes 1-",
)
_CURATED_CEFR_VOCAB: Final[tuple[tuple[str, str, str], ...]] = (
    ("apple", "A1", "I eat a fresh apple every morning at breakfast."),
    ("bread", "A1", "We buy warm bread from the small bakery nearby."),
    ("chair", "A1", "Please put your coat on the wooden chair."),
    ("clock", "A1", "The wall clock shows half past eight."),
    ("cloud", "A1", "A dark cloud is moving across the sky."),
    ("drink", "A1", "Would you like a cold drink after your walk?"),
    ("floor", "A1", "My apartment is on the third floor."),
    ("glass", "A1", "She poured fresh water into a tall glass."),
    ("green", "A1", "The park looks bright green after spring rain."),
    ("happy", "A1", "They felt happy when the train arrived early."),
    ("house", "A1", "Our friends live in a quiet brick house."),
    ("knife", "A1", "Use a sharp knife to slice the bread."),
    ("light", "A1", "Please turn on the kitchen light."),
    ("money", "A1", "Keep some small money for the local bus."),
    ("month", "A1", "Next month we are travelling to Sochi."),
    ("music", "A1", "He listens to calm music while reading."),
    ("night", "A1", "The city centre looks peaceful at night."),
    ("paper", "A1", "Write the phone number on this clean paper."),
    ("phone", "A1", "Her phone rang during the short break."),
    ("plate", "A1", "Put the warm soup bowl on the plate."),
    ("price", "A1", "Check the ticket price before you pay."),
    ("river", "A1", "A wide river flows through the old town."),
    ("shirt", "A1", "He wore a clean blue shirt to work."),
    ("shoes", "A1", "Leave your wet shoes near the front door."),
    ("sleep", "A1", "Adults need enough sleep to stay focused."),
    ("smile", "A1", "She greeted every guest with a warm smile."),
    ("spoon", "A1", "Stir the tea gently with a metal spoon."),
    ("store", "A1", "The corner store stays open until ten."),
    ("story", "A1", "Grandfather told a funny story at dinner."),
    ("table", "A1", "Two notebooks lie on the wooden table."),
    ("train", "A1", "Our evening train leaves from platform three."),
    ("watch", "A1", "He checked his silver watch at the gate."),
    ("advice", "A2", "Thank you for the useful travel advice."),
    ("arrive", "A2", "We expect to arrive before sunset."),
    ("bridge", "A2", "The stone bridge connects both sides of town."),
    ("cancel", "A2", "Bad weather forced them to cancel the trip."),
    ("choice", "A2", "Booking early gives you a better seat choice."),
    ("corner", "A2", "Turn left right after the bakery corner."),
    ("custom", "A2", "Taking shoes off indoors is a local custom."),
    ("damage", "A2", "Heavy hail caused minor damage to roofs."),
    ("decide", "A2", "Take a minute to decide which dish you want."),
    ("dinner", "A2", "We cooked roast vegetables for dinner."),
    ("flight", "A2", "Our morning flight boarded twenty minutes early."),
    ("forget", "A2", "Do not forget your passport at the hotel."),
    ("garden", "A2", "Her mother grows fresh herbs in the garden."),
    ("health", "A2", "Regular walks are great for daily health."),
    ("island", "A2", "A small ferry sails to the rocky island."),
    ("jacket", "A2", "Bring a light jacket because evenings get cool."),
    ("lesson", "A2", "Today's short lesson focused on past verbs."),
    ("market", "A2", "Fresh berries cost less at the morning market."),
    ("memory", "A2", "Repeating words aloud strengthens long memory."),
    ("office", "A2", "She cycles to the downtown office in spring."),
    ("parcel", "A2", "The courier delivered a heavy parcel at noon."),
    ("pocket", "A2", "He kept the metro card in his coat pocket."),
    ("polite", "A2", "Using could instead of can sounds more polite."),
    ("repair", "A2", "The mechanic finished the brake repair today."),
    ("return", "A2", "Please return the library book by Friday."),
    ("safety", "A2", "Seat belts are vital for passenger safety."),
    ("season", "A2", "Autumn is my favourite hiking season."),
    ("signal", "A2", "Wait for the green walk signal at the crossing."),
    ("ticket", "A2", "Keep your paper ticket until the exit barrier."),
    ("weight", "A2", "Airlines check cabin bag weight at the desk."),
    ("abundant", "C2", "Abundant rainfall sustained the valley terraces for centuries."),
    ("advocate", "C2", "Urban economists advocate transparent transit subsidies."),
    ("allocate", "C2", "Hospitals must allocate scarce diagnostic slots prudently."),
    ("ambiguous", "C2", "The treaty relied on deliberately ambiguous wording."),
    ("coherent", "C2", "Her monograph builds a remarkably coherent argument."),
    ("compelling", "C2", "The archive offered compelling evidence of early trade."),
    ("concise", "C2", "Technical briefings should stay concise and verifiable."),
    ("consensus", "C2", "Delegates reached a fragile consensus before dawn."),
    ("credible", "C2", "Only peer-reviewed trials provide credible clinical proof."),
    ("diligent", "C2", "Diligent fieldwork uncovered three overlooked inscriptions."),
    ("eloquent", "C2", "She delivered an eloquent defence of public libraries."),
    ("ephemeral", "C2", "Viral trends prove ephemeral compared with durable craft."),
    ("feasible", "C2", "Rail electrification became economically feasible after 2010."),
    ("imminent", "C2", "Meteorologists warned that a coastal storm was imminent."),
    ("implicit", "C2", "Every design choice carries an implicit trade-off."),
    ("inherent", "C2", "Long supply chains carry inherent disruption risks."),
    ("intricate", "C2", "Watchmakers assembled intricate brass gear trains by hand."),
    ("lucid", "C2", "His lectures remained lucid even on dense statistical topics."),
    ("mitigate", "C2", "Wetland restoration helps mitigate seasonal flood peaks."),
    ("nuance", "C2", "Good translation preserves nuance without sounding stiff."),
    ("obsolete", "C2", "Rapid firmware shifts left legacy sensors obsolete."),
    ("pragmatic", "C2", "Engineers chose a pragmatic rollback over risky patching."),
    ("prevalent", "C2", "Remote collaboration grew prevalent across design studios."),
    ("prudent", "C2", "Maintaining a cash buffer proved prudent during winter."),
    ("resilient", "C2", "Diverse forests remain far more resilient against pests."),
    ("rigorous", "C2", "Rigorous testing caught the boundary bug before release."),
    ("scrutiny", "C2", "Public procurement contracts face intense legal scrutiny."),
    ("tangible", "C2", "Lower commute times delivered tangible productivity gains."),
    ("ubiquitous", "C2", "Contactless terminals have become ubiquitous in transit."),
    ("viable", "C2", "Modular heat pumps offer a viable alternative to boilers."),
)


def _stable_hash(seed: int, key: str) -> str:
    return hashlib.sha256(f"{seed}:{key}".encode()).hexdigest()


def _clean_text(raw: str) -> str:
    return re.sub(r"\s+", " ", raw.strip())


def _is_clean_text(text: str) -> bool:
    lowered = text.lower()
    if any(token in lowered for token in _OCR_GLITCH_TOKENS):
        return False
    return not contains_forbidden_jargon(text)


def _extract_glosses(senses_raw: str) -> tuple[str, list[str]]:
    primary_pos = ""
    glosses: list[str] = []
    seen_lower: set[str] = set()
    for group in senses_raw.split(";"):
        if ":" in group:
            pos, items_str = group.split(":", 1)
            if not primary_pos:
                primary_pos = pos.strip()
        else:
            items_str = group
        for raw_gloss in items_str.split("|"):
            cleaned = raw_gloss.strip()
            lowered = cleaned.lower()
            if (
                cleaned
                and lowered not in seen_lower
                and CYRILLIC_RE.search(cleaned)
                and not contains_forbidden_jargon(cleaned)
            ):
                seen_lower.add(lowered)
                glosses.append(cleaned)
            if len(glosses) >= 3:
                return primary_pos, glosses
    return primary_pos, glosses


def _load_compact_dictionary(dict_path: Path) -> dict[str, tuple[str, str, list[str]]]:
    entries: dict[str, tuple[str, str, list[str]]] = {}
    with gzip.open(dict_path, "rt", encoding="utf-8") as handle:
        for line in handle:
            parts = line.rstrip("\n").split("\t")
            if len(parts) != 3:
                continue
            word, ipa, senses_raw = parts
            if not word.isascii() or not senses_raw:
                continue
            primary_pos, glosses = _extract_glosses(senses_raw)
            if glosses:
                entries[word] = (ipa.strip(), primary_pos, glosses)
    return entries


def _make_record(
    *,
    record_id: str,
    source_group_id: str,
    track: str,
    cefr_level: str,
    turns: list[dict[str, str]],
    expect_ru: bool = True,
    expect_en: bool = True,
) -> dict[str, object]:
    messages = [{"role": "system", "content": SYSTEM_PROMPT_XR_TEACHER}, *turns]
    last_assistant = turns[-1]["content"]
    calls, _ = extract_tool_calls(last_assistant)
    expected_tools = [str(c.get("name", "")) for c in calls]
    return {
        "id": record_id,
        "source_group_id": source_group_id,
        "track": track,
        "cefr_level": cefr_level,
        "expected_tools": expected_tools,
        "expect_ru": expect_ru,
        "expect_en": expect_en,
        "messages": messages,
    }


def _pick_valid_grammar_node(raw_codes: object) -> str | None:
    if not isinstance(raw_codes, list):
        return None
    for code in raw_codes:
        if isinstance(code, str) and code in GRAMMAR_NODE_CODES:
            return code
    return None


def _build_micro_exercise_pair(item: dict[str, object]) -> list[dict[str, object]]:
    ex_id = str(item.get("id", "")).strip()
    cefr = str(item.get("cefr_level", "A1")).strip()
    topic = str(item.get("primary_interest", "daily")).strip()
    question = _clean_text(str(item.get("question", "")))
    answer = _clean_text(str(item.get("correct_answer", "")))
    explanation = _clean_text(str(item.get("explanation", "") or ""))
    if not ex_id or cefr not in CEFR_LEVELS or not question or not answer or not explanation:
        return []
    if not _is_clean_text(f"{question} {answer} {explanation}"):
        return []
    raw_distractors = item.get("distractors")
    wrong_choice = (
        _clean_text(str(raw_distractors[0]))
        if isinstance(raw_distractors, list) and raw_distractors
        else "I am not sure"
    )
    node_code = _pick_valid_grammar_node(item.get("knowledge_node_codes"))
    group_id = f"micro:{ex_id}"
    records: list[dict[str, object]] = []

    mistake_user = (
        f"[CEFR: {cefr}, Topic: {topic}]\n"
        f"Exercise: {question}\n"
        f'My answer: "{wrong_choice}"\n'
        "Why is my answer wrong?"
    )
    mistake_body = (
        f'Close try! The correct answer is "{answer}". '
        f"Пояснение: {explanation} Try saying the correct sentence once."
    )
    if node_code is not None:
        summary = explanation[:220]
        if len(summary) < 3:
            summary = f"Ошибка в теме {GRAMMAR_NODE_TITLES[node_code]}."
        tool_block = format_tool_call_block(
            "log_grammar_hint",
            {"topic_code": node_code, "mistake_summary": summary},
        )
        mistake_body = f"{mistake_body}\n{tool_block}"
    records.append(
        _make_record(
            record_id=f"micro_{ex_id}_mistake",
            source_group_id=group_id,
            track="grammar_explainer",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": mistake_user},
                {"role": "assistant", "content": mistake_body},
            ],
        )
    )

    praise_user = (
        f"[CEFR: {cefr}, Topic: {topic}]\n"
        f"Exercise: {question}\n"
        f'My answer: "{answer}"\n'
        "Did I get it right?"
    )
    praise_body = (
        f'Well done! "{answer}" is completely right. '
        f"Запомните правило: {explanation}"
    )
    records.append(
        _make_record(
            record_id=f"micro_{ex_id}_correct",
            source_group_id=group_id,
            track="grammar_explainer",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": praise_user},
                {"role": "assistant", "content": praise_body},
            ],
        )
    )
    return records


def _build_grammar_explainer_track(repo_root: Path) -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    micro_dir = repo_root / "content" / "micro"
    for json_path in sorted(micro_dir.rglob("*.json")):
        raw = json.loads(json_path.read_text(encoding="utf-8"))
        if not isinstance(raw, list):
            continue
        for item in raw:
            if isinstance(item, dict):
                records.extend(_build_micro_exercise_pair(item))
    return records


def _extract_passage_vocab_candidates(
    repo_root: Path,
    dictionary: dict[str, tuple[str, str, list[str]]],
    limit: int = 500,
) -> list[tuple[str, str, str]]:
    found: dict[str, tuple[str, str]] = {}
    passages_dir = repo_root / "content" / "reading" / "passages"
    for path in sorted(passages_dir.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        passage_cefr = str(data.get("cefr_level", "B2"))
        paragraphs = data.get("paragraphs", [])
        if not isinstance(paragraphs, list):
            continue
        for para in paragraphs:
            text = _clean_text(str(para.get("text", ""))) if isinstance(para, dict) else ""
            if not text or not _is_clean_text(text):
                continue
            for sentence in _SENTENCE_SPLIT_RE.split(text):
                clean_sent = _clean_text(sentence)
                if not (40 <= len(clean_sent) <= 260) or not _is_clean_text(clean_sent):
                    continue
                for match in _WORD_RE.finditer(clean_sent):
                    word = match.group(0).lower()
                    if (
                        word in found
                        or word in _STOPWORDS
                        or word in POLYSEMY_WORDS
                        or word not in dictionary
                    ):
                        continue
                    word_cefr = _infer_vocab_cefr(word, passage_cefr)
                    found[word] = (word_cefr, clean_sent)
                    if len(found) >= limit:
                        return [(w, c, s) for w, (c, s) in sorted(found.items())]
    return [(w, c, s) for w, (c, s) in sorted(found.items())]


def _infer_vocab_cefr(word: str, fallback: str) -> str:
    if len(word) <= 6:
        return "B1"
    if len(word) <= 8:
        return "B2"
    if len(word) >= 10:
        return "C1"
    return fallback if fallback in CEFR_LEVELS else "B2"


def _make_vocab_word_records(
    word: str,
    cefr: str,
    sentence: str,
    ipa: str,
    glosses: list[str],
    idx: int = 0,
) -> list[dict[str, object]]:
    dedup_glosses: list[str] = []
    seen_lower: set[str] = set()
    for gloss in glosses:
        low = gloss.strip().lower()
        if low and low not in seen_lower:
            seen_lower.add(low)
            dedup_glosses.append(gloss.strip())
    translation = ", ".join(dedup_glosses[:2])
    ipa_part = f" {ipa}" if ipa else ""
    group_id = f"vocab:{word}"

    if idx % 2 == 0:
        save_user = (
            f"[CEFR: {cefr}]\n"
            f'Что значит слово "{word}" в предложении: "{sentence}"? Сохрани его в словарь.'
        )
    else:
        save_user = (
            f"Explain '{word}' in: '{sentence}' Level: {cefr}. "
            "Please save this word to my vocabulary."
        )
    tool_block = format_tool_call_block(
        "save_vocab_word",
        {"word": word, "translation": translation, "context_sentence": sentence},
    )
    save_assistant = (
        f'"{word}"{ipa_part} — "{translation}". '
        f"Основные значения: «{translation}» — опирайтесь на контекст фразы. "
        "I saved it to your vocabulary.\n"
        f"{tool_block}"
    )

    neg_templates = (
        (
            f"[CEFR: {cefr}]\n"
            f'Подскажи перевод слова "{word}" в фразе: "{sentence}" (в словарь пока не добавляй).'
        ),
        (
            f"Explain the word '{word}' in: '{sentence}' "
            f"Level: {cefr}. No save requested."
        ),
        (
            f"What does '{word}' mean in '{sentence}'? "
            "Just explain, don't save it."
        ),
        (
            f"[CEFR: {cefr}]\n"
            f'Объясни слово "{word}" из фразы "{sentence}", сохранять не нужно.'
        ),
    )
    ask_user = neg_templates[idx % len(neg_templates)]
    ask_assistant = (
        f'"{word}"{ipa_part} — «{translation}». '
        f'Основные значения: «{translation}». Try reading the phrase once aloud: "{sentence}"'
    )

    return [
        _make_record(
            record_id=f"vocab_{word}_save",
            source_group_id=group_id,
            track="vocab_coach",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": save_user},
                {"role": "assistant", "content": save_assistant},
            ],
        ),
        _make_record(
            record_id=f"vocab_{word}_explain",
            source_group_id=group_id,
            track="vocab_coach",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": ask_user},
                {"role": "assistant", "content": ask_assistant},
            ],
        ),
    ]


def _build_vocab_coach_track(
    repo_root: Path,
    dictionary: dict[str, tuple[str, str, list[str]]],
) -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    seen_words: set[str] = set()
    idx = 0
    for word, cefr, sentence in _CURATED_CEFR_VOCAB:
        if word in POLYSEMY_WORDS:
            continue
        entry = dictionary.get(word)
        if entry is None:
            continue
        ipa, _, glosses = entry
        records.extend(_make_vocab_word_records(word, cefr, sentence, ipa, glosses, idx=idx))
        seen_words.add(word)
        idx += 1
    for word, cefr, sentence in _extract_passage_vocab_candidates(repo_root, dictionary, limit=480):
        if word in seen_words or word in POLYSEMY_WORDS:
            continue
        entry = dictionary.get(word)
        if entry is None:
            continue
        ipa, _, glosses = entry
        records.extend(_make_vocab_word_records(word, cefr, sentence, ipa, glosses, idx=idx))
        seen_words.add(word)
        idx += 1
    return records


def _build_reading_question_record(
    passage_id: str,
    title: str,
    question: dict[str, object],
) -> dict[str, object] | None:
    q_id = str(question.get("id", "")).strip()
    cefr = str(question.get("cefr_level", "B2")).strip()
    prompt = _clean_text(str(question.get("text", "")))
    answer = _clean_text(str(question.get("correct_answer", "")))
    location = _clean_text(str(question.get("location_in_text", "") or ""))
    explanation = _clean_text(str(question.get("explanation", "") or ""))
    clue_source = location or explanation
    if not q_id or cefr not in CEFR_LEVELS or not prompt or not answer or not clue_source:
        return None
    if len(clue_source) > 260:
        clue_source = clue_source[:257].rstrip() + "..."
    if not _is_clean_text(f"{title} {prompt} {answer} {clue_source}"):
        return None
    hint_text = (
        f'Look closely at the part of "{title}" discussing: "{clue_source}". '
        "Подсказка: найдите ключевой факт в этом фрагменте и попробуйте ответить сами."
    )
    if answer.lower() in clue_source.lower():
        hint_text = (
            f'Focus on the passage "{title}" where the author explains this exact detail. '
            "Подсказка: перечитайте предложение с причиной или фактом и назовите краткий ответ."
        )
    confirm_ru = (
        explanation
        if explanation and CYRILLIC_RE.search(explanation)
        else f"Верно: этот фрагмент текста прямо подтверждает ответ «{answer}»."
    )
    confirm_text = f'Spot on! "{answer}" matches the text. {confirm_ru}'
    return _make_record(
        record_id=f"reading_{passage_id}_{q_id}",
        source_group_id=f"reading:{passage_id}:{q_id}",
        track="reading_coach",
        cefr_level=cefr,
        turns=[
            {
                "role": "user",
                "content": (
                    f'[CEFR: {cefr}, Passage: "{title}"]\n'
                    f"Question: {prompt}\n"
                    "Дай небольшую подсказку, но не называй сразу ответ."
                ),
            },
            {"role": "assistant", "content": hint_text},
            {"role": "user", "content": f'My answer: "{answer}"'},
            {"role": "assistant", "content": confirm_text},
        ],
    )


def _build_reading_coach_track(repo_root: Path) -> list[dict[str, object]]:
    passages_dir = repo_root / "content" / "reading" / "passages"
    groups_dir = repo_root / "content" / "reading" / "groups"
    titles: dict[str, str] = {}
    for path in sorted(passages_dir.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        pid = str(data.get("id", "")).strip()
        title = _clean_text(str(data.get("title", "")))
        if pid and title:
            titles[pid] = title

    records: list[dict[str, object]] = []
    for path in sorted(groups_dir.glob("*.json")):
        group = json.loads(path.read_text(encoding="utf-8"))
        pid = str(group.get("passage_id", "")).strip()
        title = titles.get(pid, "")
        questions = group.get("questions", [])
        if not pid or not title or not isinstance(questions, list):
            continue
        for question in questions:
            if not isinstance(question, dict):
                continue
            rec = _build_reading_question_record(pid, title, question)
            if rec is not None:
                records.append(rec)
    return records


def _select_xr_tier_fields(item: XrObjectItem, cefr: str) -> tuple[str, str, str, str, str]:
    if cefr in ("A1", "A2"):
        return (item.a1_question, item.a1_reply, item.a1_slip, item.a1_target, item.a1_tip_ru)
    if cefr in ("B1", "B2"):
        return (item.b1_question, item.b1_reply, item.b1_slip, item.b1_target, item.b1_tip_ru)
    return (item.c1_question, item.c1_reply, item.c1_slip, item.c1_target, item.c1_tip_ru)


def _build_xr_item_records(item: XrObjectItem, cefr: str) -> list[dict[str, object]]:
    question, reply, slip, target, tip_ru = _select_xr_tier_fields(item, cefr)
    slug = item.word.replace(" ", "_")
    scene_group = f"xr:{item.env}:{slug}:{cefr}"
    speak_group = f"speak:{item.env}:{slug}:{cefr}"

    save_tool = format_tool_call_block(
        "save_vocab_word",
        {
            "word": item.word,
            "translation": item.translation,
            "context_sentence": item.scene_desc,
        },
    )
    scene_save_user = (
        f"[CEFR: {cefr}, Env: {item.env}]\n"
        f"[XR_SCENE: {item.scene_desc}]\n"
        f"What is that object called in English? Save it to my dictionary."
    )
    scene_save_assistant = (
        f'That is a "{item.word}" {item.ipa} — «{item.translation}». '
        f"{question}\n{save_tool}"
    )

    scene_nosave_user = (
        f"[CEFR: {cefr}, Env: {item.env}]\n"
        f"[XR_SCENE: {item.scene_desc}]\n"
        "Ask me one short question about this object. No save requested."
    )
    scene_nosave_assistant = (
        f'Look at the "{item.word}" {item.ipa} («{item.translation}»). '
        f"{question}"
    )

    scene_fluent_user = (
        f"[CEFR: {cefr}, Env: {item.env}]\n"
        f"[XR_SCENE: {item.scene_desc}]\n"
        f'Teacher asked: "{question}"\n'
        f"[USER_AUDIO_TRANSCRIPT: {reply}]"
    )
    scene_fluent_assistant = (
        f'Great answer! "{reply}" sounds natural here. '
        f"Отлично, вы точно использовали слово «{item.word}». What else do you notice nearby?"
    )

    slow_mode = cefr in ("A1", "A2", "B1")
    retry_tool = format_tool_call_block(
        "suggest_speaking_retry",
        {"target_phrase": target, "slow_mode": slow_mode},
    )
    speak_retry_user = (
        f"[CEFR: {cefr}, Env: {item.env}]\n"
        f"[XR_SCENE: {item.scene_desc}]\n"
        f"[USER_AUDIO_TRANSCRIPT: {slip}]"
    )
    speak_retry_assistant = (
        f'Almost there! Say: "{target}" '
        f"Подсказка: {tip_ru}\n{retry_tool}"
    )

    speak_fluent_user = (
        f"[CEFR: {cefr}, Env: {item.env}]\n"
        f"[USER_AUDIO_TRANSCRIPT: {target}]\n"
        "Was my pronunciation and phrasing clear?"
    )
    speak_fluent_assistant = (
        f'Clear and accurate! "{target}" sounded smooth. '
        "Отличная фраза — можно идти дальше."
    )

    return [
        _make_record(
            record_id=f"xr_{item.env}_{slug}_{cefr}_save",
            source_group_id=scene_group,
            track="xr_scene_coach",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": scene_save_user},
                {"role": "assistant", "content": scene_save_assistant},
            ],
        ),
        _make_record(
            record_id=f"xr_{item.env}_{slug}_{cefr}_nosave",
            source_group_id=scene_group,
            track="xr_scene_coach",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": scene_nosave_user},
                {"role": "assistant", "content": scene_nosave_assistant},
            ],
        ),
        _make_record(
            record_id=f"xr_{item.env}_{slug}_{cefr}_fluent",
            source_group_id=scene_group,
            track="xr_scene_coach",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": scene_fluent_user},
                {"role": "assistant", "content": scene_fluent_assistant},
            ],
        ),
        _make_record(
            record_id=f"speak_{item.env}_{slug}_{cefr}_retry",
            source_group_id=speak_group,
            track="speaking_coach",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": speak_retry_user},
                {"role": "assistant", "content": speak_retry_assistant},
            ],
        ),
        _make_record(
            record_id=f"speak_{item.env}_{slug}_{cefr}_fluent",
            source_group_id=speak_group,
            track="speaking_coach",
            cefr_level=cefr,
            turns=[
                {"role": "user", "content": speak_fluent_user},
                {"role": "assistant", "content": speak_fluent_assistant},
            ],
        ),
    ]


def _build_xr_and_speaking_tracks() -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    for idx, item in enumerate(XR_OBJECT_ITEMS):
        cefr_pair = (
            ("A1", "B1", "C1")
            if idx % 2 == 0
            else ("A2", "B2", "C2")
        )
        for cefr in cefr_pair:
            records.extend(_build_xr_item_records(item, cefr))
    return records


def _build_single_grammar_drill(spec: GrammarNodeDrillSpec) -> list[dict[str, object]]:
    title = GRAMMAR_NODE_TITLES[spec.code]
    hint_tool = format_tool_call_block(
        "log_grammar_hint",
        {"topic_code": spec.code, "mistake_summary": spec.mistake_summary_ru},
    )
    explain_rec = _make_record(
        record_id=f"drill_{spec.code}_rule",
        source_group_id=f"grammar_node:{spec.code}:rule",
        track="grammar_node_drill",
        cefr_level=spec.cefr,
        turns=[
            {
                "role": "user",
                "content": f"[CEFR: {spec.cefr}]\nОбъясни коротко тему {title} и дай задание.",
            },
            {
                "role": "assistant",
                "content": (
                    f"{spec.rule_ru} "
                    f'Examples: "{spec.example_one}" / "{spec.example_two}" '
                    f"{spec.prompt_en}"
                ),
            },
        ],
    )
    mistake_rec = _make_record(
        record_id=f"drill_{spec.code}_mistake",
        source_group_id=f"grammar_node:{spec.code}:mistake",
        track="grammar_node_drill",
        cefr_level=spec.cefr,
        turns=[
            {
                "role": "user",
                "content": (
                    f"[CEFR: {spec.cefr}, Topic: {title}]\n"
                    f'My sentence: "{spec.mistake_en}"'
                ),
            },
            {
                "role": "assistant",
                "content": (
                    f'Good effort! Correct form: "{spec.correction_en}" '
                    f"Почему так: {spec.tip_ru}\n{hint_tool}"
                ),
            },
        ],
    )
    fluent_rec = _make_record(
        record_id=f"drill_{spec.code}_fluent",
        source_group_id=f"grammar_node:{spec.code}:fluent",
        track="grammar_node_drill",
        cefr_level=spec.cefr,
        turns=[
            {
                "role": "user",
                "content": (
                    f"[CEFR: {spec.cefr}, Topic: {title}]\n"
                    f'My sentence: "{spec.correction_en}"'
                ),
            },
            {
                "role": "assistant",
                "content": (
                    f'Exact match! "{spec.correction_en}" uses {title} cleanly. '
                    "Отлично, форма полностью верная."
                ),
            },
        ],
    )
    return [explain_rec, mistake_rec, fluent_rec]


def _build_grammar_node_drill_track() -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    for spec in GRAMMAR_NODE_DRILLS:
        records.extend(_build_single_grammar_drill(spec))
    return records


def _stratified_group_split(
    records: list[dict[str, object]],
    *,
    seed: int,
) -> dict[str, list[dict[str, object]]]:
    groups: dict[str, list[dict[str, object]]] = defaultdict(list)
    for rec in records:
        groups[str(rec["source_group_id"])].append(rec)

    buckets: dict[tuple[str, str], list[str]] = defaultdict(list)
    for gid, items in groups.items():
        first = items[0]
        buckets[(str(first["track"]), str(first["cefr_level"]))].append(gid)

    splits: dict[str, list[dict[str, object]]] = {"train": [], "val": [], "eval": []}
    for _, gids in sorted(buckets.items()):
        ordered = sorted(gids, key=lambda gid: _stable_hash(seed, gid))
        total = len(ordered)
        eval_count = max(1, round(total * 0.10)) if total >= 3 else 0
        val_count = max(1, round(total * 0.10)) if total >= 4 else 0
        if eval_count + val_count >= total:
            val_count = max(0, total - eval_count - 1)
        for gid in ordered[:eval_count]:
            splits["eval"].extend(groups[gid])
        for gid in ordered[eval_count : eval_count + val_count]:
            splits["val"].extend(groups[gid])
        for gid in ordered[eval_count + val_count :]:
            splits["train"].extend(groups[gid])

    for split_name, items in splits.items():
        items.sort(key=lambda r: _stable_hash(seed, f"{split_name}:{r['id']}"))
    return splits


def _verify_splits(splits: dict[str, list[dict[str, object]]]) -> None:
    seen_groups: dict[str, str] = {}
    seen_fingerprints: dict[str, str] = {}
    for split_name, items in splits.items():
        for rec in items:
            errors = validate_example_record(rec)
            if errors:
                raise ValueError(f"Invalid record {rec.get('id')}: {errors}")
            gid = str(rec["source_group_id"])
            prev_split = seen_groups.get(gid)
            if prev_split is not None and prev_split != split_name:
                raise ValueError(
                    f"Group leak across splits: {gid} in {prev_split} and {split_name}"
                )
            seen_groups[gid] = split_name
            msgs = rec["messages"]
            if isinstance(msgs, list):
                fp = compute_example_fingerprint(msgs)
                prev_fp_split = seen_fingerprints.get(fp)
                if prev_fp_split is not None and prev_fp_split != split_name:
                    raise ValueError(f"Fingerprint leak across splits: {rec.get('id')}")
                seen_fingerprints[fp] = split_name


def _write_jsonl_and_sha256(path: Path, items: list[dict[str, object]]) -> str:
    lines = [json.dumps(item, ensure_ascii=False) for item in items]
    payload = ("\n".join(lines) + "\n").encode("utf-8")
    path.write_bytes(payload)
    return hashlib.sha256(payload).hexdigest()


def _summarize_split(items: list[dict[str, object]], sha256_hex: str) -> dict[str, object]:
    by_track = Counter(str(item["track"]) for item in items)
    by_cefr = Counter(str(item["cefr_level"]) for item in items)
    with_tools = sum(1 for item in items if item.get("expected_tools"))
    tool_counts: Counter[str] = Counter()
    for item in items:
        raw_tools = item.get("expected_tools")
        if isinstance(raw_tools, list):
            for t in raw_tools:
                tool_counts[str(t)] += 1
    return {
        "count": len(items),
        "unique_groups": len({str(item["source_group_id"]) for item in items}),
        "with_tool_calls": with_tools,
        "without_tool_calls": len(items) - with_tools,
        "tool_counts": dict(sorted(tool_counts.items())),
        "by_track": {track: by_track.get(track, 0) for track in VALID_TRACKS},
        "by_cefr": {lvl: by_cefr.get(lvl, 0) for lvl in CEFR_LEVELS},
        "sha256": sha256_hex,
    }


def _verify_ood_disjoint(
    splits: dict[str, list[dict[str, object]]],
    ood_records: list[dict[str, object]],
) -> None:
    train_val_eval_fps: set[str] = set()
    train_val_eval_groups: set[str] = set()
    for items in splits.values():
        for rec in items:
            train_val_eval_groups.add(str(rec["source_group_id"]))
            msgs = rec["messages"]
            if isinstance(msgs, list):
                train_val_eval_fps.add(compute_example_fingerprint(msgs))
    for rec in ood_records:
        errors = validate_example_record(rec)
        if errors:
            raise ValueError(f"Invalid OOD record {rec.get('id')}: {errors}")
        if str(rec["source_group_id"]) in train_val_eval_groups:
            raise ValueError(f"OOD group leak: {rec.get('source_group_id')}")
        msgs = rec["messages"]
        if isinstance(msgs, list) and compute_example_fingerprint(msgs) in train_val_eval_fps:
            raise ValueError(f"OOD fingerprint leak: {rec.get('id')}")


def build_all_datasets(
    *,
    repo_root: Path,
    output_dir: Path,
    seed: int = 42,
) -> dict[str, object]:
    dict_path = repo_root / "mobile" / "assets" / "dictionary" / "en_ru_compact.tsv.gz"
    dictionary = _load_compact_dictionary(dict_path)

    all_records: list[dict[str, object]] = []
    all_records.extend(_build_grammar_explainer_track(repo_root))
    all_records.extend(_build_vocab_coach_track(repo_root, dictionary))
    all_records.extend(build_polysemy_records())
    all_records.extend(_build_reading_coach_track(repo_root))
    all_records.extend(_build_xr_and_speaking_tracks())
    all_records.extend(build_pronunciation_records())
    all_records.extend(build_freeform_qa_records())
    all_records.extend(_build_grammar_node_drill_track())

    splits = _stratified_group_split(all_records, seed=seed)
    _verify_splits(splits)
    ood_records = build_ood_holdout_records()
    _verify_ood_disjoint(splits, ood_records)

    output_dir.mkdir(parents=True, exist_ok=True)
    stats_splits: dict[str, object] = {}
    for split_name in ("train", "val", "eval"):
        out_file = output_dir / f"{split_name}.jsonl"
        digest = _write_jsonl_and_sha256(out_file, splits[split_name])
        stats_splits[split_name] = _summarize_split(splits[split_name], digest)

    ood_file = output_dir / "ood_eval.jsonl"
    ood_digest = _write_jsonl_and_sha256(ood_file, ood_records)
    ood_summary = _summarize_split(ood_records, ood_digest)

    stats: dict[str, object] = {
        "dataset_version": "v2",
        "seed": seed,
        "total_examples": sum(len(v) for v in splits.values()),
        "splits": stats_splits,
        "ood_eval": ood_summary,
    }
    (output_dir / "dataset_stats.json").write_text(
        json.dumps(stats, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    return stats


def _parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    default_root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(description="Build deterministic XR Teacher datasets.")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--repo-root", type=Path, default=default_root)
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=default_root / "ml" / "xr_teacher" / "data",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    stats = build_all_datasets(
        repo_root=args.repo_root.resolve(),
        output_dir=args.output_dir.resolve(),
        seed=args.seed,
    )
    splits = stats["splits"]
    if isinstance(splits, dict):
        for name in ("train", "val", "eval"):
            entry = splits.get(name)
            if isinstance(entry, dict):
                print(
                    f"{name}: {entry['count']} examples "
                    f"(groups={entry['unique_groups']}, tools={entry['with_tool_calls']})"
                )
    print(f"total: {stats['total_examples']} examples -> {args.output_dir.resolve()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
