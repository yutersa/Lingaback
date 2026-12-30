import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/security/vocab_guide_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_local_data_source.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_remote_data_source.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_repository_impl.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_text_utils.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_page.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_page.dart';
import 'package:yazykoved_mobile/features/sync/data/connectivity_monitor.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_local_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_remote_data_source.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_repository_impl.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_local_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_remote_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_repository_impl.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_page.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_state.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _FakeHttpAdapter(
  final Future<ResponseBody> Function(RequestOptions options) _handler,
) implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);
}

ResponseBody _jsonResponse(int statusCode, Map<String, Object?> payload) =>
    ResponseBody.fromString(
      jsonEncode(payload),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

final class _NoopOutboxTransport() implements OutboxTransport {
  @override
  Future<OutboxSendResult> send({
    required String method,
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> payload,
  }) async => const OutboxSendSuccess();
}

final class _FakeSpeechSynthesizer() implements SpeechSynthesizer {
  final List<String> spokenTexts = <String>[];
  int stopCalls = 0;
  bool holdSpeak = false;
  Completer<void>? _activeSpeakCompleter;

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {
    spokenTexts.add(text);
    if (holdSpeak) {
      final completer = Completer<void>();
      _activeSpeakCompleter = completer;
      await completer.future;
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    final completer = _activeSpeakCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _activeSpeakCompleter = null;
  }
}

final class _StaticOnlineMonitor() implements ConnectivityMonitor {
  @override
  Future<bool> checkOnline() async => true;

  @override
  Future<void> dispose() async {}

  @override
  Stream<bool> get onOnlineChanged => const Stream<bool>.empty();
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

final class _ScriptedVocabRepository({
  required final List<VocabItemDomainModel> dueItems,
  final List<VocabReviewOutcome> reviewOutcomes = const [],
}) implements VocabRepository {
  int _reviewCallIndex = 0;
  final List<({String word, String translation, String? contextSentence})>
  addedWords = [];

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) async => Ok(VocabListSnapshot(items: dueItems, total: dueItems.length));

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) async {
    addedWords.add((
      word: word,
      translation: translation,
      contextSentence: contextSentence,
    ));
    final created = VocabItemDomainModel(
      id: 'saved-${addedWords.length}',
      userId: 'user-1',
      word: word,
      translation: translation,
      contextSentence: contextSentence,
      repetition: 0,
      interval: 0,
      easinessFactor: 2.5,
      nextReviewDateUtc: DateTime.utc(2026, 6, 1, 12),
      lapseCount: 0,
      stability: 0.4,
      difficultyFsrs: 5.0,
      consecutiveFailures: 0,
      isLeech: false,
    );
    return Ok(VocabCreateOutcome(item: created, stagedOffline: false));
  }

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) async {
    if (_reviewCallIndex < reviewOutcomes.length) {
      return Ok(reviewOutcomes[_reviewCallIndex++]);
    }
    return Ok(VocabReviewOutcome(item: item, stagedOffline: false));
  }
}

