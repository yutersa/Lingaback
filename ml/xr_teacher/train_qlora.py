import argparse
import json
import sys
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Final

if str(Path(__file__).resolve().parents[2]) not in sys.path:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from ml.xr_teacher.schemas import validate_example_record

DEFAULT_BASE_MODEL: Final[str] = "unsloth/gemma-4-E2B-it"
VALID_PROFILES: Final[tuple[str, ...]] = ("auto", "rtx3080", "colab_t4", "high_vram")
VALID_STRIP_MODES: Final[tuple[str, ...]] = ("none", "vision", "audio", "vision_audio")

_VISION_KEY_MARKERS: Final[tuple[str, ...]] = (
    "vision_tower",
    "vision_model",
    "multi_modal_projector",
    "embed_vision",
)
_AUDIO_KEY_MARKERS: Final[tuple[str, ...]] = (
    "audio_tower",
    "audio_model",
    "audio_projector",
    "embed_audio",
)


@dataclass(frozen=True, slots=True)
class TrainingProfile:
    name: str
    bf16: bool
    fp16: bool
    per_device_train_batch_size: int
    gradient_accumulation_steps: int
    max_seq_length: int
    lora_r: int
    lora_alpha: int
    lora_dropout: float
    optim: str
    learning_rate: float
    num_train_epochs: int
    warmup_ratio: float
    logging_steps: int
    save_strategy: str


_PROFILES: Final[dict[str, TrainingProfile]] = {
    "rtx3080": TrainingProfile(
        name="rtx3080",
        bf16=True,
        fp16=False,
        per_device_train_batch_size=1,
        gradient_accumulation_steps=8,
        max_seq_length=1536,
        lora_r=16,
        lora_alpha=32,
        lora_dropout=0.0,
        optim="adamw_8bit",
        learning_rate=2e-4,
        num_train_epochs=3,
        warmup_ratio=0.05,
        logging_steps=10,
        save_strategy="epoch",
    ),
    "colab_t4": TrainingProfile(
        name="colab_t4",
        bf16=False,
        fp16=True,
        per_device_train_batch_size=2,
        gradient_accumulation_steps=4,
        max_seq_length=1024,
        lora_r=16,
        lora_alpha=32,
        lora_dropout=0.0,
        optim="adamw_8bit",
        learning_rate=2e-4,
        num_train_epochs=3,
        warmup_ratio=0.05,
        logging_steps=10,
        save_strategy="epoch",
    ),
    "high_vram": TrainingProfile(
        name="high_vram",
        bf16=True,
        fp16=False,
        per_device_train_batch_size=4,
        gradient_accumulation_steps=4,
        max_seq_length=2048,
        lora_r=32,
        lora_alpha=64,
        lora_dropout=0.0,
        optim="adamw_8bit",
        learning_rate=2e-4,
        num_train_epochs=3,
        warmup_ratio=0.05,
        logging_steps=10,
        save_strategy="epoch",
    ),
}


def resolve_training_profile(
    profile_name: str,
    *,
    cuda_bf16: bool | None = None,
    vram_gb: float | None = None,
    epochs: int | None = None,
    lr: float | None = None,
) -> TrainingProfile:
    if profile_name not in VALID_PROFILES:
        raise ValueError(f"Unsupported profile: {profile_name}")
    if profile_name == "auto":
        if cuda_bf16 and (vram_gb or 0.0) >= 20.0:
            base = _PROFILES["high_vram"]
        elif cuda_bf16:
            base = _PROFILES["rtx3080"]
        else:
            base = _PROFILES["colab_t4"]
    else:
        base = _PROFILES[profile_name]
    return TrainingProfile(
        name=base.name,
        bf16=base.bf16,
        fp16=base.fp16,
        per_device_train_batch_size=base.per_device_train_batch_size,
        gradient_accumulation_steps=base.gradient_accumulation_steps,
        max_seq_length=base.max_seq_length,
        lora_r=base.lora_r,
        lora_alpha=base.lora_alpha,
        lora_dropout=base.lora_dropout,
        optim=base.optim,
        learning_rate=lr if lr is not None else base.learning_rate,
        num_train_epochs=epochs if epochs is not None else base.num_train_epochs,
        warmup_ratio=base.warmup_ratio,
        logging_steps=base.logging_steps,
        save_strategy=base.save_strategy,
    )


