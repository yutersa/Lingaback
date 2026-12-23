# 02 — Mobile Flutter Architecture Specification (`yazykoved_mobile`)

> **Target Audience**: Flutter Mobile Client Engineers & Mobile AI Coding Agents.
> **Governing Contracts**: `contracts/openapi.yaml`, `contracts/client_sqlite_schema.sql`, `contracts/error_catalog.json`.
> **Companion Specs**: `specs/01-product-and-ux-spec.md`, `specs/03-offline-sync-and-core-reuse.md`, `mobile/AGENTS.md`, `BACKEND_AGENT_SPEC.md`.

---

## 1. Platform Policy, Toolchain & Dependency Matrix

### 1.1 Platform & SDK Floor
- **Flutter Package**: `yazykoved_mobile` located under `mobile/`.
- **Toolchain Floor**: Dart `>=3.14.0 <4.0.0`, Flutter `>=3.50.0` (Impeller enabled on Android).
- **Platform Policy**: **Android-first** (`mobile/android/` is the primary production target; `mobile/ios/` is optional later). Runner directories `mobile/macos/`, `mobile/windows/`, `mobile/linux/`, and `mobile/web/` are **strictly forbidden** and rejected by `scripts/verify_mobile_gates.py`.
- **Autonomous Core Reuse**: `lingua_math_core` is hosted inside this repository at `packages/lingua_math_core` and imported via `path: ../packages/lingua_math_core`. External relative paths escaping the `Lingaback` repository root are strictly forbidden.

### 1.2 Locked `mobile/pubspec.yaml`

```yaml
name: yazykoved_mobile
description: Yazykoved adaptive English learning mobile client.
publish_to: "none"
version: 1.0.0+1

environment:
  sdk: ">=3.14.0 <4.0.0"
  flutter: ">=3.50.0"

dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: any

  flutter_bloc: ^9.1.0
  go_router: ^15.1.1
  dio: ^5.8.0+1

  drift: ^2.26.0
  drift_flutter: ^0.2.4
  sqlite3_flutter_libs: ^0.5.32
  flutter_secure_storage: ^9.2.4

  phosphor_flutter: ^2.1.0
  uuid: ^4.5.1

  google_mlkit_genai_speech_recognition: ^0.1.0
  flutter_tts: ^4.2.2
  speech_to_text: ^7.0.0

  lingua_math_core:
    path: ../packages/lingua_math_core

dev_dependencies:
  flutter_test:
    sdk: flutter
  drift_dev: ^2.26.0
  build_runner: ^2.4.15
  lint: ^2.8.0
  glados: ^1.1.7
  bloc_test: ^10.0.0
  sqlite3: ^2.7.5

flutter:
  generate: true
  uses-material-design: true
  assets:
    - assets/errors/error_catalog.json
  fonts:
    - family: Onest
      fonts:
        - asset: assets/fonts/Onest-Regular.ttf
          weight: 400
        - asset: assets/fonts/Onest-Medium.ttf
          weight: 500
        - asset: assets/fonts/Onest-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/Onest-Bold.ttf
          weight: 700
```

### 1.3 Forbidden Packages (CI Gate Rejection List)
`scripts/verify_mobile_gates.py` fails immediately if any of the following appear in `mobile/pubspec.yaml` or `mobile/lib/`:

| Category | Forbidden Packages | Rationale |
| :--- | :--- | :--- |
| Model / DI / Route Codegen | `freezed`, `freezed_annotation`, `json_serializable`, `json_annotation`, `auto_route`, `retrofit`, `injectable` | Dart 3.14 Primary Constructors, `sealed class`, and pattern-matching `fromJson` eliminate non-DB codegen overhead; `build_runner` is scoped strictly to Drift DB files. |
| Competing Storage | `sqflite`, `sqflite_common_ffi`, `hive`, `hive_flutter`, `isar`, `objectbox` | Drift SQL-first SQLite 3 WAL (`schema.drift`) is the sole relational local database. |
| Competing State / DI | `riverpod`, `flutter_riverpod`, `hooks_riverpod`, `get`, `get_it`, `mobx` | `flutter_bloc` + manual `AppDependencies` composition root keeps wiring explicit and testable. |
| Mock Frameworks | `mockito`, `mocktail` | `modern-testing` mandates real in-memory Drift SQLite (`NativeDatabase.memory()`), handwritten fake repositories, and `glados` PBT. |
| Conflicting Linter Plugins | `import_lint` | `import_lint` pins incompatible `analyzer` versions that conflict with `drift_dev` on Dart 3.14+; Clean Architecture import boundaries are enforced in `scripts/verify_mobile_gates.py`. |
| Unrelated Sensor / Map SDKs | `flutter_map`, `latlong2`, `geolocator`, `health`, `pedometer`, `flutter_foreground_task` | Out of domain for `Языковед`. |

