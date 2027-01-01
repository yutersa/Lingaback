import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/features/feedback/domain/content_feedback_models.dart';

final class ContentFeedbackRepositoryImpl(final ApiClient _apiClient)
    implements ContentFeedbackRepository {
  @override
  Future<Result<void, AppFailure>> submitReport({
    required ContentReportKind contentKind,
    required String contentId,
    required ContentReportReason reason,
    String comment = '',
    required String idempotencyKey,
  }) async {
    final result = await _apiClient.post<void>(
      '/api/v1/feedback/content-report',
      decoder: (_) => const Ok(null),
      data: <String, Object?>{
        'content_kind': contentKind.wireValue,
        'content_id': contentId.trim(),
        'reason': reason.wireValue,
        'comment': comment.trim(),
      },
      extra: <String, Object?>{
        IdempotencyKeyInterceptor.extraKey: idempotencyKey,
      },
    );
    return switch (result) {
      Ok() => const Ok(null),
      Err(:final failure) => Err(failure),
    };
  }
}
