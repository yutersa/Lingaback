# Yazykoved (Lingaback) Backend Spec (AI Agent Reference)

**Scope:** Complete contract-first HTTP/PostgreSQL integration specification for `Lingaback` (Python 3.15, FastAPI, asyncpg, PostgreSQL 19 with native `uuidv7()` & Neon PgBouncer support, Alembic, Argon2id, HS256 PyJWT, FSRS-6/SM-2, Elo-Rasch CAT, Flow-Channel Lesson FSM, immutable Economy Ledger, Offline CRDT vocab sync). Source-of-truth artifacts: `contracts/openapi.yaml` (33 paths, 36 operations), `contracts/error_catalog.json` (41 error codes), `contracts/schema_yazykoved.sql` (24 public tables + `backend_internal.mutation_receipts`, 11 ENUMs, 2 triggers, zero extensions required).

---

## 1. Runtime, Deployment & Quality Gates

- **Base URL:** `http://127.0.0.1:8000` (Swagger UI: `/docs`, OpenAPI 3.1.0: `/openapi.json`, probes: `GET /healthz`, `GET /readyz`).
- **Docker Compose stack (`db` PostgreSQL 19 -> `migrate` Alembic -> `api` multi-worker Uvicorn):**
  ```powershell
  Copy-Item .env.example .env
  docker compose up -d --build
  ```
- **Multi-worker runtime command (`backend/Dockerfile`):**
  `uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers ${WEB_CONCURRENCY:-2} --proxy-headers --no-access-log`
- **Local dev & quality gate commands:**
  ```powershell
  uv run --with pyyaml python scripts/verify_contracts.py
  uv run --locked --directory backend ruff check app tests
  uv run --locked --directory backend ruff format --check app tests
  uv run --locked --directory backend basedpyright --level error
  uvx --python 3.14 semgrep --metrics=off --disable-version-check --config backend/.semgrep.yml --error backend/app
  uv run --locked --directory backend pytest -v
  ```
- **Environment variables (`.env.example` & `app/config.py`):**

| Variable | Default / Required | Purpose |
|---|---|---|
| `DATABASE_URL` | `postgresql://yazykoved:...@127.0.0.1:5432/yazykoved` | Runtime asyncpg DSN (supports Neon `-pooler` + `?sslmode=require&channel_binding=require`; `TEST_DATABASE_URL` overrides in integration tests) |
| `MIGRATION_DATABASE_URL` | `None` (falls back to `DATABASE_URL`) | Direct (unpooled) Neon PostgreSQL 19 DSN for `alembic upgrade head` |
| `COMPOSE_DATABASE_URL` | `postgresql://yazykoved:...@db:5432/yazykoved` | In-container DSN for `migrate` and `api` |
| `DB_POOL_MIN_SIZE` / `DB_POOL_MAX_SIZE` | `2` (`0..100`) / `10` (`1..200`) | asyncpg pool bounds (use `0` for Neon serverless scale-to-zero) |
| `DB_STATEMENT_CACHE_SIZE` | Auto (`0` for `-pooler`, else `100`) | Prepared statement cache; auto-disabled for Neon PgBouncer transaction pooling |
| `POSTGRES_HOST_PORT` | `5432` | Host loopback port mapped to PostgreSQL 19 container |
| `JWT_SECRET_KEY` | **Required** (`>= 32` UTF-8 bytes) | HS256 signing key (`iss="yazykoved-api"`, `aud="yazykoved-client"`) |
| `JWT_ACCESS_TOKEN_TTL_SECONDS` | `900` (`60..86400`) | Access JWT lifetime |
| `JWT_REFRESH_TOKEN_TTL_DAYS` | `30` (`1..365`) | Refresh session lifetime in `auth_refresh_sessions` |
| `CORS_ALLOWED_ORIGINS` | `["http://127.0.0.1:3000","http://localhost:3000"]` | Allowed origins (`Authorization`, `Content-Type`, `Idempotency-Key`, `X-Request-Id`) |
| `WEB_CONCURRENCY` | `2` (`1..32`) | Uvicorn worker count (safe: zero in-memory session state) |
| `API_HOST_PORT` | `8000` | Host port bound to `127.0.0.1` |
| `APP_ENV` / `LOG_LEVEL` | `development` / `INFO` | `development\|staging\|production\|test`; `DEBUG..CRITICAL` |
| `ERROR_CATALOG_PATH` | `/app/contracts/error_catalog.json` | Path to canonical `error_catalog.json` |

