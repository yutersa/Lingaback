import hashlib
import json
import subprocess
import sys
from pathlib import Path

from ml.xr_teacher.build_datasets import build_all_datasets
from ml.xr_teacher.build_manifest import build_manifest
from ml.xr_teacher.eval_xr_teacher import compare_reports, score_predictions
from ml.xr_teacher.schemas import (
    CEFR_LEVELS,
    GRAMMAR_NODE_CODES,
    VALID_TRACKS,
    contains_forbidden_jargon,
    format_tool_call_block,
    validate_example_record,
)
from ml.xr_teacher.train_qlora import (
    resolve_training_profile,
    strip_unused_modalities_from_state_dict_keys,
)

REPO_ROOT = Path(__file__).resolve().parents[3]


def _read_jsonl(path: Path) -> list[dict[str, object]]:
    return [
        json.loads(line)
        for line in path.read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]


def test_build_datasets_deterministic_and_leak_free(tmp_path: Path) -> None:
    out_a = tmp_path / "run_a"
    out_b = tmp_path / "run_b"
    stats_a = build_all_datasets(repo_root=REPO_ROOT, output_dir=out_a, seed=42)
    stats_b = build_all_datasets(repo_root=REPO_ROOT, output_dir=out_b, seed=42)
    assert stats_a == stats_b

    splits = {name: _read_jsonl(out_a / f"{name}.jsonl") for name in ("train", "val", "eval")}
    assert len(splits["train"]) >= 1000
    assert len(splits["eval"]) >= 150

    seen_groups: dict[str, str] = {}
    all_tracks: set[str] = set()
    all_cefr: set[str] = set()
    found_grammar_nodes: set[str] = set()

    for split_name, items in splits.items():
        for rec in items:
            assert validate_example_record(rec) == []
            gid = str(rec["source_group_id"])
            if gid in seen_groups:
                assert seen_groups[gid] == split_name
            seen_groups[gid] = split_name
            all_tracks.add(str(rec["track"]))
            all_cefr.add(str(rec["cefr_level"]))
            messages = rec["messages"]
            assert isinstance(messages, list)
            for msg in messages:
                assert isinstance(msg, dict)
                role = str(msg["role"])
                content = str(msg["content"])
                if role in ("system", "assistant"):
                    assert contains_forbidden_jargon(content) == []
                for code in GRAMMAR_NODE_CODES:
                    if f'"topic_code": "{code}"' in content:
                        found_grammar_nodes.add(code)

    assert all_tracks == set(VALID_TRACKS)
    assert all_cefr == set(CEFR_LEVELS)
    assert found_grammar_nodes == set(GRAMMAR_NODE_CODES)


def test_committed_datasets_match_schema_and_stats() -> None:
    data_dir = REPO_ROOT / "ml" / "xr_teacher" / "data"
    stats_path = data_dir / "dataset_stats.json"
    assert stats_path.exists()
    stats = json.loads(stats_path.read_text(encoding="utf-8"))
    splits_meta = stats["splits"]
    assert isinstance(splits_meta, dict)

    for split_name in ("train", "val", "eval"):
        split_file = data_dir / f"{split_name}.jsonl"
        assert split_file.exists()
        actual_sha = hashlib.sha256(split_file.read_bytes()).hexdigest()
        assert splits_meta[split_name]["sha256"] == actual_sha
        rows = _read_jsonl(split_file)
        assert len(rows) == splits_meta[split_name]["count"]
        for row in rows:
            assert validate_example_record(row) == []


    assert stats["dataset_version"] == "v2"
    ood_file = data_dir / "ood_eval.jsonl"
    assert ood_file.exists()
    ood_meta = stats["ood_eval"]
    assert hashlib.sha256(ood_file.read_bytes()).hexdigest() == ood_meta["sha256"]
    ood_rows = _read_jsonl(ood_file)
    assert len(ood_rows) == ood_meta["count"]
    assert len(ood_rows) >= 15
    for row in ood_rows:
        assert validate_example_record(row) == []


