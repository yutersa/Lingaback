# Yazykoved Mobile (`yazykoved_mobile`) — Context Handoff

## 1. Context Budget & Reading Rules (Read This First)
- Treat this file as the primary handoff for `mobile/` phases so orchestrators, spec reviewers, and workers do not re-read the entire repository.
- For a new phase, read **only**:
  1. This file (`mobile/docs/CONTEXT_HANDOFF.md`)
  2. The target phase bullet in `specs/04-mobile-implementation-roadmap.md`
  3. Targeted slices/greps of `BACKEND_AGENT_SPEC.md`, `specs/01-product-and-ux-spec.md`, `specs/03-offline-sync-and-core-reuse.md` (Phase 4 only), or specific `operationId`s in `contracts/openapi.yaml`.
- Do **NOT** bulk-read `scripts/verify_mobile_gates.py`, `contracts/error_catalog.json`, `contracts/client_sqlite_schema.sql`, `contracts/openapi.yaml`, `mobile/pubspec.yaml`, `mobile/lib/core/**`, or completed `features/**` unless fixing a specific failing check or extending a specific file.
- Update the **Phase Progress Matrix** and **DI & Router Extension Points** in this file at the end of each phase.

## 2. Project Constraints & Decisions
- **Graduation thesis (ВКР):** Production-grade quality with client & server security protections per repository specs; exclude payment/billing systems.
- **Platform:** Android-first (`minSdk = 26`, `applicationId = "ru.yazykoved.yazykoved_mobile"`, zero `macos/`, `windows/`, `linux/`, `web/` dirs).
- **APK build deferral:** **Full Gradle APK assembly is deferred until after Phase 4** (local NDK `28.2.13676358` lacks `source.properties` and `ANDROID_HOME` is unset).
- **Windows CLI:** `make` is not installed on Windows `PATH`; execute the exact underlying commands in Section 6 directly.

## 3. Phase Progress Matrix
- **Phase 0 (Android Bootstrap & Tooling Smoke):** DONE & verified (Gate 1 + Gate 2).
- **Phase 1 (Core Infrastructure `mobile/lib/core/**`):** DONE & frozen (Gate 1 + Gate 2).
- **Phase 2 (Auth & Placement `/auth`, `/placement`):** DONE & verified (Gate 1 + Gate 2; 5/5 contract checks, 44/44 core tests, 6/6 mobile gates, 0 analyzer/format issues, 108/108 mobile tests across 15 suites).
- **Phase 3 (Learning Home & 7-Mechanic Lesson `/learn`, `/lesson/:lessonId`):** DONE & verified (Gate 1 + Gate 2; 5/5 contract checks, 44/44 core tests, 6/6 mobile gates, 0 analyzer/format issues, 141/141 mobile tests across 21 suites).
- **Phase 4 (Vocabulary & Offline CRDT Sync `/vocab`, `/vocab/review`, `features/sync/`):** DONE & verified (5/5 contract checks, 44/44 core tests, 6/6 mobile gates, 0 analyzer/format issues across 110 files, 155/155 mobile tests across 25 suites).
- **Phase 5 (Quests, Weekly League, Profile & Live Backend Smoke `/league`, `/profile`, `/profile/ledger`):** DONE & verified.
- **Wave 1–3 Audit Refactor & Reading Integration (`/reading`, `/reading/:passageId`):** Schema v2 (`16` tables), 10 league tiers (`bronze`..`diamond`), interest presets, conditional long reading sessions, profile `PATCH /api/v1/auth/me` + offline preservation, quest claiming, locale-aware error catalog RU/EN, central `AppIcons`, Android `yazykoved/permissions` + TTS/STT fixes.
- **OLED Editorial Design System Rollout & Re-Audit (2026-12-17):** Added `/onboarding` (`features/onboarding/`, `onboarding_visuals.dart`), migrated all 12 screens and `SyncStatusBanner` off legacy Material widgets (`FilledButton`, `OutlinedButton`, `FilterChip`, `ChoiceChip`, `ActionChip`, `SegmentedButton`, `AlertDialog`, `LinearProgressIndicator`, `Divider`, `caretRight`), added `editorial_inputs.dart`, `editorial_feedback_and_pills.dart`, `habit_mosaic_promo_card.dart`, `SegmentedPillBar`, `LedgerListRow`, `EditorialProgressBar`, `EditorialSlideEntrance`, `FloatingCelebrationGlyphs`, and outlined `heart`/`diamond`/`snowflake` icons. Fresh renders (`25` PNG) live in `mobile/renders/`; remaining polish items tracked in `mobile/docs/SCREEN_DESIGN_CHANGES.md`.

