import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';

@immutable
sealed class const ProfileState();

final class const ProfileLoading() extends ProfileState;

final class const ProfileError({required final AppFailure failure})
    extends ProfileState;

final class const ProfileLoaded({
  required final ProfileSnapshot profile,
  final bool isRefreshing = false,
  final bool isPerformingAccountAction = false,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends ProfileState {
  ProfileLoaded copyWith({
    ProfileSnapshot? profile,
    bool? isRefreshing,
    bool? isPerformingAccountAction,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
  }) => ProfileLoaded(
    profile: profile ?? this.profile,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isPerformingAccountAction:
        isPerformingAccountAction ?? this.isPerformingAccountAction,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}
