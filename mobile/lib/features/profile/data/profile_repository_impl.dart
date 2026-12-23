import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/device_timezone.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_local_data_source.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_remote_data_source.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';

final class ProfileRepositoryImpl({
  required final AuthRepository authRepository,
  required final ProfileLocalDataSource localDataSource,
  required final ProfileRemoteDataSource remoteDataSource,
  final OutboxDispatcher? outboxDispatcher,
  DeviceTimezoneProvider? deviceTimezoneProvider,
}) implements ProfileRepository {
  final DeviceTimezoneProvider _deviceTimezoneProvider =
      deviceTimezoneProvider ?? readDeviceTimezone;
  @override
  Future<Result<ProfileSnapshot, AppFailure>> loadProfile() async {
    final remoteResult = await authRepository.fetchMe();
    final preferredMode = await localDataSource.readPreferredSessionMode();
    switch (remoteResult) {
      case Ok(:final value):
        final hasPending = await localDataSource.hasPendingProfileUpdate();
        final UserDomainModel effectiveUser;
        if (hasPending) {
          final cached = await authRepository.readCachedUser();
          effectiveUser = switch (cached) {
            Ok(:final value?) => value,
            _ => value,
          };
        } else {
          effectiveUser = value;
        }
        return Ok(
          ProfileSnapshot(
            user: effectiveUser,
            preferredSessionMode: preferredMode,
          ),
        );
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout) {
          return Err(failure);
        }
        final cachedResult = await authRepository.readCachedUser();
        if (cachedResult case Ok(:final value?)) {
          return Ok(
            ProfileSnapshot(
              user: value,
              preferredSessionMode: preferredMode,
              isFromCache: true,
            ),
          );
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<int, AppFailure>> updateLocalDailyGoalXp(
    int dailyGoalXp,
  ) async {
    final updated = await localDataSource.updateDailyGoalXp(dailyGoalXp);
    return Ok(updated);
  }

  @override
  Future<Result<ProfileSnapshot, AppFailure>> updateProfile({
    String? displayName,
    List<String>? interests,
    int? dailyGoalXp,
    UserSessionMode? preferredSessionMode,
    required String idempotencyKey,
  }) async {
    final timezone = sanitizeIanaTimezone(await _deviceTimezoneProvider());
    final result = await remoteDataSource.updateProfile(
      displayName: displayName,
      interests: interests,
      dailyGoalXp: dailyGoalXp,
      preferredSessionMode: preferredSessionMode,
      timezone: timezone,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        await localDataSource.updateProfileFields(
          dailyGoalXp: value.user.dailyGoalXp,
          interests: value.user.interests,
          preferredSessionMode: value.preferredSessionMode,
        );
        return Ok(
          ProfileSnapshot(
            user: value.user,
            preferredSessionMode: value.preferredSessionMode,
          ),
        );
      case Err(:final failure):
        final dispatcher = outboxDispatcher;
        if (dispatcher != null &&
            (failure.clientAction == ClientAction.queueRetry ||
                failure.errorCode == 'NETWORK_OFFLINE')) {
          final payload = <String, Object?>{
            'display_name': ?displayName,
            'interests': ?interests,
            'daily_goal_xp': ?dailyGoalXp,
            'timezone': timezone,
            if (preferredSessionMode != null)
              'preferred_session_mode': userSessionModeToWire(
                preferredSessionMode,
              ),
          };
          await dispatcher.enqueue(
            operationType: OutboxOperationType.profileUpdate,
            httpMethod: 'PATCH',
            endpointPath: '/api/v1/auth/me',
            payload: payload,
            idempotencyKey: idempotencyKey,
          );
          await localDataSource.updateProfileFields(
            dailyGoalXp: dailyGoalXp,
            interests: interests,
            preferredSessionMode: preferredSessionMode,
          );
          final cachedResult = await authRepository.readCachedUser();
          final currentMode = await localDataSource.readPreferredSessionMode();
          if (cachedResult case Ok(:final value?)) {
            return Ok(
              ProfileSnapshot(
                user: value.copyWith(
                  displayName: displayName ?? value.displayName,
                  interests: interests ?? value.interests,
                  dailyGoalXp: dailyGoalXp ?? value.dailyGoalXp,
                ),
                preferredSessionMode: preferredSessionMode ?? currentMode,
                isFromCache: true,
              ),
            );
          }
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<EconomyLedgerPage, AppFailure>> loadLedger({
    int limit = 50,
    int offset = 0,
  }) => remoteDataSource.fetchLedger(limit: limit, offset: offset);

  @override
  Future<Result<void, AppFailure>> logout() => authRepository.logout();

  @override
  Future<Result<void, AppFailure>> deleteAccount() =>
      authRepository.deleteAccount();
}
