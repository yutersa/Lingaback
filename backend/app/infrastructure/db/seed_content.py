import json
from dataclasses import dataclass
from pathlib import Path
from typing import cast
from uuid import NAMESPACE_URL, UUID, uuid5

from app.infrastructure.db.pool import DbConnection


@dataclass(frozen=True, slots=True)
class SeedContentSummary:
    micro_exercises: int
    presets: int
    reading_passages: int
    reading_groups: int
    reading_questions: int


def resolve_content_dir(explicit: Path | None = None) -> Path:
    if explicit is not None:
        return explicit.resolve()
    candidates = (
        Path("/content"),
        Path(__file__).resolve().parents[4] / "content",
    )
    for candidate in candidates:
        if (candidate / "manifest.json").is_file():
            return candidate.resolve()
    raise FileNotFoundError("Could not locate content/manifest.json")


def _safe_child(base: Path, rel: str) -> Path:
    resolved = (base / rel).resolve()
    if not resolved.is_relative_to(base):
        raise ValueError(f"Path escapes content directory: {rel}")
    return resolved


def _as_dict(value: object) -> dict[str, object]:
    if not isinstance(value, dict):
        raise TypeError("Expected JSON object")
    raw = cast(dict[object, object], value)
    return {str(k): v for k, v in raw.items()}


def _as_list(value: object) -> list[object]:
    if not isinstance(value, list):
        raise TypeError("Expected JSON array")
    return cast(list[object], value)


def _opt_list(value: object) -> list[object]:
    return cast(list[object], value) if isinstance(value, list) else []


def _opt_list_or_none(value: object) -> list[object] | None:
    return cast(list[object], value) if isinstance(value, list) else None


def _opt_dict(value: object) -> dict[str, object]:
    if not isinstance(value, dict):
        return {}
    raw = cast(dict[object, object], value)
    return {str(k): v for k, v in raw.items()}


def _as_str(value: object, default: str = "") -> str:
    return str(value) if isinstance(value, str) else default


def _as_int(value: object, default: int = 0) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        return default
    return value


def _as_bool(value: object, default: bool = False) -> bool:
    return value if isinstance(value, bool) else default


def _exercise_uuid(raw_id: str, source_ref: str) -> UUID:
    prefix = "schema_yazykoved.sql:"
    if source_ref.startswith(prefix):
        tail = source_ref.removeprefix(prefix).strip()
        try:
            return UUID(tail)
        except ValueError:
            pass
    return uuid5(NAMESPACE_URL, f"yazykoved:exercise:{raw_id}")


