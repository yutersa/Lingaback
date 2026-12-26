import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

enum ReadingPassageLocalStatus() {
  notStarted,
  inProgress,
  completed,
}

String readingLocalStatusToWire(ReadingPassageLocalStatus status) =>
    switch (status) {
      ReadingPassageLocalStatus.notStarted => 'not_started',
      ReadingPassageLocalStatus.inProgress => 'in_progress',
      ReadingPassageLocalStatus.completed => 'completed',
    };

ReadingPassageLocalStatus readingLocalStatusFromWire(String raw) =>
    switch (raw) {
      'in_progress' => ReadingPassageLocalStatus.inProgress,
      'completed' => ReadingPassageLocalStatus.completed,
      _ => ReadingPassageLocalStatus.notStarted,
    };

final class const ReadingLocalDraft({
  required final String passageId,
  required final ReadingPassageLocalStatus status,
  final String? sessionId,
  final Map<String, List<String>> answersByQuestionId = const {},
  final int elapsedSeconds = 0,
  final double? lastAccuracyRatio,
  final DateTime? completedAtUtc,
}) {
  int get answeredCount {
    var count = 0;
    for (final entry in answersByQuestionId.entries) {
      if (entry.value.any((v) => v.trim().isNotEmpty)) {
        count++;
      }
    }
    return count;
  }
}

abstract final class const ReadingSessionStatus._() {
  static const String inProgress = 'in_progress';
  static const String completed = 'completed';
}