final class _FakeReadingRepository({
  final List<ReadingPassageSummary> passages = const [],
  final ReadingSessionSnapshot? startSessionSnapshot,
  final ReadingSessionSnapshot? submitSessionSnapshot,
}) implements ReadingRepository {
  @override
  Future<Result<List<ReadingPassageSummary>, AppFailure>> listPassages({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async => Ok(passages);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> startSession({
    required String passageId,
    required String idempotencyKey,
  }) async {
    final snapshot = startSessionSnapshot;
    if (snapshot == null) {
      return Err(AppFailure.unexpected());
    }
    return Ok(snapshot);
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) async {
    final snapshot = startSessionSnapshot;
    if (snapshot == null) {
      return Err(AppFailure.unexpected());
    }
    return Ok(snapshot);
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async {
    final snapshot = submitSessionSnapshot;
    if (snapshot == null) {
      return Err(AppFailure.unexpected());
    }
    return Ok(snapshot);
  }

  @override
  Future<ReadingLocalDraft?> loadLocalDraft(String passageId) async => null;

  @override
  Future<void> saveLocalDraft({
    required String passageId,
    required String sessionId,
    required Map<String, List<String>> answersByQuestionId,
    required int elapsedSeconds,
  }) async {}

  @override
  Future<void> markPassageCompleted({
    required String passageId,
    required double accuracyRatio,
    required DateTime completedAtUtc,
  }) async {}
}

VocabItemDomainModel _word({
  required String id,
  required String word,
  required String translation,
  String? contextSentence,
}) => VocabItemDomainModel(
  id: id,
  userId: 'user-1',
  word: word,
  translation: translation,
  contextSentence: contextSentence,
  repetition: 1,
  interval: 2,
  easinessFactor: 2.5,
  nextReviewDateUtc: DateTime.utc(2026, 6, 1, 10),
  lapseCount: 0,
  stability: 2.0,
  difficultyFsrs: 5.0,
  consecutiveFailures: 0,
  isLeech: false,
);

ReadingPassage _buildSamplePassage() => const ReadingPassage(
  id: 'p-offline-1',
  title: 'Arctic Expeditions',
  subtitle: 'Navigating polar seas',
  paragraphs: [
    ReadingParagraph(
      id: 'A',
      text: 'Dr. Nansen sailed across frozen seas. Explorers carried sturdy compasses and dried provisions!',
    ),
    ReadingParagraph(
      id: 'B',
      text: 'The ice drifted roughly 2.5 kilometers each day during winter.',
    ),
  ],
  wordCount: 420,
  estimatedMinutes: 12,
  primaryInterest: 'travel',
  interestCodes: ['travel', 'science'],
  cefrLevel: CefrLevel.b2,
  difficultyElo: 1420,
  groups: [
    ReadingQuestionGroup(
      id: 'g-1',
      sortOrder: 0,
      questionType: 'true_false_ng',
      selectionMode: 'single',
      instruction: 'Decide if the statement is true.',
      hasWordBank: false,
      options: ['TRUE', 'FALSE', 'NOT GIVEN'],
      questions: [
        ReadingQuestion(
          id: 'q-1',
          questionNumber: 1,
          text: 'The ice drifted during winter.',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1400,
        ),
      ],
    ),
    ReadingQuestionGroup(
      id: 'g-2',
      sortOrder: 1,
      questionType: 'multiple_choice',
      selectionMode: 'multiple',
      instruction: 'Select TWO supplies carried by explorers.',
      hasWordBank: false,
      options: ['Compasses', 'Provisions', 'Bicycles'],
      questions: [
        ReadingQuestion(
          id: 'q-2',
          questionNumber: 2,
          text: 'Which two items did explorers carry?',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1450,
        ),
      ],
    ),
    ReadingQuestionGroup(
      id: 'g-3',
      sortOrder: 2,
      questionType: 'short_answer',
      selectionMode: 'single',
      instruction: 'Answer with one word.',
      hasWordBank: false,
      options: [],
      questions: [
        ReadingQuestion(
          id: 'q-3',
          questionNumber: 3,
          text: 'Who led the expedition across frozen seas?',
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1430,
        ),
      ],
    ),
  ],
);

Future<void> _seedUserProfile(AppDatabase db) async {
  final nowMs = DateTime.utc(2026, 6, 1, 12).millisecondsSinceEpoch;
  await db.customStatement(
    '''
    INSERT INTO local_user_profile (
      user_id, email, display_name, native_language, target_language,
      current_level, elo_rating, calibration_exercises_completed, hearts,
      last_heart_regen_at_ms, gems, total_xp, daily_xp_earned, daily_goal_xp,
      current_streak, longest_streak, streak_freezes, subscription_tier,
      preferred_srs_mode, preferred_session_mode, interests_json, updated_at_ms
    ) VALUES (
      'user-1', 'user@example.com', 'Анна', 'ru', 'en',
      'B2', 1400, 10, 3,
      ?, 50, 200, 10, 50,
      4, 7, 1, 'free',
      'fsrs6', 'auto', '["travel"]', ?
    );
    ''',
    [nowMs, nowMs],
  );
}

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('VocabReviewCubit Phase B.3 + C.6 upgrades', () {
    test('ObjectiveQualityGrader suggests Easy on fast reveal, Good on medium reveal, and Hard on slow reveal', () async {
      var clock = DateTime.utc(2026, 6, 1, 12);
      final items = [
        _word(id: 'w-1', word: 'compass', translation: 'компас'),
        _word(id: 'w-2', word: 'harbor', translation: 'гавань'),
        _word(id: 'w-3', word: 'glacier', translation: 'ледник'),
      ];
      final repo = _ScriptedVocabRepository(dueItems: items);
      final cubit = VocabReviewCubit(
        repo,
        UuidV7(),
        nowUtcProvider: () => clock,
      );
      addTearDown(cubit.close);

      await cubit.load();

      clock = clock.add(const Duration(milliseconds: 2200));
      cubit.revealTranslation();
      expect(
        (cubit.state as VocabReviewActive).suggestedRating,
        VocabReviewRating.easy,
      );
      await cubit.rateCurrent(VocabReviewRating.easy);

      clock = clock.add(const Duration(milliseconds: 6500));
      cubit.revealTranslation();
      expect(
        (cubit.state as VocabReviewActive).suggestedRating,
        VocabReviewRating.good,
      );
      await cubit.rateCurrent(VocabReviewRating.good);

      clock = clock.add(const Duration(milliseconds: 12500));
      cubit.revealAnswer();
      expect(
        (cubit.state as VocabReviewActive).suggestedRating,
        VocabReviewRating.hard,
      );
    });

    test('rating Again re-queues card to tail with max 2 re-queues per card and propagates XP/+1 heart state', () async {
      final cardA = _word(id: 'w-a', word: 'voyage', translation: 'плавание');
      final cardB = _word(id: 'w-b', word: 'summit', translation: 'вершина');
      final repo = _ScriptedVocabRepository(
        dueItems: [cardA, cardB],
        reviewOutcomes: [
          VocabReviewOutcome(
            item: cardA.copyWith(lapseCount: 1),
            stagedOffline: false,
            xpAwarded: 5,
            hearts: 3,
            practiceReviewsToday: 1,
          ),
          VocabReviewOutcome(
            item: cardB.copyWith(repetition: 2),
            stagedOffline: false,
            xpAwarded: 10,
            hearts: 3,
            practiceReviewsToday: 2,
          ),
          VocabReviewOutcome(
            item: cardA.copyWith(lapseCount: 2),
            stagedOffline: false,
            xpAwarded: 5,
            heartRestored: true,
            hearts: 4,
            practiceReviewsToday: 3,
          ),
          VocabReviewOutcome(
            item: cardA.copyWith(lapseCount: 3),
            stagedOffline: false,
            xpAwarded: 5,
            hearts: 4,
            practiceReviewsToday: 4,
          ),
        ],
      );
      final cubit = VocabReviewCubit(repo, UuidV7());
      addTearDown(cubit.close);

      await cubit.load();
      cubit.revealTranslation();
      await cubit.rateCurrent(VocabReviewRating.again);

      final afterFirstAgain = cubit.state as VocabReviewActive;
      expect(afterFirstAgain.totalCount, 3);
      expect(afterFirstAgain.currentItem.id, 'w-b');
      expect(afterFirstAgain.queue.last.id, 'w-a');
      expect(afterFirstAgain.showRequeuedNotice, isTrue);
      expect(afterFirstAgain.sessionXpEarned, 5);
      expect(afterFirstAgain.practiceReviewsToday, 1);
      expect(afterFirstAgain.practiceHeartTarget, 3);
      expect(afterFirstAgain.heartRestoredInSession, isFalse);

      cubit.revealTranslation();
      expect((cubit.state as VocabReviewActive).showRequeuedNotice, isFalse);
      await cubit.rateCurrent(VocabReviewRating.good);

      final onFirstRequeue = cubit.state as VocabReviewActive;
      expect(onFirstRequeue.currentItem.id, 'w-a');
      expect(onFirstRequeue.sessionXpEarned, 15);
      expect(onFirstRequeue.practiceReviewsToday, 2);

      cubit.revealTranslation();
      await cubit.rateCurrent(VocabReviewRating.again);

      final onSecondRequeue = cubit.state as VocabReviewActive;
      expect(onSecondRequeue.totalCount, 4);
      expect(onSecondRequeue.currentItem.id, 'w-a');
      expect(onSecondRequeue.showRequeuedNotice, isTrue);
      expect(onSecondRequeue.sessionXpEarned, 20);
      expect(onSecondRequeue.heartRestoredInSession, isTrue);
      expect(onSecondRequeue.latestHearts, 4);

      cubit.revealTranslation();
      await cubit.rateCurrent(VocabReviewRating.again);

      final completed = cubit.state as VocabReviewCompleted;
      expect(completed.reviewedCount, 4);
      expect(completed.sessionXpEarned, 25);
      expect(completed.heartRestoredInSession, isTrue);
      expect(completed.latestHearts, 4);
    });
  });

  group(
    'VocabLocalDataSource & VocabRepositoryImpl context_sentence and rewards',
    () {
      test('persists context_sentence online/offline and applies server XP and hearts to local_user_profile', () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await _seedUserProfile(db);

        var offline = false;
        final tokenStore = InMemoryTokenStore(
          accessToken: 'jwt-1',
          deviceFingerprint: 'device-vocab-1',
        );
        final dispatcher = OutboxDispatcher(
          db: db,
          transport: _NoopOutboxTransport(),
          uuidV7: UuidV7(),
          initialOnline: false,
        );
        addTearDown(dispatcher.dispose);

        final apiClient = ApiClient(
          baseUrl: 'https://api.yazykoved.ru',
          tokenStore: tokenStore,
          errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
          enforceReleaseUrlCheck: false,
          onForceLogout: () async {},
          httpClientAdapter: _FakeHttpAdapter((options) async {
            if (offline) {
              throw DioException.connectionError(
                requestOptions: options,
                reason: 'offline',
              );
            }
            if (options.path == '/api/v1/vocab' && options.method == 'POST') {
              final body = options.data as Map<String, Object?>;
              return _jsonResponse(201, {
                'id': 'srv-word-1',
                'user_id': 'user-1',
                'word': body['word'],
                'translation': body['translation'],
                'context_sentence': body['context_sentence'],
                'stability': 0.4,
                'difficulty_fsrs': 5.0,
                'easiness_factor': 2.5,
                'interval_days': 0,
                'repetition': 0,
                'lapse_count': 0,
                'consecutive_failures': 0,
                'is_leech': false,
                'next_review_at': '2026-06-01T12:00:00Z',
              });
            }
            if (options.path == '/api/v1/vocab/srv-word-1/review') {
              return _jsonResponse(200, {
                'item': {
                  'id': 'srv-word-1',
                  'user_id': 'user-1',
                  'word': 'glacier',
                  'translation': 'ледник',
                  'context_sentence': 'The glacier moved slowly.',
                  'stability': 3.2,
                  'difficulty_fsrs': 4.8,
                  'easiness_factor': 2.6,
                  'interval_days': 3,
                  'repetition': 1,
                  'lapse_count': 0,
                  'consecutive_failures': 0,
                  'is_leech': false,
                  'last_reviewed_at': '2026-06-01T12:05:00Z',
                  'next_review_at': '2026-06-04T12:05:00Z',
                },
                'algorithm': 'fsrs6',
                'retrievability': 0.91,
                'scheduled_interval_days': 3,
                'xp_awarded': 10,
                'heart_restored': true,
                'hearts': 4,
                'practice_reviews_today': 3,
                'practice_heart_target': 3,
              });
            }
            return _jsonResponse(404, const {'error_code': 'NOT_FOUND'});
          }),
        );

        final local = VocabLocalDataSource(db);
        final repo = VocabRepositoryImpl(
          VocabRemoteDataSource(apiClient),
          local,
          outboxDispatcher: dispatcher,
          tokenStore: tokenStore,
        );

        final onlineAdd = await repo.addWord(
          word: 'glacier',
          translation: 'ледник',
          contextSentence: 'The glacier moved slowly.',
          idempotencyKey: UuidV7().generate(),
        );
        final createdItem = onlineAdd.valueOrNull?.item;
        expect(createdItem, isNotNull);
        expect(createdItem?.contextSentence, 'The glacier moved slowly.');

        final storedOnline = await local.readAllItems('user-1');
        expect(
          storedOnline.single.contextSentence,
          'The glacier moved slowly.',
        );

        final reviewResult = await repo.submitReview(
          item: storedOnline.single,
          rating: VocabReviewRating.good,
          idempotencyKey: UuidV7().generate(),
        );
        final reviewOutcome = reviewResult.valueOrNull;
        expect(reviewOutcome?.xpAwarded, 10);
        expect(reviewOutcome?.heartRestored, isTrue);
        expect(reviewOutcome?.hearts, 4);
        expect(reviewOutcome?.practiceReviewsToday, 3);
        expect(reviewOutcome?.practiceHeartTarget, 3);

        final profileRow = await db
            .customSelect(
              "SELECT hearts, total_xp, daily_xp_earned FROM local_user_profile WHERE user_id = 'user-1';",
            )
            .getSingle();
        expect(profileRow.read<int>('hearts'), 4);
        expect(profileRow.read<int>('total_xp'), 210);
        expect(profileRow.read<int>('daily_xp_earned'), 20);

        offline = true;
        final offlineAdd = await repo.addWord(
          word: 'aurora',
          translation: 'полярное сияние',
          contextSentence: 'We watched the green aurora overhead.',
          idempotencyKey: UuidV7().generate(),
        );
        expect(offlineAdd.valueOrNull?.stagedOffline, isTrue);
        expect(
          offlineAdd.valueOrNull?.item.contextSentence,
          'We watched the green aurora overhead.',
        );

        final outboxRow = await db
            .customSelect(
              "SELECT payload_json FROM offline_mutation_outbox WHERE operation_type = 'vocab_create';",
            )
            .getSingle();
        final outboxPayload = jsonDecode(
          outboxRow.read<String>('payload_json'),
        ) as Map<String, Object?>;
        expect(
          outboxPayload['context_sentence'],
          'We watched the green aurora overhead.',
        );
      });
    },
  );

  group('Reading sentence extraction helper', () {
    test('tokenizes words preserving punctuation and extracts exact sentences across abbreviations and decimals', () {
      const paragraph =
          'Dr. Nansen sailed across frozen seas. Explorers carried well-known compasses! Did the ice drift 2.5 kilometers?';
      final tokens = tokenizeReadingParagraph(paragraph);
      expect(tokens.map((t) => t.text).join(), paragraph);

      final wellKnown = tokens.firstWhere((t) => t.text == 'well-known');
      expect(wellKnown.isWord, isTrue);
      expect(
        extractContextSentence(paragraph, wellKnown.start, wellKnown.end),
        'Explorers carried well-known compasses!',
      );

      final nansen = tokens.firstWhere((t) => t.text == 'Nansen');
      expect(
        extractContextSentence(paragraph, nansen.start, nansen.end),
        'Dr. Nansen sailed across frozen seas.',
      );

      final kilometers = tokens.firstWhere((t) => t.text == 'kilometers');
      expect(
        extractContextSentence(paragraph, kilometers.start, kilometers.end),
        'Did the ice drift 2.5 kilometers?',
      );

      final longText =
          '${List<String>.filled(80, 'expedition').join(' ')} targetword ${List<String>.filled(80, 'glacier').join(' ')}.';
      final idx = longText.indexOf('targetword');
      final clipped = extractContextSentence(
        longText,
        idx,
        idx + 'targetword'.length,
      );
      expect(clipped.length, lessThanOrEqualTo(500));
      expect(clipped.contains('targetword'), isTrue);
    });
  });

  group('Offline ReadingRepositoryImpl on in-memory Drift SQLite', () {
    test('grades cached passage locally using answer_key_json, returns explanations, and enqueues offline_reading_submissions', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedUserProfile(db);

      final passage = _buildSamplePassage();
      final readingLocal = ReadingLocalDataSource(db);
      await readingLocal.saveOfflineReadingPack(
        OfflineReadingPackWire(
          passage: passage,
          answerKeys: const {
            'q-1': ['TRUE'],
            'q-2': ['Compasses', 'Provisions'],
            'q-3': ['Nansen', 'Dr. Nansen'],
          },
          explanations: const {
            'q-1': 'Paragraph B states the ice drifted during winter.',
            'q-2':
                'Paragraph A mentions sturdy compasses and dried provisions.',
            'q-3':
                'Paragraph A names Dr. Nansen as sailing across frozen seas.',
          },
        ),
      );

      await readingLocal.savePassageDetail(passage);
      final offlineIds = await readingLocal.loadOfflineAvailablePassageIds();
      expect(offlineIds, contains(passage.id));

      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: InMemoryTokenStore(
          accessToken: 'jwt-1',
          deviceFingerprint: 'device-reading-1',
        ),
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        enforceReleaseUrlCheck: false,
        onForceLogout: () async {},
        httpClientAdapter: _FakeHttpAdapter(
          (options) => Future<ResponseBody>.error(
            DioException.connectionError(
              requestOptions: options,
              reason: 'offline',
            ),
          ),
        ),
      );

      final repo = ReadingRepositoryImpl(
        ReadingRemoteDataSource(apiClient),
        readingLocal,
        tokenStore: InMemoryTokenStore(deviceFingerprint: 'device-reading-1'),
        nowUtcProvider: () => DateTime.utc(2026, 6, 1, 13),
      );

      final listResult = await repo.listPassages();
      final listed = listResult.valueOrNull;
      expect(listed, isNotNull);
      expect(listed?.single.id, passage.id);
      expect(listed?.single.isOfflineAvailable, isTrue);

      final startResult = await repo.startSession(
        passageId: passage.id,
        idempotencyKey: UuidV7().generate(),
      );
      final started = startResult.valueOrNull;
      expect(started, isNotNull);
      expect(started?.isOffline, isTrue);
      expect(started?.status, ReadingSessionStatus.inProgress);
      expect(started?.totalQuestions, 3);

      final submitKey = UuidV7().generate();
      final submitResult = await repo.submitAnswers(
        sessionId: started?.id ?? 'rs-fallback',
        durationSeconds: 185,
        answers: const [
          ReadingAnswerSubmission(
            questionId: 'q-1',
            answer: '  true ',
            answers: ['  true '],
          ),
          ReadingAnswerSubmission(
            questionId: 'q-2',
            answer: 'Provisions, Compasses',
            answers: ['Provisions', 'Compasses'],
          ),
          ReadingAnswerSubmission(
            questionId: 'q-3',
            answer: 'Amundsen',
            answers: ['Amundsen'],
          ),
        ],
        idempotencyKey: submitKey,
      );

      final graded = submitResult.valueOrNull;
      expect(graded, isNotNull);
      expect(graded?.isOffline, isTrue);
      expect(graded?.isCompleted, isTrue);
      expect(graded?.correctCount, 2);
      expect(graded?.totalQuestions, 3);
      expect(graded?.accuracyRatio, closeTo(2 / 3, 0.001));
      expect(graded?.xpEarned, 33);
      expect(graded?.evaluations.length, 3);
      expect(graded?.evaluations[0].isCorrect, isTrue);
      expect(
        graded?.evaluations[0].explanation,
        'Paragraph B states the ice drifted during winter.',
      );
      expect(graded?.evaluations[1].isCorrect, isTrue);
      expect(graded?.evaluations[2].isCorrect, isFalse);
      expect(graded?.evaluations[2].correctAnswer, 'Nansen');
      expect(
        graded?.evaluations[2].explanation,
        'Paragraph A names Dr. Nansen as sailing across frozen seas.',
      );

      final draft = await readingLocal.readLocalDraft(passage.id);
      expect(draft?.status, ReadingPassageLocalStatus.completed);

      final outboxRows = await db.customSelect('''
              SELECT idempotency_key, operation_type, http_method, endpoint_path, payload_json
              FROM offline_mutation_outbox;
              ''').get();
      expect(outboxRows.length, 1);
      final outboxRow = outboxRows.single;
      expect(outboxRow.read<String>('idempotency_key'), submitKey);
      expect(outboxRow.read<String>('operation_type'), 'crdt_sync');
      expect(outboxRow.read<String>('http_method'), 'POST');
      expect(outboxRow.read<String>('endpoint_path'), '/api/v1/sync/crdt');

      final payload = jsonDecode(
        outboxRow.read<String>('payload_json'),
      ) as Map<String, Object?>;
      expect(payload['device_id'], 'device-reading-1');
      final rawSubmissions = payload['offline_reading_submissions'];
      expect(rawSubmissions, isA<List<Object?>>());
      final submissions = switch (rawSubmissions) {
        final List<Object?> list => list,
        _ => const <Object?>[],
      };
      expect(submissions.length, 1);
      final rawSub = submissions.single;
      expect(rawSub, isA<Map<String, Object?>>());
      final sub = switch (rawSub) {
        final Map<String, Object?> map => map,
        _ => const <String, Object?>{},
      };
      expect(sub['passage_id'], passage.id);
      expect(sub['duration_seconds'], 185);
      final subAnswers = switch (sub['answers']) {
        final List<Object?> list => list,
        _ => const <Object?>[],
      };
      expect(subAnswers.length, 3);
    });

    test('ReadingLocalDataSource delegates enqueueOfflineReadingSubmission to OutboxDispatcher and reconciles profile balance on drain', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedUserProfile(db);

      var offline = true;
      var crdtPosts = 0;
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: InMemoryTokenStore(
          accessToken: 'jwt-1',
          deviceFingerprint: 'device-reading-outbox-1',
        ),
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        enforceReleaseUrlCheck: false,
        onForceLogout: () async {},
        httpClientAdapter: _FakeHttpAdapter((options) async {
          if (offline) {
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'offline',
            );
          }
          if (options.path == '/api/v1/sync/crdt' && options.method == 'POST') {
            crdtPosts++;
            return _jsonResponse(200, const <String, Object?>{
              'merged_xp_delta': 60,
              'merged_gems_delta': 0,
              'merged_vocab_count': 0,
              'balance': <String, Object?>{
                'gems': 77,
                'total_xp': 260,
                'daily_xp_earned': 70,
                'daily_goal_xp': 50,
                'hearts': 5,
                'current_streak': 5,
                'longest_streak': 8,
                'streak_freezes': 2,
                'subscription_tier': 'free',
              },
            });
          }
          return _jsonResponse(404, const <String, Object?>{});
        }),
      );
      addTearDown(apiClient.dio.close);

      final dispatcher = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
        uuidV7: UuidV7(),
        initialOnline: false,
      );
      addTearDown(dispatcher.dispose);

      final emittedStates = <OutboxFsmState>[];
      final sub = dispatcher.stateStream.listen(emittedStates.add);
      addTearDown(sub.cancel);

      final passage = _buildSamplePassage();
      final readingLocal = ReadingLocalDataSource(
        db,
        outboxDispatcher: dispatcher,
      );
      await readingLocal.saveOfflineReadingPack(
        OfflineReadingPackWire(
          passage: passage,
          answerKeys: const {
            'q-1': ['TRUE'],
            'q-2': ['Compasses', 'Provisions'],
            'q-3': ['Nansen'],
          },
          explanations: const {},
        ),
      );

      final repo = ReadingRepositoryImpl(
        ReadingRemoteDataSource(apiClient),
        readingLocal,
        tokenStore: InMemoryTokenStore(
          deviceFingerprint: 'device-reading-outbox-1',
        ),
        nowUtcProvider: () => DateTime.utc(2026, 6, 1, 13),
      );

      final started = (await repo.startSession(
        passageId: passage.id,
        idempotencyKey: UuidV7().generate(),
      )).valueOrNull;
      expect(started, isNotNull);

      final submitted = await repo.submitAnswers(
        sessionId: started?.id ?? 'fallback',
        durationSeconds: 120,
        answers: const [
          ReadingAnswerSubmission(
            questionId: 'q-1',
            answer: 'TRUE',
            answers: ['TRUE'],
          ),
        ],
        idempotencyKey: UuidV7().generate(),
      );
      expect(submitted.isOk, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(emittedStates, contains(OutboxFsmState.offlinePaused));

      offline = false;
      dispatcher.setOnline(true);
      await dispatcher.drain();

      expect(crdtPosts, 1);
      final remainingOutbox = await db
          .customSelect('SELECT COUNT(*) AS cnt FROM offline_mutation_outbox;')
          .getSingle();
      expect(remainingOutbox.read<int>('cnt'), 0);

      final profileRow = await db.customSelect('''
            SELECT
              gems,
              total_xp,
              daily_xp_earned,
              hearts,
              streak_freezes,
              current_streak,
              longest_streak
            FROM local_user_profile
            WHERE user_id = 'user-1';
            ''').getSingle();
      expect(profileRow.read<int>('gems'), 77);
      expect(profileRow.read<int>('total_xp'), 260);
      expect(profileRow.read<int>('daily_xp_earned'), 70);
      expect(profileRow.read<int>('hearts'), 5);
      expect(profileRow.read<int>('streak_freezes'), 2);
      expect(profileRow.read<int>('current_streak'), 5);
      expect(profileRow.read<int>('longest_streak'), 8);
    });
  });

  group('SyncLocalDataSource context_sentence preservation', () {
    test('readPendingVocabUpdates, syncNow payload, and reconcileConflictFromServer preserve context_sentence', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedUserProfile(db);
      final nowUtc = DateTime.utc(2026, 6, 1, 14);
      final nowMs = nowUtc.millisecondsSinceEpoch;

      final vocabLocal = VocabLocalDataSource(db, nowMsProvider: () => nowMs);
      await vocabLocal.upsertItem(
        _word(
          id: 'w-ctx-1',
          word: 'lantern',
          translation: 'фонарь',
          contextSentence: 'She kept a lantern near the harbor.',
        ),
        syncStatus: 'pending',
        updatedAtMs: nowMs,
      );

      final syncLocal = SyncLocalDataSource(db, nowMsProvider: () => nowMs);
      final pending = await syncLocal.readPendingVocabUpdates('user-1');
      expect(pending.length, 1);
      expect(
        pending.single.item.contextSentence,
        'She kept a lantern near the harbor.',
      );

      Map<String, Object?>? capturedSyncBody;
      final tokenStore = InMemoryTokenStore(
        accessToken: 'jwt-1',
        deviceFingerprint: 'device-ctx-sync-1',
      );
      final apiClient = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        enforceReleaseUrlCheck: false,
        onForceLogout: () async {},
        httpClientAdapter: _FakeHttpAdapter((options) async {
          if (options.path == '/api/v1/sync/crdt' && options.method == 'POST') {
            capturedSyncBody = options.data as Map<String, Object?>;
            return _jsonResponse(200, const <String, Object?>{
              'merged_xp_delta': 0,
              'merged_gems_delta': 0,
              'merged_vocab_count': 1,
              'balance': <String, Object?>{
                'gems': 50,
                'total_xp': 200,
                'daily_xp_earned': 10,
                'daily_goal_xp': 50,
                'hearts': 3,
                'current_streak': 4,
                'longest_streak': 7,
                'streak_freezes': 1,
                'subscription_tier': 'free',
              },
            });
          }
          return _jsonResponse(404, const <String, Object?>{});
        }),
      );
      addTearDown(apiClient.dio.close);

      final dispatcher = OutboxDispatcher(
        db: db,
        transport: ApiOutboxTransport(apiClient),
        uuidV7: UuidV7(),
      );
      addTearDown(dispatcher.dispose);

      final connectivity = _StaticOnlineMonitor();
      final syncRepo = SyncRepositoryImpl(
        remoteDataSource: SyncRemoteDataSource(apiClient),
        localDataSource: syncLocal,
        outboxDispatcher: dispatcher,
        connectivityMonitor: connectivity,
        tokenStore: tokenStore,
      );
      addTearDown(syncRepo.dispose);

      final syncResult = await syncRepo.syncNow();
      expect(syncResult.isOk, isTrue);
      final vocabUpdates = capturedSyncBody?['vocab_updates'];
      expect(vocabUpdates, isA<List<Object?>>());
      if (vocabUpdates case final List<Object?> updates) {
        expect(updates.length, 1);
        expect(updates.single, isA<Map<String, Object?>>());
        if (updates.single case final Map<String, Object?> first) {
          expect(
            first['context_sentence'],
            'She kept a lantern near the harbor.',
          );
        }
      }

      await syncLocal.reconcileConflictFromServer(
        userId: 'user-1',
        balance: const CrdtBalanceSnapshot(
          gems: 50,
          totalXp: 200,
          dailyXpEarned: 10,
          dailyGoalXp: 50,
          hearts: 3,
          currentStreak: 4,
          longestStreak: 7,
          streakFreezes: 1,
          subscriptionTier: SubscriptionTier.free,
        ),
        serverVocabItems: [
          _word(
            id: 'srv-ctx-2',
            word: 'strait',
            translation: 'пролив',
            contextSentence: 'The vessel crossed the frozen strait.',
          ),
        ],
      );

      final conflictRows = await db
          .customSelect(
            "SELECT word, context_sentence FROM local_vocab_items WHERE id = 'srv-ctx-2';",
          )
          .get();
      expect(conflictRows.length, 1);
      expect(
        conflictRows.single.readNullable<String>('context_sentence'),
        'The vessel crossed the frozen strait.',
      );
    });
  });

  group('UI integration for VocabReviewPage, ReadingListPage, and ReadingSessionPage', () {
    testWidgets(
      'VocabReviewPage shows suggested rating badge, requeue notice, XP pill, and heart restored banner',
      (WidgetTester tester) async {
        final syncRepo = _FakeSyncRepository();
        addTearDown(syncRepo.dispose);
        final guideStore = InMemoryVocabGuideStore();
        await guideStore.markGuideSeen();

        final cardA = _word(
          id: 'w-1',
          word: 'compass',
          translation: 'компас',
          contextSentence: 'Explorers carried sturdy compasses.',
        );
        final cardB = _word(id: 'w-2', word: 'harbor', translation: 'гавань');
        final vocabRepo = _ScriptedVocabRepository(
          dueItems: [cardA, cardB],
          reviewOutcomes: [
            VocabReviewOutcome(
              item: cardA,
              stagedOffline: false,
              xpAwarded: 10,
              heartRestored: true,
              hearts: 4,
              practiceReviewsToday: 3,
            ),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<SyncCubit>(
            create: (_) => SyncCubit(syncRepo),
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.dark,
              home: BlocProvider<VocabReviewCubit>(
                create: (_) {
                  final cubit = VocabReviewCubit(vocabRepo, UuidV7());
                  unawaited(cubit.load());
                  return cubit;
                },
                child: VocabReviewPage(guideStore: guideStore),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Показать перевод'));
        await tester.pumpAndSettle();
        expect(find.text('Подходит по времени'), findsOneWidget);

        await tester.tap(find.text('Не помню'));
        await tester.pumpAndSettle();
        expect(find.text('Вернём эту карточку в конце сессии'), findsOneWidget);
        expect(find.text('+10 XP за повторение'), findsOneWidget);
        expect(
          find.text('+1 сердце восстановлено за практику словаря!'),
          findsOneWidget,
        );
        expect(find.text('harbor'), findsOneWidget);
      },
    );

    testWidgets(
      'ReadingListPage renders offline badge and ReadingSessionPage supports paragraph TTS and offline notice',
      (WidgetTester tester) async {
        final syncRepo = _FakeSyncRepository();
        addTearDown(syncRepo.dispose);

        final listRepo = _FakeReadingRepository(
          passages: const [
            ReadingPassageSummary(
              id: 'p-offline-1',
              title: 'Arctic Expeditions',
              subtitle: 'Navigating polar seas',
              wordCount: 420,
              estimatedMinutes: 12,
              primaryInterest: 'travel',
              interestCodes: ['travel'],
              cefrLevel: CefrLevel.b2,
              difficultyElo: 1420,
              questionCount: 3,
              hasUnavailableMedia: false,
              isOfflineAvailable: true,
            ),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<SyncCubit>(
            create: (_) => SyncCubit(syncRepo),
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.dark,
              home: BlocProvider<ReadingListCubit>(
                create: (_) {
                  final cubit = ReadingListCubit(listRepo);
                  unawaited(cubit.load());
                  return cubit;
                },
                child: const ReadingListPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Доступно оффлайн'), findsOneWidget);

        final passage = _buildSamplePassage();
        final speech = _FakeSpeechSynthesizer()..holdSpeak = true;
        final vocabRepo = _ScriptedVocabRepository(dueItems: const []);
        final sessionRepo = _FakeReadingRepository(
          startSessionSnapshot: ReadingSessionSnapshot(
            id: 'rs-off-1',
            userId: 'user-1',
            status: ReadingSessionStatus.inProgress,
            totalQuestions: 3,
            correctCount: 0,
            accuracyRatio: 0,
            xpEarned: 0,
            gemsAwarded: 0,
            durationSeconds: 0,
            passage: passage,
            evaluations: const [],
            startedAtUtc: DateTime.utc(2026, 6, 1, 13),
            isOffline: true,
          ),
          submitSessionSnapshot: ReadingSessionSnapshot(
            id: 'rs-off-1',
            userId: 'user-1',
            status: ReadingSessionStatus.completed,
            totalQuestions: 3,
            correctCount: 3,
            accuracyRatio: 1.0,
            xpEarned: 50,
            gemsAwarded: 0,
            durationSeconds: 45,
            passage: passage,
            evaluations: const [
              ReadingAnswerEvaluation(
                questionId: 'q-1',
                userAnswers: ['TRUE'],
                correctAnswer: 'TRUE',
                correctAnswers: ['TRUE'],
                isCorrect: true,
              ),
            ],
            startedAtUtc: DateTime.utc(2026, 6, 1, 13),
            completedAtUtc: DateTime.utc(2026, 6, 1, 13, 1),
            isOffline: true,
          ),
        );

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: BlocProvider<ReadingSessionCubit>(
              create: (_) {
                final cubit = ReadingSessionCubit(sessionRepo, UuidV7());
                unawaited(cubit.load(passage.id));
                return cubit;
              },
              child: ReadingSessionPage(
                passageId: passage.id,
                speechSynthesizer: speech,
                vocabRepository: vocabRepo,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.text(
            'Нажмите на любое слово в тексте, чтобы сохранить его в словарь',
          ),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Озвучить абзац').first);
        await tester.pump();
        expect(speech.spokenTexts.length, 1);
        expect(speech.spokenTexts.single, passage.paragraphs.first.text);

        await tester.tap(find.byTooltip('Остановить озвучку'));
        await tester.pump();
        expect(speech.stopCalls, greaterThanOrEqualTo(2));

        speech.holdSpeak = false;
        final richTextFinder = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('compasses'),
        );
        expect(richTextFinder, findsOneWidget);
        final richTextWidget = tester.widget<RichText>(richTextFinder);
        TextSpan? compassesSpan;
        richTextWidget.text.visitChildren((span) {
          if (span is TextSpan && span.text == 'compasses') {
            compassesSpan = span;
            return false;
          }
          return true;
        });
        expect(compassesSpan?.recognizer, isA<TapGestureRecognizer>());
        if (compassesSpan?.recognizer case final TapGestureRecognizer tap) {
          tap.onTap?.call();
        }
        await tester.pumpAndSettle();

        expect(find.text('Сохранить слово'), findsWidgets);
        final sheetFields = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        );
        expect(
          tester.widget<TextField>(sheetFields.at(0)).controller?.text,
          'compasses',
        );
        expect(
          tester.widget<TextField>(sheetFields.at(1)).controller?.text,
          'Explorers carried sturdy compasses and dried provisions!',
        );

        await tester.tap(find.byTooltip('Озвучить слово'));
        await tester.pump();
        expect(speech.spokenTexts.last, 'compasses');

        await tester.enterText(sheetFields.at(2), 'компасы');
        await tester.pump();
        await tester.tap(find.text('Сохранить слово').last);
        await tester.pumpAndSettle();

        expect(vocabRepo.addedWords.length, 1);
        expect(vocabRepo.addedWords.single.word, 'compasses');
        expect(vocabRepo.addedWords.single.translation, 'компасы');
        expect(
          vocabRepo.addedWords.single.contextSentence,
          'Explorers carried sturdy compasses and dried provisions!',
        );
        expect(
          find.text('Слово «compasses» добавлено в словарь'),
          findsOneWidget,
        );

        await tester.tap(find.text('Проверить ответы'));
        await tester.pumpAndSettle();
        expect(find.text('Отправить без ответов?'), findsOneWidget);
        await tester.tap(find.text('Отправить'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.text(
            'Результат сохранён локально и синхронизируется при появлении сети',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