---

## 2. Feature-First Clean Architecture & Import Boundaries

### 2.1 Canonical Directory Layout (`mobile/lib/`)

```text
mobile/
├── pubspec.yaml
├── build.yaml                                     # Scopes drift_dev strictly to lib/core/database/**
├── l10n.yaml                                      # Flutter gen-l10n (arb-dir: lib/l10n, output-dir: lib/l10n/generated, nullable-getter: false)
├── analysis_options.yaml                          # Excludes *.g.dart, *.drift.dart, lib/l10n/generated/**; fatal warnings/infos
├── assets/
│   ├── errors/error_catalog.json                  # Exact mirror of contracts/error_catalog.json
│   └── fonts/                                     # Bundled Onest 400..700 TTF files
├── lib/
│   ├── main.dart                                  # Bootstrap, AppDatabase init, AppDependencies wiring
│   ├── app.dart                                   # MultiRepositoryProvider, MultiBlocProvider, MaterialApp.router
│   ├── l10n/
│   │   ├── app_ru.arb                             # Template Russian ARB resource bundle (zero algorithmic jargon)
│   │   ├── app_en.arb                             # English ARB resource bundle
│   │   └── generated/                             # GENERATED by flutter gen-l10n — AI MUST NEVER READ OR EDIT
│   ├── core/
│   │   ├── l10n/
│   │   │   └── l10n_extension.dart                # extension BuildContextL10n on BuildContext { AppLocalizations get l10n => AppLocalizations.of(this); }
│   │   ├── di/
│   │   │   └── app_dependencies.dart              # Manual Constructor DI Composition Root
│   │   ├── database/
│   │   │   ├── schema.drift                       # 1:1 DDL mirror of contracts/client_sqlite_schema.sql (minus PRAGMAs)
│   │   │   ├── app_database.dart                  # @DriftDatabase(include: {'schema.drift'}), WAL/FK beforeOpen
│   │   │   ├── app_database.g.dart                # GENERATED — AI MUST NEVER READ OR EDIT
│   │   │   └── local_wipe_service.dart            # Atomic logout / erasure wipe + WAL checkpoint + VACUUM
│   │   ├── error/
│   │   │   ├── app_failure.dart                   # Sealed/final AppFailure mapped to error_catalog.json
│   │   │   ├── error_catalog_registry.dart        # Loads error_catalog.json once at startup
│   │   │   ├── result.dart                        # Sealed Result<T, AppFailure> (Ok / Err)
│   │   │   └── error_banner_presenter.dart        # Deterministic presenter for all 6 client_action values
│   │   ├── network/
│   │   │   ├── api_client.dart                    # Configured Dio wrapper returning Future<Result<T, AppFailure>>
│   │   │   ├── auth_header_interceptor.dart       # Injects Authorization: Bearer <jwt>
│   │   │   ├── auth_refresh_interceptor.dart      # Single-flight Completer refresh lock on AUTH_TOKEN_EXPIRED
│   │   │   ├── idempotency_key_interceptor.dart   # UUIDv7 Idempotency-Key for the 16 mutating endpoints
│   │   │   └── error_catalog_mapper_interceptor.dart # Maps ErrorResponse + X-Request-Id -> AppFailure
│   │   ├── router/
│   │   │   ├── app_router.dart                    # go_router StatefulShellRoute (4 tabs) + 5 full-screen routes
│   │   │   └── app_bottom_nav_bar.dart            # Functional Flat 4-tab bar (#FFFFFF, 1 dp #E3E0D7)
│   │   ├── security/
│   │   │   └── secure_token_store.dart            # FlutterSecureStorage for access_token, refresh_token, device_fingerprint
│   │   ├── speech/
│   │   │   ├── speech_synthesizer.dart            # Domain TTS interface + ML Kit GenAI (MethodChannel) -> flutter_tts fallback
│   │   │   └── speech_recognizer.dart             # Domain STT interface + ML Kit GenAI Speech -> speech_to_text fallback
│   │   ├── theme/
│   │   │   ├── app_colors.dart                    # Functional Flat light-only palette
│   │   │   ├── app_typography.dart                # Onest scale + tabularFigures
│   │   │   └── app_theme.dart                     # ThemeData + shared flat surface/segmented components
│   │   └── utils/
│   │       ├── uuid_v7.dart                       # Uuid().v7() wrapper + RFC 9562 validation helper
│   │       ├── wire_mappers.dart                  # lingua_math_core camelCase <-> OpenAPI/SQLite snake_case
│   │       └── ru_formatters.dart                 # Non-breaking space thousands, comma decimals, Russian dates
│   └── features/
│       ├── auth/                                  # /auth (login, register, logout, delete account)
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── placement/                             # /placement (15-question CEFR placement flow)
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── learn/                                 # Tab 0: /learn (status strip, start lesson, grammar topics)
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── lesson/                                # /lesson/:lessonId (7-slot lesson, 7 exercise types, refill, summary)
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── vocab/                                 # Tab 1: /vocab & /vocab/review (SRS queue, filters, add word)
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── league/                                # Tab 2: /league (quests, weekly leaderboard, shop)
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── profile/                               # Tab 3: /profile & /profile/ledger (CEFR progress, ledger, account)
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       └── sync/                                  # Background OutboxDispatcher FSM + CRDT sync + network indicator
│           ├── domain/
│           ├── data/
│           └── presentation/
└── test/
    ├── database/                                  # Drift NativeDatabase.memory() schema, FK, wipe & outbox tests
    ├── bloc/                                      # bloc_test suites with handwritten fake repositories
    ├── pbt/                                       # glados property-based tests (codecs, mappers, outbox FSM, CRDT)
    └── widgets/                                   # 4-tab navigation, ErrorBannerPresenter, zero-jargon UI checks
```