async def _seed_micro(
    conn: DbConnection,
    content_dir: Path,
    shards: list[object],
) -> int:
    node_rows = await conn.fetch("SELECT id, code FROM knowledge_nodes")
    node_by_code = {str(r["code"]): UUID(str(r["id"])) for r in node_rows}

    count = 0
    for meta_obj in shards:
        meta = _as_dict(meta_obj)
        shard_path = _safe_child(content_dir, _as_str(meta.get("path")))
        items = _as_list(json.loads(shard_path.read_text(encoding="utf-8")))
        for item_obj in items:
            item = _as_dict(item_obj)
            raw_id = _as_str(item.get("id"))
            source_ref = _as_str(item.get("source")) or raw_id
            ex_uuid = _exercise_uuid(raw_id, source_ref)
            options = _opt_list(item.get("options"))
            matching_pairs = _opt_list_or_none(item.get("matching_pairs"))
            audio_text = item.get("audio_text") if isinstance(item.get("audio_text"), str) else None
            explanation = (
                item.get("explanation") if isinstance(item.get("explanation"), str) else None
            )
            selection_mode = _as_str(item.get("selection_mode"), "single")
            interest_codes = _opt_list(item.get("interest_codes"))
            subtopics = _opt_list(item.get("subtopics"))
            requires_passage = _as_bool(item.get("requires_passage"), False)
            requires_media = _as_bool(item.get("requires_media"), False)
            acceptable_answers = _opt_list(item.get("acceptable_answers"))
            distractors = _opt_list(item.get("distractors"))
            morpheme = (
                item.get("required_morpheme_suffix")
                if isinstance(item.get("required_morpheme_suffix"), str)
                else None
            )

            stored_id_raw = await conn.fetchval(
                "INSERT INTO exercises ("
                "id, exercise_type, topic, question, correct_answer, acceptable_answers, "
                "distractors, options, matching_pairs, audio_text, explanation, selection_mode, "
                "interest_codes, subtopics, requires_passage, requires_media, source_ref, "
                "required_morpheme_suffix, difficulty_elo, cefr_level"
                ") VALUES ("
                "$1, $2::exercise_type, $3, $4, $5, ($6::text)::jsonb, "
                "($7::text)::jsonb, ($8::text)::jsonb, ($9::text)::jsonb, $10, $11, $12, "
                "($13::text)::jsonb, ($14::text)::jsonb, $15, $16, $17, "
                "$18, $19, $20::cefr_level"
                ") "
                "ON CONFLICT (source_ref) DO UPDATE SET "
                "exercise_type = EXCLUDED.exercise_type, "
                "topic = EXCLUDED.topic, "
                "question = EXCLUDED.question, "
                "correct_answer = EXCLUDED.correct_answer, "
                "acceptable_answers = EXCLUDED.acceptable_answers, "
                "distractors = EXCLUDED.distractors, "
                "options = EXCLUDED.options, "
                "matching_pairs = EXCLUDED.matching_pairs, "
                "audio_text = EXCLUDED.audio_text, "
                "explanation = EXCLUDED.explanation, "
                "selection_mode = EXCLUDED.selection_mode, "
                "interest_codes = EXCLUDED.interest_codes, "
                "subtopics = EXCLUDED.subtopics, "
                "requires_passage = EXCLUDED.requires_passage, "
                "requires_media = EXCLUDED.requires_media, "
                "required_morpheme_suffix = EXCLUDED.required_morpheme_suffix, "
                "difficulty_elo = EXCLUDED.difficulty_elo, "
                "cefr_level = EXCLUDED.cefr_level "
                "RETURNING id",
                ex_uuid,
                _as_str(item.get("exercise_type")),
                _as_str(item.get("primary_interest"), "daily"),
                _as_str(item.get("question")),
                _as_str(item.get("correct_answer")),
                json.dumps(acceptable_answers, ensure_ascii=False),
                json.dumps(distractors, ensure_ascii=False),
                json.dumps(options, ensure_ascii=False),
                json.dumps(matching_pairs, ensure_ascii=False)
                if matching_pairs is not None
                else None,
                audio_text,
                explanation,
                selection_mode,
                json.dumps(interest_codes, ensure_ascii=False),
                json.dumps(subtopics, ensure_ascii=False),
                requires_passage,
                requires_media,
                source_ref,
                morpheme,
                _as_int(item.get("difficulty_elo"), 1000),
                _as_str(item.get("cefr_level"), "A1"),
            )
            effective_uuid = UUID(str(stored_id_raw))
            node_codes = _opt_list(item.get("knowledge_node_codes"))
            for code in node_codes:
                if isinstance(code, str) and code in node_by_code:
                    await conn.execute(
                        "INSERT INTO exercise_knowledge_nodes (exercise_id, node_id) "
                        "VALUES ($1, $2) ON CONFLICT DO NOTHING",
                        effective_uuid,
                        node_by_code[code],
                    )
            count += 1
    return count


async def _seed_presets(
    conn: DbConnection,
    content_dir: Path,
    shards: list[object],
) -> int:
    count = 0
    for meta_obj in shards:
        meta = _as_dict(meta_obj)
        shard_path = _safe_child(content_dir, _as_str(meta.get("path")))
        preset = _as_dict(json.loads(shard_path.read_text(encoding="utf-8")))
        recommended = _opt_list(preset.get("recommended_for_levels"))
        interests = _opt_list(preset.get("interest_codes"))
        sel_cfg = _opt_dict(preset.get("item_selection"))
        await conn.execute(
            "INSERT INTO session_presets ("
            "id, title_ru, title_en, session_mode, min_cefr_level, recommended_for_levels, "
            "interest_codes, target_duration_minutes, selection_config"
            ") VALUES ("
            "$1, $2, $3, $4::preset_session_mode, $5::cefr_level, ($6::text)::jsonb, "
            "($7::text)::jsonb, $8, ($9::text)::jsonb"
            ") ON CONFLICT (id) DO UPDATE SET "
            "title_ru = EXCLUDED.title_ru, "
            "title_en = EXCLUDED.title_en, "
            "session_mode = EXCLUDED.session_mode, "
            "min_cefr_level = EXCLUDED.min_cefr_level, "
            "recommended_for_levels = EXCLUDED.recommended_for_levels, "
            "interest_codes = EXCLUDED.interest_codes, "
            "target_duration_minutes = EXCLUDED.target_duration_minutes, "
            "selection_config = EXCLUDED.selection_config",
            _as_str(preset.get("id")),
            _as_str(preset.get("title_ru")),
            _as_str(preset.get("title_en")),
            _as_str(preset.get("session_mode")),
            _as_str(preset.get("min_cefr_level"), "A1"),
            json.dumps(recommended, ensure_ascii=False),
            json.dumps(interests, ensure_ascii=False),
            _as_int(preset.get("target_duration_minutes"), 10),
            json.dumps(sel_cfg, ensure_ascii=False),
        )
        count += 1
    return count