---

## 2. Auth Lifecycle, Idempotency & Error Protocol

### 2.1 JWT Authentication & Refresh Family Rotation
- **Access token (`Authorization: Bearer <jwt>`):** Short-lived HS256 JWT containing required claims `sub` (user UUID), `sid` (session UUID), `fp` (device fingerprint), `exp`, `iat`, `iss`, `aud`. Protected endpoints validate both signature and live DB row in `auth_refresh_sessions` (`revoked_at IS NULL AND expires_at > NOW()`).
- **Refresh rotation (`POST /api/v1/auth/refresh`):** Single-use refresh token stored as SHA-256 `token_hash` under a `family_id`. Rotating marks the old session `revoked_at = NOW(), replaced_by = <new_id>` and issues a new pair. Replaying any rotated token returns `401 AUTH_REFRESH_REUSE_DETECTED` and revokes the **entire `family_id`** (blocking both the new refresh token and its access JWT).
- **Logout (`POST /api/v1/auth/logout`):** Revokes the target refresh session (`204`).
- **Account Erasure (`DELETE /api/v1/auth/me`):** Requires `Idempotency-Key`. Sets `SET LOCAL yazykoved.allow_ledger_delete = 'true'` inside the transaction so `DELETE FROM users` cascades `economy_ledger` cleanly, returning `204` and replaying idempotently.

### 2.2 Idempotency-Key Rules (UUIDv7)
- Every mutating (`POST`/`PUT`/`PATCH`/`DELETE`) operation requires header `Idempotency-Key: <UUIDv7>` **except** `loginAccount` (`POST /api/v1/auth/login`), `refreshAccessToken` (`POST /api/v1/auth/refresh`), and `logoutSession` (`POST /api/v1/auth/logout`).
- Non-UUID, missing, or non-v7 UUID (e.g. UUIDv4) fails immediately with `400 INVALID_IDEMPOTENCY_KEY`.
- Backed by `backend_internal.mutation_receipts` (`PRIMARY KEY (scope, key)`, 24h TTL) plus PostgreSQL `pg_try_advisory_xact_lock`.
  - Same key + same operation + identical SHA-256 canonical payload -> replays stored response without re-executing side effects.
  - Same key + different operation or payload -> `409 IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`.
  - Concurrent duplicate in flight -> `409 IDEMPOTENCY_IN_FLIGHT` (`retryable: true`).

### 2.3 Canonical Error Envelope & Catalog
Every error response sets header `X-Request-Id: <trace_id>` and returns JSON:
```ts
type ErrorResponse = {
  error_code: string;
  message: string; // Russian UI-ready text from contracts/error_catalog.json
  details: Array<{ field: string; issue: string }>;
  trace_id: string; // equals X-Request-Id header
  timestamp: string; // ISO-8601 UTC
};
```

| HTTP | Error Codes (`client_action` in parentheses) |
|---|---|
| `400` | `INVALID_IDEMPOTENCY_KEY` (`none`), `CLOCK_TAMPERING_DETECTED` (`show_banner`) |
| `401` | `AUTH_INVALID_CREDENTIALS` (`show_inline`), `AUTH_TOKEN_EXPIRED` (`refresh_token`, retryable), `AUTH_TOKEN_MISSING` / `AUTH_TOKEN_INVALID` / `AUTH_REFRESH_INVALID` / `AUTH_REFRESH_REUSE_DETECTED` (`force_logout`) |
| `404` | `ROUTE_NOT_FOUND` (`none`), `USER_NOT_FOUND` (`force_logout`), `VOCAB_NOT_FOUND` / `PLACEMENT_NOT_FOUND` / `GRAMMAR_TOPIC_NOT_FOUND` / `LESSON_NOT_FOUND` / `LEAGUE_NOT_FOUND` (`show_banner`) |
| `405` / `422` | `METHOD_NOT_ALLOWED` (`none`), `VALIDATION_ERROR` (`show_inline`), `LESSON_INSUFFICIENT_EXERCISES` (`show_banner`) |
| `409` | `IDEMPOTENCY_KEY_PAYLOAD_MISMATCH` (`none`), `IDEMPOTENCY_IN_FLIGHT` (`queue_retry`, retryable), `AUTH_EMAIL_ALREADY_EXISTS` / `VOCAB_ALREADY_EXISTS` (`show_inline`), `PLACEMENT_ALREADY_FINISHED` / `LESSON_INVALID_STATE_TRANSITION` / `LESSON_HEARTS_EXHAUSTED` / `INSUFFICIENT_GEMS` / `HEARTS_ALREADY_FULL` / `STREAK_FREEZE_LIMIT_REACHED` / `CRDT_SYNC_CONFLICT` (`show_banner`) |
| `429` / `5xx` | `RATE_LIMIT_EXCEEDED` (`show_banner`, retryable), `INTERNAL_SERVER_ERROR` (`show_banner`, retryable), `DATABASE_UNAVAILABLE` (`queue_retry`, retryable) |

