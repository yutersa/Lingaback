#!/usr/bin/env bash
set -euo pipefail

MERGED_MODEL_DIR="${1:-ml/xr_teacher/outputs/gemma4_e2b_xr_teacher/merged_hf}"
OUTPUT_DIR="${2:-ml/xr_teacher/artifacts/litert_e2b}"
VERSION="${VERSION:-0.1.0}"
MODALITIES="${MODALITIES:-text,vision,audio}"
BASE_URL="${BASE_URL:-}"
MODE="litert"
GGUF_QUANT="${GGUF_QUANT:-Q4_K_M}"
LLAMA_CPP_DIR="${LLAMA_CPP_DIR:-}"

shift $(( $# >= 2 ? 2 : $# ))
while [[ $# -gt 0 ]]; do
  case "$1" in
    --gguf)
      MODE="gguf"
      shift
      ;;
    --modalities)
      MODALITIES="$2"
      shift 2
      ;;
    --version)
      VERSION="$2"
      shift 2
      ;;
    --base-url)
      BASE_URL="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

if [[ ! -d "${MERGED_MODEL_DIR}" ]]; then
  echo "Merged model directory not found: ${MERGED_MODEL_DIR}" >&2
  exit 1
fi

if command -v free >/dev/null 2>&1; then
  TOTAL_RAM_GB="$(free -g | awk '/^Mem:/{print $2}')"
  if [[ -n "${TOTAL_RAM_GB}" && "${TOTAL_RAM_GB}" -lt 16 ]]; then
    echo "WARNING: System RAM is ${TOTAL_RAM_GB} GB (< 16 GB). Export may OOM; prefer 32 GB RAM WSL2 PC." >&2
  fi
fi

mkdir -p "${OUTPUT_DIR}"

if [[ "${MODE}" == "litert" ]]; then
  if ! command -v litert-torch >/dev/null 2>&1; then
    echo "litert-torch not found. Install via: uv tool install litert-torch-nightly" >&2
    exit 1
  fi
  litert-torch export_hf \
    --model="${MERGED_MODEL_DIR}" \
    --output_dir="${OUTPUT_DIR}" \
    --externalize_embedder \
    --bundle_litert_lm \
    --jinja_chat_template_override="litert-community/gemma-4-E2B-it-litert-lm"
  QUANT_LABEL="litert-mixed-2-4-8bit"
else
  if [[ -z "${LLAMA_CPP_DIR}" || ! -f "${LLAMA_CPP_DIR}/convert_hf_to_gguf.py" ]]; then
    echo "Set LLAMA_CPP_DIR pointing to a built llama.cpp checkout." >&2
    exit 1
  fi
  FP16_GGUF="${OUTPUT_DIR}/gemma4-e2b-xr-teacher-f16.gguf"
  QUANT_GGUF="${OUTPUT_DIR}/gemma4-e2b-xr-teacher-${GGUF_QUANT}.gguf"
  python3 "${LLAMA_CPP_DIR}/convert_hf_to_gguf.py" \
    "${MERGED_MODEL_DIR}" \
    --outfile "${FP16_GGUF}" \
    --outtype f16
  "${LLAMA_CPP_DIR}/build/bin/llama-quantize" \
    "${FP16_GGUF}" \
    "${QUANT_GGUF}" \
    "${GGUF_QUANT}"
  rm -f "${FP16_GGUF}"
  QUANT_LABEL="gguf-${GGUF_QUANT}"
fi

MANIFEST_ARGS=(
  --artifact-dir "${OUTPUT_DIR}"
  --model-id "yazykoved-gemma4-e2b-xr-teacher"
  --version "${VERSION}"
  --quantization "${QUANT_LABEL}"
  --modalities "${MODALITIES}"
)
if [[ -n "${BASE_URL}" ]]; then
  MANIFEST_ARGS+=(--base-url "${BASE_URL}")
fi

python3 ml/xr_teacher/build_manifest.py "${MANIFEST_ARGS[@]}"
echo "Export complete: ${OUTPUT_DIR}"
