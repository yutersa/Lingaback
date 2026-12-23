import 'package:dio/dio.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';

final class IdempotencyKeyInterceptor(final UuidV7 _uuidV7)
    extends Interceptor {
  static const String headerName = 'Idempotency-Key';
  static const String extraKey = 'idempotency_key';

  static const Set<String> _mutatingMethods = {
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
  };

  static const Set<String> _exemptPaths = {
    '/api/v1/auth/login',
    '/api/v1/auth/refresh',
    '/api/v1/auth/logout',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final method = options.method.toUpperCase();
    if (!_mutatingMethods.contains(method)) {
      handler.next(options);
      return;
    }

    final normalizedPath = _normalizePath(options.uri);
    if (_exemptPaths.contains(normalizedPath)) {
      handler.next(options);
      return;
    }

    final resolvedKey = _resolveOrGenerateKey(options);
    options.extra[extraKey] = resolvedKey;
    options.headers.removeWhere(
      (key, _) => key.toLowerCase() == 'idempotency-key' && key != headerName,
    );
    options.headers[headerName] = resolvedKey;
    handler.next(options);
  }

  String _resolveOrGenerateKey(RequestOptions options) {
    final extraCandidate = options.extra[extraKey];
    if (extraCandidate is String && UuidV7.isValid(extraCandidate)) {
      return extraCandidate;
    }

    for (final entry in options.headers.entries) {
      if (entry.key.toLowerCase() == 'idempotency-key') {
        final headerCandidate = entry.value;
        if (headerCandidate is String && UuidV7.isValid(headerCandidate)) {
          return headerCandidate;
        }
      }
    }

    return _uuidV7.generate();
  }

  static String _normalizePath(Uri uri) {
    final path = uri.normalizePath().path;
    final collapsed = path.replaceAll(RegExp('/+'), '/');
    if (collapsed.length > 1 && collapsed.endsWith('/')) {
      return collapsed.substring(0, collapsed.length - 1);
    }
    return collapsed;
  }
}
