# 03 — Offline Storage, Sync Protocol & `lingua_math_core` Reuse Specification

> **Target Audience**: Flutter Client Engineers, Offline Sync Engineers & Mobile AI Coding Agents.
> **Governing Contracts**: `contracts/client_sqlite_schema.sql`, `contracts/openapi.yaml`, `contracts/error_catalog.json`.
> **Companion Specs**: `specs/01-product-and-ux-spec.md`, `specs/02-mobile-flutter-architecture.md`, `BACKEND_AGENT_SPEC.md`.

---

## 1. Local Storage Topology (Drift SQLite 3 WAL + `FlutterSecureStorage`)

### 1.1 Split Storage Boundary
- **Relational Cache, Offline State & Outbox**: Drift SQLite 3 in WAL mode (`AppDatabase` backed by `mobile/lib/core/database/schema.drift`, mirrored 1:1 from `contracts/client_sqlite_schema.sql`).
- **Sensitive Session Credentials**: `FlutterSecureStorage` (Android Keystore / iOS Keychain) stores **exclusively** three keys:
  - `access_token` (short-lived HS256 JWT)
  - `refresh_token` (single-use rotated refresh token)
  - `device_fingerprint` (stable per-install identifier `4..128` chars sent on `register`, `login`, `refresh`, and `POST /api/v1/sync/crdt` as `device_id`)
- **Hard Security Invariant**: Authentication tokens and passwords are **never** written into SQLite, logs, crash dumps, or `SharedPreferences`.

### 1.2 Canonical 12-Table SQLite 3 WAL Schema
All 12 tables are kept strictly identical between `contracts/client_sqlite_schema.sql` and `mobile/lib/core/database/schema.drift`:

| # | Table Name | Purpose & Sync Direction |
| :--- | :--- | :--- |
| 1 | `local_user_profile` | Cached `UserProfileResponse` snapshot (CEFR level, hidden Elo/calibration metadata, hearts `0..5`, `last_heart_regen_at`, gems, XP, streak, freezes, interests, local goal display). Server-authoritative on refresh. |
| 2 | `local_vocab_items` | User's personal dictionary and SRS state (`stability`, `difficulty_fsrs`, `easiness_factor`, `interval_days`, `repetition`, `lapse_count`, `consecutive_failures`, `is_leech`, `last_reviewed_at`, `next_review_at`, `updated_at`, local dirty flag for offline reviews). Bidirectional via `/vocab` and `/sync/crdt`. |
| 3 | `cached_knowledge_nodes` | Read-through cache of the 10 curriculum grammar topics (`id`, `code`, `title`, `cefr_level`). Server -> Client. |
| 4 | `cached_knowledge_prerequisites` | Directed prerequisite edges (`prerequisite_code`, `target_code`) powering local weak-topic hints. Server -> Client. |
| 5 | `local_knowledge_mastery` | Per-topic mastery (`0.0..1.0`) and cached `weak_prerequisite_codes` from `GET /api/v1/lessons/grammar`. Server -> Client (or queued `PUT /api/v1/lessons/grammar/{topic_code}`). |
| 6 | `cached_exercises` | Cached exercise payloads (`exercise_type`, `topic`, `question`, `distractors_json`, `difficulty_elo`, `cefr_level`) referenced by active or recently loaded lessons. Server -> Client. |
| 7 | `local_lesson_sessions` | Active lesson session mirror (`state`, `current_index`, `remaining_hearts`, `combo_streak`, `correct_count`, `has_used_silence_forgiveness`, `freeze_expires_at`, `accuracy_ratio`, `xp_earned`, `hearts_lost`, timestamps) for process-death resume. Server-authoritative. |
| 8 | `local_lesson_session_items` | Ordered 7-slot exercise list (`slot_index 0..6`, `lesson_id`, `exercise_id`) linked by FK to `local_lesson_sessions` and `cached_exercises`. |
| 9 | `cached_quests` | Daily quests snapshot (`action_type`, `target_amount`, `current_amount`, `reward_gems`, `is_completed`, `reward_claimed`, `expires_at`) from `GET /api/v1/economy/quests`. Server -> Client. |
| 10 | `cached_league_snapshot` | Active weekly league metadata (`league_id`, `tier`, thresholds, `cycle_ends_at`) and ranked participants (`1..30`, `zone`) from `GET /api/v1/economy/league`. Server -> Client. |
| 11 | `local_crdt_counters` | Per-device monotonic offline accumulators (`device_id`, `xp_delta`, `gems_delta`, `updated_at`) staged exclusively for `POST /api/v1/sync/crdt`. Never stores `hearts`. |
| 12 | `offline_mutation_outbox` | Durable causal FIFO queue (`outbox_id`, `idempotency_key` UUIDv7, `method`, `path`, `payload_json`, `status`, `retry_count`, `next_retry_at`, `last_error_code`, `created_at`). Client -> Server. |

