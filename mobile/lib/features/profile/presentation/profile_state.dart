import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';

enum ProfileVoiceStatus() {
  missing,
  downloading,
  ready,
}

enum ProfileOfflinePackStatus() {
  idle,
  updating,
  updated,
}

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
  final AppFailure? interestsNoticeFailure,
  final ProfileVoiceStatus voiceStatus = ProfileVoiceStatus.missing,
  final int voiceSizeBytes = 0,
  final double voiceDownloadProgress = 0.0,
  final bool wifiOnlyVoiceDownload = true,
  final bool notificationsEnabled = true,
  final bool hasVoiceManager = false,
  final int cachedExerciseCount = 0,
  final int cachedPassageCount = 0,
  final ProfileOfflinePackStatus offlinePackStatus =
      ProfileOfflinePackStatus.idle,
  final bool hasOfflinePackPort = false,
}) extends ProfileState {
  ProfileLoaded copyWith({
    ProfileSnapshot? profile,
    bool? isRefreshing,
    bool? isPerformingAccountAction,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
    AppFailure? interestsNoticeFailure,
    bool clearInterestsNoticeFailure = false,
    ProfileVoiceStatus? voiceStatus,
    int? voiceSizeBytes,
    double? voiceDownloadProgress,
    bool? wifiOnlyVoiceDownload,
    bool? notificationsEnabled,
    bool? hasVoiceManager,
    int? cachedExerciseCount,
    int? cachedPassageCount,
    ProfileOfflinePackStatus? offlinePackStatus,
    bool? hasOfflinePackPort,
  }) => ProfileLoaded(
    profile: profile ?? this.profile,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isPerformingAccountAction:
        isPerformingAccountAction ?? this.isPerformingAccountAction,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
    interestsNoticeFailure: clearInterestsNoticeFailure
        ? null
        : (interestsNoticeFailure ?? this.interestsNoticeFailure),
    voiceStatus: voiceStatus ?? this.voiceStatus,
    voiceSizeBytes: voiceSizeBytes ?? this.voiceSizeBytes,
    voiceDownloadProgress: voiceDownloadProgress ?? this.voiceDownloadProgress,
    wifiOnlyVoiceDownload: wifiOnlyVoiceDownload ?? this.wifiOnlyVoiceDownload,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    hasVoiceManager: hasVoiceManager ?? this.hasVoiceManager,
    cachedExerciseCount: cachedExerciseCount ?? this.cachedExerciseCount,
    cachedPassageCount: cachedPassageCount ?? this.cachedPassageCount,
    offlinePackStatus: offlinePackStatus ?? this.offlinePackStatus,
    hasOfflinePackPort: hasOfflinePackPort ?? this.hasOfflinePackPort,
  );
}
