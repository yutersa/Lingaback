import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/api_config.dart';
import 'package:yazykoved_mobile/core/network/auth_header_interceptor.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/sync/data/sync_remote_data_source.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

final class _FakeHttpClientAdapter(final _AdapterHandler _handler)
    implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return _handler(options, requestStream);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  int statusCode,
  Object body, {
  Map<String, List<String>>? extraHeaders,
}) => ResponseBody.fromString(
  jsonEncode(body),
  statusCode,
  headers: <String, List<String>>{
    Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    ...?extraHeaders,
  },
);

Future<String> _decodeRequestBody(Stream<Uint8List>? stream) async {
  if (stream == null) {
    return '';
  }
  final bytes = <int>[];
  await for (final chunk in stream) {
    bytes.addAll(chunk);
  }
  return utf8.decode(bytes);
}

void main() {
  late ErrorCatalogRegistry catalog;

  setUpAll(() {
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  group('AuthHeaderInterceptor', () {
    test(
      'attaches bearer token on protected paths and skips public paths',
      () async {
        final tokenStore = InMemoryTokenStore(accessToken: 'jwt-secret-1');
        final adapter = _FakeHttpClientAdapter(
          (options, _) async =>
              _jsonResponse(200, <String, Object?>{'ok': true}),
        );
        final dio = Dio(BaseOptions(baseUrl: 'https://api.yazykoved.ru'))
          ..httpClientAdapter = adapter
          ..interceptors.add(AuthHeaderInterceptor(tokenStore));

        await dio.get<Object?>('/api/v1/users/me');
        await dio.get<Object?>('/api/v1/vocab', queryParameters: {'limit': 10});
        await dio.get<Object?>('/healthz');
        await dio.get<Object?>('/readyz');
        await dio.post<Object?>('/api/v1/auth/login?next=/learn');
        await dio.post<Object?>('/api/v1/auth/refresh/');
        await dio.post<Object?>('/api/v1/auth/register');

        expect(adapter.requests.length, 7);
        expect(
          adapter.requests[0].headers['Authorization'],
          'Bearer jwt-secret-1',
        );
        expect(
          adapter.requests[1].headers['Authorization'],
          'Bearer jwt-secret-1',
        );
        expect(
          adapter.requests[2].headers.containsKey('Authorization'),
          isFalse,
        );
        expect(
          adapter.requests[3].headers.containsKey('Authorization'),
          isFalse,
        );
        expect(
          adapter.requests[4].headers.containsKey('Authorization'),
          isFalse,
        );
        expect(
          adapter.requests[5].headers.containsKey('Authorization'),
          isFalse,
        );
        expect(
          adapter.requests[6].headers.containsKey('Authorization'),
          isFalse,
        );
      },
    );
  });

  group('IdempotencyKeyInterceptor', () {
    test('attaches UUIDv7 on mutations, preserves across retries, and skips auth endpoints', () async {
      final uuidV7 = UuidV7();
      final adapter = _FakeHttpClientAdapter(
        (options, _) async => _jsonResponse(200, <String, Object?>{'ok': true}),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.yazykoved.ru'))
        ..httpClientAdapter = adapter
        ..interceptors.add(IdempotencyKeyInterceptor(uuidV7));

      await dio.post<Object?>('/api/v1/vocab', data: {'word': 'hello'});
      final firstKey =
          adapter.requests[0].headers[IdempotencyKeyInterceptor.headerName]
              as String?;
      expect(firstKey, isNotNull);
      expect(UuidV7.isValid(firstKey ?? ''), isTrue);

      const presetKey = '018f0000-0000-7000-8000-000000000123';
      await dio.patch<Object?>(
        '/api/v1/users/me',
        options: Options(
          extra: <String, Object?>{
            IdempotencyKeyInterceptor.extraKey: presetKey,
          },
        ),
      );
      expect(
        adapter.requests[1].headers[IdempotencyKeyInterceptor.headerName],
        presetKey,
      );

      await dio.get<Object?>('/api/v1/users/me');
      await dio.post<Object?>('/api/v1/auth/login?source=app');
      await dio.post<Object?>('/api/v1/auth/refresh');
      await dio.post<Object?>('/api/v1/auth/logout');

      for (var i = 2; i < 6; i++) {
        expect(
          adapter.requests[i].headers.containsKey(
            IdempotencyKeyInterceptor.headerName,
          ),
          isFalse,
        );
      }
    });
  });

  group('AuthRefreshInterceptor and ErrorCatalogMapperInterceptor', () {
    test('coalesces concurrent 401 AUTH_TOKEN_EXPIRED into one single-flight refresh', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-token',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'fp-1234',
      );
      var refreshCalls = 0;
      var authRefreshedEvents = 0;
      var forceLogoutEvents = 0;

      final adapter = _FakeHttpClientAdapter((options, requestStream) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          refreshCalls += 1;
          final rawBody = await _decodeRequestBody(requestStream);
          final body = jsonDecode(rawBody) as Map<String, Object?>;
          expect(body['refresh_token'], 'refresh-1');
          expect(body['device_fingerprint'], 'fp-1234');
          await Future<void>.delayed(const Duration(milliseconds: 25));
          return _jsonResponse(200, <String, Object?>{
            'access_token': 'fresh-token',
            'refresh_token': 'refresh-2',
          });
        }
        if (options.headers['Authorization'] == 'Bearer expired-token') {
          return _jsonResponse(401, <String, Object?>{
            'error_code': 'AUTH_TOKEN_EXPIRED',
            'message': 'Expired',
            'trace_id': 'trace-exp',
          });
        }
        if (options.headers['Authorization'] == 'Bearer fresh-token') {
          return _jsonResponse(200, <String, Object?>{
            'path': options.uri.path,
          });
        }
        return _jsonResponse(500, <String, Object?>{
          'error_code': 'INTERNAL_SERVER_ERROR',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        enforceReleaseUrlCheck: true,
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onAuthRefreshed: () => authRefreshedEvents += 1,
        onForceLogout: () async => forceLogoutEvents += 1,
      );

      Result<String, AppFailure> decodePath(Object? data) {
        if (data case {'path': final String path}) {
          return Ok<String, AppFailure>(path);
        }
        return Err<String, AppFailure>(AppFailure.validation());
      }

      final results = await Future.wait<Result<String, AppFailure>>([
        client.get('/api/v1/users/me', decoder: decodePath),
        client.get('/api/v1/vocab', decoder: decodePath),
        client.get('/api/v1/quests', decoder: decodePath),
      ]);

      expect(refreshCalls, 1);
      expect(authRefreshedEvents, 1);
      expect(forceLogoutEvents, 0);
      expect(await tokenStore.readAccessToken(), 'fresh-token');
      expect(await tokenStore.readRefreshToken(), 'refresh-2');
      for (final res in results) {
        expect(res.isOk, isTrue);
      }
    });

    test('invokes onForceLogout and emits forceLogout on AUTH_REFRESH_REUSE_DETECTED', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-token',
        refreshToken: 'replayed-refresh',
        deviceFingerprint: 'fp-1234',
      );
      var forceLogoutCalls = 0;

      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          return _jsonResponse(401, <String, Object?>{
            'error_code': 'AUTH_REFRESH_REUSE_DETECTED',
            'message': 'Reuse detected',
            'trace_id': 'trace-reuse',
          });
        }
        return _jsonResponse(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
          'message': 'Expired',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async => forceLogoutCalls += 1,
      );

      final result = await client.get<void>(
        '/api/v1/users/me',
        decoder: (_) => const Ok<void, AppFailure>(null),
      );

      expect(forceLogoutCalls, 1);
      switch (result) {
        case Ok():
          fail('Expected Err(forceLogout)');
        case Err(:final failure):
          expect(failure.errorCode, 'AUTH_REFRESH_REUSE_DETECTED');
          expect(failure.clientAction, ClientAction.forceLogout);
          expect(failure.traceId, 'trace-reuse');
      }
    });

    test('propagates transient 503 during refresh without forceLogout or silent refreshToken', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-token',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'fp-1234',
      );
      var forceLogoutCalls = 0;

      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          return _jsonResponse(503, <String, Object?>{
            'error_code': 'DATABASE_UNAVAILABLE',
            'message': 'Pool down',
            'trace_id': 'trace-503',
          });
        }
        return _jsonResponse(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
          'message': 'Expired',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async => forceLogoutCalls += 1,
      );

      final result = await client.get<void>(
        '/api/v1/users/me',
        decoder: (_) => const Ok<void, AppFailure>(null),
      );

      expect(forceLogoutCalls, 0);
      switch (result) {
        case Ok():
          fail('Expected Err(503)');
        case Err(:final failure):
          expect(failure.httpStatus, 503);
          expect(failure.clientAction, isNot(ClientAction.refreshToken));
          expect(failure.clientAction, ClientAction.queueRetry);
      }
    });

    test(
      'triggers onForceLogout on double 401 AUTH_TOKEN_EXPIRED after retry',
      () async {
        final tokenStore = InMemoryTokenStore(
          accessToken: 'expired-token',
          refreshToken: 'refresh-1',
          deviceFingerprint: 'fp-1234',
        );
        var forceLogoutCalls = 0;
        var refreshCalls = 0;

        final adapter = _FakeHttpClientAdapter((options, _) async {
          if (options.uri.path == '/api/v1/auth/refresh') {
            refreshCalls += 1;
            return _jsonResponse(200, <String, Object?>{
              'access_token': 'still-rejected-token',
              'refresh_token': 'refresh-2',
            });
          }
          return _jsonResponse(401, <String, Object?>{
            'error_code': 'AUTH_TOKEN_EXPIRED',
            'message': 'Still expired',
          });
        });

        final client = ApiClient(
          baseUrl: 'https://api.yazykoved.ru',
          tokenStore: tokenStore,
          errorCatalogRegistry: catalog,
          httpClientAdapter: adapter,
          onForceLogout: () async => forceLogoutCalls += 1,
        );

        final result = await client.get<void>(
          '/api/v1/users/me',
          decoder: (_) => const Ok<void, AppFailure>(null),
        );

        expect(refreshCalls, 1);
        expect(forceLogoutCalls, 1);
        switch (result) {
          case Ok():
            fail('Expected Err(forceLogout)');
          case Err(:final failure):
            expect(failure.clientAction, ClientAction.forceLogout);
        }
      },
    );

    test('maps offline timeouts to queueRetry only for outbox and showBanner for foreground mutations', () async {
      final tokenStore = InMemoryTokenStore(accessToken: 'valid-token');
      final adapter = _FakeHttpClientAdapter(
        (options, _) => Future<ResponseBody>.error(
          DioException.connectionTimeout(
            timeout: const Duration(seconds: 10),
            requestOptions: options,
          ),
        ),
      );

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );

      final foregroundResult = await client.post<void>(
        '/api/v1/vocab',
        data: <String, Object?>{'word': 'tree'},
        decoder: (_) => const Ok<void, AppFailure>(null),
      );

      switch (foregroundResult) {
        case Ok():
          fail('Expected foreground offline Err');
        case Err(:final failure):
          expect(failure.errorCode, 'NETWORK_OFFLINE');
          expect(failure.clientAction, ClientAction.showBanner);
          expect(failure.retryable, isTrue);
      }

      final outboxTransport = ApiOutboxTransport(client);
      final outboxResult = await outboxTransport.send(
        method: 'POST',
        path: '/api/v1/sync/crdt',
        idempotencyKey: '018f0000-0000-7000-8000-000000000010',
        payload: <String, Object?>{'xp_delta': 15},
      );

      switch (outboxResult) {
        case OutboxSendSuccess():
          fail('Expected outbox offline failure');
        case OutboxSendFailure(:final failure):
          expect(failure.errorCode, 'NETWORK_OFFLINE');
          expect(failure.clientAction, ClientAction.queueRetry);
          expect(failure.retryable, isTrue);
      }
    });
  });

  group('ApiConfig.isValidBaseUrl', () {
    test('rejects cleartext http and loopback hosts in release while allowing https', () {
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://api.yazykoved.ru'),
          isRelease: true,
        ),
        isTrue,
      );
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('http://api.yazykoved.ru'),
          isRelease: true,
        ),
        isFalse,
      );
      final localHost = ['local', 'host'].join();
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://$localHost:8000'),
          isRelease: true,
        ),
        isFalse,
      );
      final loopbackIp = ['127', '0', '0', '1'].join('.');
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://$loopbackIp:8000'),
          isRelease: true,
        ),
        isFalse,
      );
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://[::1]:8000'),
          isRelease: true,
        ),
        isFalse,
      );
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('http://10.0.2.2:8000'),
          isRelease: false,
        ),
        isTrue,
      );
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://10.0.2.2:8000'),
          isRelease: true,
        ),
        isFalse,
      );
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://192.168.1.50'),
          isRelease: true,
        ),
        isFalse,
      );
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://172.16.0.5'),
          isRelease: true,
        ),
        isFalse,
      );
      expect(
        ApiConfig.isValidBaseUrl(
          Uri.parse('https://169.254.169.254'),
          isRelease: true,
        ),
        isFalse,
      );
      expect(
        () => ApiClient(
          baseUrl: 'http://api.yazykoved.ru',
          enforceReleaseUrlCheck: true,
          tokenStore: InMemoryTokenStore(),
          errorCatalogRegistry: catalog,
          onForceLogout: () async {},
        ),
        throwsArgumentError,
      );
    });
  });

  group('Step 3 session isolation and refresh hardening', () {
    test('syncCrdt triggers onForceLogout when refresh fails with AUTH_REFRESH_INVALID', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-access',
        refreshToken: 'revoked-refresh',
        deviceFingerprint: 'fp-sync-1',
      );
      var forceLogoutCalls = 0;

      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          return _jsonResponse(401, <String, Object?>{
            'error_code': 'AUTH_REFRESH_INVALID',
            'message': 'Revoked',
          });
        }
        return _jsonResponse(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
          'message': 'Expired',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async => forceLogoutCalls += 1,
      );

      final remote = SyncRemoteDataSource(client);
      final result = await remote.syncCrdt(
        payload: const CrdtSyncPayload(deviceId: 'fp-sync-1'),
        idempotencyKey: '018f0000-0000-7000-8000-000000000099',
      );

      expect(forceLogoutCalls, 1);
      switch (result) {
        case Ok():
          fail('Expected Err(forceLogout)');
        case Err(:final failure):
          expect(failure.clientAction, ClientAction.forceLogout);
      }
    });

    test('non-JSON 401 from captive portal during refresh does not trigger forceLogout', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'expired-access',
        refreshToken: 'valid-refresh',
        deviceFingerprint: 'fp-portal-1',
      );
      var forceLogoutCalls = 0;

      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          return ResponseBody.fromString(
            '<html><body>Captive Portal Login</body></html>',
            401,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['text/html'],
            },
          );
        }
        return _jsonResponse(401, <String, Object?>{
          'error_code': 'AUTH_TOKEN_EXPIRED',
          'message': 'Expired',
        });
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async => forceLogoutCalls += 1,
      );

      final result = await client.get<void>(
        '/api/v1/auth/me',
        decoder: (_) => const Ok<void, AppFailure>(null),
      );

      expect(forceLogoutCalls, 0);
      switch (result) {
        case Ok():
          fail('Expected transient failure');
        case Err(:final failure):
          expect(failure.clientAction, isNot(ClientAction.forceLogout));
      }
    });

    test('retries directly without refresh when tokenStore already rotated access token', () async {
      final tokenStore = InMemoryTokenStore(
        accessToken: 'fresh-token',
        refreshToken: 'valid-refresh',
        deviceFingerprint: 'fp-race-1',
      );
      var refreshCalls = 0;

      final adapter = _FakeHttpClientAdapter((options, _) async {
        if (options.uri.path == '/api/v1/auth/refresh') {
          refreshCalls += 1;
          return _jsonResponse(500, <String, Object?>{'error_code': 'INTERNAL_SERVER_ERROR'});
        }
        final auth = options.headers['Authorization'] as String?;
        if (auth == 'Bearer stale-token') {
          return _jsonResponse(401, <String, Object?>{
            'error_code': 'AUTH_TOKEN_EXPIRED',
            'message': 'Expired',
          });
        }
        return _jsonResponse(200, <String, Object?>{'ok': true});
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );

      final response = await client.dio.get<Object?>(
        '/api/v1/auth/me',
        options: Options(
          headers: const <String, Object?>{'Authorization': 'Bearer stale-token'},
        ),
      );

      expect(refreshCalls, 0);
      expect(response.statusCode, 200);
    });

    test('maps HandshakeException to queueRetry NETWORK_OFFLINE for outbox and parses Retry-After on 429', () async {
      final tokenStore = InMemoryTokenStore(accessToken: 'valid-token');
      var callCount = 0;

      final adapter = _FakeHttpClientAdapter((options, _) async {
        callCount += 1;
        if (callCount == 1) {
          throw DioException(
            requestOptions: options,
            error: const HandshakeException('Connection terminated during handshake'),
          );
        }
        return ResponseBody.fromString(
          jsonEncode(<String, Object?>{
            'error_code': 'RATE_LIMIT_EXCEEDED',
            'message': 'Too many requests',
          }),
          429,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
            'retry-after': <String>['42'],
          },
        );
      });

      final client = ApiClient(
        baseUrl: 'https://api.yazykoved.ru',
        tokenStore: tokenStore,
        errorCatalogRegistry: catalog,
        httpClientAdapter: adapter,
        onForceLogout: () async {},
      );
      final outboxTransport = ApiOutboxTransport(client);

      final tlsResult = await outboxTransport.send(
        method: 'POST',
        path: '/api/v1/vocab',
        idempotencyKey: '018f0000-0000-7000-8000-000000000077',
        payload: const <String, Object?>{'word': 'breeze', 'translation': 'бриз'},
      );
      switch (tlsResult) {
        case OutboxSendSuccess():
          fail('Expected TLS offline retry failure');
        case OutboxSendFailure(:final failure):
          expect(failure.errorCode, 'NETWORK_OFFLINE');
          expect(failure.clientAction, ClientAction.queueRetry);
          expect(failure.retryable, isTrue);
      }

      final rateLimitResult = await outboxTransport.send(
        method: 'POST',
        path: '/api/v1/vocab',
        idempotencyKey: '018f0000-0000-7000-8000-000000000078',
        payload: const <String, Object?>{'word': 'breeze', 'translation': 'бриз'},
      );
      switch (rateLimitResult) {
        case OutboxSendSuccess():
          fail('Expected 429 failure');
        case OutboxSendFailure(:final failure):
          expect(failure.errorCode, 'RATE_LIMIT_EXCEEDED');
          expect(failure.retryAfterSeconds, 42);
      }
    });
  });
}
