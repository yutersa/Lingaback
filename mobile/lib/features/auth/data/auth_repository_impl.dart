import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/auth/social_auth_service.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/device_timezone.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_local_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_remote_data_source.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';

final class AuthRepositoryImpl({
  required final AuthRemoteDataSource remoteDataSource,
  required final AuthLocalDataSource localDataSource,
  required final TokenStore tokenStore,
  required final LocalWipeService localWipeService,
  UuidV7? uuidV7,
  DeviceTimezoneProvider? deviceTimezoneProvider,
  SocialAuthService? socialAuthService,
  final Future<void> Function()? onAuthenticated,
  final Future<void> Function()? onBeforeLogout,
}) implements AuthRepository {
  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final DeviceTimezoneProvider _deviceTimezoneProvider =
      deviceTimezoneProvider ?? readDeviceTimezone;
  final SocialAuthService _socialAuthService =
      socialAuthService ?? const NoopSocialAuthService();

  @override
  Future<Result<AuthSession, AppFailure>> login({
    required String email,
    required String password,
  }) async {
    final fingerprint = await tokenStore.getOrCreateDeviceFingerprint();
    final result = await remoteDataSource.login(
      email: email,
      password: password,
      deviceFingerprint: fingerprint,
    );
    switch (result) {
      case Ok(value: final session):
        await _persistAuthenticatedSession(session);
        return Ok(session);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<AuthSession, AppFailure>> register({
    required String email,
    required String password,
    required String displayName,
    required List<AuthInterest> interests,
    String nativeLanguage = 'ru',
    String targetLanguage = 'en',
    String? idempotencyKey,
  }) async {
    final fingerprint = await tokenStore.getOrCreateDeviceFingerprint();
    final timezone = sanitizeIanaTimezone(await _deviceTimezoneProvider());
    final effectiveKey =
        idempotencyKey != null && UuidV7.isValid(idempotencyKey)
        ? idempotencyKey
        : _uuidV7.generate();
    final result = await remoteDataSource.register(
      email: email,
      password: password,
      displayName: displayName,
      nativeLanguage: nativeLanguage,
      targetLanguage: targetLanguage,
      interests: [for (final item in interests) item.wireValue],
      deviceFingerprint: fingerprint,
      idempotencyKey: effectiveKey,
      timezone: timezone,
    );
    switch (result) {
      case Ok(value: final session):
        await _persistAuthenticatedSession(session);
        return Ok(session);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<OAuthAuthResult, AppFailure>> signInWithProvider(
    OAuthProviderKind provider, {
    List<AuthInterest> interests = const [],
    String nativeLanguage = 'ru',
    String targetLanguage = 'en',
  }) async {
    final socialProvider = switch (provider) {
      OAuthProviderKind.google => SocialAuthProvider.google,
      OAuthProviderKind.vk => SocialAuthProvider.vk,
    };
    final outcome = await _socialAuthService.signIn(socialProvider);
    switch (outcome) {
      case SocialAuthCancelled():
        return const Err(
          AppFailure(
            errorCode: 'AUTH_OAUTH_CANCELLED',
            clientAction: ClientAction.none,
            uiMessageRu: '',
            uiMessageEn: '',
          ),
        );
      case SocialAuthUnavailable(:final errorCode):
        final isUnconfigured = errorCode == 'AUTH_PROVIDER_NOT_CONFIGURED';
        return Err(
          AppFailure(
            errorCode: errorCode,
            clientAction: ClientAction.showBanner,
            uiMessageRu: isUnconfigured
                ? 'Вход через этот сервис временно недоступен. Используйте почту или Google.'
                : 'Не удалось подтвердить вход через внешний сервис. Попробуйте снова.',
            uiMessageEn: isUnconfigured
                ? 'Sign-in with this provider is temporarily unavailable. Use email or Google.'
                : 'Could not verify external sign-in. Please try again.',
          ),
        );
      case final SocialAuthCredential credential:
        final fingerprint = await tokenStore.getOrCreateDeviceFingerprint();
        final timezone = sanitizeIanaTimezone(await _deviceTimezoneProvider());
        final result = await remoteDataSource.oauthLogin(
          provider: provider,
          deviceFingerprint: fingerprint,
          nativeLanguage: nativeLanguage,
          targetLanguage: targetLanguage,
          interests: [for (final item in interests) item.wireValue],
          idToken: credential.idToken,
          authorizationCode: credential.authorizationCode,
          codeVerifier: credential.codeVerifier,
          redirectUri: credential.redirectUri,
          vkDeviceId: credential.vkDeviceId,
          timezone: timezone,
        );
        switch (result) {
          case Ok(value: final oauthResult):
            await _persistAuthenticatedSession(oauthResult.session);
            return Ok(oauthResult);
          case Err(:final failure):
            return Err(failure);
        }
    }
  }

  @override
  Future<Result<UserDomainModel, AppFailure>> fetchMe() async {
    final result = await remoteDataSource.fetchMe();
    switch (result) {
      case Ok(value: final user):
        final cached = await localDataSource.readCachedUser();
        if (cached != null && cached.id != user.id) {
          await localWipeService.wipeDatabaseOnly();
        }
        await localDataSource.upsertUser(user);
        return Ok(user);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<UserDomainModel?, AppFailure>> readCachedUser() async {
    try {
      final user = await localDataSource.readCachedUser();
      return Ok(user);
    } on Object catch (err) {
      return Err(AppFailure.unexpected(message: err.toString()));
    }
  }

  @override
  Future<Result<void, AppFailure>> logout() async {
    try {
      await onBeforeLogout?.call();
      final refreshToken = await tokenStore.readRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await remoteDataSource.logout(refreshToken: refreshToken);
      }
      await _socialAuthService.signOut();
    } finally {
      await localWipeService.wipeAll();
    }
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> deleteAccount() async {
    final result = await remoteDataSource.deleteAccount(
      idempotencyKey: _uuidV7.generate(),
    );
    switch (result) {
      case Ok():
        await localWipeService.wipeAll(clearDeviceFingerprint: true);
        return const Ok<void, AppFailure>(null);
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout) {
          await localWipeService.wipeAll(clearDeviceFingerprint: true);
        }
        return Err(failure);
    }
  }

  Future<void> _persistAuthenticatedSession(AuthSession session) async {
    final cached = await localDataSource.readCachedUser();
    if (cached != null && cached.id != session.user.id) {
      await localWipeService.wipeAll();
    }
    await tokenStore.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await localDataSource.upsertUser(session.user);
    await onAuthenticated?.call();
  }
}
