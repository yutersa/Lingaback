import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path
from typing import Final

if str(Path(__file__).resolve().parents[2]) not in sys.path:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from ml.xr_teacher.schemas import (
    CYRILLIC_RE,
    LATIN_RE,
    contains_forbidden_jargon,
    extract_tool_calls,
    strip_tool_call_blocks,
    validate_tool_call,
)

_EN_WORD_RE: Final[re.Pattern[str]] = re.compile(r"[A-Za-z]+(?:'[A-Za-z]+)?")
_SENTENCE_BREAK_RE: Final[re.Pattern[str]] = re.compile(r"[.!?]+")
_QUOTED_SNIPPET_RE: Final[re.Pattern[str]] = re.compile(r'"[^"]*"')
_REPEATED_NGRAM_RE: Final[re.Pattern[str]] = re.compile(
    r"\b(\w+(?:\s+\w+){2,5})\b(?:\s+\1){3,}",
    re.IGNORECASE,
)

_CEFR_LIMITS: Final[dict[str, tuple[float, float]]] = {
    "A1": (18.0, 6.2),
    "A2": (22.0, 6.6),
    "B1": (28.0, 7.2),
    "B2": (34.0, 7.8),
    "C1": (45.0, 9.0),
    "C2": (50.0, 9.5),
}


def _load_jsonl(path: Path) -> list[dict[str, object]]:
    items: list[dict[str, object]] = []
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line:
            continue
        parsed: object = json.loads(line)
        if isinstance(parsed, dict):
            items.append({str(k): v for k, v in parsed.items()})
    return items


def _check_format_valid(text: str) -> bool:
    stripped = text.strip()
    if not stripped or len(stripped) > 1000:
        return False
    return _REPEATED_NGRAM_RE.search(stripped) is None


def _check_cefr_readability(prose: str, cefr_level: str) -> bool:
    max_wps, max_word_len = _CEFR_LIMITS.get(cefr_level, (34.0, 7.8))
    unquoted = _QUOTED_SNIPPET_RE.sub(" ", prose)
    en_segments = [
        seg.strip()
        for seg in _SENTENCE_BREAK_RE.split(unquoted)
        if LATIN_RE.search(seg) and not CYRILLIC_RE.search(seg)
    ]
    all_en_words = _EN_WORD_RE.findall(unquoted)
    if not all_en_words:
        return True
    avg_word_len = sum(len(w) for w in all_en_words) / len(all_en_words)
    if avg_word_len > max_word_len:
        return False
    if not en_segments:
        return len(all_en_words) <= max_wps * 2
    words_per_seg = [len(_EN_WORD_RE.findall(seg)) for seg in en_segments]
    avg_wps = sum(words_per_seg) / len(words_per_seg)
    return avg_wps <= max_wps


def _check_bilingual_alignment(prose: str, *, expect_ru: bool, expect_en: bool) -> bool:
    ru_ok = not (expect_ru and not CYRILLIC_RE.search(prose))
    en_ok = not (expect_en and not LATIN_RE.search(prose))
    return ru_ok and en_ok


def _score_single_example(
    eval_item: dict[str, object],
    prediction: str,
) -> dict[str, object]:
    prose = strip_tool_call_blocks(prediction)
    format_valid = _check_format_valid(prediction)
    jargon_hits = contains_forbidden_jargon(prediction)
    zero_jargon = len(jargon_hits) == 0

    calls, parse_errors = extract_tool_calls(prediction)
    pred_names = [str(c.get("name", "")) for c in calls]
    raw_expected = eval_item.get("expected_tools")
    exp_names = (
        [str(x) for x in raw_expected]
        if isinstance(raw_expected, list)
        else []
    )

    exp_counter = Counter(exp_names)
    pred_counter = Counter(pred_names)
    tp = sum(min(exp_counter[name], pred_counter[name]) for name in exp_counter)
    fp = sum(pred_counter.values()) - tp
    fn = sum(exp_counter.values()) - tp

    schema_checks = len(calls) + len(parse_errors)
    schema_valid = sum(1 for c in calls if not validate_tool_call(c))

    expect_ru = bool(eval_item.get("expect_ru", True))
    expect_en = bool(eval_item.get("expect_en", True))
    bilingual_ok = _check_bilingual_alignment(
        prose,
        expect_ru=expect_ru,
        expect_en=expect_en,
    )
    cefr = str(eval_item.get("cefr_level", "B1"))
    readability_ok = _check_cefr_readability(prose, cefr)

    return {
        "id": str(eval_item.get("id", "")),
        "track": str(eval_item.get("track", "")),
        "cefr_level": cefr,
        "format_valid": format_valid,
        "zero_jargon": zero_jargon,
        "jargon_hits": jargon_hits,
        "tp": tp,
        "fp": fp,
        "fn": fn,
        "schema_checks": schema_checks,
        "schema_valid": schema_valid,
        "bilingual_aligned": bilingual_ok,
        "cefr_readability_pass": readability_ok,
    }


