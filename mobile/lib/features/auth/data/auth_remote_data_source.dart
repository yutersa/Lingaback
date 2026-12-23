import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';

final class AuthRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<AuthSession, AppFailure>> register({
    required String email,
    required String password,
    required String displayName,
    required String nativeLanguage,
    required String targetLanguage,
    required List<String> interests,
    required String deviceFingerprint,
    required String idempotencyKey,
    String? timezone,
  }) => _apiClient.post<AuthSession>(
    '/api/v1/auth/register',
    data: <String, Object?>{
      'email': email,
      'password': password,
      'display_name': displayName,
      'native_language': nativeLanguage,
      'target_language': targetLanguage,
      'interests': interests,
      'device_fingerprint': deviceFingerprint,
      'timezone': ?timezone,
    },
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: AuthSession.fromJson,
  );

  Future<Result<AuthSession, AppFailure>> login({
    required String email,
    required String password,
    required String deviceFingerprint,
  }) => _apiClient.post<AuthSession>(
    '/api/v1/auth/login',
    data: <String, Object?>{
      'email': email,
      'password': password,
      'device_fingerprint': deviceFingerprint,
    },
    decoder: AuthSession.fromJson,
  );

  Future<Result<OAuthAuthResult, AppFailure>> oauthLogin({
    required OAuthProviderKind provider,
    required String deviceFingerprint,
    required String nativeLanguage,
    required String targetLanguage,
    required List<String> interests,
    String? idToken,
    String? authorizationCode,
    String? codeVerifier,
    String? redirectUri,
    String? vkDeviceId,
    String? timezone,
  }) => _apiClient.post<OAuthAuthResult>(
    '/api/v1/auth/oauth/${provider.wireValue}',
    data: <String, Object?>{
      'id_token': ?idToken,
      'authorization_code': ?authorizationCode,
      'code_verifier': ?codeVerifier,
      'redirect_uri': ?redirectUri,
      'vk_device_id': ?vkDeviceId,
      'device_fingerprint': deviceFingerprint,
      'native_language': nativeLanguage,
      'target_language': targetLanguage,
      'interests': interests,
      'timezone': ?timezone,
    },
    decoder: OAuthAuthResult.fromJson,
  );

  Future<Result<void, AppFailure>> logout({required String refreshToken}) =>
      _apiClient.post<void>(
        '/api/v1/auth/logout',
        data: <String, Object?>{'refresh_token': refreshToken},
        decoder: _voidDecoder,
      );

  Future<Result<UserDomainModel, AppFailure>> fetchMe() =>
      _apiClient.get<UserDomainModel>('/api/v1/auth/me', decoder: _decodeUser);

  Future<Result<void, AppFailure>> deleteAccount({
    required String idempotencyKey,
  }) => _apiClient.delete<void>(
    '/api/v1/auth/me',
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: _voidDecoder,
  );

  static Result<UserDomainModel, AppFailure> _decodeUser(Object? data) {
    if (data case final Map<Object?, Object?> rawUser) {
      final userMap = <String, Object?>{
        for (final entry in rawUser.entries)
          if (entry.key case final String key) key: entry.value,
      };
      return userFromJson(userMap);
    }
    return Err(AppFailure.validation());
  }

  static Result<void, AppFailure> _voidDecoder(Object? _) =>
      const Ok<void, AppFailure>(null);
}