async def _seed_reading(
    conn: DbConnection,
    content_dir: Path,
    passage_shards: list[object],
    group_shards: list[object],
) -> tuple[int, int, int]:
    passages_count = 0
    group_order_by_id: dict[str, int] = {}

    for meta_obj in passage_shards:
        meta = _as_dict(meta_obj)
        shard_path = _safe_child(content_dir, _as_str(meta.get("path")))
        passage = _as_dict(json.loads(shard_path.read_text(encoding="utf-8")))
        group_ids = _opt_list(passage.get("group_ids"))
        for idx, gid in enumerate(group_ids):
            if isinstance(gid, str):
                group_order_by_id[gid] = idx

        paragraphs = _opt_list(passage.get("paragraphs"))
        interest_codes = _opt_list(passage.get("interest_codes"))
        subtopics = _opt_list(passage.get("subtopics"))

        await conn.execute(
            "INSERT INTO reading_passages ("
            "id, source_test_id, passage_number, title, subtitle, text, paragraphs, "
            "word_count, estimated_minutes, primary_interest, interest_codes, subtopics, "
            "cefr_level, difficulty_elo"
            ") VALUES ("
            "$1, $2, $3, $4, $5, $6, ($7::text)::jsonb, "
            "$8, $9, $10, ($11::text)::jsonb, ($12::text)::jsonb, "
            "$13::cefr_level, $14"
            ") ON CONFLICT (id) DO UPDATE SET "
            "source_test_id = EXCLUDED.source_test_id, "
            "passage_number = EXCLUDED.passage_number, "
            "title = EXCLUDED.title, "
            "subtitle = EXCLUDED.subtitle, "
            "text = EXCLUDED.text, "
            "paragraphs = EXCLUDED.paragraphs, "
            "word_count = EXCLUDED.word_count, "
            "estimated_minutes = EXCLUDED.estimated_minutes, "
            "primary_interest = EXCLUDED.primary_interest, "
            "interest_codes = EXCLUDED.interest_codes, "
            "subtopics = EXCLUDED.subtopics, "
            "cefr_level = EXCLUDED.cefr_level, "
            "difficulty_elo = EXCLUDED.difficulty_elo",
            _as_str(passage.get("id")),
            _as_str(passage.get("source_test_id")),
            _as_int(passage.get("passage_number"), 1),
            _as_str(passage.get("title")),
            _as_str(passage.get("subtitle")),
            _as_str(passage.get("text")),
            json.dumps(paragraphs, ensure_ascii=False),
            _as_int(passage.get("word_count"), 1),
            _as_int(passage.get("estimated_minutes"), 20),
            _as_str(passage.get("primary_interest"), "culture"),
            json.dumps(interest_codes, ensure_ascii=False),
            json.dumps(subtopics, ensure_ascii=False),
            _as_str(passage.get("cefr_level"), "B2"),
            _as_int(passage.get("difficulty_elo"), 1600),
        )
        passages_count += 1

    groups_count = 0
    questions_count = 0
    for meta_obj in group_shards:
        meta = _as_dict(meta_obj)
        shard_path = _safe_child(content_dir, _as_str(meta.get("path")))
        group = _as_dict(json.loads(shard_path.read_text(encoding="utf-8")))
        gid = _as_str(group.get("id"))
        sort_order = group_order_by_id.get(gid, 0)
        g_options = _opt_list(group.get("options"))

        await conn.execute(
            "INSERT INTO reading_question_groups ("
            "id, passage_id, sort_order, question_type, selection_mode, instruction, "
            "context_title, context_text, has_word_bank, requires_media, media_status, options"
            ") VALUES ("
            "$1, $2, $3, $4, $5, $6, "
            "$7, $8, $9, $10, $11, ($12::text)::jsonb"
            ") ON CONFLICT (id) DO UPDATE SET "
            "passage_id = EXCLUDED.passage_id, "
            "sort_order = EXCLUDED.sort_order, "
            "question_type = EXCLUDED.question_type, "
            "selection_mode = EXCLUDED.selection_mode, "
            "instruction = EXCLUDED.instruction, "
            "context_title = EXCLUDED.context_title, "
            "context_text = EXCLUDED.context_text, "
            "has_word_bank = EXCLUDED.has_word_bank, "
            "requires_media = EXCLUDED.requires_media, "
            "media_status = EXCLUDED.media_status, "
            "options = EXCLUDED.options",
            gid,
            _as_str(group.get("passage_id")),
            sort_order,
            _as_str(group.get("question_type")),
            _as_str(group.get("selection_mode"), "single"),
            _as_str(group.get("instruction")),
            group.get("context_title") if isinstance(group.get("context_title"), str) else None,
            group.get("context_text") if isinstance(group.get("context_text"), str) else None,
            _as_bool(group.get("has_word_bank"), False),
            _as_bool(group.get("requires_media"), False),
            _as_str(group.get("media_status"), "not_required"),
            json.dumps(g_options, ensure_ascii=False),
        )
        groups_count += 1

        questions = _as_list(group.get("questions"))
        for q_obj in questions:
            q = _as_dict(q_obj)
            q_options = _opt_list(q.get("options")) if isinstance(q.get("options"), list) else None
            raw_correct_answer = q.get("correct_answer")
            raw_correct_answers = _opt_list_or_none(q.get("correct_answers"))
            correct_answers: list[object] = (
                raw_correct_answers
                if raw_correct_answers is not None
                else ([raw_correct_answer] if isinstance(raw_correct_answer, str) else [])
            )
            correct_answer = (
                raw_correct_answer
                if isinstance(raw_correct_answer, str)
                else ",".join(str(x) for x in correct_answers)
            )
            acceptable_answers = _opt_list(q.get("acceptable_answers"))
            await conn.execute(
                "INSERT INTO reading_questions ("
                "id, group_id, question_number, text, options, correct_answer, "
                "correct_answers, acceptable_answers, explanation, location_in_text, "
                "cefr_level, difficulty_elo"
                ") VALUES ("
                "$1, $2, $3, $4, ($5::text)::jsonb, $6, "
                "($7::text)::jsonb, ($8::text)::jsonb, $9, $10, "
                "$11::cefr_level, $12"
                ") ON CONFLICT (id) DO UPDATE SET "
                "group_id = EXCLUDED.group_id, "
                "question_number = EXCLUDED.question_number, "
                "text = EXCLUDED.text, "
                "options = EXCLUDED.options, "
                "correct_answer = EXCLUDED.correct_answer, "
                "correct_answers = EXCLUDED.correct_answers, "
                "acceptable_answers = EXCLUDED.acceptable_answers, "
                "explanation = EXCLUDED.explanation, "
                "location_in_text = EXCLUDED.location_in_text, "
                "cefr_level = EXCLUDED.cefr_level, "
                "difficulty_elo = EXCLUDED.difficulty_elo",
                _as_str(q.get("id")),
                gid,
                _as_int(q.get("question_number"), 1),
                _as_str(q.get("text")),
                json.dumps(q_options, ensure_ascii=False) if q_options is not None else None,
                correct_answer,
                json.dumps(correct_answers, ensure_ascii=False),
                json.dumps(acceptable_answers, ensure_ascii=False),
                q.get("explanation") if isinstance(q.get("explanation"), str) else None,
                q.get("location_in_text") if isinstance(q.get("location_in_text"), str) else None,
                _as_str(q.get("cefr_level"), "B2"),
                _as_int(q.get("difficulty_elo"), 1600),
            )
            questions_count += 1

    return passages_count, groups_count, questions_count


async def seed_content_from_directory(
    conn: DbConnection,
    content_dir: Path | None = None,
) -> SeedContentSummary:
    base = resolve_content_dir(content_dir)
    manifest = _as_dict(json.loads((base / "manifest.json").read_text(encoding="utf-8")))
    shards = _as_dict(manifest.get("shards"))

    micro_count = await _seed_micro(conn, base, _as_list(shards.get("micro")))
    presets_count = await _seed_presets(conn, base, _as_list(shards.get("presets")))
    passages_count, groups_count, questions_count = await _seed_reading(
        conn,
        base,
        _as_list(shards.get("reading_passages")),
        _as_list(shards.get("reading_groups")),
    )
    return SeedContentSummary(
        micro_exercises=micro_count,
        presets=presets_count,
        reading_passages=passages_count,
        reading_groups=groups_count,
        reading_questions=questions_count,
    )
