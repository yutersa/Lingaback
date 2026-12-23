import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/network/error_catalog_mapper_interceptor.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';

sealed class const _RefreshOutcome();

final class const _RefreshSucceeded(final String accessToken)
    extends _RefreshOutcome;

final class _RefreshForceLogout(final DioException exception)
    extends _RefreshOutcome {
  Future<void>? _forceLogoutFuture;

  Future<void> ensureForceLogout(Future<void> Function() onForceLogout) =>
      _forceLogoutFuture ??= onForceLogout();
}

final class const _RefreshTransientFailure(final DioException exception)
    extends _RefreshOutcome;

final class AuthRefreshInterceptor({
  required final TokenStore tokenStore,
  required final Dio refreshDio,
  required final Dio retryDio,
  required final ErrorCatalogRegistry errorCatalogRegistry,
  required final Future<void> Function() onForceLogout,
  final void Function()? onAuthRefreshed,
}) extends Interceptor {
  static const String refreshPath = '/api/v1/auth/refresh';
  static const String authRetriedExtraKey = 'auth_retried';
  static const String forceLogoutHandledExtraKey = 'force_logout_handled';

  Completer<_RefreshOutcome>? _refreshInFlight;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    final errorCode = _extractErrorCode(err.response?.data);
    if (errorCode != 'AUTH_TOKEN_EXPIRED') {
      handler.next(err);
      return;
    }

    if (err.requestOptions.extra[authRetriedExtraKey] == true) {
      final failure = _resolveForceLogoutFailure(
        errorCode: 'AUTH_REFRESH_INVALID',
        traceId: _extractTraceId(err),
        httpStatus: 401,
      );
      final isOfflineQueueable =
          err.requestOptions.extra[ErrorCatalogMapperInterceptor
              .offlineQueueableExtraKey] ==
          true;
      final taggedExtra = Map<String, Object?>.from(err.requestOptions.extra);
      if (!isOfflineQueueable) {
        await onForceLogout();
        taggedExtra[forceLogoutHandledExtraKey] = true;
      }
      handler.next(
        err.copyWith(
          requestOptions: err.requestOptions.copyWith(extra: taggedExtra),
          error: failure,
        ),
      );
      return;
    }

    final sentToken = _extractBearerToken(err.requestOptions.headers);
    final currentToken = await tokenStore.readAccessToken();
    if (sentToken != null &&
        currentToken != null &&
        currentToken.isNotEmpty &&
        currentToken != sentToken) {
      await _retryWithToken(err, handler, currentToken);
      return;
    }

    final outcome = await _refreshSingleFlight(err);
    switch (outcome) {
      case _RefreshSucceeded(:final accessToken):
        await _retryWithToken(err, handler, accessToken);
      case _RefreshForceLogout(:final exception):
        final isOfflineQueueable =
            err.requestOptions.extra[ErrorCatalogMapperInterceptor
                .offlineQueueableExtraKey] ==
            true;
        final taggedExtra = Map<String, Object?>.from(err.requestOptions.extra);
        if (!isOfflineQueueable) {
          await outcome.ensureForceLogout(onForceLogout);
          taggedExtra[forceLogoutHandledExtraKey] = true;
        }
        handler.next(
          exception.copyWith(
            requestOptions: err.requestOptions.copyWith(extra: taggedExtra),
          ),
        );
      case _RefreshTransientFailure(:final exception):
        handler.next(exception.copyWith(requestOptions: err.requestOptions));
    }
  }

  Future<void> _retryWithToken(
    DioException err,
    ErrorInterceptorHandler handler,
    String accessToken,
  ) async {
    final updatedExtra = Map<String, Object?>.from(err.requestOptions.extra)
      ..[authRetriedExtraKey] = true;
    final updatedHeaders = Map<String, Object?>.from(err.requestOptions.headers)
      ..['Authorization'] = 'Bearer $accessToken';
    final retryOptions = err.requestOptions.copyWith(
      extra: updatedExtra,
      headers: updatedHeaders,
    );
    try {
      final response = await retryDio.fetch<Object?>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  static String? _extractBearerToken(Map<String, Object?> headers) {
    final raw = headers['Authorization'] ?? headers['authorization'];
    if (raw case final String value) {
      final trimmed = value.trim();
      if (trimmed.length > 7 &&
          trimmed.substring(0, 7).toLowerCase() == 'bearer ') {
        final token = trimmed.substring(7).trim();
        return token.isEmpty ? null : token;
      }
    }
    return null;
  }

  Future<_RefreshOutcome> _refreshSingleFlight(DioException originalErr) {
    final existing = _refreshInFlight;
    if (existing != null) {
      return existing.future;
    }

    final completer = Completer<_RefreshOutcome>();
    _refreshInFlight = completer;

    unawaited(_executeRefresh(originalErr, completer));
    return completer.future;
  }

  Future<void> _executeRefresh(
    DioException originalErr,
    Completer<_RefreshOutcome> completer,
  ) async {
    _RefreshOutcome outcome = _RefreshTransientFailure(
      DioException(
        requestOptions: originalErr.requestOptions,
        error: AppFailure.unexpected(),
      ),
    );
    try {
      outcome = await _performRefresh(originalErr);
    } on Object catch (err) {
      outcome = _RefreshTransientFailure(
        DioException(
          requestOptions: originalErr.requestOptions,
          error: AppFailure.unexpected(message: err.toString()),
          message: err.toString(),
        ),
      );
    } finally {
      if (!completer.isCompleted) {
        completer.complete(outcome);
      }
      if (identical(_refreshInFlight, completer)) {
        _refreshInFlight = null;
      }
    }
  }

  Future<_RefreshOutcome> _performRefresh(DioException originalErr) async {
    final refreshToken = await tokenStore.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      final failure = _resolveForceLogoutFailure(
        errorCode: 'AUTH_REFRESH_INVALID',
        traceId: _extractTraceId(originalErr),
        httpStatus: 401,
      );
      return _RefreshForceLogout(
        DioException(
          requestOptions: RequestOptions(path: refreshPath),
          type: DioExceptionType.badResponse,
          error: failure,
        ),
      );
    }

    final fingerprint = await tokenStore.getOrCreateDeviceFingerprint();

    try {
      final response = await refreshDio.post<Object?>(
        refreshPath,
        data: <String, Object?>{
          'refresh_token': refreshToken,
          'device_fingerprint': fingerprint,
        },
      );

      final parsed = _extractTokenPair(response.data);
      if (parsed == null) {
        final failure = _resolveForceLogoutFailure(
          errorCode: 'AUTH_REFRESH_INVALID',
          traceId: response.headers.value('x-request-id'),
          httpStatus: response.statusCode ?? 401,
        );
        return _RefreshForceLogout(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse,
            error: failure,
          ),
        );
      }

      await tokenStore.saveTokens(
        accessToken: parsed.accessToken,
        refreshToken: parsed.refreshToken,
      );
      onAuthRefreshed?.call();
      return _RefreshSucceeded(parsed.accessToken);
    } on DioException catch (refreshErr) {
      final refreshCode = _extractErrorCode(refreshErr.response?.data);
      final statusCode = refreshErr.response?.statusCode;
      final catalogEntry = refreshCode == null
          ? null
          : errorCatalogRegistry.lookup(refreshCode);
      final isForceLogout =
          refreshCode == 'AUTH_REFRESH_REUSE_DETECTED' ||
          refreshCode == 'AUTH_REFRESH_INVALID' ||
          catalogEntry?.clientAction == ClientAction.forceLogout;

      if (isForceLogout) {
        final payloadMap = _decodeJsonMap(refreshErr.response?.data);
        final failure = _resolveForceLogoutFailure(
          errorCode: refreshCode ?? 'AUTH_REFRESH_INVALID',
          serverMessage: _extractMessage(payloadMap),
          details: _extractDetails(payloadMap),
          traceId: _extractTraceId(refreshErr),
          httpStatus: statusCode ?? 401,
        );
        return _RefreshForceLogout(refreshErr.copyWith(error: failure));
      }

      return _RefreshTransientFailure(refreshErr);
    }
  }

  AppFailure _resolveForceLogoutFailure({
    required String errorCode,
    String? serverMessage,
    List<ErrorDetail> details = const [],
    String? traceId,
    int? httpStatus,
  }) {
    final resolved = errorCatalogRegistry.resolve(
      errorCode: errorCode,
      serverMessage: serverMessage,
      details: details,
      traceId: traceId,
      httpStatus: httpStatus,
    );
    if (resolved.clientAction == ClientAction.forceLogout) {
      return resolved;
    }
    return AppFailure(
      errorCode: resolved.errorCode,
      clientAction: ClientAction.forceLogout,
      uiMessageRu: 'Сессия завершена. Войдите в аккаунт снова.',
      message: resolved.message,
      details: resolved.details,
      traceId: resolved.traceId,
      httpStatus: resolved.httpStatus,
    );
  }

  static ({String accessToken, String refreshToken})? _extractTokenPair(
    Object? data,
  ) {
    final map = _decodeJsonMap(data);
    if (map
        case {
          'access_token': final String accessToken,
          'refresh_token': final String refreshToken,
        }
        when accessToken.isNotEmpty && refreshToken.isNotEmpty) {
      return (accessToken: accessToken, refreshToken: refreshToken);
    }
    return null;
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

  static String? _extractErrorCode(Object? data) {
    final map = _decodeJsonMap(data);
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

  static String? _extractTraceId(DioException err) {
    final map = _decodeJsonMap(err.response?.data);
    if (map case {'trace_id': final String traceId} when traceId.isNotEmpty) {
      return traceId;
    }
    final header = err.response?.headers.value('x-request-id');
    if (header != null && header.isNotEmpty) {
      return header;
    }
    return null;
  }
}
