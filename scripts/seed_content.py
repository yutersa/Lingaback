import argparse
import asyncio
import os
import sys
from pathlib import Path

import asyncpg

ROOT = Path(__file__).resolve().parent.parent
BACKEND_DIR = ROOT / "backend"


async def _run(database_url: str, content_dir: Path) -> int:
    from app.infrastructure.db.seed_content import seed_content_from_directory

    conn = await asyncpg.connect(database_url)
    try:
        async with conn.transaction():
            summary = await seed_content_from_directory(conn, content_dir)
    finally:
        await conn.close()
    print(
        f"SEEDED: micro={summary.micro_exercises}, presets={summary.presets}, "
        f"passages={summary.reading_passages}, groups={summary.reading_groups}, "
        f"questions={summary.reading_questions}"
    )
    return 0


def main() -> int:
    if str(BACKEND_DIR) not in sys.path:
        sys.path.insert(0, str(BACKEND_DIR))
    from app.infrastructure.db.seed_content import resolve_content_dir

    parser = argparse.ArgumentParser(description="Seed Yazykoved PostgreSQL database from content/")
    parser.add_argument(
        "--database-url",
        default=os.environ.get(
            "DATABASE_URL",
            "postgresql://yazykoved:yazykoved_dev_password@127.0.0.1:5432/yazykoved",
        ),
    )
    parser.add_argument("--content-dir", type=Path, default=None)
    args = parser.parse_args()
    content_dir = resolve_content_dir(args.content_dir)
    return asyncio.run(_run(str(args.database_url), content_dir))


if __name__ == "__main__":
    sys.exit(main())