## 4. Frozen Core Contracts (`mobile/lib/core/**`)
- **SDK & Key Deps (`mobile/pubspec.yaml`):** Dart `>=3.14.3`, Flutter `>=3.50.3`, `package:material_ui/material_ui.dart` (`^1.14.0`), `flutter_bloc`, `go_router`, `dio`, `connectivity_plus`, `drift`, `sqlite3`, `flutter_secure_storage`, `phosphor_flutter`, `uuid`, `google_mlkit_genai_speech_recognition`, `flutter_tts`, `speech_to_text`, `lingua_math_core` (`path: ../packages/lingua_math_core`); dev: `glados`, `bloc_test`.
- **Dart 3.14+ Idioms & Hard Bans:**
  - Use Primary Constructors (`final class const Foo(...)`), `sealed class`, pattern-matching `fromJson` returning `Result<T, AppFailure>`, and Dot Shorthands.
  - Zero comments/docstrings in Dart/SQL/Python, zero `// ignore:`, zero `dynamic`, zero `!` in `lib/`, zero `SnackBar`, zero Material `Icons.*` (use `AppIcons` / `phosphor_flutter`), zero emojis, zero static card `BoxShadow`/unauthorized effects outside `mobile/lib/DESIGN.md` (`AppTheme.dark` uses `Brightness.dark`, `AppGradients`, and dock `BackdropFilter`), zero banned packages (`freezed`, `json_serializable`, `mockito`, `mocktail`, `riverpod`, `get_it`, `sqflite`, `hive`, `isar`, `import_lint`, etc.).
  - **NEVER** open, search, grep, or edit `*.g.dart`, `*.drift.dart`, or `mobile/lib/l10n/generated/**`.
- **Error & L10n (`core/error/`, `core/l10n/`):**
  - `Result<T, AppFailure>` (`Ok`/`Err`, `.when`, `.map`, `.valueOrNull`, `.failureOrNull`).
  - `ClientAction`: `none`, `refreshToken`, `forceLogout`, `showInline`, `showBanner`, `queueRetry`.
  - `AppFailure` (`.validation()`, `.networkOffline()`, `.unexpected()`), `ErrorCatalogRegistry`, `ErrorBannerController`, `ErrorBannerHost.maybeOf(context)`, `InlineFieldError`.
  - All UI copy in `mobile/lib/l10n/app_ru.arb` + `app_en.arb` via `context.l10n.<key>`.
  - Zero forbidden algorithmic jargon in ARBs or `presentation/**` (`FSRS`, `SM-2`, `Elo`, `CAT`, `IRT`, `DAG`, `leech`/`пиявка`, `CRDT`, `outbox`, `idempotency_key`, etc.).
