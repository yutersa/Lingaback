import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/router/app_router.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_cubit.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_page.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_local_data_source.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_remote_data_source.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_repository_impl.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_cubit.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_page.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_state.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _CountingSecureStorage() extends FlutterSecureStorage {
  final Map<String, String> values = <String, String>{};
  int readCalls = 0;
  int writeCalls = 0;
  int deleteCalls = 0;
  bool throwOnRead = false;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    readCalls += 1;
    if (throwOnRead) {
      throw PlatformException(code: 'keystore_error');
    }
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    writeCalls += 1;
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteCalls += 1;
    values.remove(key);
  }
}

const List<String> _v4SchemaStatements = <String>[
  '''
  CREATE TABLE local_user_profile (
    user_id TEXT PRIMARY KEY,
    email TEXT NOT NULL,
    display_name TEXT NOT NULL,
    native_language TEXT NOT NULL DEFAULT 'ru',
    target_language TEXT NOT NULL DEFAULT 'en',
    current_level TEXT NOT NULL DEFAULT 'A1' CHECK (current_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    elo_rating INTEGER NOT NULL DEFAULT 1000 CHECK (elo_rating BETWEEN 100 AND 3000),
    calibration_exercises_completed INTEGER NOT NULL DEFAULT 0 CHECK (calibration_exercises_completed >= 0),
    hearts INTEGER NOT NULL DEFAULT 5 CHECK (hearts BETWEEN 0 AND 5),
    last_heart_regen_at_ms INTEGER NOT NULL,
    gems INTEGER NOT NULL DEFAULT 0 CHECK (gems >= 0),
    total_xp INTEGER NOT NULL DEFAULT 0 CHECK (total_xp >= 0),
    daily_xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (daily_xp_earned >= 0),
    daily_goal_xp INTEGER NOT NULL DEFAULT 50 CHECK (daily_goal_xp > 0),
    current_streak INTEGER NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
    longest_streak INTEGER NOT NULL DEFAULT 0 CHECK (longest_streak >= 0),
    last_activity_date TEXT,
    streak_freezes INTEGER NOT NULL DEFAULT 0 CHECK (streak_freezes BETWEEN 0 AND 2),
    subscription_tier TEXT NOT NULL DEFAULT 'free' CHECK (subscription_tier IN ('free', 'basic', 'premium')),
    preferred_srs_mode TEXT NOT NULL DEFAULT 'fsrs6' CHECK (preferred_srs_mode IN ('fsrs6', 'sm2')),
    preferred_session_mode TEXT NOT NULL DEFAULT 'micro_lesson' CHECK (preferred_session_mode IN ('micro_lesson', 'auto', 'long_reading')),
    active_placement_session_id TEXT,
    interests_json TEXT NOT NULL DEFAULT '[]',
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE local_vocab_items (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    word TEXT NOT NULL,
    translation TEXT NOT NULL,
    context_sentence TEXT,
    stability REAL NOT NULL DEFAULT 0.4 CHECK (stability > 0.0),
    difficulty_fsrs REAL NOT NULL DEFAULT 5.0 CHECK (difficulty_fsrs BETWEEN 1.0 AND 10.0),
    easiness_factor REAL NOT NULL DEFAULT 2.5 CHECK (easiness_factor >= 1.3),
    interval_days INTEGER NOT NULL DEFAULT 0 CHECK (interval_days >= 0),
    repetition INTEGER NOT NULL DEFAULT 0 CHECK (repetition >= 0),
    lapse_count INTEGER NOT NULL DEFAULT 0 CHECK (lapse_count >= 0),
    consecutive_failures INTEGER NOT NULL DEFAULT 0 CHECK (consecutive_failures >= 0),
    is_leech INTEGER NOT NULL DEFAULT 0 CHECK (is_leech IN (0, 1)),
    last_reviewed_at_ms INTEGER,
    next_review_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    sync_status TEXT NOT NULL DEFAULT 'synced' CHECK (sync_status IN ('pending', 'synced', 'failed')),
    UNIQUE (user_id, word)
  );
  ''',
  '''
  CREATE TABLE cached_knowledge_nodes (
    id TEXT PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL,
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE cached_knowledge_prerequisites (
    node_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    prerequisite_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    PRIMARY KEY (node_id, prerequisite_id),
    CHECK (node_id <> prerequisite_id)
  );
  ''',
  '''
  CREATE TABLE local_knowledge_mastery (
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    node_id TEXT NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE,
    mastery REAL NOT NULL DEFAULT 0.0 CHECK (mastery BETWEEN 0.0 AND 1.0),
    updated_at_ms INTEGER NOT NULL,
    sync_status TEXT NOT NULL DEFAULT 'synced' CHECK (sync_status IN ('pending', 'synced', 'failed')),
    PRIMARY KEY (user_id, node_id)
  );
  ''',
  '''
  CREATE TABLE cached_exercises (
    id TEXT PRIMARY KEY,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN ('matching_pairs', 'multiple_choice', 'word_order', 'fill_blank', 'listening', 'translation', 'speaking')),
    topic TEXT NOT NULL,
    question TEXT NOT NULL,
    correct_answer TEXT NOT NULL DEFAULT '',
    acceptable_answers_json TEXT NOT NULL DEFAULT '[]',
    distractors_json TEXT NOT NULL DEFAULT '[]',
    options_json TEXT NOT NULL DEFAULT '[]',
    matching_pairs_json TEXT,
    audio_text TEXT,
    explanation TEXT,
    selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000),
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE local_lesson_sessions (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    state TEXT NOT NULL CHECK (state IN ('loading', 'in_progress', 'feedback_good', 'feedback_bad', 'game_over', 'completed')),
    current_index INTEGER NOT NULL DEFAULT 0 CHECK (current_index BETWEEN 0 AND 7),
    remaining_hearts INTEGER NOT NULL DEFAULT 5 CHECK (remaining_hearts BETWEEN 0 AND 5),
    combo_streak INTEGER NOT NULL DEFAULT 0 CHECK (combo_streak >= 0),
    correct_count INTEGER NOT NULL DEFAULT 0 CHECK (correct_count >= 0),
    has_used_silence_forgiveness INTEGER NOT NULL DEFAULT 0 CHECK (has_used_silence_forgiveness IN (0, 1)),
    freeze_expires_at_ms INTEGER,
    accuracy_ratio REAL NOT NULL DEFAULT 0.0 CHECK (accuracy_ratio BETWEEN 0.0 AND 1.0),
    xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (xp_earned >= 0),
    hearts_lost INTEGER NOT NULL DEFAULT 0 CHECK (hearts_lost >= 0),
    started_at_ms INTEGER NOT NULL,
    completed_at_ms INTEGER,
    sync_status TEXT NOT NULL DEFAULT 'synced' CHECK (sync_status IN ('pending', 'synced', 'failed'))
  );
  ''',
  '''
  CREATE TABLE local_lesson_session_items (
    lesson_id TEXT NOT NULL REFERENCES local_lesson_sessions(id) ON DELETE CASCADE,
    slot_index INTEGER NOT NULL CHECK (slot_index BETWEEN 0 AND 6),
    exercise_id TEXT NOT NULL REFERENCES cached_exercises(id) ON DELETE RESTRICT,
    exercise_type TEXT NOT NULL CHECK (exercise_type IN ('matching_pairs', 'multiple_choice', 'word_order', 'fill_blank', 'listening', 'translation', 'speaking')),
    topic TEXT NOT NULL,
    question TEXT NOT NULL,
    correct_answer TEXT NOT NULL DEFAULT '',
    acceptable_answers_json TEXT NOT NULL DEFAULT '[]',
    distractors_json TEXT NOT NULL DEFAULT '[]',
    options_json TEXT NOT NULL DEFAULT '[]',
    matching_pairs_json TEXT,
    audio_text TEXT,
    explanation TEXT,
    selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000),
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    PRIMARY KEY (lesson_id, slot_index)
  );
  ''',
  '''
  CREATE TABLE cached_quests (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    action_type TEXT NOT NULL CHECK (action_type IN ('earn_xp', 'complete_lessons', 'perfect_answers', 'speak_words')),
    target_amount INTEGER NOT NULL CHECK (target_amount > 0),
    current_amount INTEGER NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
    reward_gems INTEGER NOT NULL CHECK (reward_gems >= 0),
    is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
    reward_claimed INTEGER NOT NULL DEFAULT 0 CHECK (reward_claimed IN (0, 1)),
    expires_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE cached_league_snapshot (
    league_id TEXT NOT NULL,
    user_id TEXT NOT NULL,
    display_name TEXT NOT NULL,
    tier TEXT NOT NULL CHECK (tier IN ('bronze', 'silver', 'gold', 'sapphire', 'ruby', 'emerald', 'amethyst', 'pearl', 'obsidian', 'diamond')),
    weekly_xp INTEGER NOT NULL DEFAULT 0 CHECK (weekly_xp >= 0),
    rank INTEGER NOT NULL CHECK (rank BETWEEN 1 AND 30),
    zone TEXT NOT NULL CHECK (zone IN ('promotion', 'safe', 'relegation')),
    promotion_xp_threshold INTEGER NOT NULL CHECK (promotion_xp_threshold >= 0),
    relegation_xp_threshold INTEGER NOT NULL CHECK (relegation_xp_threshold >= 0),
    cycle_ends_at_ms INTEGER NOT NULL,
    last_activity_at_ms INTEGER,
    fetched_at_ms INTEGER NOT NULL,
    PRIMARY KEY (league_id, user_id)
  );
  ''',
  '''
  CREATE TABLE local_crdt_counters (
    device_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE,
    xp_delta_pending INTEGER NOT NULL DEFAULT 0 CHECK (xp_delta_pending >= 0),
    gems_delta_pending INTEGER NOT NULL DEFAULT 0 CHECK (gems_delta_pending >= 0),
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE offline_mutation_outbox (
    outbox_id INTEGER PRIMARY KEY AUTOINCREMENT,
    idempotency_key TEXT NOT NULL UNIQUE,
    operation_type TEXT NOT NULL CHECK (operation_type IN ('vocab_create', 'vocab_review', 'grammar_mastery_update', 'crdt_sync', 'shop_heart_refill', 'shop_streak_freeze', 'account_delete', 'profile_update', 'quest_claim')),
    http_method TEXT NOT NULL CHECK (http_method IN ('POST', 'PUT', 'PATCH', 'DELETE')),
    endpoint_path TEXT NOT NULL,
    payload_json TEXT NOT NULL,
    created_at_ms INTEGER NOT NULL,
    retry_count INTEGER NOT NULL DEFAULT 0 CHECK (retry_count >= 0),
    max_retries INTEGER NOT NULL DEFAULT 8 CHECK (max_retries > 0),
    next_retry_at_ms INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_flight', 'failed_permanent')),
    last_error_code TEXT
  );
  ''',
  '''
  CREATE TABLE cached_presets (
    id TEXT PRIMARY KEY,
    title_ru TEXT NOT NULL,
    title_en TEXT NOT NULL,
    session_mode TEXT NOT NULL CHECK (session_mode IN ('micro_lesson', 'interest_preset', 'long_reading')),
    min_cefr_level TEXT NOT NULL CHECK (min_cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    recommended_for_levels_json TEXT NOT NULL DEFAULT '[]',
    interest_codes_json TEXT NOT NULL DEFAULT '[]',
    target_duration_minutes INTEGER NOT NULL CHECK (target_duration_minutes > 0),
    selection_config_json TEXT NOT NULL DEFAULT '{}',
    updated_at_ms INTEGER NOT NULL
  );
  ''',
  '''
  CREATE TABLE cached_reading_passages (
    id TEXT PRIMARY KEY,
    source_test_id TEXT NOT NULL,
    passage_number INTEGER NOT NULL CHECK (passage_number > 0),
    title TEXT NOT NULL,
    subtitle TEXT NOT NULL DEFAULT '',
    body_text TEXT NOT NULL,
    paragraphs_json TEXT NOT NULL DEFAULT '[]',
    word_count INTEGER NOT NULL CHECK (word_count > 0),
    estimated_minutes INTEGER NOT NULL CHECK (estimated_minutes > 0),
    primary_interest TEXT NOT NULL,
    interest_codes_json TEXT NOT NULL DEFAULT '[]',
    subtopics_json TEXT NOT NULL DEFAULT '[]',
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000),
    updated_at_ms INTEGER NOT NULL,
    local_status TEXT NOT NULL DEFAULT 'not_started' CHECK (local_status IN ('not_started', 'in_progress', 'completed')),
    local_session_id TEXT,
    local_answers_json TEXT NOT NULL DEFAULT '{}',
    local_elapsed_seconds INTEGER NOT NULL DEFAULT 0 CHECK (local_elapsed_seconds >= 0),
    local_last_accuracy_ratio REAL CHECK (local_last_accuracy_ratio IS NULL OR local_last_accuracy_ratio BETWEEN 0.0 AND 1.0),
    local_completed_at_ms INTEGER
  );
  ''',
  '''
  CREATE TABLE cached_reading_groups (
    id TEXT PRIMARY KEY,
    passage_id TEXT NOT NULL REFERENCES cached_reading_passages(id) ON DELETE CASCADE,
    sort_order INTEGER NOT NULL CHECK (sort_order >= 0),
    question_type TEXT NOT NULL,
    selection_mode TEXT NOT NULL DEFAULT 'single' CHECK (selection_mode IN ('single', 'multiple')),
    instruction TEXT NOT NULL,
    context_title TEXT,
    context_text TEXT,
    has_word_bank INTEGER NOT NULL DEFAULT 0 CHECK (has_word_bank IN (0, 1)),
    requires_media INTEGER NOT NULL DEFAULT 0 CHECK (requires_media IN (0, 1)),
    media_status TEXT NOT NULL DEFAULT 'not_required' CHECK (media_status IN ('not_required', 'missing_image_text_only', 'ready')),
    options_json TEXT NOT NULL DEFAULT '[]'
  );
  ''',
  '''
  CREATE TABLE cached_reading_questions (
    id TEXT PRIMARY KEY,
    group_id TEXT NOT NULL REFERENCES cached_reading_groups(id) ON DELETE CASCADE,
    question_number INTEGER NOT NULL CHECK (question_number > 0),
    prompt_text TEXT NOT NULL,
    options_json TEXT,
    answer_key_json TEXT NOT NULL DEFAULT '[]',
    explanation TEXT,
    cefr_level TEXT NOT NULL CHECK (cefr_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    difficulty_elo INTEGER NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)
  );
  ''',
];

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

