import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';

final class ProfileCubit(
  final ProfileRepository _repository,
  final AuthSessionCoordinator _sessionCoordinator, {
  UuidV7? uuidV7,
}) extends Cubit<ProfileState> {
  this : super(const ProfileLoading());

  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  int _loadEpoch = 0;

  Future<void> load({bool silent = false}) async {
    final epoch = ++_loadEpoch;
    final previous = state;
    if (!silent || previous is! ProfileLoaded) {
      emit(const ProfileLoading());
    } else {
      emit(previous.copyWith(isRefreshing: true));
    }

    final result = await _repository.loadProfile();
    if (isClosed || epoch != _loadEpoch) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        emit(ProfileLoaded(profile: value));
      case Err(:final failure):
        if (previous is ProfileLoaded) {
          emit(
            previous.copyWith(
              isRefreshing: false,
              bannerFailure: failure,
              bannerTick: previous.bannerTick + 1,
            ),
          );
          return;
        }
        emit(ProfileError(failure: failure));
    }
  }

  Future<void> selectDailyGoalXp(int dailyGoalXp) async {
    final current = state;
    if (current is! ProfileLoaded) {
      return;
    }
    final result = await _repository.updateProfile(
      dailyGoalXp: dailyGoalXp,
      idempotencyKey: _uuidV7.generate(),
    );
    if (isClosed) {
      return;
    }
    final latest = state;
    if (latest is! ProfileLoaded) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        emit(latest.copyWith(profile: value));
      case Err(:final failure):
        emit(
          latest.copyWith(
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }

  Future<void> toggleInterest(String interestCode) async {
    final current = state;
    if (current is! ProfileLoaded) {
      return;
    }
    final existing = List<String>.from(current.profile.user.interests);
    if (existing.contains(interestCode)) {
      existing.remove(interestCode);
    } else if (existing.length < 5) {
      existing.add(interestCode);
    } else {
      return;
    }
    final result = await _repository.updateProfile(
      interests: existing,
      idempotencyKey: _uuidV7.generate(),
    );
    if (isClosed) {
      return;
    }
    final latest = state;
    if (latest is! ProfileLoaded) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        emit(latest.copyWith(profile: value));
      case Err(:final failure):
        emit(
          latest.copyWith(
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }

  Future<void> selectSessionMode(UserSessionMode mode) async {
    final current = state;
    if (current is! ProfileLoaded ||
        current.profile.preferredSessionMode == mode) {
      return;
    }
    final result = await _repository.updateProfile(
      preferredSessionMode: mode,
      idempotencyKey: _uuidV7.generate(),
    );
    if (isClosed) {
      return;
    }
    final latest = state;
    if (latest is! ProfileLoaded) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        emit(latest.copyWith(profile: value));
      case Err(:final failure):
        emit(
          latest.copyWith(
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }

  Future<void> logout() async {
    final current = state;
    if (current is! ProfileLoaded || current.isPerformingAccountAction) {
      return;
    }
    emit(
      current.copyWith(
        isPerformingAccountAction: true,
        clearBannerFailure: true,
      ),
    );
    final result = await _repository.logout();
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok():
        _sessionCoordinator.markLoggedOut();
      case Err(:final failure):
        final latest = state;
        if (latest is ProfileLoaded) {
          emit(
            latest.copyWith(
              isPerformingAccountAction: false,
              bannerFailure: failure,
              bannerTick: latest.bannerTick + 1,
            ),
          );
        }
    }
  }

  Future<void> deleteAccount() async {
    final current = state;
    if (current is! ProfileLoaded || current.isPerformingAccountAction) {
      return;
    }
    emit(
      current.copyWith(
        isPerformingAccountAction: true,
        clearBannerFailure: true,
      ),
    );
    final result = await _repository.deleteAccount();
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok():
        _sessionCoordinator.markLoggedOut();
      case Err(:final failure):
        final latest = state;
        if (latest is ProfileLoaded) {
          emit(
            latest.copyWith(
              isPerformingAccountAction: false,
              bannerFailure: failure,
              bannerTick: latest.bannerTick + 1,
            ),
          );
        }
    }
  }

  void clearBannerFailure() {
    if (state case final ProfileLoaded loaded) {
      if (loaded.bannerFailure == null) {
        return;
      }
      emit(loaded.copyWith(clearBannerFailure: true));
    }
  }
}
