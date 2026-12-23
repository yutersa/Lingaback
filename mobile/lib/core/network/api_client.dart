import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_config.dart';
import 'package:yazykoved_mobile/core/network/auth_header_interceptor.dart';
import 'package:yazykoved_mobile/core/network/auth_refresh_interceptor.dart';
import 'package:yazykoved_mobile/core/network/error_catalog_mapper_interceptor.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';

final class ApiClient._(
  final Dio _dio,
  final void Function(AppFailure failure, {bool wipeAlreadyPerformed})?
  _onForceLogoutFailure,
) {
  factory({
    required TokenStore tokenStore,
    required ErrorCatalogRegistry errorCatalogRegistry,
    required Future<void> Function() onForceLogout,
    void Function()? onAuthRefreshed,
    void Function(AppFailure failure, {bool wipeAlreadyPerformed})?
    onForceLogoutFailure,
    UuidV7? uuidV7,
    String baseUrl = ApiConfig.baseUrl,
    bool? enforceReleaseUrlCheck,
    Dio? dio,
    Dio? refreshDio,
    HttpClientAdapter? httpClientAdapter,
  }) {
    final parsedUri = Uri.tryParse(baseUrl);
    final isRelease = enforceReleaseUrlCheck ?? kReleaseMode;
    if (parsedUri == null ||
        !ApiConfig.isValidBaseUrl(parsedUri, isRelease: isRelease)) {
      throw ArgumentError.value(
        baseUrl,
        'baseUrl',
        'Invalid API base URL for current build mode.',
      );
    }

    final defaultOptions = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      headers: const <String, Object?>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    final mainDio = dio ?? Dio(defaultOptions);
    final bareRefreshDio = refreshDio ?? Dio(defaultOptions);
    if (httpClientAdapter != null) {
      mainDio.httpClientAdapter = httpClientAdapter;
      if (refreshDio == null) {
        bareRefreshDio.httpClientAdapter = httpClientAdapter;
      }
    }

    mainDio.interceptors.addAll([
      AuthHeaderInterceptor(tokenStore),
      IdempotencyKeyInterceptor(uuidV7 ?? UuidV7()),
      AuthRefreshInterceptor(
        tokenStore: tokenStore,
        refreshDio: bareRefreshDio,
        retryDio: mainDio,
        errorCatalogRegistry: errorCatalogRegistry,
        onForceLogout: onForceLogout,
        onAuthRefreshed: onAuthRefreshed,
      ),
      ErrorCatalogMapperInterceptor(errorCatalogRegistry),
    ]);

    return ._(mainDio, onForceLogoutFailure);
  }

  int _sessionEpoch = 0;

  void invalidateSession() {
    _sessionEpoch += 1;
  }

  Dio get dio => _dio;

  Future<Result<T, AppFailure>> get<T>(
    String path, {
    required Result<T, AppFailure> Function(Object? data) decoder,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? extra,
  }) => _request(
    method: 'GET',
    path: path,
    decoder: decoder,
    queryParameters: queryParameters,
    extra: extra,
  );

  Future<Result<T, AppFailure>> post<T>(
    String path, {
    required Result<T, AppFailure> Function(Object? data) decoder,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? extra,
  }) => _request(
    method: 'POST',
    path: path,
    decoder: decoder,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
  );

  Future<Result<T, AppFailure>> put<T>(
    String path, {
    required Result<T, AppFailure> Function(Object? data) decoder,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? extra,
  }) => _request(
    method: 'PUT',
    path: path,
    decoder: decoder,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
  );

  Future<Result<T, AppFailure>> patch<T>(
    String path, {
    required Result<T, AppFailure> Function(Object? data) decoder,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? extra,
  }) => _request(
    method: 'PATCH',
    path: path,
    decoder: decoder,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
  );

  Future<Result<T, AppFailure>> delete<T>(
    String path, {
    required Result<T, AppFailure> Function(Object? data) decoder,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? extra,
  }) => _request(
    method: 'DELETE',
    path: path,
    decoder: decoder,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
  );

  Future<Result<T, AppFailure>> _request<T>({
    required String method,
    required String path,
    required Result<T, AppFailure> Function(Object? data) decoder,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? extra,
  }) async {
    final requestEpoch = _sessionEpoch;
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(method: method, extra: extra),
      );
      if (requestEpoch != _sessionEpoch) {
        return Err(
          AppFailure.unexpected(
            errorCode: 'REQUEST_CANCELLED',
            clientAction: ClientAction.none,
          ),
        );
      }
      return decoder(response.data);
    } on DioException catch (err) {
      if (err.error case final AppFailure failure) {
        if (failure.clientAction == ClientAction.forceLogout) {
          final alreadyHandled =
              err.requestOptions.extra[AuthRefreshInterceptor
                  .forceLogoutHandledExtraKey] ==
              true;
          _onForceLogoutFailure?.call(
            failure,
            wipeAlreadyPerformed: alreadyHandled,
          );
        }
        return Err(failure);
      }
      return Err(
        AppFailure.unexpected(
          message: err.message,
          httpStatus: err.response?.statusCode,
        ),
      );
    }
  }
}

final class ApiOutboxTransport(final ApiClient _apiClient)
    implements OutboxTransport {
  @override
  Future<OutboxSendResult> send({
    required String method,
    required String path,
    required String idempotencyKey,
    required Map<String, Object?> payload,
  }) async {
    final extra = <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
      ErrorCatalogMapperInterceptor.offlineQueueableExtraKey: true,
    };

    final Result<Map<String, Object?>?, AppFailure> result =
        switch (method.toUpperCase()) {
          'POST' => await _apiClient.post<Map<String, Object?>?>(
            path,
            data: payload,
            extra: extra,
            decoder: _jsonMapDecoder,
          ),
          'PUT' => await _apiClient.put<Map<String, Object?>?>(
            path,
            data: payload,
            extra: extra,
            decoder: _jsonMapDecoder,
          ),
          'PATCH' => await _apiClient.patch<Map<String, Object?>?>(
            path,
            data: payload,
            extra: extra,
            decoder: _jsonMapDecoder,
          ),
          'DELETE' => await _apiClient.delete<Map<String, Object?>?>(
            path,
            data: payload.isEmpty ? null : payload,
            extra: extra,
            decoder: _jsonMapDecoder,
          ),
          _ => Err<Map<String, Object?>?, AppFailure>(
            AppFailure.unexpected(
              errorCode: 'METHOD_NOT_ALLOWED',
              message: 'Unsupported outbox HTTP method: $method',
            ),
          ),
        };

    return switch (result) {
      Ok(:final value) => OutboxSendSuccess(responseData: value),
      Err(:final failure) => OutboxSendFailure(failure),
    };
  }

  static Result<Map<String, Object?>?, AppFailure> _jsonMapDecoder(
    Object? raw,
  ) {
    if (raw is Map<Object?, Object?>) {
      return Ok<Map<String, Object?>?, AppFailure>({
        for (final entry in raw.entries)
          if (entry.key case final String k) k: entry.value,
      });
    }
    return const Ok<Map<String, Object?>?, AppFailure>(null);
  }
}
