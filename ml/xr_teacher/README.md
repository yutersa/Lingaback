# Yazykoved XR Teacher — Gemma 4 E2B Pipeline

Пайплайн подготовки датасетов, QLoRA-дообучения, автоматической оценки и экспорта **Gemma 4 E2B** (`unsloth/gemma-4-E2B-it`) в мобильный формат **LiteRT-LM (`.litertlm`)** или **GGUF (`Q4_K_M`)** для будущего XR/AI-учителя Yazykoved.

## Структура `ml/xr_teacher/`

- `schemas.py` — системный промпт XR Teacher, JSON-схемы инструментов (`save_vocab_word`, `log_grammar_hint`, `suggest_speaking_retry`), фильтр запрещённого алгоритмического жаргона и валидатор датасета.
- `xr_scenarios.py` — 24 XR-сценария (12 локаций × A1–C2) и 10 грамматических тренажёров под узлы `knowledge_nodes`.
- `build_datasets.py` — детерминированный генератор (`seed=42`) из реальных ассетов репозитория (`content/micro/**`, `content/reading/**`, `mobile/assets/dictionary/en_ru_compact.tsv.gz`) со стратифицированным разбиением по `source_group_id` без утечек между `train` / `val` / `eval`.
- `data/{train,val,eval}.jsonl` и `data/dataset_stats.json` — готовые датасеты (`2 044` примеров: `1 644` train, `200` val, `200` eval).
- `eval_xr_teacher.py` — генерация ответов, расчёт метрик (формат, ноль жаргона, precision/recall/F1 и схема tool-calls, двуязычие EN+RU, CEFR-читаемость) и сравнение baseline vs fine-tuned.
- `train_qlora.py` — адаптивное QLoRA-обучение (Unsloth `FastVisionModel` + TRL `SFTTrainer`) с профилями `rtx3080`, `colab_t4`, `high_vram`, `auto`, мержем в `merged_16bit` и опциональным `--strip-modalities`.
- `export_litert.sh` — экспорт `merged_hf` в `.litertlm` через `litert-torch export_hf --externalize_embedder --bundle_litert_lm --jinja_chat_template_override="litert-community/gemma-4-E2B-it-litert-lm"` (обход падения `minja` на `.get()`) или в GGUF `Q4_K_M`, плюс генерация `model_manifest.json`.
- `build_manifest.py` — потоковый расчёт SHA-256 и размеров артефактов в `model_manifest.json` для безопасной загрузки по Wi-Fi.
- `xr_teacher_colab.ipynb` — готовый блокнот для Google Colab (T4 GPU).

---

## Вариант A (рекомендуется): ПК с RTX 3080 + Ryzen 7 7800X3D + 32 ГБ RAM (WSL2 Ubuntu)

На RTX 3080 работает нативный `bf16`, а 32 ГБ ОЗУ хватает для полного экспорта в `.litertlm` без OOM.

```bash
uv venv .venv-ml --python 3.11
source .venv-ml/bin/activate
uv pip install unsloth trl datasets accelerate bitsandbytes safetensors

python ml/xr_teacher/build_datasets.py
python ml/xr_teacher/train_qlora.py --dry-run --profile rtx3080

python ml/xr_teacher/eval_xr_teacher.py generate \
  --eval-file ml/xr_teacher/data/eval.jsonl \
  --model unsloth/gemma-4-E2B-it \
  --output-predictions ml/xr_teacher/outputs/baseline_preds.jsonl \
  --load-in-4bit

python ml/xr_teacher/eval_xr_teacher.py score \
  --eval-file ml/xr_teacher/data/eval.jsonl \
  --predictions-file ml/xr_teacher/outputs/baseline_preds.jsonl \
  --output ml/xr_teacher/outputs/baseline_report.json

python ml/xr_teacher/train_qlora.py \
  --profile rtx3080 \
  --base-model unsloth/gemma-4-E2B-it \
  --output-dir ml/xr_teacher/outputs/gemma4_e2b_xr_teacher \
  --merge-16bit

python ml/xr_teacher/eval_xr_teacher.py generate \
  --eval-file ml/xr_teacher/data/eval.jsonl \
  --model ml/xr_teacher/outputs/gemma4_e2b_xr_teacher/merged_hf \
  --output-predictions ml/xr_teacher/outputs/candidate_preds.jsonl \
  --load-in-4bit

python ml/xr_teacher/eval_xr_teacher.py score \
  --eval-file ml/xr_teacher/data/eval.jsonl \
  --predictions-file ml/xr_teacher/outputs/candidate_preds.jsonl \
  --output ml/xr_teacher/outputs/candidate_report.json

python ml/xr_teacher/eval_xr_teacher.py compare \
  --baseline ml/xr_teacher/outputs/baseline_report.json \
  --candidate ml/xr_teacher/outputs/candidate_report.json
```

### Экспорт в мобильный `.litertlm` (WSL2 / Linux, 32 ГБ RAM)

```bash
uv tool install litert-torch-nightly
bash ml/xr_teacher/export_litert.sh \
  ml/xr_teacher/outputs/gemma4_e2b_xr_teacher/merged_hf \
  ml/xr_teacher/artifacts/litert_e2b \
  --version 0.1.0 \
  --modalities text,vision,audio
```

Альтернатива для `llama.cpp` (GGUF `Q4_K_M`):

```bash
LLAMA_CPP_DIR=~/llama.cpp bash ml/xr_teacher/export_litert.sh \
  ml/xr_teacher/outputs/gemma4_e2b_xr_teacher/merged_hf \
  ml/xr_teacher/artifacts/gguf_e2b \
  --gguf
```

---

## Вариант B: Google Colab Free (T4 15 ГБ VRAM)

1. Открой [xr_teacher_colab.ipynb](xr_teacher_colab.ipynb) в Google Colab.
2. Выбери **Среда выполнения -> Сменить среду выполнения -> Графический процессор T4**.
3. Выполни ячейки по порядку: замер baseline → обучение (`--profile colab_t4`, `fp16`, `max_seq_length=1024`) → сравнение метрик → сохранение `lora_adapter` и отчётов на Google Drive.
4. Финальный экспорт `litert-torch export_hf` запускай на ПК с 32 ГБ ОЗУ (на бесплатном Colab 12.7 ГБ системной RAM экспорт может завершиться OOM).

---

## Обрезка неиспользуемых модальностей (`--strip-modalities`)

- По умолчанию (`--strip-modalities none`) сохраняются **Vision и Audio энкодеры** — в `LiteRT-LM` они загружаются по требованию (*on-demand*) и нужны для XR-режима (камера + прямая речь).
- Для облегчённой текстовой сборки можно явно передать `--strip-modalities vision_audio` (или `vision` / `audio`) вместе с `--merge-16bit` — это удалит тензоры соответствующих башен из `merged_hf` и очистит `config.json`.
