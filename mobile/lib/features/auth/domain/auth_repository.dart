import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';

abstract interface class AuthRepository() {
  Future<Result<AuthSession, AppFailure>> login({
    required String email,
    required String password,
  });

  Future<Result<AuthSession, AppFailure>> register({
    required String email,
    required String password,
    required String displayName,
    required List<AuthInterest> interests,
    String nativeLanguage = 'ru',
    String targetLanguage = 'en',
    String? idempotencyKey,
  });

  Future<Result<OAuthAuthResult, AppFailure>> signInWithProvider(
    OAuthProviderKind provider, {
    List<AuthInterest> interests = const [],
    String nativeLanguage = 'ru',
    String targetLanguage = 'en',
  });

  Future<Result<UserDomainModel, AppFailure>> fetchMe();

  Future<Result<UserDomainModel?, AppFailure>> readCachedUser();

  Future<Result<void, AppFailure>> logout();

  Future<Result<void, AppFailure>> deleteAccount();
}
