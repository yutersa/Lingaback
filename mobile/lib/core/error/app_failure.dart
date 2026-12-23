import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';

@immutable
final class const ErrorDetail({
  required final String field,
  required final String issue,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ErrorDetail &&
          runtimeType == other.runtimeType &&
          field == other.field &&
          issue == other.issue;

  @override
  int get hashCode => Object.hash(field, issue);
}

@immutable
final class const AppFailure({
  required final String errorCode,
  required final ClientAction clientAction,
  required final String uiMessageRu,
  final String? uiMessageEn,
  final String? message,
  final List<ErrorDetail> details = const [],
  final String? traceId,
  final int? httpStatus,
  final bool retryable = false,
  final int? retryAfterSeconds,
}) {
  factory validation({
    String uiMessageRu = 'Проверьте корректность заполнения полей.',
    String uiMessageEn = 'Please check the entered fields.',
    String? message,
    List<ErrorDetail> details = const [],
    String? traceId,
    int? httpStatus = 422,
  }) => .new(
    errorCode: 'VALIDATION_ERROR',
    clientAction: ClientAction.showInline,
    uiMessageRu: uiMessageRu,
    uiMessageEn: uiMessageEn,
    message: message,
    details: details,
    traceId: traceId,
    httpStatus: httpStatus,
  );

  factory networkOffline({
    String uiMessageRu = 'Нет подключения к интернету. Проверьте сеть.',
    String uiMessageEn = 'No internet connection. Please check your network.',
    ClientAction clientAction = ClientAction.queueRetry,
    String? message,
    String? traceId,
  }) => .new(
    errorCode: 'NETWORK_OFFLINE',
    clientAction: clientAction,
    uiMessageRu: uiMessageRu,
    uiMessageEn: uiMessageEn,
    message: message,
    traceId: traceId,
    retryable: true,
  );

  factory unexpected({
    String errorCode = 'UNEXPECTED_ERROR',
    ClientAction clientAction = ClientAction.showBanner,
    String uiMessageRu = 'Не удалось выполнить запрос. Попробуйте ещё раз.',
    String uiMessageEn = 'Request failed. Please try again.',
    String? message,
    String? traceId,
    int? httpStatus,
    bool retryable = false,
  }) => .new(
    errorCode: errorCode,
    clientAction: clientAction,
    uiMessageRu: uiMessageRu,
    uiMessageEn: uiMessageEn,
    message: message,
    traceId: traceId,
    httpStatus: httpStatus,
    retryable: retryable,
  );

  String localizedMessage(String languageCode) => languageCode == 'ru'
      ? uiMessageRu
      : (uiMessageEn ?? message ?? uiMessageRu);
}
