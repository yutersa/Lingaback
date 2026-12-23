# mobile/AGENTS.md — Operational Playbook (`yazykoved_mobile`)

> **Scope**: `mobile/**` (`yazykoved_mobile`, Flutter `>=3.50.0` / Dart `>=3.14.0`, Android-first).
> **Read-Only Contracts**: `contracts/openapi.yaml`, `contracts/error_catalog.json`, `contracts/client_sqlite_schema.sql`.
> **Specs**: `specs/01-product-and-ux-spec.md`, `specs/02-mobile-flutter-architecture.md`, `specs/03-offline-sync-and-core-reuse.md`, `BACKEND_AGENT_SPEC.md`.

---

## 1. Hard Rules (Zero Exceptions)

### 1.1 Generated Files Prohibition (`*.g.dart`, `*.drift.dart`, `lib/l10n/generated/**`)
- **NEVER** read, open, search inside, grep, or manually edit any `*.g.dart`, `*.drift.dart`, or `lib/l10n/generated/**` file.
- Treat generated Drift and `flutter gen-l10n` outputs strictly as opaque build artifacts.
- To inspect database tables/queries, read **`mobile/lib/core/database/schema.drift`** and **`mobile/lib/core/database/app_database.dart`**; to inspect/add UI copy, read and edit **`mobile/lib/l10n/app_ru.arb`** / **`app_en.arb`**.
- After editing `schema.drift`, `app_database.dart`, or `*.arb`, regenerate exclusively via `make verify-mobile-codegen`.

### 1.2 Localization (ARB + `context.l10n`) & Zero Algorithmic Jargon
- **Zero hardcoded user-facing strings in Dart UI code:** every label, button, tab title, hint, empty state, and pluralized string MUST live in `mobile/lib/l10n/app_ru.arb` (+ matching keys in `app_en.arb`) and be referenced in widgets via `context.l10n.<key>` (`AppLocalizations` with `nullable-getter: false`).
- All math engines run strictly under the hood. **NEVER** put any of the following terms in visible UI strings under `lib/features/*/presentation/**` or `lib/l10n/*.arb`:
- **Forbidden**: `FSRS`, `FSRS-6`, `SM-2`, `stability`, `difficulty_fsrs`, `R(t,S)`, `Elo`, `эло`, raw numeric Elo (`100..3000`), `CAT-тест`, `IRT`, `DAG`, `граф знаний`, `пререквизиты`, `< 0.75`, `пиявка`/`пиявки`/`leech`, `Каскад 1`, `Дамерау–Левенштейн`, `FSM`, `CRDT`, `G-Counter`, `LWW`, `outbox`, `economy_ledger`, `idempotency_key`.
- **Required natural Russian replacements**:
  - Уровень владения `A1..C2` и полоса прогресса (без числового рейтинга).
  - «Тест на определение уровня».
  - «Темы и грамматика», проценты освоения и «Сначала лучше освежить: <Название темы>».
  - «Новое», «Повторяется», «Закреплено», «Сложное» + человекочитаемая дата («Сегодня», «Завтра», «Через 4 дня»).
  - «Почти точно — небольшая опечатка, ответ засчитан».
  - «История кристаллов».
  - Индикатор офлайна/отправки («Нет сети · прогресс сохраняется на устройстве» / «Отправляем сохранённый прогресс…») виден **только** при отсутствии сети или активной синхронизации.

### 1.3 Autonomous Repository & Platform Policy
- `lingua_math_core` MUST be imported via `path: ../packages/lingua_math_core`. NEVER reference external paths outside `Lingaback`.
- Android-first (`mobile/android/` primary; `mobile/ios/` optional later). **NEVER** create `mobile/macos/`, `mobile/windows/`, `mobile/linux/`, or `mobile/web/`.

---

## 2. Canonical Directory Structure (`mobile/lib/`)

