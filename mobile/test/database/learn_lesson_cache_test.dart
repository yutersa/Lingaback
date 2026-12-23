import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_local_data_source.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_local_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_remote_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_repository_impl.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

import 'sqlite_test_bootstrap.dart';

UserDomainModel _makeUser({
  String id = 'user-1',
  int hearts = 5,
  int gems = 100,
  int totalXp = 200,
  int dailyXpEarned = 30,
  DateTime? lastHeartRegenTimeUtc,
}) =>
    UserDomainModel.createNew(
      id: id,
      email: 'user@example.com',
      displayName: 'Анна',
      nativeLanguage: 'ru',
      targetLanguage: 'en',
      eloRating: 1150,
    ).copyWith(
      hearts: hearts,
      gems: gems,
      totalXp: totalXp,
      dailyXpEarned: dailyXpEarned,
      lastHeartRegenTimeUtc: lastHeartRegenTimeUtc,
    );

List<ExerciseDomainModel> _sevenExercises() => [
  for (var i = 0; i < 7; i++)
    ExerciseDomainModel(
      id: 'ex-$i',
      type: ExerciseType.values[i],
      question: 'Question $i',
      correctAnswer: 'ans-$i',
      acceptableAnswers: const [],
      options: ['opt-a-$i', 'opt-b-$i'],
      topic: 'topic_$i',
      level: CefrLevel.values[i % CefrLevel.values.length],
      difficulty: 900 + i * 50,
    ),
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

Map<String, Object?> _sessionWire({
  required String id,
  required String status,
  required int currentIndex,
  required int remainingHearts,
  required int comboStreak,
  required int correctCount,
  required double accuracyRatio,
  required int xpEarned,
  required int heartsLost,
  required List<ExerciseDomainModel> exercises,
  DateTime? completedAtUtc,
}) => <String, Object?>{
  'id': id,
  'user_id': 'user-1',
  'state': status,
  'current_index': currentIndex,
  'remaining_hearts': remainingHearts,
  'combo_streak': comboStreak,
  'correct_count': correctCount,
  'has_used_silence_forgiveness': false,
  'freeze_expires_at': null,
  'accuracy_ratio': accuracyRatio,
  'xp_earned': xpEarned,
  'hearts_lost': heartsLost,
  'exercises': [
    for (final ex in exercises)
      <String, Object?>{
        'id': ex.id,
        'exercise_type': switch (ex.type) {
          ExerciseType.matchingPairs => 'matching_pairs',
          ExerciseType.multipleChoice => 'multiple_choice',
          ExerciseType.wordOrder => 'word_order',
          ExerciseType.fillBlank => 'fill_blank',
          ExerciseType.listening => 'listening',
          ExerciseType.translation => 'translation',
          ExerciseType.speaking => 'speaking',
        },
        'topic': ex.topic,
        'question': ex.question,
        'distractors': ex.options ?? const <String>[],
        'difficulty_elo': ex.difficulty,
        'cefr_level': ex.level.name.toUpperCase(),
      },
  ],
  'started_at': '2026-05-01T10:00:00Z',
  'completed_at': completedAtUtc?.toIso8601String(),
};

void main() {
  late AppDatabase db;
  late LearnLocalDataSource learnLocal;
  late LessonLocalDataSource lessonLocal;
  var nowMs = 1750000000000;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    nowMs = 1750000000000;
    learnLocal = LearnLocalDataSource(db, nowMsProvider: () => nowMs);
    lessonLocal = LessonLocalDataSource(db, nowMsProvider: () => nowMs);
  });

  tearDown(() async {
    await db.close();
  });

  group('LearnLocalDataSource FK-safe upserts & GrammarKnowledgeGraph', () {
    test('upserts local_user_profile with ON CONFLICT DO UPDATE without FK cascade wipes and handles null lastHeartRegenTimeUtc', () async {
      await learnLocal.upsertProfile(_makeUser());

      await db.customStatement(
        'INSERT INTO local_vocab_items (id, user_id, word, translation, next_review_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?);',
        ['vocab-1', 'user-1', 'house', 'дом', nowMs + 60000, nowMs],
      );

      final regenRow = await db
          .customSelect(
            'SELECT last_heart_regen_at_ms FROM local_user_profile WHERE user_id = ?;',
            variables: [const Variable<String>('user-1')],
          )
          .getSingle();
      expect(regenRow.read<int>('last_heart_regen_at_ms'), nowMs);

      nowMs += 5000;
      await learnLocal.upsertProfile(_makeUser(hearts: 4, gems: 125));

      final vocabCount = await db
          .customSelect('SELECT COUNT(*) AS cnt FROM local_vocab_items;')
          .getSingle();
      expect(vocabCount.read<int>('cnt'), 1);

      final cached = await learnLocal.readCachedProfile();
      expect(cached?.hearts, 4);
      expect(cached?.gems, 125);
      expect(
        cached?.lastHeartRegenTimeUtc,
        DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true),
      );
    });

    test('saveGrammarGraph maps code -> node.id, skips self-loops and missing codes, preserves pending local_knowledge_mastery, and recomputes weak prereqs', () async {
      await learnLocal.upsertProfile(_makeUser());

      const graph = GrammarGraphSnapshot(
        nodes: <GrammarNode>[
          GrammarNode(
            id: 'node-base',
            code: 'present_simple',
            title: 'Present Simple',
            cefrLevel: CefrLevel.a1,
            mastery: 0.50,
            prerequisiteCodes: <String>['present_simple', 'nonexistent_code'],
          ),
          GrammarNode(
            id: 'node-mid',
            code: 'past_simple',
            title: 'Past Simple',
            cefrLevel: CefrLevel.a2,
            mastery: 0.80,
            prerequisiteCodes: <String>['present_simple'],
          ),
          GrammarNode(
            id: 'node-adv',
            code: 'present_perfect',
            title: 'Present Perfect',
            cefrLevel: CefrLevel.b1,
            mastery: 0.90,
            prerequisiteCodes: <String>['past_simple'],
          ),
        ],
        edges: <GrammarEdge>[
          GrammarEdge(
            prerequisiteCode: 'present_simple',
            targetCode: 'present_simple',
          ),
          GrammarEdge(
            prerequisiteCode: 'present_simple',
            targetCode: 'past_simple',
          ),
          GrammarEdge(
            prerequisiteCode: 'past_simple',
            targetCode: 'present_perfect',
          ),
        ],
      );

      await learnLocal.saveGrammarGraph('user-1', graph);

      final prereqRows = await db
          .customSelect(
            'SELECT node_id, prerequisite_id FROM cached_knowledge_prerequisites ORDER BY node_id;',
          )
          .get();
      expect(prereqRows.length, 2);
      for (final row in prereqRows) {
        expect(
          row.read<String>('node_id'),
          isNot(row.read<String>('prerequisite_id')),
        );
      }

      await learnLocal.markGrammarMasteryPending(
        'user-1',
        'present_simple',
        0.92,
      );

      await learnLocal.saveGrammarGraph(
        'user-1',
        const GrammarGraphSnapshot(
          nodes: <GrammarNode>[
            GrammarNode(
              id: 'node-base',
              code: 'present_simple',
              title: 'Present Simple Updated',
              cefrLevel: CefrLevel.a1,
              mastery: 0.20,
            ),
            GrammarNode(
              id: 'node-mid',
              code: 'past_simple',
              title: 'Past Simple',
              cefrLevel: CefrLevel.a2,
              mastery: 0.60,
              prerequisiteCodes: <String>['present_simple'],
            ),
            GrammarNode(
              id: 'node-adv',
              code: 'present_perfect',
              title: 'Present Perfect',
              cefrLevel: CefrLevel.b1,
              mastery: 0.90,
              prerequisiteCodes: <String>['past_simple'],
            ),
          ],
        ),
      );

      final masteryRow = await db
          .customSelect(
            'SELECT mastery, sync_status FROM local_knowledge_mastery WHERE user_id = ? AND node_id = ?;',
            variables: [
              const Variable<String>('user-1'),
              const Variable<String>('node-base'),
            ],
          )
          .getSingle();
      expect(masteryRow.read<double>('mastery'), 0.92);
      expect(masteryRow.read<String>('sync_status'), 'pending');

      final cached = await learnLocal.readCachedGrammarGraph('user-1');
      final advNode = cached.nodes.firstWhere(
        (n) => n.code == 'present_perfect',
      );
      expect(advNode.weakPrerequisiteCodes, ['past_simple']);
      expect(cached.resolveFirstWeakTitle(advNode), 'Past Simple');

      final baseNode = cached.nodes.firstWhere(
        (n) => n.code == 'present_simple',
      );
      expect(baseNode.title, 'Present Simple Updated');
      expect(baseNode.mastery, 0.92);
    });
  });

  group('LessonLocalDataSource 7-slot caching & FK parity', () {
    test('saves and updates 7-slot lesson session with ON CONFLICT DO UPDATE without RESTRICT/CASCADE violations', () async {
      await learnLocal.upsertProfile(_makeUser());

      final exercises = _sevenExercises();
      final initialSession = LessonSessionSnapshot(
        id: 'lesson-1',
        userId: 'user-1',
        status: LessonSessionStatus.inProgress,
        currentIndex: 0,
        remainingHearts: 5,
        comboStreak: 0,
        correctCount: 0,
        hasUsedSilenceForgiveness: false,
        accuracyRatio: 0.0,
        xpEarned: 0,
        heartsLost: 0,
        exercises: exercises,
        startedAtUtc: DateTime.utc(2026, 5, 1, 10),
      );

      await lessonLocal.saveLessonSession(initialSession);

      final updatedSession = LessonSessionSnapshot(
        id: 'lesson-1',
        userId: 'user-1',
        status: LessonSessionStatus.feedbackGood,
        currentIndex: 3,
        remainingHearts: 4,
        comboStreak: 2,
        correctCount: 3,
        hasUsedSilenceForgiveness: true,
        freezeExpiresAtUtc: DateTime.utc(2026, 5, 1, 10, 15),
        accuracyRatio: 0.75,
        xpEarned: 45,
        heartsLost: 1,
        exercises: [
          exercises[0].copyWith(question: 'Updated Question 0'),
          ...exercises.skip(1),
        ],
        startedAtUtc: DateTime.utc(2026, 5, 1, 10),
      );

      await lessonLocal.saveLessonSession(updatedSession);

      final itemCount = await db
          .customSelect(
            'SELECT COUNT(*) AS cnt FROM local_lesson_session_items WHERE lesson_id = ?;',
            variables: [const Variable<String>('lesson-1')],
          )
          .getSingle();
      expect(itemCount.read<int>('cnt'), 7);

      final roundtrip = await lessonLocal.readCachedLessonSession('lesson-1');
      expect(roundtrip, isNotNull);
      expect(roundtrip?.status, LessonSessionStatus.feedbackGood);
      expect(roundtrip?.currentIndex, 3);
      expect(roundtrip?.remainingHearts, 4);
      expect(roundtrip?.comboStreak, 2);
      expect(roundtrip?.correctCount, 3);
      expect(roundtrip?.hasUsedSilenceForgiveness, isTrue);
      expect(roundtrip?.freezeExpiresAtUtc, DateTime.utc(2026, 5, 1, 10, 15));
      expect(roundtrip?.accuracyRatio, 0.75);
      expect(roundtrip?.xpEarned, 45);
      expect(roundtrip?.heartsLost, 1);
      expect(roundtrip?.exercises.length, 7);
      expect(roundtrip?.exercises.first.question, 'Updated Question 0');
      expect(roundtrip?.exercises.first.options, ['opt-a-0', 'opt-b-0']);
    });

    test('LessonRepositoryImpl falls back to cached session offline and applies completion rewards only once', () async {
      await learnLocal.upsertProfile(
        _makeUser().copyWith(
          lastPlayedDate: LocalDate.fromDateTime(
            DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true),
          ),
        ),
      );
      var isOffline = false;
      final exercises = _sevenExercises();
      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (isOffline) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          );
        }
        return _jsonResponse(
          200,
          _sessionWire(
            id: 'lesson-done',
            status: 'completed',
            currentIndex: 7,
            remainingHearts: 4,
            comboStreak: 5,
            correctCount: 6,
            accuracyRatio: 6 / 7,
            xpEarned: 80,
            heartsLost: 1,
            exercises: exercises,
            completedAtUtc: DateTime.utc(2026, 5, 1, 10, 5),
          ),
        );
      });
      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      addTearDown(client.dio.close);

      final repo = LessonRepositoryImpl(
        LessonRemoteDataSource(client),
        lessonLocal,
      );

      final firstLoad = await repo.loadLesson('lesson-done');
      expect(firstLoad.isOk, isTrue);

      await repo.loadLesson('lesson-done');

      final profileAfter = await learnLocal.readCachedProfile();
      expect(profileAfter?.hearts, 4);
      expect(profileAfter?.totalXp, 280);
      expect(profileAfter?.dailyXpEarned, 110);
      expect(profileAfter?.gems, 125);

      isOffline = true;
      final offlineLoad = await repo.loadLesson('lesson-done');
      expect(offlineLoad.isOk, isTrue);
      expect(offlineLoad.valueOrNull?.id, 'lesson-done');
      expect(offlineLoad.valueOrNull?.exercises.length, 7);
    });
  });
}