def test_v2_polysemy_and_english_negatives() -> None:
    data_dir = REPO_ROOT / "ml" / "xr_teacher" / "data"
    train_rows = _read_jsonl(data_dir / "train.jsonl")
    en_no_save = [
        r
        for r in train_rows
        if not r.get("expected_tools")
        and any(
            marker in str(r["messages"][-2]["content"]).lower()
            for marker in ("no save", "don't save", "just explain", "no need to save")
        )
    ]
    assert len(en_no_save) >= 100
    all_rows = (
        train_rows + _read_jsonl(data_dir / "val.jsonl") + _read_jsonl(data_dir / "eval.jsonl")
    )
    match_fire = [r for r in all_rows if r["id"] == "poly_match_firestick_nosave"]
    if match_fire:
        text = str(match_fire[0]["messages"][-1]["content"]).lower()
        assert "спичка" in text
        assert "зажигалка" not in text
    parcel_rows = [r for r in all_rows if str(r["id"]).startswith("poly_parcel_delivery_")]
    assert parcel_rows
    for row in parcel_rows:
        content = str(row["messages"][-1]["content"]).lower()
        assert "посылка" in content
        assert "участок земли" not in content or "а не участок земли" in content
    pron_went = [r for r in all_rows if r["id"] == "pron_irregular_went_shy"]
    if pron_went:
        assert "никакого «-ed» не нужно" in str(pron_went[0]["messages"][-1]["content"]).lower()


def test_eval_scorer_metrics_and_compare() -> None:
    eval_file = REPO_ROOT / "ml" / "xr_teacher" / "data" / "eval.jsonl"
    eval_items = _read_jsonl(eval_file)
    gold_preds: dict[str, str] = {}
    for item in eval_items:
        msgs = item["messages"]
        assert isinstance(msgs, list)
        gold_preds[str(item["id"])] = str(msgs[-1]["content"])

    gold_report = score_predictions(eval_items, gold_preds)
    gold_metrics = gold_report["metrics"]
    assert isinstance(gold_metrics, dict)
    assert gold_metrics["format_valid_rate"] == 1.0
    assert gold_metrics["zero_jargon_rate"] == 1.0
    assert gold_metrics["tool_call_f1"] == 1.0
    assert gold_metrics["tool_args_schema_valid_rate"] == 1.0
    assert gold_metrics["bilingual_alignment_rate"] == 1.0
    assert gold_metrics["cefr_readability_pass_rate"] >= 0.95

    synthetic_eval = [
        {
            "id": "s1",
            "track": "vocab_coach",
            "cefr_level": "A1",
            "expected_tools": ["save_vocab_word"],
            "expect_ru": True,
            "expect_en": True,
        },
        {
            "id": "s2",
            "track": "grammar_explainer",
            "cefr_level": "A1",
            "expected_tools": [],
            "expect_ru": True,
            "expect_en": True,
        },
    ]
    bad_tool = (
        '```tool_call\n'
        '{"name": "save_vocab_word", "arguments": {"word": "cat", "translation": "cat"}}\n'
        '```'
    )
    bad_preds = {
        "s1": f"The FSRS Elo score updates this word. Пояснение.\n{bad_tool}",
        "s2": (
            "Consequently, epistemological historiography notwithstanding institutional "
            "decentralization presupposes multifaceted sociolinguistic transformations "
            "across bureaucratic infrastructures simultaneously. Пояснение.\n"
            "```tool_call\n{not-json}\n```"
        ),
    }
    bad_report = score_predictions(synthetic_eval, bad_preds)
    bad_metrics = bad_report["metrics"]
    assert isinstance(bad_metrics, dict)
    assert bad_metrics["zero_jargon_rate"] < 1.0
    assert bad_metrics["tool_args_schema_valid_rate"] == 0.0
    assert bad_metrics["cefr_readability_pass_rate"] < 1.0

    good_preds = {
        "s1": (
            'This is a cat. Кошка.\n'
            + format_tool_call_block(
                "save_vocab_word",
                {"word": "cat", "translation": "кошка", "context_sentence": "A cat sits here."},
            )
        ),
        "s2": "Good job! Use plays with he or she. Отлично, с he/she ставим -s.",
    }
    good_report = score_predictions(synthetic_eval, good_preds)
    deltas, passed = compare_reports(bad_report, good_report)
    assert passed is True
    assert deltas["zero_jargon_rate"] > 0.0
    _, regressed = compare_reports(good_report, bad_report)
    assert regressed is False


