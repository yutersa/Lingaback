import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';

enum ContentReportKind(final String wireValue) {
  exercise('exercise'),
  readingPassage('reading_passage'),
  readingQuestion('reading_question'),
}

enum ContentReportReason(final String wireValue) {
  typo('typo'),
  wrongAnswer('wrong_answer'),
  audioIssue('audio_issue'),
  unclearPrompt('unclear_prompt'),
  other('other'),
}

abstract interface class ContentFeedbackRepository() {
  Future<Result<void, AppFailure>> submitReport({
    required ContentReportKind contentKind,
    required String contentId,
    required ContentReportReason reason,
    String comment = '',
    required String idempotencyKey,
  });
}
