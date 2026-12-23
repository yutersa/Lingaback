import argparse
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Literal

Scope = Literal["all", "core", "mobile"]


def _resolve_tool(name: str) -> str:
    found = shutil.which(name)
    if found is None:
        raise FileNotFoundError(f"Required executable not found on PATH: {name}")
    return found


def _run_step(cmd: list[str], cwd: Path) -> None:
    print(f"==> [{cwd.name}] {' '.join(cmd)}", flush=True)
    result = subprocess.run(cmd, cwd=cwd, check=False)  # noqa: S603
    if result.returncode != 0:
        raise SystemExit(result.returncode)


def _iter_hand_authored_mobile_dart(mobile_dir: Path) -> list[str]:
    files: list[str] = []
    for base in (mobile_dir / "lib", mobile_dir / "test"):
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*.dart")):
            if path.name.endswith((".g.dart", ".drift.dart")):
                continue
            if "/l10n/generated/" in path.as_posix():
                continue
            files.append(str(path))
    return files


def run_core_suite(root: Path, dart: str, *, major_versions: bool) -> None:
    core_dir = root / "packages" / "lingua_math_core"
    upgrade_cmd = [dart, "pub", "upgrade"]
    if major_versions:
        upgrade_cmd.append("--major-versions")
    _run_step([dart, "pub", "get"], core_dir)
    _run_step(upgrade_cmd, core_dir)
    _run_step([dart, "analyze", "--fatal-infos", "--fatal-warnings"], core_dir)
    _run_step([dart, "test"], core_dir)


def run_mobile_suite(root: Path, flutter: str, dart: str, *, major_versions: bool) -> None:
    mobile_dir = root / "mobile"
    upgrade_cmd = [flutter, "pub", "upgrade"]
    if major_versions:
        upgrade_cmd.append("--major-versions")
    _run_step([flutter, "pub", "get"], mobile_dir)
    _run_step(upgrade_cmd, mobile_dir)
    _run_step([sys.executable, str(root / "scripts" / "verify_mobile_gates.py")], root)
    _run_step([dart, "analyze", "--fatal-infos", "--fatal-warnings"], mobile_dir)
    hand_authored = _iter_hand_authored_mobile_dart(mobile_dir)
    for idx in range(0, len(hand_authored), 80):
        chunk = hand_authored[idx : idx + 80]
        _run_step([dart, "format", "--output=none", "--set-exit-if-changed", *chunk], root)
    _run_step([flutter, "test"], mobile_dir)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Update Dart/Flutter packages to latest versions and run tests."
    )
    parser.add_argument(
        "--scope",
        choices=("all", "core", "mobile"),
        default="all",
        help="Target package scope to update and test.",
    )
    parser.add_argument(
        "--major",
        action="store_true",
        help="Also pass --major-versions to pub upgrade.",
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="Repository root directory.",
    )
    args = parser.parse_args()
    root = Path(args.root).resolve()
    scope: Scope = args.scope
    major = bool(args.major)

    dart = _resolve_tool("dart")
    if scope in ("all", "core"):
        run_core_suite(root, dart, major_versions=major)
    if scope in ("all", "mobile"):
        flutter = _resolve_tool("flutter")
        run_mobile_suite(root, flutter, dart, major_versions=major)
    return 0


if __name__ == "__main__":
    sys.exit(main())
