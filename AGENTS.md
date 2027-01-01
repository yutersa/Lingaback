# AGENTS.md — Yazykoved (`Lingaback`) Monorepo Guide

## 1. Repository Map (What to Read vs Skip)
- **Read first (compact sources of truth):**
  - `mobile/docs/CONTEXT_HANDOFF.md` — **read this first for any `mobile/` task**: single compact entry point with completed phases, frozen `core/**` APIs, Clean Architecture gate rules, and Windows verification commands.
  - `BACKEND_AGENT_SPEC.md` — full backend API, auth, idempotency, error actions, and seeded curriculum.
  - `specs/01-product-and-ux-spec.md` — UI screens, Russian copy rules (zero algorithmic jargon), Functional Flat tokens.
  - `specs/02-mobile-flutter-architecture.md` — Flutter Clean Architecture, Drift, Dio, ML Kit GenAI Speech/TTS + fallback.
  - `specs/03-offline-sync-and-core-reuse.md` — Drift WAL, Outbox FSM, CRDT sync, `packages/lingua_math_core` boundary.
  - `specs/04-mobile-implementation-roadmap.md` — phased mobile build sequence.
  - `mobile/AGENTS.md` — Flutter code idioms, hard bans, and directory tree.
- **Skip / do NOT bulk-read to save context:**
  - Do **not** bulk-read `scripts/verify_mobile_gates.py`, `contracts/error_catalog.json`, `contracts/client_sqlite_schema.sql`, or specs/features for already-completed phases when `mobile/docs/CONTEXT_HANDOFF.md` already summarizes them; read only the specific sections/endpoints needed for the current phase.
  - Do **not** read `contracts/openapi.yaml` end-to-end (grep a single `operationId` only when verifying an edge case).
  - Do **not** read `backend/app/**` when working on `mobile/`.
  - **NEVER** read, open, search, or edit `*.g.dart`, `*.drift.dart`, or `mobile/lib/l10n/generated/**` files.
  - **All UI strings live in ARB (`mobile/lib/l10n/app_ru.arb`, `app_en.arb`)** via Flutter `gen-l10n` (`context.l10n.<key>`); never hardcode user-visible strings in widgets.

## 2. Pragmatic Engineering Workflow
- **Core-first ordering:** Build and stabilize `mobile/lib/core/**` (DB, theme, error presenter, Dio interceptors, speech adapters, wire mappers, router) before implementing feature screens.
- **No dogmatic TDD:** Write clean working code first, then add focused tests covering real invariants (in-memory Drift SQLite with `PRAGMA foreign_keys = ON`, BLoC state transitions with fake repositories, `glados` PBT for codecs/mappers/CRDT). Do not write trivial unit tests with mocks or re-run the full suite after every tiny edit.
- **Batch verification at phase end:** Run targeted checks during development and run the full phase gate once before wrapping up:
  - Contracts & mobile gates: `make verify-contracts`, `make verify-mobile-gates`
  - Drift codegen (only after editing `schema.drift` / `app_database.dart`): `make verify-mobile-codegen`
  - Static & tests (at phase/task completion): `make verify-mobile-static`, `make verify-mobile-tests`, `make verify-core-tests`
- **No comments/docstrings** in authored Python, SQL, `.drift`, or Dart code.
- **Autonomous repo:** Keep all imports inside `Lingaback/` (`lingua_math_core` lives at `packages/lingua_math_core`). Never edit external directories.
- **Wireless Android install (no manual IP/port):** run `powershell -ExecutionPolicy Bypass -File scripts/adb_phone.ps1 -Install -Launch` (auto-discovers paired Vivo `V2405A` via ADB mDNS `_adb-tls-connect._tcp` in ~1–2s, syncs `YAZYKOVED_ADB_TARGET` User env var, installs the release APK, and launches the app).