### 2.2 Clean Architecture Dependency Rule (`scripts/verify_mobile_gates.py`)
Import boundaries are validated statically by `scripts/verify_mobile_gates.py` (instead of `import_lint`, avoiding `analyzer` version collisions with `drift_dev`):

1. **`features/*/domain/**`**:
   - MAY import Dart SDK (`dart:*`), `package:lingua_math_core/**`, `core/error/**`, `core/utils/**`, and `domain/` of other features.
   - **MUST NOT** import `package:flutter/**`, `package:dio/**`, `package:drift/**`, `package:flutter_secure_storage/**`, `package:go_router/**`, `core/database/**`, `core/network/**`, `features/*/data/**`, or `features/*/presentation/**`.
2. **`features/*/presentation/**`**:
   - MAY import `package:flutter/**`, `package:flutter_bloc/**`, `package:go_router/**`, `package:phosphor_flutter/**`, `core/theme/**`, `core/error/**`, `core/utils/**`, `features/<same>/domain/**`, and read-only cross-feature `domain/` models.
   - **MUST NOT** import `package:dio/**`, `package:drift/**`, `package:sqlite3/**`, `package:flutter_secure_storage/**`, `core/database/**`, `core/network/**`, `core/security/**`, or any `features/*/data/**`.
3. **`features/*/data/**`**:
   - Implements `domain/` repository interfaces using `AppDatabase`, `ApiClient`, `SecureTokenStore`, and `lingua_math_core` adapters.
   - **MUST NOT** import `package:flutter/material.dart`, `package:flutter_bloc/**`, or `features/*/presentation/**`.
4. **Composition Root (`core/di/app_dependencies.dart`, `app.dart`, `main.dart`)**:
   - The sole layer allowed to wire concrete `data/` implementations into `domain/` interfaces and `presentation/` BLoCs/Cubits.