```text
mobile/
├── pubspec.yaml                            # yazykoved_mobile, Dart >=3.14.0, Flutter >=3.50.0, flutter.generate: true
├── build.yaml                              # Scopes drift_dev strictly to lib/core/database/**
├── l10n.yaml                               # Flutter gen-l10n (lib/l10n -> lib/l10n/generated, nullable-getter: false)
├── analysis_options.yaml                   # Excludes **/*.g.dart, **/*.drift.dart, lib/l10n/generated/**
├── assets/
│   ├── errors/error_catalog.json           # Mirror of contracts/error_catalog.json
│   └── fonts/                              # Bundled SourceSerif4 (6) + Inter (4)
├── lib/
│   ├── DESIGN.md                           # OLED Editorial Minimalism specification
│   ├── main.dart
│   ├── app.dart
│   ├── l10n/                               # app_ru.arb, app_en.arb + generated/ (opaque)
│   ├── core/
│   │   ├── l10n/l10n_extension.dart        # context.l10n accessor (no '!' operator)
│   │   ├── di/app_dependencies.dart        # Manual Constructor DI (no get_it)
│   │   ├── database/
│   │   │   ├── schema.drift                # 1:1 mirror of contracts/client_sqlite_schema.sql (minus PRAGMAs)
│   │   │   ├── app_database.dart           # @DriftDatabase(include: {'schema.drift'}), WAL + FK beforeOpen
│   │   │   └── local_wipe_service.dart     # Clear FlutterSecureStorage + 16 tables + WAL checkpoint + VACUUM
│   │   ├── error/                          # app_failure.dart, error_catalog_registry.dart, result.dart, error_banner_presenter.dart
│   │   ├── network/                        # api_client.dart, auth_header/refresh/idempotency/error_catalog interceptors
│   │   ├── router/                         # 4-tab StatefulShellRoute (/learn, /vocab, /league, /profile) + 8 full-screen routes
│   │   ├── security/secure_token_store.dart
│   │   ├── speech/                         # speech_synthesizer.dart, speech_recognizer.dart
│   │   ├── theme/                          # OLED Editorial Minimalism (AppTheme.dark, #000000, SourceSerif4 + Inter, AppGradients)
│   │   ├── utils/                          # uuid_v7.dart, wire_mappers.dart, ru_formatters.dart
│   │   └── widgets/                        # Editorial design-system components (see docs/DESIGN_SYSTEM_INVENTORY.md)
│   └── features/
│       ├── onboarding/                     # presentation/
│       ├── auth/                           # domain/, data/, presentation/
│       ├── placement/                      # domain/, data/, presentation/
│       ├── learn/                          # domain/, data/, presentation/
│       ├── lesson/                         # domain/, data/, presentation/
│       ├── reading/                        # domain/, data/, presentation/
│       ├── vocab/                          # domain/, data/, presentation/
│       ├── league/                         # domain/, data/, presentation/
│       ├── profile/                        # domain/, data/, presentation/
│       └── sync/                           # domain/, data/, presentation/
└── test/
    ├── database/                           # Drift NativeDatabase.memory() + Windows sqlite3 bootstrap
    ├── bloc/                               # bloc_test with fake repositories
    ├── pbt/                                # glados property-based tests
    └── widgets/                            # 4-tab nav, ErrorBannerPresenter, zero-jargon UI checks
```

---

## 3. Clean Architecture Import Boundaries

