import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';

abstract interface class ProfileRepository() {
  Future<Result<ProfileSnapshot, AppFailure>> loadProfile();

  Future<Result<int, AppFailure>> updateLocalDailyGoalXp(int dailyGoalXp);

  Future<Result<ProfileSnapshot, AppFailure>> updateProfile({
    String? displayName,
    List<String>? interests,
    int? dailyGoalXp,
    UserSessionMode? preferredSessionMode,
    required String idempotencyKey,
  });

  Future<Result<EconomyLedgerPage, AppFailure>> loadLedger({
    int limit = 50,
    int offset = 0,
  });

  Future<Result<void, AppFailure>> logout();

  Future<Result<void, AppFailure>> deleteAccount();
}
