import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';

@immutable
sealed class const OutboxSendResult();

final class const OutboxSendSuccess({
  final Map<String, Object?>? responseData,
}) extends OutboxSendResult;

final class const OutboxSendFailure(final AppFailure failure)
    extends OutboxSendResult;

abstract interface class OutboxTransport() {
  Future<OutboxSendResult> send({
    required String method,
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> payload,
  });
}