---

## 2. Deterministic Logout, `force_logout` & Account Erasure Wipe Protocol

Whenever any of the following occur:
- user taps «Выйти из аккаунта» (`POST /api/v1/auth/logout`),
- user confirms «Удалить аккаунт» (`DELETE /api/v1/auth/me` with UUIDv7 `Idempotency-Key`), or
- any API call returns a `force_logout` error (`AUTH_TOKEN_MISSING`, `AUTH_TOKEN_INVALID`, `AUTH_REFRESH_INVALID`, `AUTH_REFRESH_REUSE_DETECTED`, `USER_NOT_FOUND`),

`LocalWipeService.wipeAll()` executes this exact ordered sequence:

1. **Halt background workers**: Stop `OutboxDispatcher` and cancel all pending backoff timers and in-flight pollers.
2. **Clear secure storage**: Delete `access_token` and `refresh_token` from `FlutterSecureStorage` (on `DELETE /api/v1/auth/me`, also rotate/clear `device_fingerprint`).
3. **Atomic SQLite wipe**: Inside a single Drift `transaction(...)`, execute `DELETE FROM` across all 12 tables in child-first FK order:
   1. `local_lesson_session_items`
   2. `local_lesson_sessions`
   3. `cached_exercises`
   4. `cached_knowledge_prerequisites`
   5. `local_knowledge_mastery`
   6. `cached_knowledge_nodes`
   7. `local_vocab_items`
   8. `cached_quests`
   9. `cached_league_snapshot`
   10. `local_crdt_counters`
   11. `offline_mutation_outbox`
   12. `local_user_profile`
4. **Reclaim disk & WAL pages** (outside the transaction):
   ```sql
   PRAGMA wal_checkpoint(TRUNCATE);
   VACUUM;
   ```
5. **Reset app state**: Reset all feature Cubits/BLoCs to initial unauthenticated state and replace navigation stack with `/auth`.

---

## 3. `OutboxDispatcher` 5-State FSM & Retry Semantics

### 3.1 FSM States & Transitions
`OutboxDispatcher` (`features/sync/data/outbox_dispatcher.dart`) drains `offline_mutation_outbox` strictly in **causal FIFO order** by ascending `outbox_id` (head-of-line causal barrier: row `N+1` never dispatches while row `N` is `pending` or `in_flight`).

```text
[idle]
  |-- enqueue / connectivity restored / app resume --> [draining]
[draining]
  |-- queue empty -----------------------------------> [idle]
  |-- transient error / 409 IN_FLIGHT / 503 ---------> [backing_off]
  |-- 401 AUTH_TOKEN_EXPIRED ------------------------> [auth_paused]
  |-- no network / connectionError ------------------> [offline_paused]
[backing_off]
  |-- jittered backoff timer fires ------------------> [draining]
  |-- network lost ----------------------------------> [offline_paused]
[auth_paused]
  |-- AuthRefreshInterceptor refresh succeeds -------> [draining]
  |-- force_logout / refresh fails ------------------> LocalWipeService.wipeAll() -> [idle]
[offline_paused]
  |-- connectivity restored / manual retry ----------> [draining]
```

### 3.2 Idempotency-Key Preservation & Backoff Formula
- **UUIDv7 Generation**: When a user action is enqueued, generate `idempotency_key = Uuid().v7()` **once** and store it in `offline_mutation_outbox.idempotency_key`. Every retry of that row MUST reuse the exact stored `idempotency_key` and canonical `payload_json`.
- **Exponential Backoff with Full Jitter**:
  - `baseSeconds = min(1 * 2^retry_count, 300)` (caps at **5 minutes**).
  - `delay = Random().nextDouble() * baseSeconds`.
  - Persist `next_retry_at` and incremented `retry_count` in SQLite before transitioning to `backing_off`.