final class _FakeHttpClientAdapter(final _AdapterHandler _handler)
    implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options, requestStream);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

final class _FakeLearnRepo() implements LearnRepository {
  late LearnDashboardData dashboard;
  int regenCalls = 0;
  Result<HeartRegenStatus, AppFailure> nextRegen = const Ok(
    HeartRegenStatus(hearts: 4, heartsRestored: 1, nextHeartInSeconds: 14400),
  );

  @override
  Future<Result<LearnDashboardData, AppFailure>> loadDashboard({
    required String regenIdempotencyKey,
  }) async => Ok(dashboard);

  @override
  Future<Result<HeartRegenStatus, AppFailure>> refreshHeartRegen({
    required String idempotencyKey,
  }) async {
    regenCalls += 1;
    return nextRegen;
  }

  @override
  Future<Result<EconomyBalanceSnapshot, AppFailure>> refillHeartsFromShop({
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery({
    required String topicCode,
    required double mastery,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

final class _RecordingLessonRepo() implements LessonRepository {
  final List<({String? presetId, String? focusInterest, String? grammarTopic})>
  generatedCalls = [];
  int _counter = 0;

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) async {
    generatedCalls.add((
      presetId: presetId,
      focusInterest: focusInterest,
      grammarTopic: grammarTopicCode,
    ));
    _counter += 1;
    return Ok(
      LessonSessionSnapshot(
        id: 'fresh-lesson-$_counter',
        userId: 'u-1',
        status: LessonSessionStatus.inProgress,
        currentIndex: 0,
        remainingHearts: 5,
        comboStreak: 0,
        correctCount: 0,
        hasUsedSilenceForgiveness: false,
        accuracyRatio: 0,
        xpEarned: 0,
        heartsLost: 0,
        exercises: const [],
        startedAtUtc: DateTime.utc(2026, 6, 1, 10),
      ),
    );
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitPronunciation({
    required String lessonId,
    required int accuracyScore,
    List<String> mispronouncedPhonemes = const [],
    bool? isSilentOrNoise,
    String? transcript,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) async =>
      const LessonCompletionContext();
}

final class _FakeSyncRepository() implements SyncRepository {
  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();

  @override
  SyncStatusSnapshot get currentStatus =>
      const SyncStatusSnapshot(status: SyncActivityStatus.idle);

  @override
  Future<void> dispose() async {
    await _controller.close();
  }

  @override
  Future<void> setOnline(bool online) async {}

  @override
  Future<void> stageOfflineDeltas({
    required int xpDelta,
    required int gemsDelta,
  }) async {}

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<Result<SyncOutcome, AppFailure>> syncNow({
    String? idempotencyKey,
  }) async => const Ok(SyncOutcome(didSync: false));

  @override
  Stream<SyncStatusSnapshot> watchStatus() => _controller.stream;
}

final class _FakeLeagueRepository() implements LeagueRepository {
  static const LeagueBalanceSnapshot _balance = LeagueBalanceSnapshot(
    gems: 180,
    totalXp: 500,
    dailyXpEarned: 30,
    dailyGoalXp: 50,
    hearts: 5,
    currentStreak: 4,
    longestStreak: 8,
    streakFreezes: 1,
    subscriptionTier: SubscriptionTier.free,
  );

  @override
  Future<Result<LeagueDashboardSnapshot, AppFailure>> loadDashboard() async =>
      const Ok(
        LeagueDashboardSnapshot(
          quests: <LeagueQuestItem>[],
          balance: _balance,
          currentUserId: 'u-1',
          leagueUnavailable: true,
        ),
      );

  @override
  Future<Result<LeagueQuestClaimResult, AppFailure>> claimQuest({
    required String questId,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseHeartRefill({
    required String idempotencyKey,
  }) async => const Ok(_balance);

  @override
  Future<Result<LeagueBalanceSnapshot, AppFailure>> purchaseStreakFreeze({
    required String idempotencyKey,
  }) async => const Ok(_balance);
}

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('SecureTokenStore in-memory cache', () {
    test('caches initial null and token values, updates on saveTokens, and clears on clearTokens', () async {
      final storage = _CountingSecureStorage();
      final store = SecureTokenStore(storage: storage);

      expect(await store.readAccessToken(), isNull);
      expect(await store.readAccessToken(), isNull);
      expect(await store.readRefreshToken(), isNull);
      expect(await store.readRefreshToken(), isNull);
      expect(storage.readCalls, 2);

      await store.saveTokens(accessToken: 'acc-1', refreshToken: 'ref-1');
      expect(storage.writeCalls, 2);
      expect(await store.readAccessToken(), 'acc-1');
      expect(await store.readRefreshToken(), 'ref-1');
      expect(storage.readCalls, 2);

      await store.clearTokens();
      expect(storage.deleteCalls, 2);
      expect(await store.readAccessToken(), isNull);
      expect(await store.readRefreshToken(), isNull);
      expect(storage.readCalls, 2);
    });

    test('hydrates cache once from pre-populated storage and does not cache PlatformException failures', () async {
      final storage = _CountingSecureStorage()
        ..values[SecureTokenStore.accessTokenKey] = 'jwt-preloaded'
        ..values[SecureTokenStore.refreshTokenKey] = 'ref-preloaded'
        ..throwOnRead = true;
      final store = SecureTokenStore(storage: storage);

      expect(await store.readAccessToken(), isNull);
      expect(storage.readCalls, 1);

      storage.throwOnRead = false;
      expect(await store.readAccessToken(), 'jwt-preloaded');
      expect(await store.readAccessToken(), 'jwt-preloaded');
      expect(await store.readRefreshToken(), 'ref-preloaded');
      expect(await store.readRefreshToken(), 'ref-preloaded');
      expect(storage.readCalls, 3);
    });
  });

  group(
    'Drift v4 -> v5 migration, cache_size pragma, and non-blocking wipe',
    () {
      test('deduplicates case-insensitive local_vocab_items keeping latest updated_at_ms and creates all 5 indexes', () async {
        const nowMs = 1740000000000;
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (rawDb) {
              rawDb.execute('PRAGMA foreign_keys = ON;');
              for (final stmt in _v4SchemaStatements) {
                rawDb.execute(stmt);
              }
              rawDb
                ..execute(
                  'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
                  ['u-1', 'a@example.com', 'Анна', nowMs, nowMs],
                )
                ..execute(
                  'INSERT INTO local_user_profile (user_id, email, display_name, last_heart_regen_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?);',
                  ['u-2', 'b@example.com', 'Борис', nowMs, nowMs],
                )
                ..execute(
                  'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
                  ['v-old', 'u-1', 'Apple', 'старое яблоко', nowMs, 1000],
                )
                ..execute(
                  'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
                  ['v-new', 'u-1', 'apple', 'новое яблоко', nowMs, 2000],
                )
                ..execute(
                  'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
                  ['v-tie-1', 'u-1', 'Book', 'книга 1', nowMs, 3000],
                )
                ..execute(
                  'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
                  ['v-tie-2', 'u-1', 'book', 'книга 2', nowMs, 3000],
                )
                ..execute(
                  'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
                  ['v-u2', 'u-2', 'apple', 'яблоко Бориса', nowMs, 1500],
                )
                ..execute('PRAGMA user_version = 4;');
            },
          ),
        );
        addTearDown(db.close);

        final versionRow = await db
            .customSelect('PRAGMA user_version;')
            .getSingle();
        expect(versionRow.read<int>('user_version'), 5);

        final cacheSizeRow = await db
            .customSelect('PRAGMA cache_size;')
            .getSingle();
        expect(cacheSizeRow.read<int>('cache_size'), -8000);

        final indexRows = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%';",
            )
            .get();
        final indexNames = {for (final r in indexRows) r.read<String>('name')};
        expect(
          indexNames,
          containsAll(<String>[
            'idx_local_vocab_user_lower_word',
            'idx_local_vocab_sync_status',
            'idx_local_lessons_user_started',
            'idx_cached_quests_user_expires',
            'idx_cached_reading_passages_level',
          ]),
        );

        final survivingRows = await db
            .customSelect(
              'SELECT id, user_id, word, translation FROM local_vocab_items ORDER BY id;',
            )
            .get();
        final survivingIds = [
          for (final row in survivingRows) row.read<String>('id'),
        ];
        expect(survivingIds, ['v-new', 'v-tie-2', 'v-u2']);

        await expectLater(
          db.customStatement(
            'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
            ['v-dup', 'u-1', 'APPLE', 'дубль', nowMs, 5000],
          ),
          throwsA(isA<SqliteException>()),
        );

        final wipeService = LocalWipeService(
          db: db,
          tokenStore: InMemoryTokenStore(
            accessToken: 'a',
            refreshToken: 'r',
            deviceFingerprint: 'fp-1234',
          ),
        );
        await wipeService.wipeAll();
        final countAfterWipe = await db
            .customSelect('SELECT COUNT(*) AS cnt FROM local_vocab_items;')
            .getSingle();
        expect(countAfterWipe.read<int>('cnt'), 0);
      });
    },
  );

  group('LearnRepositoryImpl parallel remote fetches', () {
    test(
      'dispatches profile, grammar graph, and presets concurrently',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        final profileEntered = Completer<void>();
        final grammarEntered = Completer<void>();
        final presetsEntered = Completer<void>();
        final releaseAll = Completer<void>();

        final adapter = _FakeHttpClientAdapter((options, _) async {
          switch ((options.method, options.uri.path)) {
            case ('GET', '/api/v1/auth/me'):
              if (!profileEntered.isCompleted) {
                profileEntered.complete();
              }
              await releaseAll.future;
              return _jsonResponse(200, const <String, Object?>{
                'id': 'user-1',
                'email': 'anna@example.com',
                'display_name': 'Анна',
                'native_language': 'ru',
                'target_language': 'en',
                'current_level': 'B1',
                'elo_rating': 1300,
                'calibration_exercises_completed': 15,
                'hearts': 5,
                'last_heart_regen_at': null,
                'gems': 100,
                'total_xp': 400,
                'daily_xp_earned': 20,
                'daily_goal_xp': 50,
                'current_streak': 3,
                'longest_streak': 5,
                'last_activity_date': null,
                'streak_freezes': 0,
                'subscription_tier': 'free',
                'interests': <Object?>['daily'],
              });
            case ('GET', '/api/v1/lessons/grammar'):
              if (!grammarEntered.isCompleted) {
                grammarEntered.complete();
              }
              await releaseAll.future;
              return _jsonResponse(200, const <String, Object?>{
                'nodes': <Object?>[
                  <String, Object?>{
                    'id': 'n1',
                    'code': 'present_simple',
                    'title': 'Present Simple',
                    'cefr_level': 'A1',
                    'mastery': 0.5,
                  },
                ],
                'edges': <Object?>[],
              });
            case ('GET', '/api/v1/content/presets'):
              if (!presetsEntered.isCompleted) {
                presetsEntered.complete();
              }
              await releaseAll.future;
              return _jsonResponse(200, const <String, Object?>{
                'presets': <Object?>[
                  <String, Object?>{
                    'id': 'preset-travel',
                    'title_ru': 'Путешествия',
                    'title_en': 'Travel',
                    'session_mode': 'interest_preset',
                    'min_cefr_level': 'A1',
                    'recommended_for_levels': <Object?>['B1'],
                    'interest_codes': <Object?>['travel'],
                    'target_duration_minutes': 5,
                    'is_recommended': true,
                  },
                ],
              });
            default:
              return _jsonResponse(404, const <String, Object?>{
                'error_code': 'ROUTE_NOT_FOUND',
              });
          }
        });

        final client = ApiClient(
          baseUrl: 'https://api.yazykoved.ru',
          tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
          errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
          httpClientAdapter: adapter,
          onForceLogout: () async {},
        );
        addTearDown(client.dio.close);

        final repo = LearnRepositoryImpl(
          LearnRemoteDataSource(client),
          LearnLocalDataSource(db),
        );

        final dashboardFuture = repo.loadDashboard(
          regenIdempotencyKey: UuidV7().generate(),
        );

        await Future.wait([
          profileEntered.future,
          grammarEntered.future,
          presetsEntered.future,
        ]).timeout(const Duration(seconds: 2));

        releaseAll.complete();
        final result = await dashboardFuture;
        expect(result.isOk, isTrue);
        expect(result.valueOrNull?.grammar.nodes.length, 1);
        expect(result.valueOrNull?.presets.length, 1);
      },
    );
  });

  group('LearnCubit ticker pausing and countdown isolation', () {
    testWidgets(
      'setTickerActive(false) pauses ticks, setTickerActive(true) recalculates immediately, and ticks never re-emit LearnReady',
      (WidgetTester tester) async {
        var nowUtc = DateTime.utc(2026, 6, 1, 12);
        final learnRepo = _FakeLearnRepo()
          ..dashboard = LearnDashboardData(
            user: UserDomainModel.createNew(
              id: 'u-1',
              email: 'anna@example.com',
              displayName: 'Анна',
              nativeLanguage: 'ru',
              targetLanguage: 'en',
              eloRating: 1200,
            ).copyWith(hearts: 3),
            grammar: const GrammarGraphSnapshot(),
            nextHeartTargetUtc: nowUtc.add(const Duration(seconds: 10)),
          );
        final lessonRepo = _RecordingLessonRepo();
        final cubit = LearnCubit(
          learnRepo,
          lessonRepo,
          UuidV7(),
          nowUtcProvider: () => nowUtc,
        );
        addTearDown(cubit.close);

        await cubit.load();
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 10),
        );

        final emittedStates = <LearnState>[];
        final sub = cubit.stream.listen(emittedStates.add);
        addTearDown(sub.cancel);

        nowUtc = nowUtc.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 8),
        );
        expect(emittedStates, isEmpty);

        cubit.setTickerActive(false);
        nowUtc = nowUtc.add(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 5));
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 8),
        );
        expect(learnRepo.regenCalls, 0);
        expect(emittedStates, isEmpty);