def score_predictions(
    eval_items: list[dict[str, object]],
    predictions_by_id: dict[str, str],
) -> dict[str, object]:
    if not eval_items:
        raise ValueError("Evaluation dataset is empty.")
    details = [
        _score_single_example(item, predictions_by_id.get(str(item.get("id", "")), ""))
        for item in eval_items
    ]
    total = len(details)
    total_tp = sum(int(d["tp"]) for d in details)
    total_fp = sum(int(d["fp"]) for d in details)
    total_fn = sum(int(d["fn"]) for d in details)
    precision = total_tp / (total_tp + total_fp) if (total_tp + total_fp) > 0 else 1.0
    recall = total_tp / (total_tp + total_fn) if (total_tp + total_fn) > 0 else 1.0
    f1 = (
        2.0 * precision * recall / (precision + recall)
        if (precision + recall) > 0.0
        else 0.0
    )
    total_schema_checks = sum(int(d["schema_checks"]) for d in details)
    total_schema_valid = sum(int(d["schema_valid"]) for d in details)
    schema_rate = (
        total_schema_valid / total_schema_checks if total_schema_checks > 0 else 1.0
    )
    metrics = {
        "format_valid_rate": round(sum(bool(d["format_valid"]) for d in details) / total, 4),
        "zero_jargon_rate": round(sum(bool(d["zero_jargon"]) for d in details) / total, 4),
        "tool_call_precision": round(precision, 4),
        "tool_call_recall": round(recall, 4),
        "tool_call_f1": round(f1, 4),
        "tool_args_schema_valid_rate": round(schema_rate, 4),
        "bilingual_alignment_rate": round(
            sum(bool(d["bilingual_aligned"]) for d in details) / total, 4
        ),
        "cefr_readability_pass_rate": round(
            sum(bool(d["cefr_readability_pass"]) for d in details) / total, 4
        ),
    }
    return {
        "total_examples": total,
        "missing_predictions": sum(
            1 for item in eval_items if str(item.get("id", "")) not in predictions_by_id
        ),
        "metrics": metrics,
        "per_example": details,
    }


def _extract_prompt_messages(eval_item: dict[str, object]) -> list[dict[str, str]]:
    raw_messages = eval_item.get("messages")
    if not isinstance(raw_messages, list) or len(raw_messages) < 2:
        raise ValueError(f"Malformed eval messages for {eval_item.get('id')}")
    prompt_messages: list[dict[str, str]] = []
    for msg in raw_messages[:-1]:
        if isinstance(msg, dict):
            prompt_messages.append(
                {"role": str(msg.get("role", "")), "content": str(msg.get("content", ""))}
            )
    return prompt_messages


def _load_generation_model(model_name_or_path: str, *, load_in_4bit: bool):
    import torch
    from transformers import AutoConfig, AutoModelForCausalLM

    load_kwargs: dict[str, object] = {"device_map": "auto"}
    if load_in_4bit:
        from transformers import BitsAndBytesConfig

        compute_dtype = torch.bfloat16 if torch.cuda.is_bf16_supported() else torch.float16
        load_kwargs["quantization_config"] = BitsAndBytesConfig(
            load_in_4bit=True,
            bnb_4bit_quant_type="nf4",
            bnb_4bit_compute_dtype=compute_dtype,
        )
    else:
        load_kwargs["torch_dtype"] = (
            torch.bfloat16 if torch.cuda.is_bf16_supported() else torch.float16
        )

    cfg = AutoConfig.from_pretrained(model_name_or_path)
    if getattr(cfg, "model_type", "") == "gemma4":
        from transformers import Gemma4ForConditionalGeneration

        return Gemma4ForConditionalGeneration.from_pretrained(model_name_or_path, **load_kwargs)
    return AutoModelForCausalLM.from_pretrained(model_name_or_path, **load_kwargs)


def generate_predictions(
    *,
    eval_file: Path,
    model_name_or_path: str,
    output_predictions: Path,
    max_new_tokens: int = 256,
    load_in_4bit: bool = True,
    limit: int = 0,
    batch_size: int = 4,
) -> int:
    import torch
    from transformers import AutoTokenizer

    eval_items = _load_jsonl(eval_file)
    if limit > 0:
        eval_items = eval_items[:limit]

    tokenizer = AutoTokenizer.from_pretrained(model_name_or_path)
    text_tokenizer = getattr(tokenizer, "tokenizer", tokenizer)
    text_tokenizer.padding_side = "left"
    pad_id = text_tokenizer.pad_token_id if text_tokenizer.pad_token_id is not None else 0
    model = _load_generation_model(model_name_or_path, load_in_4bit=load_in_4bit)
    model.eval()
    eos_id = getattr(model.generation_config, "eos_token_id", None) or text_tokenizer.eos_token_id

    output_predictions.parent.mkdir(parents=True, exist_ok=True)
    rows: list[str] = []
    step = max(1, batch_size)
    for start in range(0, len(eval_items), step):
        batch = eval_items[start : start + step]
        prompts = [
            text_tokenizer.apply_chat_template(
                _extract_prompt_messages(item),
                tokenize=False,
                add_generation_prompt=True,
            )
            for item in batch
        ]
        inputs = text_tokenizer(
            prompts,
            return_tensors="pt",
            padding=True,
            truncation=True,
            max_length=1024,
        ).to(model.device)
        input_len = inputs["input_ids"].shape[1]
        with torch.no_grad():
            generated = model.generate(
                **inputs,
                max_new_tokens=max_new_tokens,
                do_sample=False,
                pad_token_id=pad_id,
                eos_token_id=eos_id,
            )
        for item, seq in zip(batch, generated, strict=True):
            decoded = text_tokenizer.decode(seq[input_len:], skip_special_tokens=True).strip()
            rows.append(
                json.dumps(
                    {"id": str(item.get("id", "")), "prediction": decoded},
                    ensure_ascii=False,
                )
            )
    output_predictions.write_text("\n".join(rows) + "\n", encoding="utf-8")
    print(f"Generated {len(rows)} predictions -> {output_predictions}")
    return 0