### 3.3 Deterministic Response Handling

| HTTP / Error Code | `client_action` | `OutboxDispatcher` Action |
| :--- | :--- | :--- |
| `2xx` (`200`, `201`, `204`) | — | Delete outbox row (or mark `completed`), reconcile server response into Drift tables, advance to next `outbox_id`. |
| `409 IDEMPOTENCY_IN_FLIGHT` | `queue_retry` | Keep row `pending` with the **same** `idempotency_key`, transition to `backing_off`. |
| `503 DATABASE_UNAVAILABLE` | `queue_retry` | Keep row `pending` with the **same** `idempotency_key`, transition to `backing_off`. |
| `429 RATE_LIMIT_EXCEEDED` / `500 INTERNAL_SERVER_ERROR` | `show_banner` (retryable) | Keep row `pending` with the **same** `idempotency_key`, transition to `backing_off`. |
| Network timeout / offline | `queue_retry` | Keep row `pending`, transition to `offline_paused`; UI shows unobtrusive offline indicator. |
| `401 AUTH_TOKEN_EXPIRED` | `refresh_token` | Transition to `auth_paused`; await single-flight refresh; retry head row on success. |
| `401 AUTH_REFRESH_REUSE_DETECTED` / `force_logout` | `force_logout` | Stop dispatcher, run `LocalWipeService.wipeAll()`, redirect to `/auth`. |
| `409 IDEMPOTENCY_KEY_PAYLOAD_MISMATCH` | `none` | Mark row `failed_permanent` (never retry), log `trace_id`, unblock subsequent rows. |
| `400 INVALID_IDEMPOTENCY_KEY` / `422 VALIDATION_ERROR` | `none` / `show_inline` | Mark row `failed_permanent` (payload/key bug), log `trace_id`, unblock queue. |

---

## 4. Offline CRDT Sync Contract (`POST /api/v1/sync/crdt`)

Offline vocabulary reviews and offline XP/gem staging merge into PostgreSQL exclusively through `POST /api/v1/sync/crdt` (requires UUIDv7 `Idempotency-Key` and `Authorization: Bearer <jwt>`):

### 4.1 Request & Response Contract
- **Request payload**:
  - `device_id`: `device_fingerprint` from `FlutterSecureStorage` (`4..128` chars).
  - `xp_g_counter`: `Map<String, int>` of non-negative integer deltas keyed by `device_id` (from `local_crdt_counters`).
  - `gems_g_counter`: `Map<String, int>` of non-negative integer deltas keyed by `device_id` (from `local_crdt_counters`).
  - `vocab_updates`: list of locally modified rows from `local_vocab_items`, each containing:
    `word`, `translation`, `stability` (`> 0`), `difficulty_fsrs` (`1.0..10.0`), `easiness_factor` (`>= 1.3`), `interval_days`, `repetition`, `lapse_count`, `consecutive_failures`, `is_leech`, `last_reviewed_at`, `next_review_at`, `updated_at`.
- **Server merge guarantees**:
  - Positive G-Counter deltas are recorded as a single immutable `crdt_offline_sync` entry in PostgreSQL `economy_ledger`.
  - Each `vocab_updates` entry merges via LWW-Register (`last_reviewed_at` / `updated_at` wins; `is_leech = local || remote`; `lapse_count = max(local, remote)`).
- **Client reconciliation on `200 OK`**:
  - Update `local_user_profile` from the authoritative `balance: EconomyBalanceResponse`.
  - Reset/subtract only the flushed counters in `local_crdt_counters` and clear dirty flags on synced `local_vocab_items` inside a single Drift transaction.
  - On `409 CRDT_SYNC_CONFLICT`: reload authoritative server state (`GET /api/v1/economy/balance` + `GET /api/v1/vocab`), clear invalid negative/stale local counters, and show banner via `ErrorBannerPresenter`.

