import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';

final class ErrorCatalogMapperInterceptor(
  final ErrorCatalogRegistry _errorCatalogRegistry,
) extends Interceptor {
  static const String offlineQueueableExtraKey = 'is_offline_queueable';

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is AppFailure) {
      handler.next(err);
      return;
    }

    final payloadMap = _decodeJsonMap(err.response?.data);
    final traceId = _extractTraceId(payloadMap, err.response?.headers);
    final statusCode = err.response?.statusCode;

    if (_isNetworkFailure(err)) {
      final isQueueable =
          err.requestOptions.extra[offlineQueueableExtraKey] == true;
      final failure = AppFailure.networkOffline(
        clientAction: isQueueable
            ? ClientAction.queueRetry
            : ClientAction.showBanner,
        message: err.message,
        traceId: traceId,
      );
      handler.next(err.copyWith(error: failure));
      return;
    }

    final errorCode = _extractErrorCode(payloadMap);
    final retryAfterSeconds = _parseRetryAfterSeconds(err.response?.headers);
    if (errorCode != null) {
      final resolved = _errorCatalogRegistry.resolve(
        errorCode: errorCode,
        serverMessage: _extractMessage(payloadMap),
        details: _extractDetails(payloadMap),
        traceId: traceId,
        httpStatus: statusCode,
      );
      final failure = retryAfterSeconds == null
          ? resolved
          : AppFailure(
              errorCode: resolved.errorCode,
              clientAction: resolved.clientAction,
              uiMessageRu: resolved.uiMessageRu,
              uiMessageEn: resolved.uiMessageEn,
              message: resolved.message,
              details: resolved.details,
              traceId: resolved.traceId,
              httpStatus: resolved.httpStatus,
              retryable: resolved.retryable,
              retryAfterSeconds: retryAfterSeconds,
            );
      handler.next(err.copyWith(error: failure));
      return;
    }

    if (err.type == DioExceptionType.cancel) {
      handler.next(
        err.copyWith(
          error: AppFailure.unexpected(
            errorCode: 'REQUEST_CANCELLED',
            clientAction: ClientAction.none,
            message: err.message,
            traceId: traceId,
          ),
        ),
      );
      return;
    }

    if (statusCode == 429) {
      final resolved = _errorCatalogRegistry.resolve(
        errorCode: 'RATE_LIMIT_EXCEEDED',
        serverMessage: err.message,
        traceId: traceId,
        httpStatus: 429,
      );
      handler.next(
        err.copyWith(
          error: AppFailure(
            errorCode: resolved.errorCode,
            clientAction: resolved.clientAction,
            uiMessageRu: resolved.uiMessageRu,
            uiMessageEn: resolved.uiMessageEn,
            message: resolved.message,
            details: resolved.details,
            traceId: resolved.traceId,
            httpStatus: resolved.httpStatus,
            retryable: resolved.retryable,
            retryAfterSeconds: retryAfterSeconds,
          ),
        ),
      );
      return;
    }

    if (statusCode == 503) {
      handler.next(
        err.copyWith(
          error: _errorCatalogRegistry.resolve(
            errorCode: 'DATABASE_UNAVAILABLE',
            serverMessage: err.message,
            traceId: traceId,
            httpStatus: 503,
          ),
        ),
      );
      return;
    }

    if (statusCode != null && statusCode >= 500) {
      handler.next(
        err.copyWith(
          error: _errorCatalogRegistry.resolve(
            errorCode: 'INTERNAL_SERVER_ERROR',
            serverMessage: err.message,
            traceId: traceId,
            httpStatus: statusCode,
          ),
        ),
      );
      return;
    }

    handler.next(
      err.copyWith(
        error: AppFailure.unexpected(
          message: err.message,
          traceId: traceId,
          httpStatus: statusCode,
        ),
      ),
    );
  }

  static bool _isNetworkFailure(DioException err) => switch (err.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError => true,
    DioExceptionType.unknown =>
      err.error is SocketException ||
          err.error is HandshakeException ||
          err.error is TlsException ||
          err.error is HttpException,
    DioExceptionType.badCertificate ||
    DioExceptionType.badResponse ||
    DioExceptionType.cancel ||
    DioExceptionType.transformTimeout => false,
  };

  static int? _parseRetryAfterSeconds(Headers? headers) {
    final raw = headers?.value('retry-after')?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed <= 0) {
      return null;
    }
    return parsed > 600 ? 600 : parsed;
  }

  static Map<Object?, Object?>? _decodeJsonMap(Object? data) {
    if (data is Map<Object?, Object?>) {
      return data;
    }
    if (data is String && data.isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<Object?, Object?>) {
          return decoded;
        }
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  static String? _extractErrorCode(Map<Object?, Object?>? map) {
    if (map case {'error_code': final String code} when code.isNotEmpty) {
      return code;
    }
    return null;
  }

  static String? _extractMessage(Map<Object?, Object?>? map) {
    if (map case {'message': final String message}) {
      return message;
    }
    return null;
  }

  static List<ErrorDetail> _extractDetails(Map<Object?, Object?>? map) {
    if (map case {'details': final List<Object?> rawDetails}) {
      return [
        for (final item in rawDetails)
          if (item case {
            'field': final String field,
            'issue': final String issue,
          })
            ErrorDetail(field: field, issue: issue),
      ];
    }
    return const [];
  }

  static String? _extractTraceId(Map<Object?, Object?>? map, Headers? headers) {
    if (map case {'trace_id': final String traceId} when traceId.isNotEmpty) {
      return traceId;
    }
    final header = headers?.value('x-request-id');
    if (header != null && header.isNotEmpty) {
      return header;
    }
    return null;
  }
}
