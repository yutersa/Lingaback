import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';

final class ReadingLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
  final OutboxDispatcher? outboxDispatcher,
}) {
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Future<void> saveSummaries(List<ReadingPassageSummary> summaries) async {
    final nowMs = _nowMsProvider();
    await _db.transaction(() async {
      for (final summary in summaries) {
        await _db.customStatement(
          '''
          INSERT INTO cached_reading_passages (
            id,
            source_test_id,
            passage_number,
            title,
            subtitle,
            body_text,
            paragraphs_json,
            word_count,
            estimated_minutes,
            primary_interest,
            interest_codes_json,
            subtopics_json,
            cefr_level,
            difficulty_elo,
            updated_at_ms
          ) VALUES (?, ?, 1, ?, ?, '', '[]', ?, ?, ?, ?, '[]', ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            title = excluded.title,
            subtitle = excluded.subtitle,
            word_count = excluded.word_count,
            estimated_minutes = excluded.estimated_minutes,
            primary_interest = excluded.primary_interest,
            interest_codes_json = excluded.interest_codes_json,
            cefr_level = excluded.cefr_level,
            difficulty_elo = excluded.difficulty_elo,
            updated_at_ms = excluded.updated_at_ms;
          ''',
          [
            summary.id,
            summary.id,
            summary.title,
            summary.subtitle,
            if (summary.wordCount < 1) 1 else summary.wordCount,
            if (summary.estimatedMinutes < 1) 1 else summary.estimatedMinutes,
            summary.primaryInterest,
            jsonEncode(summary.interestCodes),
            cefrToWire(summary.cefrLevel),
            summary.difficultyElo.clamp(100, 3000),
            nowMs,
          ],
        );
      }
    });
  }

  Future<void> savePassageDetail(
    ReadingPassage passage, {
    Map<String, List<String>>? answerKeys,
    Map<String, String?>? explanations,
  }) async {
    final nowMs = _nowMsProvider();
    final bodyText = [for (final p in passage.paragraphs) p.text].join('\n\n');
    final paragraphsJson = jsonEncode([
      for (final p in passage.paragraphs) {'id': p.id, 'text': p.text},
    ]);
    await _db.transaction(() async {
      final existingQuestionRows = await _db
          .customSelect(
            '''
        SELECT q.id, q.answer_key_json, q.explanation
        FROM cached_reading_questions q
        INNER JOIN cached_reading_groups g ON g.id = q.group_id
        WHERE g.passage_id = ?;
        ''',
            variables: [Variable.withString(passage.id)],
          )
          .get();
      final preservedAnswerKeys = <String, String>{
        for (final row in existingQuestionRows)
          row.read<String>('id'): row.read<String>('answer_key_json'),
      };
      final preservedExplanations = <String, String?>{
        for (final row in existingQuestionRows)
          row.read<String>('id'): row.readNullable<String>('explanation'),
      };

      await _db.customStatement(
        '''
        INSERT INTO cached_reading_passages (
          id,
          source_test_id,
          passage_number,
          title,
          subtitle,
          body_text,
          paragraphs_json,
          word_count,
          estimated_minutes,
          primary_interest,
          interest_codes_json,
          subtopics_json,
          cefr_level,
          difficulty_elo,
          updated_at_ms
        ) VALUES (?, ?, 1, ?, ?, ?, ?, ?, ?, ?, ?, '[]', ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          title = excluded.title,
          subtitle = excluded.subtitle,
          body_text = excluded.body_text,
          paragraphs_json = excluded.paragraphs_json,
          word_count = excluded.word_count,
          estimated_minutes = excluded.estimated_minutes,
          primary_interest = excluded.primary_interest,
          interest_codes_json = excluded.interest_codes_json,
          cefr_level = excluded.cefr_level,
          difficulty_elo = excluded.difficulty_elo,
          updated_at_ms = excluded.updated_at_ms;
        ''',
        [
          passage.id,
          passage.id,
          passage.title,
          passage.subtitle,
          bodyText,
          paragraphsJson,
          if (passage.wordCount < 1) 1 else passage.wordCount,
          if (passage.estimatedMinutes < 1) 1 else passage.estimatedMinutes,
          passage.primaryInterest,
          jsonEncode(passage.interestCodes),
          cefrToWire(passage.cefrLevel),
          passage.difficultyElo.clamp(100, 3000),
          nowMs,
        ],
      );
      await _db.customStatement(
        'DELETE FROM cached_reading_groups WHERE passage_id = ?;',
        [passage.id],
      );
      for (final group in passage.groups) {
        await _db.customStatement(
          '''
          INSERT INTO cached_reading_groups (
            id,
            passage_id,
            sort_order,
            question_type,
            selection_mode,
            instruction,
            context_title,
            context_text,
            has_word_bank,
            requires_media,
            media_status,
            options_json
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 'not_required', ?);
          ''',
          [
            group.id,
            passage.id,
            if (group.sortOrder < 0) 0 else group.sortOrder,
            group.questionType,
            if (group.selectionMode == 'multiple') 'multiple' else 'single',
            group.instruction,
            group.contextTitle,
            group.contextText,
            if (group.hasWordBank) 1 else 0,
            jsonEncode(group.options),
          ],
        );
        for (final question in group.questions) {
          final String answerKeyJson;
          if (answerKeys != null && answerKeys.containsKey(question.id)) {
            answerKeyJson = jsonEncode(answerKeys[question.id] ?? const []);
          } else {
            answerKeyJson = preservedAnswerKeys[question.id] ?? '[]';
          }
          final String? explanation;
          if (explanations != null && explanations.containsKey(question.id)) {
            final rawExplanation = explanations[question.id]?.trim();
            explanation = rawExplanation != null && rawExplanation.isNotEmpty
                ? rawExplanation
                : null;
          } else {
            explanation = preservedExplanations[question.id];
          }
          await _db.customStatement(
            '''
            INSERT INTO cached_reading_questions (
              id,
              group_id,
              question_number,
              prompt_text,
              options_json,
              answer_key_json,
              explanation,
              cefr_level,
              difficulty_elo
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
            ''',
            [
              question.id,
              group.id,
              if (question.questionNumber < 1) 1 else question.questionNumber,
              question.text,
              if (question.options == null)
                null
              else
                jsonEncode(question.options),
              answerKeyJson,
              explanation,
              cefrToWire(question.cefrLevel),
              question.difficultyElo.clamp(100, 3000),
            ],
          );
        }
      }
    });
  }

  Future<void> saveOfflineReadingPack(OfflineReadingPackWire pack) =>
      savePassageDetail(
        pack.passage,
        answerKeys: pack.answerKeys,
        explanations: pack.explanations,
      );

  Future<Set<String>> loadOfflineAvailablePassageIds() async {
    final rows = await _db.customSelect('''
      SELECT p.id
      FROM cached_reading_passages p
      WHERE TRIM(p.paragraphs_json) <> ''
        AND TRIM(p.paragraphs_json) <> '[]'
        AND EXISTS (
          SELECT 1
          FROM cached_reading_groups g
          INNER JOIN cached_reading_questions q ON q.group_id = g.id
          WHERE g.passage_id = p.id
            AND TRIM(q.answer_key_json) <> ''
            AND TRIM(q.answer_key_json) <> '[]'
        );
      ''').get();
    return <String>{for (final row in rows) row.read<String>('id')};
  }

  Future<ReadingPassage?> loadCachedPassageDetail(String passageId) async {
    final passageRows = await _db
        .customSelect(
          '''
      SELECT
        id,
        title,
        subtitle,
        body_text,
        paragraphs_json,
        word_count,
        estimated_minutes,
        primary_interest,
        interest_codes_json,
        cefr_level,
        difficulty_elo
      FROM cached_reading_passages
      WHERE id = ?
      LIMIT 1;
      ''',
          variables: [Variable.withString(passageId)],
        )
        .get();
    if (passageRows.isEmpty) {
      return null;
    }
    final passageRow = passageRows.single;
    final paragraphs = _decodeParagraphs(
      passageRow.read<String>('paragraphs_json'),
      passageRow.read<String>('body_text'),
    );
    if (paragraphs.isEmpty) {
      return null;
    }

    final groupRows = await _db
        .customSelect(
          '''
      SELECT
        id,
        sort_order,
        question_type,
        selection_mode,
        instruction,
        context_title,
        context_text,
        has_word_bank,
        options_json
      FROM cached_reading_groups
      WHERE passage_id = ?
      ORDER BY sort_order ASC, id ASC;
      ''',
          variables: [Variable.withString(passageId)],
        )
        .get();

    final questionRows = await _db
        .customSelect(
          '''
      SELECT
        q.id,
        q.group_id,
        q.question_number,
        q.prompt_text,
        q.options_json,
        q.cefr_level,
        q.difficulty_elo
      FROM cached_reading_questions q
      INNER JOIN cached_reading_groups g ON g.id = q.group_id
      WHERE g.passage_id = ?
      ORDER BY g.sort_order ASC, q.question_number ASC;
      ''',
          variables: [Variable.withString(passageId)],
        )
        .get();

    final questionsByGroup = <String, List<ReadingQuestion>>{};
    for (final qRow in questionRows) {
      final groupId = qRow.read<String>('group_id');
      final rawOptions = qRow.readNullable<String>('options_json');
      final question = ReadingQuestion(
        id: qRow.read<String>('id'),
        questionNumber: math.max(1, qRow.read<int>('question_number')),
        text: qRow.read<String>('prompt_text'),
        options: rawOptions == null ? null : _decodeStringList(rawOptions),
        cefrLevel:
            cefrFromWire(qRow.read<String>('cefr_level')) ?? CefrLevel.b2,
        difficultyElo: qRow.read<int>('difficulty_elo').clamp(100, 3000),
      );
      (questionsByGroup[groupId] ??= <ReadingQuestion>[]).add(question);
    }

    final groups = <ReadingQuestionGroup>[];
    for (final gRow in groupRows) {
      final groupId = gRow.read<String>('id');
      final groupQuestions = questionsByGroup[groupId] ?? const [];
      groups.add(
        ReadingQuestionGroup(
          id: groupId,
          sortOrder: math.max(0, gRow.read<int>('sort_order')),
          questionType: gRow.read<String>('question_type'),
          selectionMode: gRow.read<String>('selection_mode'),
          instruction: gRow.read<String>('instruction'),
          contextTitle: gRow.readNullable<String>('context_title'),
          contextText: gRow.readNullable<String>('context_text'),
          hasWordBank: gRow.read<int>('has_word_bank') == 1,
          options: _decodeStringList(gRow.read<String>('options_json')),
          questions: List<ReadingQuestion>.unmodifiable(groupQuestions),
        ),
      );
    }

    final hasQuestions = groups.any((group) => group.questions.isNotEmpty);
    if (!hasQuestions) {
      return null;
    }

    return ReadingPassage(
      id: passageRow.read<String>('id'),
      title: passageRow.read<String>('title'),
      subtitle: passageRow.read<String>('subtitle'),
      paragraphs: paragraphs,
      wordCount: math.max(1, passageRow.read<int>('word_count')),
      estimatedMinutes: math.max(1, passageRow.read<int>('estimated_minutes')),
      primaryInterest: passageRow.read<String>('primary_interest'),
      interestCodes: _decodeStringList(
        passageRow.read<String>('interest_codes_json'),
      ),
      cefrLevel:
          cefrFromWire(passageRow.read<String>('cefr_level')) ?? CefrLevel.b2,
      difficultyElo: passageRow.read<int>('difficulty_elo').clamp(100, 3000),
      groups: List<ReadingQuestionGroup>.unmodifiable(groups),
    );
  }

  Future<Map<String, ({List<String> answers, String? explanation})>>
  loadCachedPassageAnswerKeys(String passageId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT
        q.id,
        q.answer_key_json,
        q.explanation
      FROM cached_reading_questions q
      INNER JOIN cached_reading_groups g ON g.id = q.group_id
      WHERE g.passage_id = ?
      ORDER BY g.sort_order ASC, q.question_number ASC;
      ''',
          variables: [Variable.withString(passageId)],
        )
        .get();
    final map = <String, ({List<String> answers, String? explanation})>{};
    for (final row in rows) {
      final answers = _decodeStringList(row.read<String>('answer_key_json'));
      if (answers.isEmpty) {
        continue;
      }
      final rawExplanation = row.readNullable<String>('explanation')?.trim();
      final explanation = rawExplanation != null && rawExplanation.isNotEmpty
          ? rawExplanation
          : null;
      map[row.read<String>('id')] = (
        answers: answers,
        explanation: explanation,
      );
    }
    return Map<
      String,
      ({List<String> answers, String? explanation})
    >.unmodifiable(map);
  }

  Future<String?> findPassageIdByLocalSessionId(String sessionId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT id
      FROM cached_reading_passages
      WHERE local_session_id = ?
      LIMIT 1;
      ''',
          variables: [Variable.withString(sessionId)],
        )
        .get();
    if (rows.isEmpty) {
      return null;
    }
    return rows.single.read<String>('id');
  }

  Future<String?> readActiveUserId() async {
    final rows = await _db.customSelect('''
      SELECT user_id
      FROM local_user_profile
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return null;
    }
    return rows.single.read<String>('user_id');
  }

  Future<String?> readKnownDeviceId() async {
    final rows = await _db.customSelect('''
      SELECT device_id
      FROM local_crdt_counters
      ORDER BY updated_at_ms DESC
      LIMIT 1;
      ''').get();
    if (rows.isEmpty) {
      return null;
    }
    return rows.single.read<String>('device_id');
  }

  Future<void> enqueueOfflineReadingSubmission(
    OfflineReadingSubmissionWire submission, {
    required String deviceId,
    required String idempotencyKey,
  }) async {
    final payload = <String, Object?>{
      'device_id': deviceId,
      'xp_g_counter': const <String, int>{},
      'gems_g_counter': const <String, int>{},
      'vocab_updates': const <Object?>[],
      'offline_lesson_submissions': const <Object?>[],
      'offline_reading_submissions': <Map<String, Object?>>[
        submission.toJson(),
      ],
    };
    if (outboxDispatcher case final dispatcher?) {
      await dispatcher.enqueue(
        idempotencyKey: idempotencyKey,
        operationType: OutboxOperationType.crdtSync,
        httpMethod: 'POST',
        endpointPath: '/api/v1/sync/crdt',
        payload: payload,
      );
      return;
    }
    final nowMs = _nowMsProvider();
    await _db.customStatement(
      '''
      INSERT INTO offline_mutation_outbox (
        idempotency_key,
        operation_type,
        http_method,
        endpoint_path,
        payload_json,
        created_at_ms,
        retry_count,
        max_retries,
        next_retry_at_ms,
        status
      ) VALUES (?, 'crdt_sync', 'POST', '/api/v1/sync/crdt', ?, ?, 0, 8, ?, 'pending')
      ON CONFLICT(idempotency_key) DO NOTHING;
      ''',
      [idempotencyKey, jsonEncode(payload), nowMs, nowMs],
    );
  }

  Future<List<ReadingPassageSummary>> readCachedSummaries({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async {
    final offlineAvailableIds = await loadOfflineAvailablePassageIds();
    final rows = await _db.customSelect('''
      SELECT
        p.id,
        p.title,
        p.subtitle,
        p.word_count,
        p.estimated_minutes,
        p.primary_interest,
        p.interest_codes_json,
        p.cefr_level,
        p.difficulty_elo,
        (
          SELECT COUNT(*)
          FROM cached_reading_questions q
          INNER JOIN cached_reading_groups g ON g.id = q.group_id
          WHERE g.passage_id = p.id
        ) AS question_count,
        EXISTS (
          SELECT 1
          FROM cached_reading_groups g2
          WHERE g2.passage_id = p.id
            AND g2.requires_media = 1
            AND g2.media_status = 'missing_image_text_only'
        ) AS has_unavailable_media,
        p.local_status,
        p.local_answers_json,
        p.local_elapsed_seconds,
        p.local_last_accuracy_ratio
      FROM cached_reading_passages p
      ORDER BY p.difficulty_elo ASC, p.id ASC;
      ''').get();

    final result = <ReadingPassageSummary>[];
    for (final row in rows) {
      final level =
          cefrFromWire(row.read<String>('cefr_level')) ?? CefrLevel.b2;
      final primaryInterest = row.read<String>('primary_interest');
      final interests = _decodeStringList(
        row.read<String>('interest_codes_json'),
      );
      final hasUnavailableMedia = row.read<int>('has_unavailable_media') == 1;
      if (excludeMissingMedia && hasUnavailableMedia) {
        continue;
      }
      if (cefrLevel != null && level != cefrLevel) {
        continue;
      }
      if (interest != null &&
          interest.isNotEmpty &&
          primaryInterest != interest &&
          !interests.contains(interest)) {
        continue;
      }
      final id = row.read<String>('id');
      final localStatus = readingLocalStatusFromWire(
        row.read<String>('local_status'),
      );
      final answersMap = _decodeAnswersMap(
        row.read<String>('local_answers_json'),
      );
      final answeredCount = _countNonEmptyAnswers(answersMap);
      final rawAccuracy = row.readNullable<double>('local_last_accuracy_ratio');
      result.add(
        ReadingPassageSummary(
          id: id,
          title: row.read<String>('title'),
          subtitle: row.read<String>('subtitle'),
          wordCount: row.read<int>('word_count'),
          estimatedMinutes: row.read<int>('estimated_minutes'),
          primaryInterest: primaryInterest,
          interestCodes: interests,
          cefrLevel: level,
          difficultyElo: row.read<int>('difficulty_elo'),
          questionCount: row.read<int>('question_count'),
          hasUnavailableMedia: hasUnavailableMedia,
          isOfflineAvailable: offlineAvailableIds.contains(id),
          localStatus: localStatus,
          localLastAccuracyRatio: rawAccuracy?.clamp(0.0, 1.0),
          localElapsedSeconds: math.max(
            0,
            row.read<int>('local_elapsed_seconds'),
          ),
          localAnsweredCount: answeredCount,
        ),
      );
    }
    return List<ReadingPassageSummary>.unmodifiable(result);
  }

  Future<ReadingLocalDraft?> readLocalDraft(String passageId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT
        id,
        local_status,
        local_session_id,
        local_answers_json,
        local_elapsed_seconds,
        local_last_accuracy_ratio,
        local_completed_at_ms
      FROM cached_reading_passages
      WHERE id = ?;
      ''',
          variables: [Variable.withString(passageId)],
        )
        .get();
    if (rows.isEmpty) {
      return null;
    }
    return _draftFromRow(rows.single);
  }

  Future<Map<String, ReadingLocalDraft>> readAllLocalProgress() async {
    final rows = await _db.customSelect('''
      SELECT
        id,
        local_status,
        local_session_id,
        local_answers_json,
        local_elapsed_seconds,
        local_last_accuracy_ratio,
        local_completed_at_ms
      FROM cached_reading_passages
      WHERE local_status <> 'not_started';
      ''').get();
    final progress = <String, ReadingLocalDraft>{};
    for (final row in rows) {
      final draft = _draftFromRow(row);
      progress[draft.passageId] = draft;
    }
    return Map<String, ReadingLocalDraft>.unmodifiable(progress);
  }

  Future<void> saveLocalDraft({
    required String passageId,
    required String sessionId,
    required Map<String, List<String>> answersByQuestionId,
    required int elapsedSeconds,
  }) async {
    await _db.customStatement(
      '''
      UPDATE cached_reading_passages
      SET
        local_status = 'in_progress',
        local_session_id = ?,
        local_answers_json = ?,
        local_elapsed_seconds = ?,
        local_completed_at_ms = NULL
      WHERE id = ?;
      ''',
      [
        sessionId,
        jsonEncode(answersByQuestionId),
        math.max(0, elapsedSeconds),
        passageId,
      ],
    );
  }

  Future<void> markPassageCompleted({
    required String passageId,
    required double accuracyRatio,
    required DateTime completedAtUtc,
  }) async {
    await _db.customStatement(
      '''
      UPDATE cached_reading_passages
      SET
        local_status = 'completed',
        local_session_id = NULL,
        local_answers_json = '{}',
        local_elapsed_seconds = 0,
        local_last_accuracy_ratio = ?,
        local_completed_at_ms = ?
      WHERE id = ?;
      ''',
      [
        accuracyRatio.clamp(0.0, 1.0),
        completedAtUtc.toUtc().millisecondsSinceEpoch,
        passageId,
      ],
    );
  }

  static ReadingLocalDraft _draftFromRow(QueryRow row) {
    final completedAtMs = row.readNullable<int>('local_completed_at_ms');
    final rawRatio = row.readNullable<double>('local_last_accuracy_ratio');
    return ReadingLocalDraft(
      passageId: row.read<String>('id'),
      status: readingLocalStatusFromWire(row.read<String>('local_status')),
      sessionId: row.readNullable<String>('local_session_id'),
      answersByQuestionId: _decodeAnswersMap(
        row.read<String>('local_answers_json'),
      ),
      elapsedSeconds: math.max(0, row.read<int>('local_elapsed_seconds')),
      lastAccuracyRatio: rawRatio?.clamp(0.0, 1.0),
      completedAtUtc: completedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(completedAtMs, isUtc: true),
    );
  }

  static int _countNonEmptyAnswers(Map<String, List<String>> answers) {
    var count = 0;
    for (final entry in answers.entries) {
      if (entry.value.any((v) => v.trim().isNotEmpty)) {
        count++;
      }
    }
    return count;
  }

  static Map<String, List<String>> _decodeAnswersMap(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<Object?, Object?>) {
        final result = <String, List<String>>{};
        for (final entry in decoded.entries) {
          if (entry.key case final String questionId) {
            if (entry.value case final List<Object?> rawList) {
              result[questionId] = List<String>.unmodifiable([
                for (final item in rawList)
                  if (item case final String value) value,
              ]);
            }
          }
        }
        return Map<String, List<String>>.unmodifiable(result);
      }
    } on FormatException {
      return const {};
    }
    return const {};
  }

  static List<String> _decodeStringList(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<Object?>) {
        return List<String>.unmodifiable([
          for (final item in decoded)
            if (item case final String value) value,
        ]);
      }
    } on FormatException {
      return const [];
    }
    return const [];
  }

  static List<ReadingParagraph> _decodeParagraphs(
    String rawJson,
    String fallbackBody,
  ) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<Object?>) {
        final paragraphs = <ReadingParagraph>[];
        for (var i = 0; i < decoded.length; i++) {
          final entry = decoded[i];
          if (entry is Map<Object?, Object?>) {
            final id = entry['id'];
            final text = entry['text'];
            if (id is String && text is String && text.trim().isNotEmpty) {
              paragraphs.add(ReadingParagraph(id: id, text: text));
            }
          }
        }
        if (paragraphs.isNotEmpty) {
          return List<ReadingParagraph>.unmodifiable(paragraphs);
        }
      }
    } on FormatException {
      final trimmed = fallbackBody.trim();
      if (trimmed.isEmpty) {
        return const <ReadingParagraph>[];
      }
    }
    final trimmed = fallbackBody.trim();
    if (trimmed.isEmpty) {
      return const <ReadingParagraph>[];
    }
    final chunks = trimmed
        .split(RegExp(r'\n\s*\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return List<ReadingParagraph>.unmodifiable([
      for (var i = 0; i < chunks.length; i++)
        ReadingParagraph(id: 'P${i + 1}', text: chunks[i]),
    ]);
  }
}