### 2.3 Localization (`flutter gen-l10n` + ARB, Zero Hardcoded UI Strings)
- Use Flutter's built-in `gen-l10n` pipeline (`flutter_localizations` + `intl`, `flutter: generate: true`, `mobile/l10n.yaml`) — **zero `build_runner` involvement** and zero third-party i18n packages.
- `mobile/l10n.yaml` pins `arb-dir: lib/l10n`, `template-arb-file: app_ru.arb`, `output-dir: lib/l10n/generated`, `output-localization-file: app_localizations.dart`, `output-class: AppLocalizations`, and `nullable-getter: false` (avoiding `!` null assertions and deprecated `synthetic-package: true` removed in Flutter 3.32+/3.50).
- All user-visible strings, placeholders, and ICU plurals MUST live in `lib/l10n/app_<locale>.arb` and be accessed via `context.l10n.<key>` (`core/l10n/l10n_extension.dart`). Hardcoding user-facing strings directly inside `presentation/**` widgets is forbidden.
- `MaterialApp.router` wires `AppLocalizations.localizationsDelegates` and `AppLocalizations.supportedLocales`. Generated Dart files under `lib/l10n/generated/` are excluded from `analysis_options.yaml`, `dart format`, and `verify_mobile_gates.py`, and must never be read or edited manually.

---

## 3. Drift SQL-First Persistence & Codegen Boundary

### 3.1 Single Source of Truth Schema Workflow
1. `contracts/client_sqlite_schema.sql` is the canonical SQLite 3 DDL contract for all 12 tables and indexes.
2. `mobile/lib/core/database/schema.drift` is an exact 1:1 DDL mirror of `contracts/client_sqlite_schema.sql` (excluding runtime `PRAGMA` lines, which Drift runs in `beforeOpen`).
3. `scripts/verify_contracts.py` (and `scripts/verify_mobile_gates.py`) verify structural parity between `contracts/client_sqlite_schema.sql` and `mobile/lib/core/database/schema.drift`.

### 3.2 Scoped `mobile/build.yaml`
To prevent `build_runner` from scanning feature code and slowing down incremental builds, `mobile/build.yaml` restricts `drift_dev` strictly to `lib/core/database/**`:

```yaml
targets:
  $default:
    builders:
      drift_dev:
        generate_for:
          include:
            - lib/core/database/**
        options:
          store_date_time_values_as_text: false
          scoped_dart_components: true
          sql:
            dialect: sqlite
```

### 3.3 `AppDatabase` Initialization (`beforeOpen`)
`mobile/lib/core/database/app_database.dart` declares `@DriftDatabase(include: {'schema.drift'})` and enforces foreign keys, WAL mode, and safe synchronous durability on every open (both production Android `driftDatabase(...)` and in-memory test DBs):

```dart
@DriftDatabase(include: {'schema.drift'})
final class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
      await customStatement('PRAGMA journal_mode = WAL;');
      await customStatement('PRAGMA synchronous = NORMAL;');
    },
  );
}
```

### 3.4 Hard Prohibition on Generated Files (`*.g.dart`, `*.drift.dart`)
- AI agents are **STRICTLY FORBIDDEN** from reading, opening, searching inside, or manually editing `*.g.dart` or `*.drift.dart` files.
- `mobile/analysis_options.yaml` excludes `**/*.g.dart` and `**/*.drift.dart` from lint analysis.
- `scripts/verify_mobile_gates.py` verifies that generated outputs are never hand-edited outside `lib/core/database/`.
- After any change to `schema.drift` or `app_database.dart`, run `make verify-mobile-codegen` (`dart run build_runner build --delete-conflicting-outputs`).

---

## 4. Manual Dependency Injection (`AppDependencies`)

`AppDependencies` in `mobile/lib/core/di/app_dependencies.dart` constructs all infrastructure and repositories once during `main()` and exposes typed references to `YazykovedApp`:
- **Infrastructure**: `ErrorCatalogRegistry`, `SecureTokenStore`, `AppDatabase`, `LocalWipeService`, `Dio` + interceptors, `ApiClient`, `OutboxDispatcher`.
- **Repositories**: `AuthRepository`, `PlacementRepository`, `LearnRepository`, `LessonRepository`, `VocabRepository`, `LeagueRepository`, `ProfileRepository`, `SyncRepository`.
- **Lifecycle**: `AppDependencies.dispose()` closes `OutboxDispatcher`, cancels timers/streams, closes `Dio`, and closes `AppDatabase`.

---

## 5. Dio Networking Stack & Interceptors

Interceptor registration order on `Dio` is fixed and deterministic:

1. **`AuthHeaderInterceptor`**:
   - Reads cached `access_token` from `SecureTokenStore` and attaches `Authorization: Bearer <token>` on all routes except `/healthz`, `/readyz`, `/api/v1/auth/register`, `/api/v1/auth/login`, `/api/v1/auth/refresh`.
2. **`IdempotencyKeyInterceptor`**:
   - Enforces `Idempotency-Key: <UUIDv7>` on all **16 non-exempt mutating endpoints** (`POST`, `PUT`, `PATCH`, `DELETE`):
     - `POST /api/v1/auth/register`, `DELETE /api/v1/auth/me`
     - `POST /api/v1/vocab`, `POST /api/v1/vocab/{vocab_id}/review`
     - `POST /api/v1/placement/start`, `POST /api/v1/placement/{session_id}/answer`
     - `PUT /api/v1/lessons/grammar/{topic_code}`, `POST /api/v1/lessons/generate`, `POST /api/v1/lessons/{lesson_id}/answer`, `POST /api/v1/lessons/{lesson_id}/pronunciation`, `POST /api/v1/lessons/{lesson_id}/next`, `POST /api/v1/lessons/{lesson_id}/refill`
     - `POST /api/v1/economy/hearts/regen`, `POST /api/v1/economy/shop/hearts`, `POST /api/v1/economy/shop/streak-freeze`
     - `POST /api/v1/sync/crdt`
   - Exempt mutating endpoints (never attach `Idempotency-Key`): `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout`.
   - When the caller passes an existing key in `RequestOptions.extra['idempotency_key']` (e.g. from `offline_mutation_outbox` or a debounced user tap), that exact key is reused across all retries. Otherwise `Uuid().v7()` generates a fresh RFC 9562 UUIDv7.
3. **`AuthRefreshInterceptor`**:
   - Uses a single-flight `Completer<bool>? _refreshInFlight` lock so concurrent `401 AUTH_TOKEN_EXPIRED` responses trigger **exactly one** `POST /api/v1/auth/refresh` call (using a separate bare `Dio` instance without auth interceptors to avoid deadlocks).
   - On successful refresh: stores the rotated `access_token` + `refresh_token` in `SecureTokenStore`, updates `Authorization` header on all queued requests, and retries each request once (guarded by `extra['auth_retried'] == true`).
   - On `401 AUTH_REFRESH_REUSE_DETECTED`, `401 AUTH_REFRESH_INVALID`, or any `force_logout` code: aborts all waiting callers, triggers `LocalWipeService.wipeAll()`, and emits a `ForceLogoutSignal` to redirect `go_router` to `/auth`.
4. **`ErrorCatalogMapperInterceptor`**:
   - Parses backend `ErrorResponse` (`error_code`, `message`, `details`, `trace_id`, `timestamp`) and header `X-Request-Id`.
   - Resolves `client_action` and `retryable` from `ErrorCatalogRegistry` (`assets/errors/error_catalog.json`), producing a typed `AppFailure(errorCode, clientAction, uiMessageRu, details, traceId, retryable)`.
   - Maps `DioExceptionType.connectionTimeout`, `sendTimeout`, `receiveTimeout`, and `connectionError` to an offline `AppFailure` with `clientAction = ClientAction.queueRetry` for idempotent mutations or `ClientAction.showBanner` for foreground reads.

### 5.1 Environment & Local Backend Routing
- Read API base URL strictly via `String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000')` (no hardcoded `localhost`/`127.0.0.1` literals in `lib/`).
- For Android emulators use `http://10.0.2.2:8000`; for physical Android devices over USB use `adb reverse tcp:8000 tcp:8000` with `--dart-define=API_BASE_URL=http://10.0.2.2:8000` or LAN IP, enabling `android:usesCleartextTraffic="true"` only inside `android/app/src/debug/AndroidManifest.xml`.