- **Theme & Design System (`core/theme/`, `core/widgets/`):**
  - OLED Editorial Minimalism (`AppTheme.dark`, `mobile/lib/core/theme/design_system.dart`):
  - `AppColors`, `SemanticCluster` (`coral`, `amber`, `mint`, `sky`), `EditorialPalette` (11 matte catalog tones): `canvas #000000`, `surfacePrimary #121212`, `surfaceSecondary #141414`, `surfaceAmbientBase #0E0A0A`, `surfaceDock 0xE6161616`, `surfaceElevated #1E1E1E`, `borderHairline #262626`, `borderDivider #1F1F1F`, `inkPrimary #FFFFFF`, `inkSecondary #8E8E93`, `inkTertiary #6E6E6E`, `accentCrimson #FA3852`, `success #28B872`, `warning #F5B71A`, `danger #FF4D5E`, `gems #8AB4FF`.
  - `AppRadii` & `AppMotion` (`core/theme/app_tokens.dart`), `AppGradients` (`core/theme/app_gradients.dart`).
  - `AppTypography`: `SourceSerif4` (400/500/600 normal + italic) + `Inter` (400/500/600/700 w/ `tabular`), scale `h1`, `h1SemiBold`, `h2`, `h2SemiBold`, `glyphLabel`, `subtitle`, `rowTitle`, `ctaPrimary`, `eyebrow`, `meta`, `link` + compatibility aliases `display`, `headline`, `sectionTitle`, `body`, `bodyStrong`, `caption`, `micro`.
  - `AppIcons`: `phosphor_flutter` icon wrappers (incl. outlined `heart`, `diamond`, `snowflake`).
  - `core/widgets/`: `SemanticGlyph`, `EditorialScrim`, `AmbientColorWashCard`, `NightCatalogBackground`, `BacklightHaloContainer`, `EditorialSquircleTile`, `HairlineDivider`, `EditorialAccentHeadline`, `EditorialInvertedCardHeadline`, `EditorialTwoToneHeadline`, `EditorialRotatingSubtitleHeadline`, `QuickGuideDialog`, `CoachmarkTooltip`, `PrimaryPillButton`, `InlinePillButton`, `CircularActionButton`, `SkipPillButton`, `SecondaryGhostPillButton`, `DestructiveOutlineButton`, `AmbientGlassButton`, `DarkUtilityIconButton`, `EditorialFilterChip`, `EditorialAddChipButton`, `MonochromeChoiceCircle`, `DualFloatingFilterPills`, `UnderlineTabBar`, `SegmentedPillBar`, `EditorialTextField`, `BorderlessAuraTextField`, `EditorialFormErrorNotice`, `EditorialToggleSwitch`, `PillToggleCard`, `SettingsListRow`, `LedgerListRow`, `CompactHistoryCard`, `UtilityActionCard`, `ToolboxSlotShelf`, `EditorialChoiceRow`, `EditorialConfirmDialog`, `EditorialEyebrowPill`, `ResourceStatusPill`, `EditorialPricePillButton`, `EditorialFlashcard`, `SrsRatingPillBar`, `EditorialLoadingState`, `HabitMosaicPromoCard`, `SplashRibbonAnimation`, `OnboardingHexLensVisual`, `OnboardingTrendChartVisual`, `OnboardingParticleSphereVisual`, `FloatingTranslucentDock`, `StickyWeeklyTracker`, `StreakPillBadge`, `DailyProgressRing`, `EditorialProgressBar`, `StoryProgressBar`, `CarouselDotIndicator`, `TickPaginationIndicator`, `EditorialSlideEntrance`, `FloatingCelebrationGlyphs` (see `mobile/docs/DESIGN_SYSTEM_INVENTORY.md`).
  - `AppBottomNavBar` (`core/router/app_bottom_nav_bar.dart`): `#000000` icon-only 4-tab bar with `Semantics` labels and custom active cluster states, paired with bottom `EditorialScrim` (`height: 32`) in `AppRouter`.
- **Network & Security (`core/network/`, `core/security/`):**
  - `ApiClient`: `get`/`post`/`put`/`patch`/`delete` returning `Result<T, AppFailure>` with `AuthHeaderInterceptor`, `IdempotencyKeyInterceptor` (UUIDv7; pass `IdempotencyKeyInterceptor.extraKey` to preserve retry key), `AuthRefreshInterceptor` (single-flight refresh + `forceLogout` coalescing), `ErrorCatalogMapperInterceptor` (pass `ErrorCatalogMapperInterceptor.offlineQueueableExtraKey: true` for outboxable requests).
  - `TokenStore` / `SecureTokenStore`.
- **DB, Wipe & Outbox (`core/database/`):**
  - `AppDatabase` (`schemaVersion => 3`, `schema.drift` 16 tables + `onUpgrade` `1->2->3`, WAL + `PRAGMA foreign_keys = ON`).
  - `LocalWipeService.wipeAll()` (halts workers, clears tokens, wipes 16 tables child-first, `wal_checkpoint(TRUNCATE)` + `VACUUM`).
  - `OutboxDispatcher` (`start`, `enqueue`, `drain`, `stop`, `dispose`, `stateStream`, `OutboxFsmState`, `OutboxOperationType` incl. `profileUpdate`, `questClaim`).
  - Windows SQLite test helper: `mobile/test/database/sqlite_test_bootstrap.dart`.
- **Utils & Speech (`core/utils/`, `core/speech/`):**
  - `UuidV7`, `wire_mappers.dart` (`exerciseTypeToWire`/`FromWire`, `cefrToWire`/`FromWire`, `questActionToWire`/`FromWire`, `srsModeToWire`/`FromWire`, `ContractLeagueTier` (10 tiers), `EconomyOperationType`, `UserSessionMode`, `PresetSessionMode`, `sessionPresetFromJson`, `encodeMatchingPairs`, `resolveSpeakableText`), `ru_formatters.dart` (`formatNumber`, `formatDecimal`, `formatCountdown`, `formatRelativeDateRu`).
  - `SpeechSynthesizer` (`HybridSpeechSynthesizer` w/ `UNSUPPORTED_RATE` handling), `SpeechRecognizer` (`HybridSpeechRecognizer` w/ `yazykoved/permissions` & chunk deduplication).