Enforced statically by `scripts/verify_mobile_gates.py` (do **NOT** add `import_lint`, which conflicts with `drift_dev`'s `analyzer` constraint):

1. `features/*/domain/**`: MUST NOT import `package:flutter/**`, `package:dio/**`, `package:drift/**`, `package:flutter_secure_storage/**`, `package:go_router/**`, `core/database/**`, `core/network/**`, `features/*/data/**`, or `features/*/presentation/**`.
2. `features/*/presentation/**`: MUST NOT import `package:dio/**`, `package:drift/**`, `package:sqlite3/**`, `package:flutter_secure_storage/**`, `core/database/**`, `core/network/**`, `core/security/**`, or `features/*/data/**`.
3. `features/*/data/**`: MUST NOT import `package:flutter/material.dart`, `package:flutter_bloc/**`, or `features/*/presentation/**`.

---

## 4. Drift SQL-First Schema Workflow

Whenever the local SQLite schema changes:
1. Edit `contracts/client_sqlite_schema.sql` first (single source of truth for all 16 tables).
2. Mirror the DDL statements (excluding `PRAGMA` lines) 1:1 into `mobile/lib/core/database/schema.drift`.
3. Run `make verify-contracts` to confirm contract parity.
4. Run `make verify-mobile-codegen` to regenerate Drift outputs under `lib/core/database/`.
5. Verify with `make verify-mobile-tests` (`NativeDatabase.memory()` with `PRAGMA foreign_keys = ON;`).

---

## 5. Mandatory Dart 3.14+ Idioms

Use Primary Constructors, `sealed class` hierarchies with exhaustive `switch`, pattern-matching `fromJson` returning `Result<T, AppFailure>`, and Dot Shorthands. Keep production Dart files free of comments and docstrings:

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/wire_mappers.dart';

final class const GrammarTopicItem({
  required final String id,
  required final String code,
  required final String title,
  required final CefrLevel cefrLevel,
  required final double mastery,
  required final List<String> weakPrerequisiteCodes,
}) {
  static Result<GrammarTopicItem, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'code': final String code,
      'title': final String title,
      'cefr_level': final String rawLevel,
      'mastery': final num mastery,
      'weak_prerequisite_codes': final List<Object?> rawWeak,
    }) {
      final level = WireMappers.cefrFromWire(rawLevel);
      if (level == null) {
        return Err(AppFailure.validation());
      }
      final weakCodes = [
        for (final item in rawWeak)
          if (item case final String s) s,
      ];
      return Ok(
        GrammarTopicItem(
          id: id,
          code: code,
          title: title,
          cefrLevel: level,
          mastery: mastery.toDouble(),
          weakPrerequisiteCodes: weakCodes,
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

sealed class const LearnState();

final class const LearnLoading() extends LearnState;

final class const LearnReady(final List<GrammarTopicItem> topics)
    extends LearnState;

final class const LearnError(final AppFailure failure) extends LearnState;

abstract interface class LearnRepository() {
  Future<Result<List<GrammarTopicItem>, AppFailure>> loadGrammarTopics();
}

final class LearnCubit(final LearnRepository _repository)
    extends Cubit<LearnState> {
  this : super(const LearnLoading());

  Future<void> refresh() async {
    emit(const LearnLoading());
    final result = await _repository.loadGrammarTopics();
    switch (result) {
      case Ok(value: final topics):
        emit(LearnReady(topics));
      case Err(:final failure):
        emit(LearnError(failure));
    }
  }
}
```

---

## 6. Hard Negative Bans

1. **FORBIDDEN packages**: `freezed`, `freezed_annotation`, `json_serializable`, `json_annotation`, `sqflite`, `sqflite_common_ffi`, `hive`, `hive_flutter`, `isar`, `objectbox`, `mockito`, `mocktail`, `riverpod`, `flutter_riverpod`, `hooks_riverpod`, `get`, `get_it`, `import_lint`, `flutter_map`, `geolocator`, `health`, `pedometer`.
2. **FORBIDDEN linter suppressions**: `// ignore:` and `// ignore_for_file:` anywhere in `lib/` or `test/`.
3. **FORBIDDEN comments/docstrings**: Do not add inline comments, block comments, or docstrings in Dart code.
4. **FORBIDDEN type escapes**: No `dynamic` in `lib/` or `test/`; no `!` null-assertion operator in `lib/`.
5. **FORBIDDEN raw notifications**: Never call `ScaffoldMessenger.of(context).showSnackBar(...)`. Route every error through `ErrorBannerPresenter` according to `AppFailure.clientAction` from `contracts/error_catalog.json`.
6. **FORBIDDEN visual effects**: Follow `mobile/lib/DESIGN.md` (`AppTheme.dark`, OLED `#000000`). No `BoxShadow` on static cards, no `BackdropFilter` on static cards (allowed only on `FloatingTranslucentDock`), no decorative gradients outside `AppGradients` (`ambientWash`, `nightCatalog`, scrims, cluster glyphs/progress rings), no nested carditis, no hard `1px` dividers on immersive screens/feeds, no system emojis, no Material `Icons.*` (use `AppIcons` / `phosphor_flutter` only).
7. **FORBIDDEN client authority violations**: Never commit authoritative XP, gems, hearts, Elo, placement results, or lesson rewards locally as truth. Never sync `hearts` via `POST /api/v1/sync/crdt`. Always use RFC 9562 UUIDv7 (`Uuid().v7()`) for `Idempotency-Key` on all 16 non-exempt mutating endpoints.
8. **FORBIDDEN desktop/web runners**: Never generate `macos/`, `windows/`, `linux/`, or `web/` directories under `mobile/`.

---

## 7. Local Verification Checklist

Run every gate in order before reporting work done:

```bash
make verify-contracts
make verify-core-tests
make verify-mobile-codegen
make verify-mobile-gates
make verify-mobile-static
make verify-mobile-tests
```

`make verify-mobile-static` checks formatting strictly on hand-authored Dart files and skips `*.g.dart`, `*.drift.dart`, and `lib/l10n/generated/**`. On Windows hosts running `flutter test` for `test/database/`, ensure `sqlite3.dll` is resolvable via `test/database/sqlite_test_bootstrap.dart` (`open.overrideFor(OperatingSystem.windows, ...)` / `SQLITE3_DLL_PATH`).