        cubit.setTickerActive(true);
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 3),
        );
        expect(emittedStates, isEmpty);

        nowUtc = nowUtc.add(const Duration(seconds: 3));
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        expect(learnRepo.regenCalls, 1);
        expect(emittedStates.length, 1);
        final updated = cubit.state as LearnReady;
        expect(updated.user.hearts, 4);
        expect(
          cubit.nextHeartRemainingListenable.value,
          const Duration(seconds: 14400),
        );
      },
    );
  });

  group(
    'Recent Lessons retry fix, ShellTabScope, LeaguePage pause, and GPU tree',
    () {
      testWidgets(
        'completed recent lessons start a fresh lesson with focusInterest when valid, while in-progress resumes lessonId',
        (WidgetTester tester) async {
          final learnRepo = _FakeLearnRepo()
            ..dashboard = LearnDashboardData(
              user: UserDomainModel.createNew(
                id: 'u-1',
                email: 'anna@example.com',
                displayName: 'Анна',
                nativeLanguage: 'ru',
                targetLanguage: 'en',
                eloRating: 1200,
              ).copyWith(hearts: 5, gems: 100),
              grammar: const GrammarGraphSnapshot(),
              recentLessons: <RecentLessonEntry>[
                RecentLessonEntry(
                  id: 'old-completed-travel',
                  topicTitle: 'travel',
                  xpEarned: 40,
                  accuracyRatio: 0.9,
                  completedAtUtc: DateTime.utc(2026, 6, 1, 11),
                ),
                RecentLessonEntry(
                  id: 'old-completed-grammar',
                  topicTitle: 'present_simple',
                  xpEarned: 35,
                  accuracyRatio: 0.85,
                  completedAtUtc: DateTime.utc(2026, 6, 1, 10),
                ),
                RecentLessonEntry(
                  id: 'resume-in-progress',
                  topicTitle: 'business',
                  xpEarned: 10,
                  accuracyRatio: 0.5,
                  completedAtUtc: DateTime.utc(2026, 6, 1, 9),
                  isCompleted: false,
                ),
              ],
            );
          final lessonRepo = _RecordingLessonRepo();
          final syncRepo = _FakeSyncRepository();
          addTearDown(syncRepo.dispose);

          final openedLessonIds = <String>[];
          final router = GoRouter(
            initialLocation: AppRoutes.learn,
            routes: [
              GoRoute(
                path: AppRoutes.learn,
                builder: (_, _) => BlocProvider<LearnCubit>(
                  create: (_) {
                    final cubit = LearnCubit(learnRepo, lessonRepo, UuidV7());
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: const LearnPage(),
                ),
              ),
              GoRoute(
                path: AppRoutes.lesson,
                builder: (_, state) {
                  final id = state.pathParameters['lessonId'] ?? '';
                  openedLessonIds.add(id);
                  return Scaffold(body: Center(child: Text('Lesson:$id')));
                },
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            BlocProvider<SyncCubit>(
              create: (_) => SyncCubit(syncRepo),
              child: MaterialApp.router(
                locale: const Locale('ru'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: AppTheme.dark,
                routerConfig: router,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          await tester.scrollUntilVisible(
            find.text('travel'),
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Повторить').at(0));
          await tester.pumpAndSettle();

          expect(lessonRepo.generatedCalls.length, 1);
          expect(lessonRepo.generatedCalls.last.focusInterest, 'travel');
          expect(openedLessonIds.last, 'fresh-lesson-1');

          router.pop();
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.text('present_simple'),
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Повторить').at(1));
          await tester.pumpAndSettle();

          expect(lessonRepo.generatedCalls.length, 2);
          expect(lessonRepo.generatedCalls.last.focusInterest, isNull);
          expect(openedLessonIds.last, 'fresh-lesson-2');

          router.pop();
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.text('business'),
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Повторить').at(2));
          await tester.pumpAndSettle();

          expect(lessonRepo.generatedCalls.length, 2);
          expect(openedLessonIds.last, 'resume-in-progress');
        },
      );

      testWidgets(
        'LeaguePage pauses 4s headline timer when ShellTabScope hides branch 2 or app is backgrounded',
        (WidgetTester tester) async {
          final syncRepo = _FakeSyncRepository();
          final leagueRepo = _FakeLeagueRepository();
          addTearDown(syncRepo.dispose);

          final activeIndex = ValueNotifier<int>(2);
          addTearDown(activeIndex.dispose);

          await tester.pumpWidget(
            BlocProvider<SyncCubit>(
              create: (_) => SyncCubit(syncRepo),
              child: MaterialApp(
                locale: const Locale('ru'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: AppTheme.dark,
                home: ValueListenableBuilder<int>(
                  valueListenable: activeIndex,
                  builder: (context, index, _) => ShellTabScope(
                    activeIndex: index,
                    child: BlocProvider<LeagueCubit>(
                      create: (_) {
                        final cubit = LeagueCubit(leagueRepo, UuidV7());
                        unawaited(cubit.load());
                        return cubit;
                      },
                      child: const LeaguePage(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          EditorialRotatingSubtitleHeadline headline() =>
              tester.widget(find.byType(EditorialRotatingSubtitleHeadline));

          expect(headline().period, const Duration(seconds: 4));

          activeIndex.value = 0;
          await tester.pump();
          expect(headline().period, isNull);

          activeIndex.value = 2;
          await tester.pump();
          expect(headline().period, const Duration(seconds: 4));

          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          await tester.pump();
          expect(headline().period, isNull);

          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await tester.pump(const Duration(seconds: 12));
          expect(headline().period, isNull);

          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pump();
          expect(headline().period, const Duration(seconds: 4));
        },
      );

      testWidgets(
        'StickyWeeklyTracker uses single BackdropGroup and SemanticGlyph omits per-glyph RepaintBoundary',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    StickyWeeklyTracker(
                      days: [
                        WeeklyTrackerDay(
                          label: 'Пн',
                          status: WeeklySlotStatus.filled,
                          cluster: SemanticCluster.mint,
                          glyphShape: SemanticGlyphShape.flower,
                        ),
                        WeeklyTrackerDay(
                          label: 'Вт',
                          status: WeeklySlotStatus.pastEmpty,
                        ),
                        WeeklyTrackerDay(
                          label: 'Ср',
                          status: WeeklySlotStatus.todayEmpty,
                          isToday: true,
                        ),
                        WeeklyTrackerDay(
                          label: 'Чт',
                          status: WeeklySlotStatus.future,
                        ),
                        WeeklyTrackerDay(
                          label: 'Пт',
                          status: WeeklySlotStatus.future,
                        ),
                        WeeklyTrackerDay(
                          label: 'Сб',
                          status: WeeklySlotStatus.future,
                        ),
                        WeeklyTrackerDay(
                          label: 'Вс',
                          status: WeeklySlotStatus.future,
                        ),
                      ],
                    ),
                    SemanticGlyph(
                      cluster: SemanticCluster.amber,
                      shape: SemanticGlyphShape.crown,
                      size: 40,
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(BackdropGroup), findsOneWidget);
          expect(find.byType(BackdropFilter), findsNWidgets(7));
          expect(
            find.descendant(
              of: find.byType(SemanticGlyph).last,
              matching: find.byType(RepaintBoundary),
            ),
            findsNothing,
          );
        },
      );
    },
  );
}