- **DI & Router Extension Points:**
  - Wire repositories in `AppDependencies.bootstrap(...)` (`mobile/lib/core/di/app_dependencies.dart`), expose via `MultiRepositoryProvider` in `mobile/lib/app.dart`, register routes in `AppRouter` (`mobile/lib/core/router/app_router.dart`).
  - Implemented: `features/onboarding/` (`/onboarding`), `features/auth/` (`/auth`), `features/placement/` (`/placement`), `features/learn/` (`/learn`, `LearnRepository`), `features/lesson/` (`/lesson/:lessonId`, `LessonRepository`), `features/reading/` (`/reading`, `/reading/:passageId`, `ReadingRepository`), `features/vocab/` (`/vocab`, `/vocab/review`, `VocabRepository`), `features/sync/` (`SyncRepository`, `SyncCubit`, `SyncStatusBanner`), `features/league/` (`/league`, `LeagueRepository`), `features/profile/` (`/profile`, `/profile/ledger`, `ProfileRepository`).
  - Phase 3 domain/DI contracts: `LearnRepository` (`LearnDashboardData`, `GrammarGraphSnapshot`), `LessonRepository` (`LessonSessionSnapshot`, `LessonEvaluationSnapshot`).
  - Phase 4 domain/DI contracts: `VocabRepository` (`VocabListSnapshot`, `VocabCreateOutcome`, `VocabReviewOutcome`), `SyncRepository` (`SyncStatusSnapshot`, `SyncOutcome`, `CrdtSyncPayload`), `SyncCubit`, `SyncStatusBanner` (visible only when offline or syncing).
  - Phase 5 domain/DI contracts: `LeagueRepository` (`LeagueDashboardSnapshot`, `LeagueQuestItem`, `LeagueStandingsSnapshot`, `LeagueBalanceSnapshot`), `ProfileRepository` (`ProfileSnapshot`, `EconomyLedgerPage`, `EconomyLedgerEntry`). Zero `_PhasePlaceholderPage` routes remain.

## 5. Clean Architecture Boundaries (`verify_mobile_gates.py`)
- `features/*/domain/**`: MUST NOT import `package:flutter/**`, `package:dio/**`, `package:drift/**`, `package:flutter_secure_storage/**`, `package:go_router/**`, `core/database/**`, `core/network/**`, `features/*/data/**`, `features/*/presentation/**`.
- `features/*/presentation/**`: MUST NOT import `package:dio/**`, `package:drift/**`, `package:sqlite3/**`, `package:flutter_secure_storage/**`, `core/database/**`, `core/network/**`, `core/security/**`, `features/*/data/**`.
- `features/*/data/**`: MUST NOT import `package:flutter/material.dart`, `package:flutter_bloc/**`, `features/*/presentation/**`.

## 6. Exact Windows Verification Commands
- `verify-contracts`: `uv run --with pyyaml python scripts/verify_contracts.py`
- `verify-core-tests`: `cd packages/lingua_math_core && dart pub get && dart pub upgrade && dart analyze --fatal-infos --fatal-warnings && dart test`
- `verify-mobile-codegen`: `cd mobile && flutter pub get && flutter pub upgrade && flutter gen-l10n && dart run build_runner build --delete-conflicting-outputs`
- `verify-mobile-gates`: `uv run --with pyyaml python scripts/verify_mobile_gates.py`
- `verify-mobile-static`:
  - `cd mobile && flutter pub get && flutter pub upgrade && dart analyze --fatal-infos --fatal-warnings`
  - `uv run python -c "import pathlib, shutil, subprocess, sys; dart = shutil.which('dart') or 'dart'; files = sorted(str(p) for base in (pathlib.Path('mobile/lib'), pathlib.Path('mobile/test')) if base.exists() for p in base.rglob('*.dart') if not p.name.endswith(('.g.dart', '.drift.dart')) and '/l10n/generated/' not in p.as_posix()); codes = [subprocess.run([dart, 'format', '--output=none', '--set-exit-if-changed', *files[i:i+80]], check=False).returncode for i in range(0, len(files), 80)]; sys.exit(max(codes, default=0))"`
- `verify-mobile-tests`: `cd mobile && flutter pub get && flutter pub upgrade && flutter test`