def strip_unused_modalities_from_state_dict_keys(
    keys: list[str],
    mode: str,
) -> tuple[list[str], list[str]]:
    if mode not in VALID_STRIP_MODES:
        raise ValueError(f"Unsupported strip mode: {mode}")
    if mode == "none":
        return list(keys), []
    markers: list[str] = []
    if mode in ("vision", "vision_audio"):
        markers.extend(_VISION_KEY_MARKERS)
    if mode in ("audio", "vision_audio"):
        markers.extend(_AUDIO_KEY_MARKERS)
    kept: list[str] = []
    dropped: list[str] = []
    for key in keys:
        lowered = key.lower()
        if any(marker in lowered for marker in markers):
            dropped.append(key)
        else:
            kept.append(key)
    return kept, dropped


def _load_and_validate_jsonl(path: Path) -> list[dict[str, object]]:
    if not path.exists():
        raise FileNotFoundError(f"Dataset file not found: {path}")
    records: list[dict[str, object]] = []
    for idx, raw_line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        line = raw_line.strip()
        if not line:
            continue
        parsed: object = json.loads(line)
        if not isinstance(parsed, dict):
            raise ValueError(f"{path}:{idx}: expected JSON object")
        record = {str(k): v for k, v in parsed.items()}
        errors = validate_example_record(record)
        if errors:
            raise ValueError(f"{path}:{idx}: validation errors {errors}")
        records.append(record)
    if not records:
        raise ValueError(f"Dataset file is empty: {path}")
    return records