def compare_reports(
    baseline: dict[str, object],
    candidate: dict[str, object],
) -> tuple[dict[str, float], bool]:
    base_metrics = baseline.get("metrics")
    cand_metrics = candidate.get("metrics")
    if not isinstance(base_metrics, dict) or not isinstance(cand_metrics, dict):
        raise ValueError("Both reports must contain a metrics object.")
    deltas: dict[str, float] = {}
    for key in sorted(set(base_metrics.keys()) | set(cand_metrics.keys())):
        b_val = float(base_metrics.get(key, 0.0))
        c_val = float(cand_metrics.get(key, 0.0))
        deltas[key] = round(c_val - b_val, 4)
    jargon_ok = float(cand_metrics.get("zero_jargon_rate", 0.0)) >= 1.0
    f1_ok = deltas.get("tool_call_f1", 0.0) >= -0.05
    passed = jargon_ok and f1_ok
    return deltas, passed


def _run_score_cmd(args: argparse.Namespace) -> int:
    eval_items = _load_jsonl(args.eval_file)
    if args.limit > 0:
        eval_items = eval_items[: args.limit]
    pred_rows = _load_jsonl(args.predictions_file)
    preds_by_id = {
        str(row.get("id", "")): str(row.get("prediction", ""))
        for row in pred_rows
    }
    report = score_predictions(eval_items, preds_by_id)
    if args.output is not None:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(
            json.dumps(report, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
    metrics = report["metrics"]
    if isinstance(metrics, dict):
        for key, value in metrics.items():
            print(f"{key}: {value:.4f}")
    return 0


def _run_compare_cmd(args: argparse.Namespace) -> int:
    baseline = json.loads(args.baseline.read_text(encoding="utf-8"))
    candidate = json.loads(args.candidate.read_text(encoding="utf-8"))
    deltas, passed = compare_reports(baseline, candidate)
    base_m = baseline["metrics"]
    cand_m = candidate["metrics"]
    print(f"{'metric':<30} {'baseline':>10} {'candidate':>10} {'delta':>10}")
    for key, delta in deltas.items():
        print(
            f"{key:<30} {float(base_m.get(key, 0.0)):>10.4f} "
            f"{float(cand_m.get(key, 0.0)):>10.4f} {delta:>+10.4f}"
        )
    print(f"gate_status: {'PASS' if passed else 'FAIL'}")
    return 0 if passed else 1


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Evaluate Yazykoved XR Teacher outputs.")
    sub = parser.add_subparsers(dest="command", required=True)

    p_score = sub.add_parser("score")
    p_score.add_argument("--eval-file", type=Path, required=True)
    p_score.add_argument("--predictions-file", type=Path, required=True)
    p_score.add_argument("--output", type=Path, default=None)
    p_score.add_argument("--limit", type=int, default=0)

    p_gen = sub.add_parser("generate")
    p_gen.add_argument("--eval-file", type=Path, required=True)
    p_gen.add_argument("--model", type=str, required=True)
    p_gen.add_argument("--output-predictions", type=Path, required=True)
    p_gen.add_argument("--max-new-tokens", type=int, default=256)
    p_gen.add_argument("--load-in-4bit", action="store_true")
    p_gen.add_argument("--limit", type=int, default=0)
    p_gen.add_argument("--batch-size", type=int, default=4)

    p_cmp = sub.add_parser("compare")
    p_cmp.add_argument("--baseline", type=Path, required=True)
    p_cmp.add_argument("--candidate", type=Path, required=True)
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = _build_parser()
    args = parser.parse_args(argv)
    if args.command == "score":
        return _run_score_cmd(args)
    if args.command == "generate":
        return generate_predictions(
            eval_file=args.eval_file,
            model_name_or_path=args.model,
            output_predictions=args.output_predictions,
            max_new_tokens=args.max_new_tokens,
            load_in_4bit=args.load_in_4bit,
            limit=args.limit,
            batch_size=args.batch_size,
        )
    return _run_compare_cmd(args)


if __name__ == "__main__":
    raise SystemExit(main())