### 4.2 Hard Invariant: Hearts Are NEVER Synced via CRDT
- `hearts` (`0..5`) are bounded state, not a grow-only counter, and **must never** be summed or mutated via `POST /api/v1/sync/crdt`.
- Authoritative heart updates come exclusively from:
  - lesson evaluation / refill responses (`/lessons/{id}/answer`, `/lessons/{id}/pronunciation`, `/lessons/{id}/refill`),
  - shop refill (`POST /api/v1/economy/shop/hearts`), and
  - regeneration sync (`POST /api/v1/economy/hearts/regen` with optional `client_timestamp`, subject to the server's `> 120s` forward clock-drift check returning `400 CLOCK_TAMPERING_DETECTED`).

---

## 5. Autonomous `packages/lingua_math_core` Reuse & Server-Authority Boundary

### 5.1 Repository Autonomy Rule
- `lingua_math_core` is copied and maintained inside this repository at **`Lingaback/packages/lingua_math_core`** (removing `resolution: workspace` from its `pubspec.yaml` so it resolves cleanly as a standalone local path package).
- `mobile/pubspec.yaml` MUST reference it strictly as:
  ```yaml
  lingua_math_core:
    path: ../packages/lingua_math_core
  ```
- Referencing any external repository directory outside `Lingaback` (any relative path escaping the repository root) is **strictly forbidden** and blocked by `scripts/verify_mobile_gates.py`.

### 5.2 Module-by-Module Reuse Matrix (`lingua_math_core.dart`)
Every export in `packages/lingua_math_core/lib/lingua_math_core.dart` falls into exactly one of two authority classes:

#### A. Reused on Mobile Client (Offline Preview, Local UX & Offline SRS Staging)

| `lingua_math_core` File | Exported Classes / Enums | Client Usage & Authority Limit |
| :--- | :--- | :--- |
| `src/string_metrics/text_normalizer.dart` | `TextNormalizer` | Local whitespace/case/punctuation normalization before display comparison. |
| `src/string_metrics/damerau_levenshtein_matcher.dart` | `DamerauLevenshteinMatcher`, `StringMatchResult` | Instant client-side input feedback/preview only; server answer endpoint remains authoritative for XP, Elo, and hearts. |
| `src/srs/sm2_fsrs_hybrid_engine.dart`, `src/srs/srs_scheduler.dart`, `src/srs/leech_detector.dart`, `src/srs/objective_quality_grader.dart` | `Sm2FsrsHybridEngine`, `SrsScheduler`, `SrsEngineMode`, `LeechDetector`, `ObjectiveQualityGrader`, `GradedRecallResult` | Offline vocabulary review scheduling in `local_vocab_items` when the device has no network; staged reviews are later merged on the server via `POST /api/v1/sync/crdt`. |
| `src/sync_crdt/crdt_state_merger.dart` | `CrdtStateMerger` | Optimistic local merge between cached server snapshot and pending offline `VocabItemDomainModel` / `UserDomainModel` deltas (never merges `hearts`). |
| `src/lesson_optimizer/grammar_knowledge_graph.dart` | `GrammarKnowledgeGraph` | Computing friendly local «Сначала лучше освежить: ...» recommendations from `cached_knowledge_nodes`, `cached_knowledge_prerequisites`, and `local_knowledge_mastery`. |
| `src/models/cefr_level.dart` | `CefrLevel` (`fromElo`, `minElo`, `maxEloExclusive`) | Computing visual CEFR level band progress (`0.0..1.0`) for `/profile` without exposing numeric ratings in UI. |
| `src/gamification/heart_regen_engine.dart` | `HeartRegenEngine` | Display-only countdown timer («+1 через ЧЧ:ММ») between server refreshes. Never unlocks a lesson locally without server confirmation. |
| `src/models/local_date.dart`, `src/models/*` | `LocalDate`, `ExerciseType`, `QuestActionType`, `LeagueTier`, `LeagueZone`, `SubscriptionTier`, `UserDomainModel`, `VocabItemDomainModel`, `ExerciseDomainModel`, `QuestDomainModel`, `LeagueDomainModel`, `LeaderboardEntry`, `PronunciationEvaluationResult` | Shared immutable value objects and domain models mapped through `core/utils/wire_mappers.dart`. |

#### B. Server-Authoritative ONLY (NEVER Commit Locally as Truth)

| `lingua_math_core` File | Exported Classes / Enums | Why Server-Only |
| :--- | :--- | :--- |
| `src/elo/elo_irt_calculator.dart` | `EloIrtCalculator` | Authoritative Elo/IRT updates happen only on FastAPI during placement and lessons. |
| `src/elo/exercise_difficulty_estimator.dart` | `ExerciseDifficultyEstimator` | Exercise Elo difficulty is owned by PostgreSQL curriculum data. |
| `src/elo/placement_test_engine.dart` | `PlacementTestEngine`, `PlacementTestState`, `PlacementTestAnswer` | Adaptive question selection and final CEFR assignment are executed by `/api/v1/placement/*`. |
| `src/lesson_optimizer/flow_channel_lesson_builder.dart` | `FlowChannelLessonBuilder` | 7-slot Flow-Channel lesson assembly is owned by `POST /api/v1/lessons/generate`. |
| `src/fsm/lesson_state_machine.dart`, `src/fsm/lesson_state.dart` | `LessonStateMachine`, `LessonState`, `LessonEvent`, `LessonSideEffect`, `LessonStepResult` | Lesson transitions, heart deductions, silence forgiveness, and completion rewards are persisted and validated server-side. |
| `src/gamification/xp_calculator.dart` | `XpCalculator` | Authoritative XP awards are appended to `economy_ledger` by the server. |
| `src/gamification/shop_economy_engine.dart` | `ShopEconomyEngine` | Gem deductions and heart/freeze purchases require PostgreSQL `FOR NO KEY UPDATE` row locks + `economy_ledger`. |
| `src/gamification/streak_evaluator.dart` | `StreakEvaluator`, `StreakEvaluationResult` | Streak increments and freeze consumption are evaluated against server UTC dates. |
| `src/gamification/quest_progress_tracker.dart` | `QuestProgressTracker`, `QuestClaimResult` | Quest completion and gem reward minting are server-side ledger transactions. |
| `src/gamification/league_leaderboard_calculator.dart` | `LeagueLeaderboardCalculator`, `LeagueResolutionResult` | Weekly league rankings and promotion/relegation zones require global multi-user state. |
| `src/time/anti_cheat_time_validator.dart`, `src/time/clock_provider.dart` | `AntiCheatTimeValidator`, `TrustedTimeSnapshot`, `ClockProvider`, `SystemClockProvider`, `ControllableVirtualClock` | Clock tampering (`> 120s` drift) is enforced strictly on the server (`POST /api/v1/economy/hearts/regen`). |

### 5.3 Wire-Name Mapper Contract (`core/utils/wire_mappers.dart`)
`lingua_math_core` uses Dart camelCase enum values, while `contracts/openapi.yaml` and `contracts/client_sqlite_schema.sql` use snake_case / uppercase CEFR wire strings. All serialization and deserialization MUST pass through exhaustive `switch` mappers in `mobile/lib/core/utils/wire_mappers.dart`:

| Dart Enum (`lingua_math_core`) | Dart Values | OpenAPI / SQLite Wire Values |
| :--- | :--- | :--- |
| `ExerciseType` | `matchingPairs`, `multipleChoice`, `wordOrder`, `fillBlank`, `listening`, `translation`, `speaking` | `"matching_pairs"`, `"multiple_choice"`, `"word_order"`, `"fill_blank"`, `"listening"`, `"translation"`, `"speaking"` |
| `CefrLevel` | `a1`, `a2`, `b1`, `b2`, `c1`, `c2` | `"A1"`, `"A2"`, `"B1"`, `"B2"`, `"C1"`, `"C2"` |
| `QuestActionType` | `earnXp`, `completeLessons`, `perfectAnswers`, `speakWords` | `"earn_xp"`, `"complete_lessons"`, `"perfect_answers"`, `"speak_words"` |
| `SrsEngineMode` | `fsrs6`, `sm2` | `"fsrs6"`, `"sm2"` |
| `LeagueTier` | `bronze`, `silver`, `gold`, `sapphire`, `ruby`, `emerald`, `amethyst`, `pearl`, `obsidian`, `diamond` | Identical lowercase strings (`"bronze"`..`"diamond"`) |
| `LeagueZone` | `promotion`, `safe`, `relegation` | Identical lowercase strings (`"promotion"`, `"safe"`, `"relegation"`) |
| `SubscriptionTier` | `free`, `basic`, `premium` | Identical lowercase strings (`"free"`, `"basic"`, `"premium"`) |