---

## 3. Economy Ledger, Hearts Locking & CRDT Invariants

- **Append-only `economy_ledger`:** `trg_economy_ledger_immutable` (`BEFORE UPDATE OR DELETE`) rejects all `UPDATE` and direct `DELETE` with SQLSTATE `23500` (`integrity_constraint_violation`), unless `SET LOCAL yazykoved.allow_ledger_delete = 'true'` is set inside the erasing transaction.
- **Trigger-synced balances:** `trg_economy_ledger_sync_balance` (`AFTER INSERT ON economy_ledger`) atomically applies `gems_delta`, `xp_delta`, `streak_freezes_delta` onto `users`. DB `CHECK` constraints (`gems >= 0`, `total_xp >= 0`, `streak_freezes BETWEEN 0 AND 2`) + `SELECT ... FROM users WHERE id = $1 FOR NO KEY UPDATE` guarantee zero double-spend under concurrency.
- **Shop & Reward Constants:** Lesson completion grants `+25` gems + accumulated exercise XP (`+25` completion bonus if `correct_count > 0`); heart refill costs `100` gems (restores hearts to `5`); streak freeze costs `200` gems (cap `2`).
- **Bounded `hearts` (never in ledger):** Clamped `0..5` on `users` with 4-hour regeneration (`HeartRegenEngine`). `POST /api/v1/economy/hearts/regen` locks the user row `FOR NO KEY UPDATE` and rejects client timestamps drifting `> 120s` ahead of server UTC (`400 CLOCK_TAMPERING_DETECTED`).
- **CRDT Offline Sync (`POST /api/v1/sync/crdt`):**
  - Additive G-Counters (`xp_g_counter`, `gems_g_counter`, non-negative ints per device) are written as a single `crdt_offline_sync` row in `economy_ledger`.
  - `vocab_updates` merge via LWW-Register (`CrdtStateMerger`: latest `last_reviewed_at` / `updated_at` wins; `is_leech` is logical OR; `lapse_count` is `max`).
  - `hearts` are **never** modified by CRDT sync or additive summing.

---

## 4. Shared Enums & Core Response Schemas

```ts
type CefrLevel = "A1" | "A2" | "B1" | "B2" | "C1" | "C2";
type SubscriptionTier = "free" | "basic" | "premium";
type ExerciseType =
  | "matching_pairs" | "multiple_choice" | "word_order"
  | "fill_blank" | "listening" | "translation" | "speaking";
type LessonState =
  | "loading" | "in_progress" | "feedback_good"
  | "feedback_bad" | "game_over" | "completed";
type QuestActionType = "earn_xp" | "complete_lessons" | "perfect_answers" | "speak_words";
type LeagueTier =
  | "bronze" | "silver" | "gold" | "sapphire" | "ruby"
  | "emerald" | "amethyst" | "pearl" | "obsidian" | "diamond";
type LeagueZone = "promotion" | "safe" | "relegation";
type EconomyOperationType =
  | "lesson_reward" | "quest_reward" | "shop_heart_refill"
  | "shop_streak_freeze" | "streak_freeze_consumed" | "crdt_offline_sync" | "admin_adjustment";
type SrsAlgorithmMode = "fsrs6" | "sm2";
```