### 5.2 Speech Services (`listening` & `speaking`) — ML Kit GenAI + System Fallback
Both `listening` and `speaking` exercises depend on two small interfaces in `lib/core/speech/`:
- **`SpeechSynthesizer`** (`speak(String text, {String locale = 'en-US'})`, `stop()`):
  - **Primary (Android AICore on supported flagship SoCs such as MediaTek Dimensity 9400 / MT6991, Pixel 10+, Snapdragon SM8750+):** native Kotlin `MethodChannel` (`yazykoved/mlkit_genai_tts`) wrapping `com.google.mlkit:genai-text-to-speech:1.0.0-alpha1` (0 MB APK overhead, on-device diffusion TTS). Check `checkFeatureStatus()` at startup; if unavailable (emulator, unlocked bootloader, non-AICore firmware), fall back automatically without crashing.
  - **Fallback:** `flutter_tts` using system Android `TextToSpeech`.
- **`SpeechRecognizer`** (`listen({String locale = 'en-US'})` -> `SpeechCaptureResult(transcript, isSilentOrNoise)`):
  - **Primary:** `google_mlkit_genai_speech_recognition` (`com.google.mlkit:genai-speech-recognition`) when AICore status is available (Basic/Advanced mode).
  - **Fallback:** `speech_to_text` (Android system `SpeechRecognizer`).
- **Pronunciation Scoring:** Compute `accuracy_score (0..100)` locally by comparing `transcript` against the prompt text using `DamerauLevenshteinMatcher` from `lingua_math_core`, then send `{ accuracy_score, mispronounced_phonemes, is_silent_or_noise }` to `POST /api/v1/lessons/{lesson_id}/pronunciation`. Include a debug-only silence trigger in debug builds so emulators without microphone hardware can verify the silence-forgiveness flow.

---

## 6. Testing Architecture (`modern-testing`)

Mocking frameworks (`mockito`, `mocktail`) are banned. Tests follow a pragmatic 4-tier architecture:

### 6.1 Drift Database Tests (`test/database/`)
- Run against real SQLite 3 in-memory databases via `NativeDatabase.memory()` with `AppDatabase`'s `beforeOpen` (`PRAGMA foreign_keys = ON;`).
- Verify all 12 tables, foreign-key cascades (`cached_knowledge_prerequisites`, `local_lesson_session_items`), `CHECK` constraints, `LocalWipeService` cleanup, and `OutboxDispatcher` FIFO ordering and retry persistence.
- **Windows Host `flutter test` SQLite Nuance**:
  - `sqlite3_flutter_libs` bundles native `sqlite3` binaries for Android/iOS/app builds, whereas `flutter test` executes inside the host Dart VM.
  - On Windows development machines, `package:sqlite3/open.dart` requires `sqlite3.dll` to be discoverable by the Dart VM.
  - All database tests MUST call a shared helper `ensureSqliteLoadedForTests()` (`test/database/sqlite_test_bootstrap.dart`) inside `setUpAll`:
    - When `Platform.isWindows`, resolve `sqlite3.dll` from `SQLITE3_DLL_PATH` env var (or bundled repo tool path / `PATH`) via `open.overrideFor(OperatingSystem.windows, () => DynamicLibrary.open(dllPath))`.
    - On Linux/macOS CI runners, system `libsqlite3.so` / `libsqlite3.dylib` loads automatically.

### 6.2 BLoC / Cubit State Tests (`test/bloc/`)
- Use `bloc_test` with concise handwritten fake repositories implementing `domain/` interfaces.
- Verify deterministic state transitions for `/auth`, `/placement`, `/learn`, `/lesson/:lessonId` (including typo acceptance, speaking silence forgiveness, 0-heart refill, completion), `/vocab/review`, `/league`, `/profile`, and `OutboxDispatcher` FSM transitions.

### 6.3 Property-Based Tests (`test/pbt/`)
- Use `glados` to verify domain invariants across randomized inputs:
  - Wire-name bijections (`ExerciseType`, `CefrLevel`, `QuestActionType`, `LeagueTier`, `LeagueZone`, `SubscriptionTier`, `SrsEngineMode`).
  - Pattern-matching `fromJson` decoders never throw uncaught exceptions on malformed/partial JSON maps (always return `Err(AppFailure)`).
  - UUIDv7 monotonicity and version/variant bit compliance.
  - CRDT G-Counter non-negativity and LWW `vocab_updates` commutativity/idempotence.

### 6.4 Widget Tests (`test/widgets/`)
- Verify 4-tab `StatefulShellRoute` navigation preservation, `ErrorBannerPresenter` behavior for all 6 `client_action` values, and automated regression checks ensuring zero forbidden algorithmic jargon strings appear in rendered screen trees.
