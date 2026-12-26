import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/push/push_notification_service.dart';
import 'package:yazykoved_mobile/core/security/voice_preference_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';

final class ProfileCubit(
  final ProfileRepository _repository,
  final AuthSessionCoordinator _sessionCoordinator, {
  UuidV7? uuidV7,
  final MultiEngineSpeechSynthesizer? speechSynthesizer,
  final VoicePreferenceStore? voicePreferenceStore,
  final PushNotificationService? pushNotificationService,
  final OfflinePackSyncPort? offlinePackPort,
}) extends Cubit<ProfileState> {
  this : super(const ProfileLoading());

  static const int maxInterests = 5;

  static const AppFailure _maxInterestsFailure = AppFailure(
    errorCode: 'MAX_INTERESTS_EXCEEDED',
    clientAction: ClientAction.showBanner,
    uiMessageRu: 'Можно выбрать не более 5 тем интересов.',
    uiMessageEn: 'You can select up to 5 interest topics.',
  );

  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  int _loadEpoch = 0;
  bool _voiceDownloadInFlight = false;
  bool _voiceDeleteInFlight = false;
  bool _offlinePackInFlight = false;

  Future<({ProfileVoiceStatus status, int sizeBytes})> _readVoiceStatus(
    ProfileState previous,
  ) async {
    if (_voiceDownloadInFlight) {
      return (status: ProfileVoiceStatus.downloading, sizeBytes: 0);
    }
    final synthesizer = speechSynthesizer;
    if (synthesizer == null) {
      return (status: ProfileVoiceStatus.missing, sizeBytes: 0);
    }
    try {
      final ready = await synthesizer.isNeuralModelReady();
      if (!ready) {
        return (status: ProfileVoiceStatus.missing, sizeBytes: 0);
      }
      final sizeBytes = await synthesizer.getNeuralModelSizeBytes();
      return (
        status: ProfileVoiceStatus.ready,
        sizeBytes: sizeBytes < 0 ? 0 : sizeBytes,
      );
    } on Object {
      if (previous is ProfileLoaded) {
        return (
          status: previous.voiceStatus,
          sizeBytes: previous.voiceSizeBytes,
        );
      }
      return (status: ProfileVoiceStatus.missing, sizeBytes: 0);
    }
  }

  Future<bool> _readWifiOnly(ProfileState previous) async {
    final store = voicePreferenceStore;
    if (store == null) {
      return previous is! ProfileLoaded || previous.wifiOnlyVoiceDownload;
    }
    try {
      return await store.readWifiOnly();
    } on Object {
      return previous is! ProfileLoaded || previous.wifiOnlyVoiceDownload;
    }
  }

  Future<bool> _readNotificationsEnabled(ProfileState previous) async {
    final store = voicePreferenceStore;
    if (store == null) {
      return previous is! ProfileLoaded || previous.notificationsEnabled;
    }
    try {
      return await store.readNotificationsEnabled();
    } on Object {
      return previous is! ProfileLoaded || previous.notificationsEnabled;
    }
  }

  Future<OfflinePackStats> _readOfflinePackStats(ProfileState previous) async {
    final port = offlinePackPort;
    if (port == null) {
      return const OfflinePackStats(
        cachedExerciseCount: 0,
        cachedPassageCount: 0,
      );
    }
    try {
      return await port.loadOfflinePackStats();
    } on Object {
      if (previous is ProfileLoaded) {
        return OfflinePackStats(
          cachedExerciseCount: previous.cachedExerciseCount,
          cachedPassageCount: previous.cachedPassageCount,
        );
      }
      return const OfflinePackStats(
        cachedExerciseCount: 0,
        cachedPassageCount: 0,
      );
    }
  }

  Future<void> load({bool silent = false}) async {
    final epoch = ++_loadEpoch;
    final previous = state;
    if (!silent || previous is! ProfileLoaded) {
      emit(const ProfileLoading());
    } else {
      emit(previous.copyWith(isRefreshing: true));
    }

    final profileFuture = _repository.loadProfile();
    final voiceFuture = _readVoiceStatus(previous);
    final wifiOnlyFuture = _readWifiOnly(previous);
    final notificationsFuture = _readNotificationsEnabled(previous);
    final offlineStatsFuture = _readOfflinePackStats(previous);

    await Future.wait<Object?>([
      profileFuture,
      voiceFuture,
      wifiOnlyFuture,
      notificationsFuture,
      offlineStatsFuture,
    ]);

    if (isClosed || epoch != _loadEpoch) {
      return;
    }

    final result = await profileFuture;
    final voiceInfo = await voiceFuture;
    final wifiOnly = await wifiOnlyFuture;
    final notificationsEnabled = await notificationsFuture;
    final offlineStats = await offlineStatsFuture;

    if (isClosed || epoch != _loadEpoch) {
      return;
    }

    final latest = state;
    final resolvedVoiceStatus = _voiceDownloadInFlight
        ? ProfileVoiceStatus.downloading
        : voiceInfo.status;
    final resolvedVoiceProgress = _voiceDownloadInFlight
        ? (latest is ProfileLoaded ? latest.voiceDownloadProgress : 0.0)
        : (resolvedVoiceStatus == ProfileVoiceStatus.ready ? 1.0 : 0.0);
    final resolvedOfflineStatus = _offlinePackInFlight
        ? ProfileOfflinePackStatus.updating
        : (silent && previous is ProfileLoaded
              ? previous.offlinePackStatus
              : ProfileOfflinePackStatus.idle);

    switch (result) {
      case Ok(:final value):
        emit(
          ProfileLoaded(
            profile: value,
            voiceStatus: resolvedVoiceStatus,
            voiceSizeBytes: resolvedVoiceStatus == ProfileVoiceStatus.ready
                ? voiceInfo.sizeBytes
                : 0,
            voiceDownloadProgress: resolvedVoiceProgress,
            wifiOnlyVoiceDownload: wifiOnly,
            notificationsEnabled: notificationsEnabled,
            hasVoiceManager: speechSynthesizer != null,
            cachedExerciseCount: offlineStats.cachedExerciseCount,
            cachedPassageCount: offlineStats.cachedPassageCount,
            offlinePackStatus: resolvedOfflineStatus,
            hasOfflinePackPort: offlinePackPort != null,
          ),
        );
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
    } else if (existing.length < maxInterests) {
      existing.add(interestCode);
    } else {
      emit(
        current.copyWith(
          interestsNoticeFailure: _maxInterestsFailure,
          bannerFailure: _maxInterestsFailure,
          bannerTick: current.bannerTick + 1,
        ),
      );
      return;
    }
    if (current.interestsNoticeFailure != null) {
      emit(current.copyWith(clearInterestsNoticeFailure: true));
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
        emit(
          latest.copyWith(profile: value, clearInterestsNoticeFailure: true),
        );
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

  Future<void> downloadVoice() async {
    final current = state;
    final synthesizer = speechSynthesizer;
    if (current is! ProfileLoaded ||
        synthesizer == null ||
        _voiceDownloadInFlight ||
        _voiceDeleteInFlight) {
      return;
    }
    _voiceDownloadInFlight = true;
    emit(
      current.copyWith(
        voiceStatus: ProfileVoiceStatus.downloading,
        voiceDownloadProgress: 0.0,
        voiceSizeBytes: 0,
        clearBannerFailure: true,
      ),
    );
    try {
      await synthesizer.downloadNeuralModel(
        onProgress: (progress) {
          if (isClosed) {
            return;
          }
          final clamped = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
          if (state case final ProfileLoaded loaded) {
            if (loaded.voiceStatus == ProfileVoiceStatus.downloading &&
                (clamped - loaded.voiceDownloadProgress).abs() < 0.005 &&
                clamped < 1.0) {
              return;
            }
            emit(
              loaded.copyWith(
                voiceStatus: ProfileVoiceStatus.downloading,
                voiceDownloadProgress: clamped,
              ),
            );
          }
        },
      );
      if (isClosed) {
        return;
      }
      final ready = await synthesizer.isNeuralModelReady();
      final sizeBytes = ready ? await synthesizer.getNeuralModelSizeBytes() : 0;
      if (isClosed) {
        return;
      }
      if (state case final ProfileLoaded loaded) {
        if (ready) {
          emit(
            loaded.copyWith(
              voiceStatus: ProfileVoiceStatus.ready,
              voiceSizeBytes: sizeBytes < 0 ? 0 : sizeBytes,
              voiceDownloadProgress: 1.0,
            ),
          );
        } else {
          emit(
            loaded.copyWith(
              voiceStatus: ProfileVoiceStatus.missing,
              voiceSizeBytes: 0,
              voiceDownloadProgress: 0.0,
            ),
          );
        }
      }
    } on Object {
      if (!isClosed) {
        if (state case final ProfileLoaded loaded) {
          emit(
            loaded.copyWith(
              voiceStatus: ProfileVoiceStatus.missing,
              voiceSizeBytes: 0,
              voiceDownloadProgress: 0.0,
            ),
          );
        }
      }
    } finally {
      _voiceDownloadInFlight = false;
    }
  }

  Future<void> deleteVoice() async {
    final current = state;
    final synthesizer = speechSynthesizer;
    if (current is! ProfileLoaded ||
        synthesizer == null ||
        _voiceDownloadInFlight ||
        _voiceDeleteInFlight) {
      return;
    }
    _voiceDeleteInFlight = true;
    try {
      await synthesizer.deleteNeuralModel();
      if (isClosed) {
        return;
      }
      if (state case final ProfileLoaded loaded) {
        emit(
          loaded.copyWith(
            voiceStatus: ProfileVoiceStatus.missing,
            voiceSizeBytes: 0,
            voiceDownloadProgress: 0.0,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        if (state case final ProfileLoaded loaded) {
          emit(
            loaded.copyWith(
              voiceStatus: ProfileVoiceStatus.missing,
              voiceSizeBytes: 0,
              voiceDownloadProgress: 0.0,
            ),
          );
        }
      }
    } finally {
      _voiceDeleteInFlight = false;
    }
  }

  Future<void> setWifiOnly(bool value) async {
    final current = state;
    if (current is! ProfileLoaded || current.wifiOnlyVoiceDownload == value) {
      return;
    }
    emit(current.copyWith(wifiOnlyVoiceDownload: value));
    final store = voicePreferenceStore;
    if (store == null) {
      return;
    }
    try {
      await store.writeWifiOnly(value);
    } on Object {
      return;
    }
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final current = state;
    if (current is! ProfileLoaded || current.notificationsEnabled == enabled) {
      return;
    }
    emit(current.copyWith(notificationsEnabled: enabled));
    final store = voicePreferenceStore;
    if (store != null) {
      try {
        await store.writeNotificationsEnabled(enabled);
      } on Object {
        await Future<void>.value();
      }
    }
    final pushService = pushNotificationService;
    if (pushService != null) {
      try {
        await pushService.setNotificationsEnabled(enabled);
      } on Object {
        return;
      }
    }
  }

  Future<void> refreshOfflinePack() async {
    final current = state;
    final port = offlinePackPort;
    if (current is! ProfileLoaded || port == null || _offlinePackInFlight) {
      return;
    }
    _offlinePackInFlight = true;
    emit(
      current.copyWith(
        offlinePackStatus: ProfileOfflinePackStatus.updating,
        clearBannerFailure: true,
      ),
    );
    try {
      final result = await port.downloadOfflinePack();
      if (isClosed) {
        return;
      }
      final latest = state;
      if (latest is! ProfileLoaded) {
        return;
      }
      switch (result) {
        case Ok(:final value):
          emit(
            latest.copyWith(
              cachedExerciseCount: value.cachedExerciseCount,
              cachedPassageCount: value.cachedPassageCount,
              offlinePackStatus: ProfileOfflinePackStatus.updated,
            ),
          );
        case Err(:final failure):
          emit(
            latest.copyWith(
              offlinePackStatus: ProfileOfflinePackStatus.idle,
              bannerFailure: failure,
              bannerTick: latest.bannerTick + 1,
            ),
          );
      }
    } on Object {
      if (!isClosed) {
        if (state case final ProfileLoaded latest) {
          emit(
            latest.copyWith(
              offlinePackStatus: ProfileOfflinePackStatus.idle,
              bannerFailure: AppFailure.unexpected(),
              bannerTick: latest.bannerTick + 1,
            ),
          );
        }
      }
    } finally {
      _offlinePackInFlight = false;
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
