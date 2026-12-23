import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';

final class ProfileRemoteDataSource(final ApiClient _apiClient) {
  Future<
    Result<
      ({UserDomainModel user, UserSessionMode preferredSessionMode}),
      AppFailure
    >
  >
  updateProfile({
    String? displayName,
    List<String>? interests,
    int? dailyGoalXp,
    UserSessionMode? preferredSessionMode,
    String? timezone,
    String? idempotencyKey,
  }) {
    final payload = <String, Object?>{
      'display_name': ?displayName,
      'interests': ?interests,
      'daily_goal_xp': ?dailyGoalXp,
      'timezone': ?timezone,
      if (preferredSessionMode != null)
        'preferred_session_mode': userSessionModeToWire(preferredSessionMode),
    };
    return _apiClient.patch(
      '/api/v1/auth/me',
      data: payload,
      extra: idempotencyKey == null
          ? null
          : <String, Object?>{
              IdempotencyKeyInterceptor.extraKey: idempotencyKey,
            },
      decoder: _decodeUserWithSessionMode,
    );
  }

  static Result<
    ({UserDomainModel user, UserSessionMode preferredSessionMode}),
    AppFailure
  >
  _decodeUserWithSessionMode(Object? data) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return userFromJson(map).map(
      (user) =>
          (user: user, preferredSessionMode: userSessionModeFromJson(map)),
    );
  }

  Future<Result<EconomyLedgerPage, AppFailure>> fetchLedger({
    int limit = 50,
    int offset = 0,
  }) {
    final safeLimit = limit.clamp(1, 200);
    final safeOffset = offset < 0 ? 0 : offset;
    return _apiClient.get<EconomyLedgerPage>(
      '/api/v1/economy/ledger',
      queryParameters: <String, Object?>{
        'limit': safeLimit,
        'offset': safeOffset,
      },
      decoder: (data) {
        final map = _asJsonMap(data);
        if (map == null) {
          return Err(AppFailure.validation());
        }
        return EconomyLedgerPage.fromJson(
          map,
          offset: safeOffset,
          limit: safeLimit,
        );
      },
    );
  }

  static Map<String, Object?>? _asJsonMap(Object? raw) {
    if (raw is Map<Object?, Object?>) {
      return {
        for (final entry in raw.entries)
          if (entry.key case final String k) k: entry.value,
      };
    }
    return null;
  }
}