Core objects referenced below:
- **`UserProfileResponse`:** `{ id, email, display_name, native_language, target_language, current_level, elo_rating (100..3000), calibration_exercises_completed, hearts (0..5), last_heart_regen_at, gems, total_xp, daily_xp_earned, daily_goal_xp, current_streak, longest_streak, last_activity_date, streak_freezes (0..2), subscription_tier, interests: string[], created_at, updated_at }`
- **`AuthSessionResponse`:** `{ access_token, refresh_token, token_type: "bearer", expires_in_seconds, user: UserProfileResponse }`
- **`VocabItemResponse`:** `{ id, user_id, word, translation, stability, difficulty_fsrs, easiness_factor, interval_days, repetition, lapse_count, consecutive_failures, is_leech, last_reviewed_at, next_review_at, updated_at }`
- **`ExerciseSummary`:** `{ id, exercise_type, topic, question, distractors: string[], difficulty_elo, cefr_level }`
- **`LessonSessionResponse`:** `{ id, user_id, state: LessonState, current_index, remaining_hearts, combo_streak, correct_count, has_used_silence_forgiveness, freeze_expires_at, accuracy_ratio, xp_earned, hearts_lost, exercises: ExerciseSummary[7], started_at, completed_at }`
- **`EconomyBalanceResponse`:** `{ gems, total_xp, daily_xp_earned, daily_goal_xp, hearts, last_heart_regen_at, current_streak, longest_streak, streak_freezes, subscription_tier }`
- **`EconomyLedgerEntryResponse`:** `{ id, user_id, idempotency_key, operation_type, gems_delta, xp_delta, streak_freezes_delta, reference_entity_type, reference_entity_id, source_device_id, created_at }`

---

## 5. Complete Endpoint Reference (28 Paths, 30 Operations)

Legend: **Idem** = `Idempotency-Key` (UUIDv7) header (`Y` required, `—` not required). All endpoints except `/healthz`, `/readyz`, `register`, `login`, `refresh` require `Authorization: Bearer <jwt>`. Cross-user resource access always returns `404`.

### 5.1 Health (2)

| Method & Path | Idem | Request | Success Response | Errors |
|---|---|---|---|---|
| `GET /healthz` | — | — | `200` `{ status: "ok", service, timestamp }` | — |
| `GET /readyz` | — | — | `200` `{ status: "ready", database: "ok", timestamp }` | `503 DATABASE_UNAVAILABLE` |

### 5.2 Auth (6)

| Method & Path | Idem | Request Body | Success Response | Key Errors |
|---|---|---|---|---|
| `POST /api/v1/auth/register` | Y | `{ email, password (8..128), display_name, device_fingerprint (4..128), native_language?="ru", target_language?="en", interests?=[] }` | `201` `AuthSessionResponse` | `400`, `409 AUTH_EMAIL_ALREADY_EXISTS`, `422`, `429` |
| `POST /api/v1/auth/login` | — | `{ email, password, device_fingerprint }` | `200` `AuthSessionResponse` | `401 AUTH_INVALID_CREDENTIALS`, `422`, `429` |
| `POST /api/v1/auth/refresh` | — | `{ refresh_token, device_fingerprint }` | `200` `AuthSessionResponse` | `401 AUTH_REFRESH_INVALID`, `AUTH_REFRESH_REUSE_DETECTED`, `429` |
| `POST /api/v1/auth/logout` | — | `{ refresh_token }` | `204` empty | `401`, `422` |
| `GET /api/v1/auth/me` | — | — | `200` `UserProfileResponse` | `401`, `404 USER_NOT_FOUND` |
| `DELETE /api/v1/auth/me` | Y | — | `204` empty (cascades ledger, replays idempotently) | `400`, `401`, `404`, `409` |

### 5.3 Vocab & SRS (3)

| Method & Path | Idem | Request / Query | Success Response | Key Errors |
|---|---|---|---|---|
| `GET /api/v1/vocab` | — | Query: `due_only?=false`, `limit?=50 (1..200)`, `offset?=0` | `200` `{ items: VocabItemResponse[], total }` | `401` |
| `POST /api/v1/vocab` | Y | `{ word (1..120), translation (1..200) }` | `201` `VocabItemResponse` | `400`, `401`, `409 VOCAB_ALREADY_EXISTS`, `422` |
| `POST /api/v1/vocab/{vocab_id}/review` | Y | `{ rating (1..4), algorithm?="fsrs6", desired_retention?=0.9 (0.7..0.99) }` | `200` `{ item: VocabItemResponse, algorithm, retrievability, scheduled_interval_days }` (5 consecutive failures -> `is_leech=true`) | `400`, `401`, `404 VOCAB_NOT_FOUND`, `409`, `422` |