def build_training_plan(
    *,
    base_model: str,
    train_file: Path,
    val_file: Path,
    output_dir: Path,
    profile: TrainingProfile,
    seed: int,
    merge_16bit: bool,
    strip_modalities: str,
) -> dict[str, object]:
    train_rows = _load_and_validate_jsonl(train_file)
    val_rows = _load_and_validate_jsonl(val_file)
    effective_batch = (
        profile.per_device_train_batch_size * profile.gradient_accumulation_steps
    )
    steps_per_epoch = max(1, (len(train_rows) + effective_batch - 1) // effective_batch)
    return {
        "base_model": base_model,
        "train_file": str(train_file),
        "val_file": str(val_file),
        "output_dir": str(output_dir),
        "train_examples": len(train_rows),
        "val_examples": len(val_rows),
        "effective_batch_size": effective_batch,
        "estimated_steps_per_epoch": steps_per_epoch,
        "estimated_total_steps": steps_per_epoch * profile.num_train_epochs,
        "seed": seed,
        "merge_16bit": merge_16bit,
        "strip_modalities": strip_modalities,
        "profile": asdict(profile),
    }


def _detect_cuda_capabilities() -> tuple[bool, float]:
    try:
        import torch
    except ImportError:
        return False, 0.0
    if not torch.cuda.is_available():
        return False, 0.0
    props = torch.cuda.get_device_properties(0)
    return bool(torch.cuda.is_bf16_supported()), float(props.total_memory) / (1024.0**3)


def _update_stripped_metadata(
    merged_dir: Path,
    weight_map: dict[str, str],
    mode: str,
) -> None:
    index_path = merged_dir / "model.safetensors.index.json"
    if index_path.exists():
        idx_data = json.loads(index_path.read_text(encoding="utf-8"))
        if isinstance(idx_data, dict):
            idx_data["weight_map"] = weight_map
            index_path.write_text(
                json.dumps(idx_data, ensure_ascii=False, indent=2) + "\n",
                encoding="utf-8",
            )
    cfg_path = merged_dir / "config.json"
    if not cfg_path.exists():
        return
    cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
    if not isinstance(cfg, dict):
        return
    if mode in ("vision", "vision_audio"):
        cfg.pop("vision_config", None)
    if mode in ("audio", "vision_audio"):
        cfg.pop("audio_config", None)
    cfg_path.write_text(
        json.dumps(cfg, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def _apply_modality_strip_to_merged_dir(merged_dir: Path, mode: str) -> dict[str, object]:
    if mode == "none":
        return {"stripped_mode": "none", "dropped_tensors": 0}
    from safetensors.torch import load_file, save_file

    dropped_total = 0
    kept_total = 0
    weight_map: dict[str, str] = {}
    for st_file in sorted(merged_dir.glob("*.safetensors")):
        tensors = load_file(str(st_file))
        kept_keys, dropped_keys = strip_unused_modalities_from_state_dict_keys(
            list(tensors.keys()),
            mode,
        )
        dropped_total += len(dropped_keys)
        kept_total += len(kept_keys)
        if dropped_keys:
            save_file({k: tensors[k] for k in kept_keys}, str(st_file))
        for key in kept_keys:
            weight_map[key] = st_file.name

    _update_stripped_metadata(merged_dir, weight_map, mode)
    print(
        f"WARNING: stripped modalities={mode} (dropped={dropped_total}, kept={kept_total}). "
        "XR camera/audio features for stripped towers will be disabled."
    )
    return {"stripped_mode": mode, "dropped_tensors": dropped_total, "kept_tensors": kept_total}


def _build_sft_kwargs(
    *,
    profile: TrainingProfile,
    base_model: str,
    output_dir: Path,
    seed: int,
    total_steps: int,
) -> dict[str, object]:
    import inspect
    from trl import SFTConfig

    sig = inspect.signature(SFTConfig.__init__).parameters
    is_gemma4 = "gemma-4" in base_model.lower() or "gemma4" in base_model.lower()
    use_fp16 = False if (profile.fp16 and is_gemma4) else profile.fp16
    use_bf16 = False if (profile.fp16 and is_gemma4) else profile.bf16
    kwargs: dict[str, object] = {
        "output_dir": str(output_dir / "checkpoints"),
        "per_device_train_batch_size": profile.per_device_train_batch_size,
        "per_device_eval_batch_size": profile.per_device_train_batch_size,
        "gradient_accumulation_steps": profile.gradient_accumulation_steps,
        "num_train_epochs": profile.num_train_epochs,
        "learning_rate": profile.learning_rate,
        "bf16": use_bf16,
        "fp16": use_fp16,
        "optim": profile.optim,
        "logging_steps": profile.logging_steps,
        "eval_strategy": "epoch",
        "save_strategy": profile.save_strategy,
        "prediction_loss_only": True,
        "seed": seed,
        "dataset_text_field": "text",
        "max_length": profile.max_seq_length,
        "report_to": "none",
    }
    if "warmup_ratio" in sig:
        kwargs["warmup_ratio"] = profile.warmup_ratio
    elif "warmup_steps" in sig:
        kwargs["warmup_steps"] = max(1, int(total_steps * profile.warmup_ratio))
    return kwargs


def _run_gpu_training(
    *,
    plan: dict[str, object],
    profile: TrainingProfile,
    base_model: str,
    train_file: Path,
    val_file: Path,
    output_dir: Path,
    seed: int,
    merge_16bit: bool,
    strip_modalities: str,
) -> int:
    from unsloth import FastVisionModel
    from datasets import Dataset
    from trl import SFTConfig, SFTTrainer

    train_rows = _load_and_validate_jsonl(train_file)
    val_rows = _load_and_validate_jsonl(val_file)

    model, tokenizer = FastVisionModel.from_pretrained(
        model_name=base_model,
        max_seq_length=profile.max_seq_length,
        load_in_4bit=True,
        use_gradient_checkpointing="unsloth",
    )
    text_tokenizer = getattr(tokenizer, "tokenizer", tokenizer)
    text_tokenizer.padding_side = "right"
    model = FastVisionModel.get_peft_model(
        model,
        finetune_vision_layers=False,
        finetune_language_layers=True,
        finetune_attention_modules=True,
        finetune_mlp_modules=True,
        r=profile.lora_r,
        lora_alpha=profile.lora_alpha,
        lora_dropout=profile.lora_dropout,
        bias="none",
        random_state=seed,
    )

    def _format_row(row: dict[str, object]) -> dict[str, str]:
        rendered = text_tokenizer.apply_chat_template(
            row["messages"],
            tokenize=False,
            add_generation_prompt=False,
        )
        return {"text": rendered}

    train_ds = Dataset.from_list([_format_row(r) for r in train_rows])
    val_ds = Dataset.from_list([_format_row(r) for r in val_rows])

    adapter_dir = output_dir / "lora_adapter"
    output_dir.mkdir(parents=True, exist_ok=True)
    (output_dir / "training_plan.json").write_text(
        json.dumps(plan, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    total_steps = int(plan.get("estimated_total_steps", 1))
    sft_args = SFTConfig(
        **_build_sft_kwargs(
            profile=profile,
            base_model=base_model,
            output_dir=output_dir,
            seed=seed,
            total_steps=total_steps,
        )
    )
    trainer = SFTTrainer(
        model=model,
        processing_class=text_tokenizer,
        train_dataset=train_ds,
        eval_dataset=val_ds,
        args=sft_args,
    )
    trainer.train()

    adapter_dir.mkdir(parents=True, exist_ok=True)
    model.save_pretrained(str(adapter_dir))
    text_tokenizer.save_pretrained(str(adapter_dir))
    print(f"Saved LoRA adapter -> {adapter_dir}")

    if merge_16bit:
        merged_dir = output_dir / "merged_hf"
        merged_dir.mkdir(parents=True, exist_ok=True)
        model.save_pretrained_merged(
            str(merged_dir),
            tokenizer,
            save_method="merged_16bit",
        )
        print(f"Saved merged 16-bit checkpoint -> {merged_dir}")
        if strip_modalities != "none":
            _apply_modality_strip_to_merged_dir(merged_dir, strip_modalities)
    return 0


def _parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    default_root = Path(__file__).resolve().parents[2]
    data_dir = default_root / "ml" / "xr_teacher" / "data"
    parser = argparse.ArgumentParser(description="Train Gemma 4 E2B QLoRA for XR Teacher.")
    parser.add_argument("--base-model", type=str, default=DEFAULT_BASE_MODEL)
    parser.add_argument("--train-file", type=Path, default=data_dir / "train.jsonl")
    parser.add_argument("--val-file", type=Path, default=data_dir / "val.jsonl")
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=default_root / "ml" / "xr_teacher" / "outputs" / "gemma4_e2b_xr_teacher",
    )
    parser.add_argument("--profile", choices=VALID_PROFILES, default="auto")
    parser.add_argument("--epochs", type=int, default=None)
    parser.add_argument("--lr", type=float, default=None)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--merge-16bit", action="store_true")
    parser.add_argument("--strip-modalities", choices=VALID_STRIP_MODES, default="none")
    parser.add_argument("--dry-run", action="store_true")
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    cuda_bf16, vram_gb = (False, 0.0) if args.dry_run else _detect_cuda_capabilities()
    profile = resolve_training_profile(
        args.profile,
        cuda_bf16=cuda_bf16,
        vram_gb=vram_gb,
        epochs=args.epochs,
        lr=args.lr,
    )
    plan = build_training_plan(
        base_model=args.base_model,
        train_file=args.train_file.resolve(),
        val_file=args.val_file.resolve(),
        output_dir=args.output_dir.resolve(),
        profile=profile,
        seed=args.seed,
        merge_16bit=args.merge_16bit,
        strip_modalities=args.strip_modalities,
    )
    if args.dry_run:
        print(json.dumps(plan, ensure_ascii=False, indent=2))
        return 0
    return _run_gpu_training(
        plan=plan,
        profile=profile,
        base_model=args.base_model,
        train_file=args.train_file.resolve(),
        val_file=args.val_file.resolve(),
        output_dir=args.output_dir.resolve(),
        seed=args.seed,
        merge_16bit=args.merge_16bit,
        strip_modalities=args.strip_modalities,
    )


if __name__ == "__main__":
    raise SystemExit(main())
