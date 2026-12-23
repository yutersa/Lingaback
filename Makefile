.PHONY: help verify verify-contracts verify-backend-static verify-backend-tests verify-core-tests verify-mobile-gates verify-mobile-codegen verify-mobile-static verify-mobile-tests update-deps test-all db-up db-down migrate dev-backend

help:
	@echo "Yazykoved Contract-First Monorepo Automation"
	@echo "============================================="
	@echo "  make verify                - Run contract, backend static, and mobile gate checks"
	@echo "  make verify-contracts      - Validate PG, SQLite/Drift, OpenAPI, and Error Catalog parity"
	@echo "  make verify-backend-static - Run Ruff, Basedpyright, and Semgrep on backend and scripts"
	@echo "  make verify-backend-tests  - Run backend pytest suite"
	@echo "  make update-deps           - Run pub get and pub upgrade on core and mobile packages"
	@echo "  make verify-core-tests     - Update deps, analyze, and test packages/lingua_math_core"
	@echo "  make verify-mobile-gates   - Run Flutter architecture, tooling, and hygiene gates"
	@echo "  make verify-mobile-codegen - Update deps and generate Flutter l10n and Drift bindings"
	@echo "  make verify-mobile-static  - Update deps, analyze, and check formatting (excluding generated)"
	@echo "  make verify-mobile-tests   - Update deps and run Flutter unit, PBT, and widget tests"
	@echo "  make test-all              - Update deps and run all Dart/Flutter verification and tests"
	@echo "  make db-up                 - Start PostgreSQL 19 container in background"
	@echo "  make db-down               - Stop local Docker containers"
	@echo "  make migrate               - Apply Alembic database migrations"
	@echo "  make dev-backend           - Run FastAPI backend locally with hot reload"

verify: verify-contracts verify-backend-static verify-mobile-gates

update-deps:
	cd packages/lingua_math_core && dart pub get && dart pub upgrade
	cd mobile && flutter pub get && flutter pub upgrade

verify-contracts:
	uv run --with pyyaml python scripts/verify_contracts.py

verify-backend-static:
	uv run --locked --directory backend ruff check app tests ../scripts
	uv run --locked --directory backend ruff format --check app tests ../scripts
	uv run --locked --directory backend basedpyright --level error
	uv run --locked --directory backend basedpyright --level error ../scripts
	uvx --python 3.14 semgrep --metrics=off --disable-version-check --config backend/.semgrep.yml --error backend/app

verify-backend-tests:
	uv run --locked --directory backend pytest -v

verify-core-tests:
	cd packages/lingua_math_core && dart pub get && dart pub upgrade && dart analyze --fatal-infos --fatal-warnings && dart test

verify-mobile-gates:
	uv run --with pyyaml python scripts/verify_mobile_gates.py

verify-mobile-codegen:
	cd mobile && flutter pub get && flutter pub upgrade && flutter gen-l10n && dart run build_runner build --delete-conflicting-outputs

verify-mobile-static:
	cd mobile && flutter pub get && flutter pub upgrade && dart analyze --fatal-infos --fatal-warnings
	uv run python -c "import pathlib, shutil, subprocess, sys; dart = shutil.which('dart') or 'dart'; files = sorted(str(p) for base in (pathlib.Path('mobile/lib'), pathlib.Path('mobile/test')) if base.exists() for p in base.rglob('*.dart') if not p.name.endswith(('.g.dart', '.drift.dart')) and '/l10n/generated/' not in p.as_posix()); codes = [subprocess.run([dart, 'format', '--output=none', '--set-exit-if-changed', *files[i:i+80]], check=False).returncode for i in range(0, len(files), 80)]; sys.exit(max(codes, default=0))"

verify-mobile-tests:
	cd mobile && flutter pub get && flutter pub upgrade && flutter test

test-all:
	uv run --with pyyaml python scripts/run_tests.py

db-up:
	docker compose up -d db

db-down:
	docker compose down

migrate:
	uv run --locked --directory backend alembic upgrade head

dev-backend:
	uv run --locked --directory backend uvicorn app.main:app --reload --port 8000