### 5.4 Adaptive Placement CAT (3)

| Method & Path | Idem | Request Body | Success Response | Key Errors |
|---|---|---|---|---|
| `POST /api/v1/placement/start` | Y | `{ total_questions?=15 (1..30) }` | `201` `PlacementSessionResponse` (`{ id, user_id, questions_completed, total_questions, current_estimated_elo, current_target_difficulty, estimated_cefr_level, is_finished, answers_history, next_exercise, started_at, completed_at }`) | `400`, `401`, `409`, `422` |
| `GET /api/v1/placement/{session_id}` | — | — | `200` `PlacementSessionResponse` | `401`, `404 PLACEMENT_NOT_FOUND` |
| `POST /api/v1/placement/{session_id}/answer` | Y | `{ exercise_id, user_answer (max 500), response_time_seconds (0..600) }` | `200` `PlacementSessionResponse` (on completion persists `users.elo_rating` & `current_level`) | `400`, `401`, `404`, `409 PLACEMENT_ALREADY_FINISHED`, `422` |

### 5.5 Grammar DAG & Lesson FSM (8)

| Method & Path | Idem | Request Body | Success Response | Key Errors |
|---|---|---|---|---|
| `GET /api/v1/lessons/grammar` | — | — | `200` `{ nodes: [{ id, code, title, cefr_level, mastery, prerequisite_codes, weak_prerequisite_codes }], edges: [{ prerequisite_code, target_code }] }` (weak threshold `< 0.75`) | `401` |
| `PUT /api/v1/lessons/grammar/{topic_code}` | Y | `{ mastery (0.0..1.0) }` | `200` `{ node: GrammarNodeItem }` | `400`, `401`, `404 GRAMMAR_TOPIC_NOT_FOUND`, `409`, `422` |
| `POST /api/v1/lessons/generate` | Y | `{ corridor_margin?=100 (20..500) }` | `201` `LessonSessionResponse` (7 Flow-Channel slots, `>= 3` types, no 3 identical in a row) | `400`, `401`, `409 LESSON_HEARTS_EXHAUSTED`, `422 LESSON_INSUFFICIENT_EXERCISES` |
| `GET /api/v1/lessons/{lesson_id}` | — | — | `200` `LessonSessionResponse` | `401`, `404 LESSON_NOT_FOUND` |
| `POST /api/v1/lessons/{lesson_id}/answer` | Y | `{ user_answer (max 500), response_time_seconds (0..600) }` | `200` `{ is_correct, is_typo_accepted, feedback, xp_awarded, elo_delta, session: LessonSessionResponse }` (Cascade-1 Damerau–Levenshtein dist=1 when `len>=5` & morpheme preserved) | `400`, `401`, `404`, `409 LESSON_INVALID_STATE_TRANSITION`, `422` |
| `POST /api/v1/lessons/{lesson_id}/pronunciation` | Y | `{ accuracy_score (0..100), mispronounced_phonemes?=[], is_silent_or_noise?: bool\|null }` | `200` `LessonEvaluationResponse` (1st silent/noise on `speaking` keeps `in_progress` without heart loss and sets `has_used_silence_forgiveness=true`) | `400`, `401`, `404`, `409 LESSON_INVALID_STATE_TRANSITION`, `422` |
| `POST /api/v1/lessons/{lesson_id}/next` | Y | — | `200` `LessonSessionResponse` (advances slot, enters `game_over` if 0 hearts, or `completed` -> records `lesson_reward` in `economy_ledger` + updates quests & league) | `400`, `401`, `404`, `409 LESSON_INVALID_STATE_TRANSITION` |
| `POST /api/v1/lessons/{lesson_id}/refill` | Y | — | `200` `LessonSessionResponse` (spends 100 gems in `game_over`, restores 5 hearts, resumes `in_progress`) | `400`, `401`, `404`, `409 INSUFFICIENT_GEMS` / `LESSON_INVALID_STATE_TRANSITION` |

### 5.6 Economy, Quests & Weekly League (7)

