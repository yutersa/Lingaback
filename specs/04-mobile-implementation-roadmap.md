# 04 — Mobile Implementation Roadmap (`yazykoved_mobile`)

Phased build order designed for low-context, clean iterations. Complete each phase's Definition of Done before starting the next; once Phase 1 (`lib/core/**`) is frozen, Phases 2–5 can proceed sequentially or in parallel by feature.

---

## Phase 0 — Android Bootstrap & Tooling Smoke
**Goal:** Compilable Android Flutter skeleton with working Drift codegen and Windows/CI SQLite test runner.
- Run `flutter create --platforms=android --org ru.yazykoved --project-name yazykoved_mobile mobile` (keep existing `analysis_options.yaml`, `build.yaml`, `l10n.yaml`, `AGENTS.md`, `lib/core/database/schema.drift`, `assets/errors/error_catalog.json`).
- Configure `mobile/pubspec.yaml` per `specs/02-mobile-flutter-architecture.md` (including `flutter: generate: true`, `intl: any`, `lingua_math_core: path: ../packages/lingua_math_core`), seed starter `lib/l10n/app_ru.arb` + `lib/l10n/app_en.arb`, and bundle `Onest` (`400..700`) fonts in `mobile/assets/fonts/`.
- Add `android/app/src/debug/AndroidManifest.xml` (`usesCleartextTraffic="true"`), microphone permission (`RECORD_AUDIO`), and Gradle dependency for `com.google.mlkit:genai-text-to-speech:1.0.0-alpha1` (`minSdk >= 26`).
- Create minimal `lib/core/database/app_database.dart`, `test/database/sqlite_test_bootstrap.dart` (`sqlite3.dll` loader on Windows), and 1 smoke test opening `AppDatabase(NativeDatabase.memory())` with `PRAGMA foreign_keys = ON`.
- **Done when:** `make verify-mobile-codegen`, `make verify-mobile-gates`, `make verify-mobile-static`, and the DB smoke test pass.

## Phase 1 — Core Infrastructure (`lib/core/**`)
**Goal:** Freeze all shared contracts and widgets so feature modules never diverge.
- `core/l10n/` + `core/error/`: `BuildContextL10n` (`context.l10n`), `Result<T, AppFailure>`, `AppFailure`, `ErrorCatalogRegistry`, `ErrorBannerPresenter` (all 6 `client_action` values, zero `SnackBar`).
- `core/theme/`: `AppColors`, `AppTypography` (`Onest` + `tabularFigures`), `AppTheme` (Functional Flat light-only tokens).
- `core/utils/`: `UuidV7`, `WireMappers` (`lingua_math_core` camelCase <-> OpenAPI/SQLite snake_case), `RuFormatters`.
- `core/security/` + `core/database/`: `SecureTokenStore`, `LocalWipeService` (12 tables + `wal_checkpoint(TRUNCATE)` + `VACUUM`), `OutboxDispatcher` (5-state FSM + FIFO + jittered backoff).
- `core/network/`: `ApiClient` (`--dart-define=API_BASE_URL`), `AuthHeaderInterceptor`, `IdempotencyKeyInterceptor` (UUIDv7 on 16 mutating endpoints), `AuthRefreshInterceptor` (single-flight lock), `ErrorCatalogMapperInterceptor`.
- `core/speech/`: `SpeechSynthesizer` (ML Kit GenAI TTS `MethodChannel` -> `flutter_tts` fallback) and `SpeechRecognizer` (`google_mlkit_genai_speech_recognition` -> `speech_to_text` fallback).
- `core/router/` + `core/di/`: 4-tab `StatefulShellRoute.indexedStack` (`/learn`, `/vocab`, `/league`, `/profile`) + 5 full-screen routes and `AppDependencies`.
- **Done when:** DB tests (all 12 tables, FK cascades, wipe, outbox FIFO), `glados` PBT for `WireMappers` & UUIDv7, `ErrorBannerPresenter` widget test, and `make verify-mobile-static` / `make verify-mobile-gates` pass.

## Phase 2 — Auth & Placement (`/auth`, `/placement`)
**Goal:** End-to-end onboarding from registration/login through the level placement test into `/learn`.
- `features/auth/`: login, register (with interest chips), token persistence, `AuthCubit`, automatic `/auth` redirect on `force_logout`.
- `features/placement/`: «Тест на определение уровня» (`POST /api/v1/placement/start`, `POST /api/v1/placement/{id}/answer`), progress indicator, final CEFR badge (no raw Elo shown).
- **Done when:** BLoC tests with fake repositories pass for auth + placement + refresh reuse wipe.

## Phase 3 — Learning Home & 7-Mechanic Lesson (`/learn`, `/lesson/:lessonId`)
**Goal:** Core daily study loop with grammar recommendations and all 7 exercise types.
- `features/learn/`: status bar (CEFR, streak, hearts `0..5` with countdown, gems), primary «Начать урок» CTA, «Темы и грамматика» with local friendly recommendations via `GrammarKnowledgeGraph`.
- `features/lesson/`: 7-slot lesson runner supporting `matching_pairs`, `multiple_choice`, `word_order`, `fill_blank`, `listening` (`SpeechSynthesizer`), `translation`, and `speaking` (`SpeechRecognizer` + `DamerauLevenshteinMatcher` score + silence forgiveness), friendly typo hint, 0-heart refill screen (100 gems), completion summary.
- **Done when:** BLoC + widget tests cover typo acceptance, speaking silence forgiveness, 0-heart refill, lesson completion, and zero algorithmic jargon in rendered text.

## Phase 4 — Vocabulary & Offline CRDT Sync (`/vocab`, `/vocab/review`, `features/sync/`)
**Goal:** Full offline-capable spaced repetition vocabulary and background synchronization.
- `features/vocab/`: «К повторению | Все | Сложные» filter, add word (`POST /api/v1/vocab`), clear Russian memory statuses & dates, 4-button review flow (`POST /api/v1/vocab/{id}/review` online; local `Sm2FsrsHybridEngine` staging + `offline_mutation_outbox` offline).
- `features/sync/`: `POST /api/v1/sync/crdt` reconciliation (non-negative G-Counters + LWW `vocab_updates`, never `hearts`), subtle offline/syncing banner visible only when offline or actively syncing.
- **Done when:** Drift + PBT + BLoC tests verify offline review staging, CRDT idempotent flush, and zero heart mutation via CRDT.

## Phase 5 — Quests, Weekly League, Profile & Live Backend Smoke (`/league`, `/profile`, `/profile/ledger`)
**Goal:** Complete gamification, account management, and end-to-end check against real Docker backend.
- `features/league/`: daily quests, 30-player weekly leaderboard (promotion/safe/relegation zones), shop (hearts refill 100 gems, streak freeze 200 gems max 2).
- `features/profile/`: CEFR level + progress bar (Elo hidden), «История кристаллов» (`/profile/ledger`), logout, account deletion (`DELETE /api/v1/auth/me` + full local wipe).
- Live smoke test on Android device/emulator against `docker compose up -d` (`adb reverse tcp:8000 tcp:8000` for USB device or `http://10.0.2.2:8000` for emulator).
- **Done when:** `make verify-contracts`, `make verify-core-tests`, `make verify-mobile-gates`, `make verify-mobile-static`, and `make verify-mobile-tests` all pass with zero warnings.
