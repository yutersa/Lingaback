import argparse
import hashlib
import json
from pathlib import Path
from typing import Final

_ARTIFACT_EXTENSIONS: Final[frozenset[str]] = frozenset(
    {".litertlm", ".gguf", ".task", ".tflite", ".model", ".spm", ".json"}
)
_CHUNK_BYTES: Final[int] = 1024 * 1024


def compute_file_sha256(path: Path) -> tuple[str, int]:
    digest = hashlib.sha256()
    total_bytes = 0
    with path.open("rb") as handle:
        while True:
            chunk = handle.read(_CHUNK_BYTES)
            if not chunk:
                break
            digest.update(chunk)
            total_bytes += len(chunk)
    return digest.hexdigest(), total_bytes


def build_manifest(
    *,
    artifact_dir: Path,
    model_id: str,
    version: str,
    quantization: str,
    modalities: list[str],
    base_url: str = "",
    output_path: Path | None = None,
) -> dict[str, object]:
    if not artifact_dir.is_dir():
        raise FileNotFoundError(f"Artifact directory not found: {artifact_dir}")
    resolved_output = (
        output_path.resolve()
        if output_path is not None
        else (artifact_dir / "model_manifest.json").resolve()
    )
    cleaned_base = base_url.rstrip("/")
    files_list: list[dict[str, object]] = []
    total_bytes = 0

    for item in sorted(artifact_dir.rglob("*")):
        if not item.is_file():
            continue
        if item.resolve() == resolved_output:
            continue
        if item.suffix.lower() not in _ARTIFACT_EXTENSIONS:
            continue
        rel_name = item.relative_to(artifact_dir).as_posix()
        sha256_hex, size_bytes = compute_file_sha256(item)
        total_bytes += size_bytes
        entry: dict[str, object] = {
            "filename": rel_name,
            "size_bytes": size_bytes,
            "sha256": sha256_hex,
        }
        if cleaned_base:
            entry["download_url"] = f"{cleaned_base}/{rel_name}"
        files_list.append(entry)

    if not files_list:
        raise ValueError(f"No model artifact files found in {artifact_dir}")

    manifest: dict[str, object] = {
        "schema_version": 1,
        "model_id": model_id,
        "version": version,
        "quantization": quantization,
        "modalities": modalities,
        "total_bytes": total_bytes,
        "files": files_list,
    }
    resolved_output.parent.mkdir(parents=True, exist_ok=True)
    resolved_output.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    return manifest


def _parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build SHA-256 manifest for XR Teacher artifacts.")
    parser.add_argument("--artifact-dir", type=Path, required=True)
    parser.add_argument("--model-id", type=str, default="yazykoved-gemma4-e2b-xr-teacher")
    parser.add_argument("--version", type=str, default="0.1.0")
    parser.add_argument("--quantization", type=str, default="litert-mixed-2-4-8bit")
    parser.add_argument("--modalities", type=str, default="text,vision,audio")
    parser.add_argument("--base-url", type=str, default="")
    parser.add_argument("--output", type=Path, default=None)
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    modalities = [m.strip() for m in args.modalities.split(",") if m.strip()]
    manifest = build_manifest(
        artifact_dir=args.artifact_dir.resolve(),
        model_id=args.model_id,
        version=args.version,
        quantization=args.quantization,
        modalities=modalities,
        base_url=args.base_url,
        output_path=args.output,
    )
    print(
        f"Manifest written: {manifest['model_id']} v{manifest['version']} "
        f"({len(manifest['files'])} files, {manifest['total_bytes']} bytes)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
