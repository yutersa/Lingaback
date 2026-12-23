import 'package:google_sign_in/google_sign_in.dart';

enum SocialAuthProvider(final String wireValue) {
  google('google'),
  vk('vk'),
}

sealed class const SocialAuthOutcome();

final class const SocialAuthCredential({
  required final SocialAuthProvider provider,
  final String? idToken,
  final String? authorizationCode,
  final String? codeVerifier,
  final String? redirectUri,
  final String? vkDeviceId,
}) extends SocialAuthOutcome;

final class const SocialAuthCancelled() extends SocialAuthOutcome;

final class const SocialAuthUnavailable({
  required final SocialAuthProvider provider,
  required final String errorCode,
}) extends SocialAuthOutcome;

abstract interface class VkAuthConnector() {
  Future<SocialAuthOutcome> signIn();

  Future<void> signOut();
}

abstract interface class SocialAuthService() {
  Future<SocialAuthOutcome> signIn(SocialAuthProvider provider);

  Future<void> signOut();
}

final class const NoopSocialAuthService() implements SocialAuthService {
  @override
  Future<SocialAuthOutcome> signIn(SocialAuthProvider provider) async =>
      SocialAuthUnavailable(
        provider: provider,
        errorCode: 'AUTH_PROVIDER_NOT_CONFIGURED',
      );

  @override
  Future<void> signOut() async {}
}

final class DefaultSocialAuthService({
  final String? googleServerClientId,
  final VkAuthConnector? vkConnector,
}) implements SocialAuthService {
  static const String _envGoogleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  bool _googleInitialized = false;

  String? get _effectiveGoogleServerClientId {
    final configured = (googleServerClientId ?? _envGoogleServerClientId)
        .trim();
    return configured.isEmpty ? null : configured;
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) {
      return;
    }
    await GoogleSignIn.instance.initialize(
      serverClientId: _effectiveGoogleServerClientId,
    );
    _googleInitialized = true;
  }

  @override
  Future<SocialAuthOutcome> signIn(SocialAuthProvider provider) =>
      switch (provider) {
        SocialAuthProvider.google => _signInWithGoogle(),
        SocialAuthProvider.vk => _signInWithVk(),
      };

  Future<SocialAuthOutcome> _signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken?.trim();
      if (idToken == null || idToken.isEmpty) {
        return const SocialAuthUnavailable(
          provider: SocialAuthProvider.google,
          errorCode: 'AUTH_OAUTH_TOKEN_INVALID',
        );
      }
      return SocialAuthCredential(
        provider: SocialAuthProvider.google,
        idToken: idToken,
      );
    } on GoogleSignInException catch (exc) {
      if (exc.code == GoogleSignInExceptionCode.canceled) {
        return const SocialAuthCancelled();
      }
      return const SocialAuthUnavailable(
        provider: SocialAuthProvider.google,
        errorCode: 'AUTH_OAUTH_TOKEN_INVALID',
      );
    } on Object {
      return const SocialAuthUnavailable(
        provider: SocialAuthProvider.google,
        errorCode: 'AUTH_OAUTH_TOKEN_INVALID',
      );
    }
  }

  Future<SocialAuthOutcome> _signInWithVk() {
    final connector = vkConnector;
    if (connector == null) {
      return Future<SocialAuthOutcome>.value(
        const SocialAuthUnavailable(
          provider: SocialAuthProvider.vk,
          errorCode: 'AUTH_PROVIDER_NOT_CONFIGURED',
        ),
      );
    }
    return connector.signIn();
  }

  @override
  Future<void> signOut() async {
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } on Object {
        _googleInitialized = true;
      }
    }
    try {
      await vkConnector?.signOut();
    } on Object {
      return;
    }
  }
}
