import 'package:dio/dio.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';

final class AuthHeaderInterceptor(final TokenStore _tokenStore)
    extends Interceptor {
  static const Set<String> _publicPaths = {
    '/healthz',
    '/readyz',
    '/api/v1/auth/register',
    '/api/v1/auth/login',
    '/api/v1/auth/refresh',
  };

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final normalizedPath = _normalizePath(options.uri);
    if (_publicPaths.contains(normalizedPath)) {
      handler.next(options);
      return;
    }

    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    handler.next(options);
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
