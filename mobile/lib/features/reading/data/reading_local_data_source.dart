import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';

final class ReadingLocalDataSource(
  final AppDatabase _db, {
  int Function()? nowMsProvider,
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

  Future<void> savePassageDetail(ReadingPassage passage) async {
    final nowMs = _nowMsProvider();
    final bodyText = [for (final p in passage.paragraphs) p.text].join('\n\n');
    final paragraphsJson = jsonEncode([
      for (final p in passage.paragraphs) {'id': p.id, 'text': p.text},
    ]);
    await _db.transaction(() async {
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
          await _db.customStatement(
            '''
            INSERT INTO cached_reading_questions (
              id,
              group_id,
              question_number,
              prompt_text,
              options_json,
              cefr_level,
              difficulty_elo
            ) VALUES (?, ?, ?, ?, ?, ?, ?);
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
              cefrToWire(question.cefrLevel),
              question.difficultyElo.clamp(100, 3000),
            ],
          );
        }
      }
    });
  }

  Future<List<ReadingPassageSummary>> readCachedSummaries({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async {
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
          id: row.read<String>('id'),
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
}