def test_train_qlora_dry_run_and_profiles() -> None:
    p_3080 = resolve_training_profile("rtx3080")
    assert p_3080.bf16 is True
    assert p_3080.fp16 is False
    assert p_3080.per_device_train_batch_size == 1

    p_t4 = resolve_training_profile("colab_t4")
    assert p_t4.bf16 is False
    assert p_t4.fp16 is True
    assert p_t4.max_seq_length == 1024

    p_auto_hi = resolve_training_profile("auto", cuda_bf16=True, vram_gb=24.0)
    assert p_auto_hi.name == "high_vram"

    sample_keys = [
        "language_model.layers.0.weight",
        "vision_tower.encoder.weight",
        "multi_modal_projector.weight",
        "audio_tower.conformer.weight",
    ]
    kept_none, dropped_none = strip_unused_modalities_from_state_dict_keys(sample_keys, "none")
    assert len(kept_none) == 4
    assert dropped_none == []
    kept_both, dropped_both = strip_unused_modalities_from_state_dict_keys(
        sample_keys, "vision_audio"
    )
    assert kept_both == ["language_model.layers.0.weight"]
    assert len(dropped_both) == 3

    for profile in ("rtx3080", "colab_t4"):
        res = subprocess.run(
            [
                sys.executable,
                str(REPO_ROOT / "ml" / "xr_teacher" / "train_qlora.py"),
                "--dry-run",
                "--profile",
                profile,
            ],
            capture_output=True,
            text=True,
            check=True,
        )
        payload = json.loads(res.stdout)
        assert payload["profile"]["name"] == profile
        assert payload["train_examples"] >= 1000


def test_build_manifest_sha256_and_sizes(tmp_path: Path) -> None:
    art_dir = tmp_path / "litert_out"
    art_dir.mkdir()
    bundle = art_dir / "gemma-4-e2b-xr-teacher.litertlm"
    tok = art_dir / "tokenizer.json"
    bundle.write_bytes(b"litertlm-mock-binary-payload-0123456789")
    tok.write_text('{"version":"1.0"}', encoding="utf-8")

    manifest = build_manifest(
        artifact_dir=art_dir,
        model_id="yazykoved-gemma4-e2b-xr-teacher",
        version="0.1.0",
        quantization="litert-mixed-2-4-8bit",
        modalities=["text", "vision", "audio"],
        base_url="https://cdn.example.com/models/e2b/",
    )
    manifest_file = art_dir / "model_manifest.json"
    assert manifest_file.exists()
    files = manifest["files"]
    assert isinstance(files, list)
    assert len(files) == 2
    by_name = {str(f["filename"]): f for f in files}
    assert by_name["gemma-4-e2b-xr-teacher.litertlm"]["sha256"] == hashlib.sha256(
        bundle.read_bytes()
    ).hexdigest()
    assert by_name["gemma-4-e2b-xr-teacher.litertlm"]["size_bytes"] == len(bundle.read_bytes())
    assert (
        by_name["gemma-4-e2b-xr-teacher.litertlm"]["download_url"]
        == "https://cdn.example.com/models/e2b/gemma-4-e2b-xr-teacher.litertlm"
    )
    assert manifest["total_bytes"] == len(bundle.read_bytes()) + len(tok.read_bytes())


def test_colab_notebook_valid_json_nbformat() -> None:
    nb_path = REPO_ROOT / "ml" / "xr_teacher" / "xr_teacher_colab.ipynb"
    assert nb_path.exists()
    nb = json.loads(nb_path.read_text(encoding="utf-8"))
    assert nb["nbformat"] == 4
    cells = nb["cells"]
    assert isinstance(cells, list)
    assert len(cells) >= 6
    joined = "\n".join("".join(cell.get("source", [])) for cell in cells)
    assert "train_qlora.py" in joined
    assert "--profile colab_t4" in joined
    assert "eval_xr_teacher.py" in joined
    assert "export_litert.sh" in joined