| Method & Path | Idem | Request / Query | Success Response | Key Errors |
|---|---|---|---|---|
| `GET /api/v1/economy/balance` | — | — | `200` `EconomyBalanceResponse` | `401` |
| `GET /api/v1/economy/ledger` | — | Query: `limit?=50 (1..200)`, `offset?=0` | `200` `{ entries: EconomyLedgerEntryResponse[], total }` | `401` |
| `POST /api/v1/economy/hearts/regen` | Y | `{ client_timestamp?: ISO-8601\|null }` | `200` `{ hearts (0..5), hearts_restored, last_heart_regen_at, next_heart_in_seconds }` | `400 CLOCK_TAMPERING_DETECTED`, `401`, `409` |
| `POST /api/v1/economy/shop/hearts` | Y | — | `200` `{ ledger_entry: EconomyLedgerEntryResponse, balance: EconomyBalanceResponse }` (`-100` gems, hearts->`5`) | `400`, `401`, `409 INSUFFICIENT_GEMS` / `HEARTS_ALREADY_FULL` |
| `POST /api/v1/economy/shop/streak-freeze` | Y | — | `200` `{ ledger_entry, balance }` (`-200` gems, `+1` freeze, max `2`) | `400`, `401`, `409 INSUFFICIENT_GEMS` / `STREAK_FREEZE_LIMIT_REACHED` |
| `GET /api/v1/economy/quests` | — | — | `200` `{ quests: [{ id, action_type, target_amount, current_amount, reward_gems, is_completed, reward_claimed, expires_at }] }` | `401` |
| `GET /api/v1/economy/league` | — | — | `200` `{ league_id, tier, promotion_xp_threshold, relegation_xp_threshold, cycle_ends_at, participants: [{ user_id, display_name, weekly_xp, rank (1..30), zone, last_activity_at }] }` | `401`, `404 LEAGUE_NOT_FOUND` |

### 5.7 Offline CRDT Sync (1)

| Method & Path | Idem | Request Body | Success Response | Key Errors |
|---|---|---|---|---|
| `POST /api/v1/sync/crdt` | Y | `{ device_id (4..128), xp_g_counter: Record<string, int>=0, gems_g_counter: Record<string, int>=0, vocab_updates: Array<{ word, translation, stability>0, difficulty_fsrs (1..10), easiness_factor>=1.3, interval_days, repetition, lapse_count, consecutive_failures, is_leech, last_reviewed_at?, next_review_at, updated_at }> }` | `200` `{ merged_xp_delta, merged_gems_delta, merged_vocab_count, balance: EconomyBalanceResponse }` | `400`, `401`, `409 CRDT_SYNC_CONFLICT`, `422` |

---

## 6. Seeded Curriculum Data & Client Integration Rules

- **Seeded PostgreSQL Curriculum (`0001_initial_contract` / `schema_yazykoved.sql`):**
  - **10 Grammar DAG nodes (`knowledge_nodes`, 14 edges):** `present_simple` (A1), `adverbs_of_frequency` (A1), `present_continuous` (A1), `past_simple` (A2), `past_continuous` (A2), `present_perfect` (B1), `past_perfect` (B2), `conditionals_first` (B1), `conditionals_second` (B2), `passive_voice` (B2). Weak prerequisite threshold is `< 0.75`.
  - **21 Exercises (`exercises`):** Spanning Elo `700..2100` (`A1..C2`) across all 7 `ExerciseType` values and topics `daily`, `travel`, `business`, `culture`, `science`.
  - **Default League:** Active `bronze` league (`promotion_xp_threshold=500`, `relegation_xp_threshold=100`, 7-day cycle).
  - **Default Daily Quests:** Auto-provisioned per user (`earn_xp` 50 -> 25 gems, `complete_lessons` 2 -> 30 gems, `perfect_answers` 5 -> 20 gems).
- **Mandatory Client Rules:**
  - Always generate **UUIDv7** for `Idempotency-Key` (UUIDv4 is rejected with `400 INVALID_IDEMPOTENCY_KEY`); persist the key per logical user action across network retries.
  - Handle `client_action` from `error_catalog.json`: on `AUTH_TOKEN_EXPIRED` call `POST /api/v1/auth/refresh` once and retry; on `AUTH_REFRESH_REUSE_DETECTED` or `force_logout` wipe local tokens immediately; on `queue_retry` apply exponential backoff preserving the same `Idempotency-Key`.
  - Never compute authoritative XP, gem balances, heart regeneration, Elo updates, or FSRS-6/SM-2 schedules on the client as source of truth; render server responses and push offline deltas solely via `POST /api/v1/sync/crdt`.

