import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

enum AuthInterest(final String wireValue) {
  daily('daily'),
  travel('travel'),
  business('business'),
  culture('culture'),
  science('science');

  static AuthInterest? fromWire(String raw) => switch (raw) {
    'daily' => AuthInterest.daily,
    'travel' => AuthInterest.travel,
    'business' => AuthInterest.business,
    'culture' => AuthInterest.culture,
    'science' => AuthInterest.science,
    _ => null,
  };
}

enum OAuthProviderKind(final String wireValue) {
  google('google'),
  vk('vk'),
}

final class const OAuthAuthResult({
  required final AuthSession session,
  required final bool isNewUser,
}) {
  static Result<OAuthAuthResult, AppFailure> fromJson(Object? raw) {
    final sessionResult = AuthSession.fromJson(raw);
    return switch (sessionResult) {
      Ok(value: final session) => switch (raw) {
        {'is_new_user': final bool isNewUser} => Ok(
          OAuthAuthResult(session: session, isNewUser: isNewUser),
        ),
        _ => Ok(OAuthAuthResult(session: session, isNewUser: false)),
      },
      Err(:final failure) => Err(failure),
    };
  }
}

final class const AuthSession({
  required final String accessToken,
  required final String refreshToken,
  required final String tokenType,
  required final int expiresInSeconds,
  required final UserDomainModel user,
}) {
  static Result<AuthSession, AppFailure> fromJson(Object? raw) {
    if (raw
        case {
          'access_token': final String accessToken,
          'refresh_token': final String refreshToken,
          'token_type': final String tokenType,
          'expires_in_seconds': final int expiresInSeconds,
          'user': final Map<Object?, Object?> rawUser,
        }
        when accessToken.isNotEmpty &&
            refreshToken.isNotEmpty &&
            tokenType.toLowerCase() == 'bearer' &&
            expiresInSeconds >= 60) {
      final userMap = <String, Object?>{
        for (final entry in rawUser.entries)
          if (entry.key case final String key) key: entry.value,
      };
      return userFromJson(userMap).map(
        (user) => AuthSession(
          accessToken: accessToken,
          refreshToken: refreshToken,
          tokenType: tokenType,
          expiresInSeconds: expiresInSeconds,
          user: user,
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

abstract interface class AuthSessionCoordinator() {
  void markAuthenticated({bool openPlacement = false});

  void clearOpenPlacement();

  void markLoggedOut();
}