final class const ReadingPassageSummary({
  required final String id,
  required final String title,
  required final String subtitle,
  required final int wordCount,
  required final int estimatedMinutes,
  required final String primaryInterest,
  required final List<String> interestCodes,
  required final CefrLevel cefrLevel,
  required final int difficultyElo,
  required final int questionCount,
  required final bool hasUnavailableMedia,
  final bool isOfflineAvailable = false,
  final ReadingPassageLocalStatus localStatus =
      ReadingPassageLocalStatus.notStarted,
  final double? localLastAccuracyRatio,
  final int localElapsedSeconds = 0,
  final int localAnsweredCount = 0,
}) {
  ReadingPassageSummary copyWithLocalProgress({
    ReadingPassageLocalStatus? localStatus,
    double? localLastAccuracyRatio,
    bool clearLastAccuracyRatio = false,
    int? localElapsedSeconds,
    int? localAnsweredCount,
    bool? isOfflineAvailable,
  }) => ReadingPassageSummary(
    id: id,
    title: title,
    subtitle: subtitle,
    wordCount: wordCount,
    estimatedMinutes: estimatedMinutes,
    primaryInterest: primaryInterest,
    interestCodes: interestCodes,
    cefrLevel: cefrLevel,
    difficultyElo: difficultyElo,
    questionCount: questionCount,
    hasUnavailableMedia: hasUnavailableMedia,
    isOfflineAvailable: isOfflineAvailable ?? this.isOfflineAvailable,
    localStatus: localStatus ?? this.localStatus,
    localLastAccuracyRatio: clearLastAccuracyRatio
        ? null
        : (localLastAccuracyRatio ?? this.localLastAccuracyRatio),
    localElapsedSeconds: localElapsedSeconds ?? this.localElapsedSeconds,
    localAnsweredCount: localAnsweredCount ?? this.localAnsweredCount,
  );

  static Result<ReadingPassageSummary, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'title': final String title,
      'subtitle': final String subtitle,
      'word_count': final int wordCount,
      'estimated_minutes': final int estimatedMinutes,
      'primary_interest': final String primaryInterest,
      'interest_codes': final List<Object?> rawInterests,
      'cefr_level': final String rawCefr,
      'difficulty_elo': final int difficultyElo,
      'question_count': final int questionCount,
      'has_unavailable_media': final bool hasUnavailableMedia,
    }) {
      final level = cefrFromWire(rawCefr);
      if (level == null || wordCount < 1 || estimatedMinutes < 1) {
        return Err(AppFailure.validation());
      }
      return Ok(
        ReadingPassageSummary(
          id: id,
          title: title,
          subtitle: subtitle,
          wordCount: wordCount,
          estimatedMinutes: estimatedMinutes,
          primaryInterest: primaryInterest,
          interestCodes: List<String>.unmodifiable([
            for (final item in rawInterests)
              if (item case final String code) code,
          ]),
          cefrLevel: level,
          difficultyElo: difficultyElo.clamp(100, 3000),
          questionCount: questionCount < 0 ? 0 : questionCount,
          hasUnavailableMedia: hasUnavailableMedia,
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const ReadingAnswerSubmission({
  required final String questionId,
  final String answer = '',
  final List<String>? answers,
}) {
  Map<String, Object?> toJson() => <String, Object?>{
    'question_id': questionId,
    'answer': answer,
    if (answers != null) 'answers': answers,
  };
}

final class const ReadingAnswerEvaluation({
  required final String questionId,
  required final List<String> userAnswers,
  required final String correctAnswer,
  required final List<String> correctAnswers,
  required final bool isCorrect,
  final String? explanation,
  final String? locationInText,
}) {
  static Result<ReadingAnswerEvaluation, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'question_id': final String questionId,
      'user_answers': final List<Object?> rawUserAnswers,
      'correct_answer': final String correctAnswer,
      'correct_answers': final List<Object?> rawCorrectAnswers,
      'is_correct': final bool isCorrect,
    }) {
      return Ok(
        ReadingAnswerEvaluation(
          questionId: questionId,
          userAnswers: List<String>.unmodifiable([
            for (final item in rawUserAnswers)
              if (item case final String s) s,
          ]),
          correctAnswer: correctAnswer,
          correctAnswers: List<String>.unmodifiable([
            for (final item in rawCorrectAnswers)
              if (item case final String s) s,
          ]),
          isCorrect: isCorrect,
          explanation: switch (json['explanation']) {
            final String s when s.trim().isNotEmpty => s,
            _ => null,
          },
          locationInText: switch (json['location_in_text']) {
            final String s when s.trim().isNotEmpty => s,
            _ => null,
          },
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const ReadingSessionSnapshot({
  required final String id,
  required final String userId,
  required final String status,
  required final int totalQuestions,
  required final int correctCount,
  required final double accuracyRatio,
  required final int xpEarned,
  required final int gemsAwarded,
  required final int durationSeconds,
  required final ReadingPassage passage,
  required final List<ReadingAnswerEvaluation> evaluations,
  required final DateTime startedAtUtc,
  final DateTime? completedAtUtc,
  final bool isOffline = false,
}) {
  bool get isCompleted => status == ReadingSessionStatus.completed;

  static Result<ReadingSessionSnapshot, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'user_id': final String userId,
      'status': final String status,
      'total_questions': final int totalQuestions,
      'correct_count': final int correctCount,
      'accuracy_ratio': final num accuracyRatio,
      'xp_earned': final int xpEarned,
      'gems_awarded': final int gemsAwarded,
      'duration_seconds': final int durationSeconds,
      'passage': final Object? rawPassage,
      'evaluations': final List<Object?> rawEvaluations,
      'started_at': final String rawStartedAt,
    }) {
      final startedAt = DateTime.tryParse(rawStartedAt)?.toUtc();
      final passageMap = _asMap(rawPassage);
      if (startedAt == null || passageMap == null || totalQuestions < 1) {
        return Err(AppFailure.validation());
      }
      final DateTime? completedAtUtc;
      switch (json['completed_at']) {
        case null:
          completedAtUtc = null;
        case final String rawCompleted:
          final parsed = DateTime.tryParse(rawCompleted);
          if (parsed == null) {
            return Err(AppFailure.validation());
          }
          completedAtUtc = parsed.toUtc();
        default:
          return Err(AppFailure.validation());
      }

      final passageResult = _passageFromJson(passageMap);
      final ReadingPassage passage;
      switch (passageResult) {
        case Ok(:final value):
          passage = value;
        case Err(:final failure):
          return Err(failure);
      }

      final evaluations = <ReadingAnswerEvaluation>[];
      for (final rawEval in rawEvaluations) {
        final evalMap = _asMap(rawEval);
        if (evalMap == null) {
          return Err(AppFailure.validation());
        }
        switch (ReadingAnswerEvaluation.fromJson(evalMap)) {
          case Ok(:final value):
            evaluations.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }

      return Ok(
        ReadingSessionSnapshot(
          id: id,
          userId: userId,
          status: status,
          totalQuestions: totalQuestions,
          correctCount: correctCount < 0 ? 0 : correctCount,
          accuracyRatio: accuracyRatio.toDouble().clamp(0.0, 1.0),
          xpEarned: xpEarned < 0 ? 0 : xpEarned,
          gemsAwarded: gemsAwarded < 0 ? 0 : gemsAwarded,
          durationSeconds: durationSeconds < 0 ? 0 : durationSeconds,
          passage: passage,
          evaluations: List<ReadingAnswerEvaluation>.unmodifiable(evaluations),
          startedAtUtc: startedAt,
          completedAtUtc: completedAtUtc,
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  static Result<ReadingPassage, AppFailure> _passageFromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'title': final String title,
      'subtitle': final String subtitle,
      'paragraphs': final List<Object?> rawParagraphs,
      'word_count': final int wordCount,
      'estimated_minutes': final int estimatedMinutes,
      'primary_interest': final String primaryInterest,
      'interest_codes': final List<Object?> rawInterests,
      'cefr_level': final String rawCefr,
      'difficulty_elo': final int difficultyElo,
      'groups': final List<Object?> rawGroups,
    }) {
      final level = cefrFromWire(rawCefr);
      if (level == null || wordCount < 1 || estimatedMinutes < 1) {
        return Err(AppFailure.validation());
      }

      final paragraphs = <ReadingParagraph>[];
      for (final rawParagraph in rawParagraphs) {
        final map = _asMap(rawParagraph);
        if (map case {'id': final String pId, 'text': final String pText}) {
          paragraphs.add(ReadingParagraph(id: pId, text: pText));
        } else {
          return Err(AppFailure.validation());
        }
      }

      final groups = <ReadingQuestionGroup>[];
      for (final rawGroup in rawGroups) {
        final map = _asMap(rawGroup);
        if (map == null) {
          return Err(AppFailure.validation());
        }
        switch (_groupFromJson(map)) {
          case Ok(:final value):
            groups.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }
      groups.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      return Ok(
        ReadingPassage(
          id: id,
          title: title,
          subtitle: subtitle,
          paragraphs: List<ReadingParagraph>.unmodifiable(paragraphs),
          wordCount: wordCount,
          estimatedMinutes: estimatedMinutes,
          primaryInterest: primaryInterest,
          interestCodes: List<String>.unmodifiable([
            for (final item in rawInterests)
              if (item case final String code) code,
          ]),
          cefrLevel: level,
          difficultyElo: difficultyElo.clamp(100, 3000),
          groups: List<ReadingQuestionGroup>.unmodifiable(groups),
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  static Result<ReadingQuestionGroup, AppFailure> _groupFromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'sort_order': final int sortOrder,
      'question_type': final String questionType,
      'selection_mode': final String selectionMode,
      'instruction': final String instruction,
      'has_word_bank': final bool hasWordBank,
      'options': final List<Object?> rawOptions,
      'questions': final List<Object?> rawQuestions,
    }) {
      final questions = <ReadingQuestion>[];
      for (final rawQuestion in rawQuestions) {
        final map = _asMap(rawQuestion);
        if (map == null) {
          return Err(AppFailure.validation());
        }
        switch (_questionFromJson(map)) {
          case Ok(:final value):
            questions.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }
      questions.sort((a, b) => a.questionNumber.compareTo(b.questionNumber));

      return Ok(
        ReadingQuestionGroup(
          id: id,
          sortOrder: sortOrder,
          questionType: questionType,
          selectionMode: selectionMode,
          instruction: instruction,
          contextTitle: switch (json['context_title']) {
            final String s => s,
            _ => null,
          },
          contextText: switch (json['context_text']) {
            final String s => s,
            _ => null,
          },
          hasWordBank: hasWordBank,
          options: List<String>.unmodifiable([
            for (final item in rawOptions)
              if (item case final String opt) opt,
          ]),
          questions: List<ReadingQuestion>.unmodifiable(questions),
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  static Result<ReadingQuestion, AppFailure> _questionFromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'question_number': final int questionNumber,
      'text': final String text,
      'cefr_level': final String rawCefr,
      'difficulty_elo': final int difficultyElo,
    }) {
      final level = cefrFromWire(rawCefr);
      if (level == null || questionNumber < 1) {
        return Err(AppFailure.validation());
      }
      final List<String>? options = switch (json['options']) {
        final List<Object?> rawList => List<String>.unmodifiable([
          for (final item in rawList)
            if (item case final String s) s,
        ]),
        _ => null,
      };
      return Ok(
        ReadingQuestion(
          id: id,
          questionNumber: questionNumber,
          text: text,
          options: options,
          cefrLevel: level,
          difficultyElo: difficultyElo.clamp(100, 3000),
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  static Map<String, Object?>? _asMap(Object? raw) {
    if (raw is Map<Object?, Object?>) {
      return {
        for (final entry in raw.entries)
          if (entry.key case final String k) k: entry.value,
      };
    }
    return null;
  }
}
