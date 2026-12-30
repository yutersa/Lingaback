import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_state.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';

final class LearnCubit(
  final LearnRepository _learnRepository,
  final LessonRepository _lessonRepository,
  final UuidV7 _uuidV7, {
  DateTime Function()? nowUtcProvider,
}) extends Cubit<LearnState> {
  this : super(const LearnLoading());

  static const Duration _regenInterval = Duration(hours: 4);

  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;
  final ValueNotifier<Duration?> _heartCountdown = ValueNotifier<Duration?>(
    null,
  );

  Timer? _countdownTimer;
  DateTime? _nextHeartTargetUtc;
  String? _pendingRegenKey;
  String? _pendingStartLessonKey;
  (String?, String?, String?)? _pendingStartLessonArgs;
  String? _pendingShopRefillKey;
  bool _isRefreshingRegen = false;
  bool _autoRegenPaused = false;
  bool _tickerActive = true;
  int _epoch = 0;

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  ValueListenable<Duration?> get nextHeartRemainingListenable =>
      _heartCountdown;

  void setTickerActive(bool active) {
    if (_tickerActive == active || isClosed) {
      return;
    }
    _tickerActive = active;
    if (!active) {
      _stopCountdownTimer();
      return;
    }
    final current = state;
    if (current is! LearnReady || current.user.isPremium) {
      return;
    }
    final remaining = _computeRemaining(
      current.user.hearts,
      _nextHeartTargetUtc,
    );
    _heartCountdown.value = remaining;
    if (remaining == null) {
      _stopCountdownTimer();
      return;
    }
    if (remaining <= Duration.zero) {
      if (!_autoRegenPaused && !_isRefreshingRegen) {
        unawaited(_triggerAutoRegen());
      }
      return;
    }
    _syncCountdownTimer(
      hearts: current.user.hearts,
      targetUtc: _nextHeartTargetUtc,
    );
  }

  Future<void> load({bool silent = false}) async {
    final epoch = ++_epoch;
    _isRefreshingRegen = false;
    _autoRegenPaused = false;
    _stopCountdownTimer();
    if (!silent) {
      _heartCountdown.value = null;
      emit(const LearnLoading());
    }
    final regenKey = _pendingRegenKey ??= _uuidV7.generate();
    final result = await _learnRepository.loadDashboard(
      regenIdempotencyKey: regenKey,
    );
    if (isClosed || epoch != _epoch) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        _pendingRegenKey = null;
        _nextHeartTargetUtc = value.user.isPremium
            ? null
            : value.nextHeartTargetUtc?.toUtc();
        final remaining = value.user.isPremium
            ? null
            : _computeRemaining(value.user.hearts, _nextHeartTargetUtc);
        _heartCountdown.value = remaining;
        emit(
          LearnReady(
            user: value.user,
            grammar: value.grammar,
            nextHeartRemaining: remaining,
            preferredSessionMode: value.preferredSessionMode,
            presets: value.presets,
            weeklyActivity: value.weeklyActivity,
            recentLessons: value.recentLessons,
          ),
        );
        if (!value.user.isPremium) {
          _syncCountdownTimer(
            hearts: value.user.hearts,
            targetUtc: _nextHeartTargetUtc,
          );
        }
      case Err(:final failure):
        _stopCountdownTimer();
        if (!silent || state is! LearnReady) {
          _heartCountdown.value = null;
          emit(LearnError(failure));
        }
    }
  }

  Future<Result<String, AppFailure>> startGrammarLesson(String topicCode) =>
      startLesson(grammarTopicCode: topicCode);

  Future<Result<String, AppFailure>> startLesson({
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) async {
    final current = state;
    if (current is! LearnReady) {
      return Err(AppFailure.unexpected());
    }
    if (current.isStartingLesson) {
      return Err(AppFailure.unexpected());
    }
    emit(current.copyWith(isStartingLesson: true));
    final args = (presetId, focusInterest, grammarTopicCode);
    if (_pendingStartLessonArgs != args) {
      _pendingStartLessonKey = null;
      _pendingStartLessonArgs = args;
    }
    final key = _pendingStartLessonKey ??= _uuidV7.generate();
    final result = await _lessonRepository.generateLesson(
      idempotencyKey: key,
      presetId: presetId,
      focusInterest: focusInterest,
      grammarTopicCode: grammarTopicCode,
    );
    if (isClosed) {
      return result.map((session) => session.id);
    }
    final latest = state;
    if (latest is LearnReady) {
      emit(latest.copyWith(isStartingLesson: false));
    }
    switch (result) {
      case Ok(:final value):
        _pendingStartLessonKey = null;
        _pendingStartLessonArgs = null;
        return Ok(value.id);
      case Err(:final failure):
        return Err(failure);
    }
  }

  Future<Result<void, AppFailure>> refillHearts() async {
    final current = state;
    if (current is! LearnReady) {
      return Err(AppFailure.unexpected());
    }
    if (current.isRefillingHearts) {
      return Err(AppFailure.unexpected());
    }
    ++_epoch;
    _isRefreshingRegen = false;
    emit(current.copyWith(isRefillingHearts: true));
    final key = _pendingShopRefillKey ??= _uuidV7.generate();
    final result = await _learnRepository.refillHeartsFromShop(
      idempotencyKey: key,
    );
    if (isClosed) {
      return result.map((_) {});
    }
    switch (result) {
      case Ok(:final value):
        ++_epoch;
        _isRefreshingRegen = false;
        _pendingShopRefillKey = null;
        _pendingStartLessonKey = null;
        _nextHeartTargetUtc = null;
        _autoRegenPaused = false;
        _stopCountdownTimer();
        _heartCountdown.value = null;
        final latest = state;
        if (latest is LearnReady) {
          emit(
            latest.copyWith(
              user: latest.user.copyWith(
                hearts: value.hearts,
                gems: value.gems,
                totalXp: value.totalXp,
                dailyXpEarned: value.dailyXpEarned,
                dailyGoalXp: value.dailyGoalXp,
                currentStreak: value.currentStreak,
                longestStreak: value.longestStreak,
                streakFreezes: value.streakFreezes,
                subscriptionTier: value.subscriptionTier,
                lastHeartRegenTimeUtc: value.lastHeartRegenAtUtc,
                clearLastHeartRegenTimeUtc: value.lastHeartRegenAtUtc == null,
              ),
              clearNextHeartRemaining: true,
              isRefillingHearts: false,
            ),
          );
        }
        return const Ok<void, AppFailure>(null);
      case Err(:final failure):
        final latest = state;
        if (latest is LearnReady) {
          emit(latest.copyWith(isRefillingHearts: false));
        }
        return Err(failure);
    }
  }

  void _syncCountdownTimer({
    required int hearts,
    required DateTime? targetUtc,
  }) {
    _stopCountdownTimer();
    if (!_tickerActive ||
        hearts >= 5 ||
        targetUtc == null ||
        _autoRegenPaused) {
      return;
    }
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _onCountdownTick(),
    );
  }

  void _onCountdownTick() {
    if (isClosed || _autoRegenPaused || !_tickerActive) {
      _stopCountdownTimer();
      return;
    }
    if (_isRefreshingRegen) {
      return;
    }
    final current = state;
    if (current is! LearnReady || current.user.isPremium) {
      _stopCountdownTimer();
      return;
    }
    final remaining = _computeRemaining(
      current.user.hearts,
      _nextHeartTargetUtc,
    );
    if (remaining == null) {
      _stopCountdownTimer();
      _heartCountdown.value = null;
      return;
    }
    if (remaining <= Duration.zero) {
      _heartCountdown.value = Duration.zero;
      unawaited(_triggerAutoRegen());
      return;
    }
    _heartCountdown.value = remaining;
  }

  Future<void> _triggerAutoRegen() async {
    if (isClosed || _isRefreshingRegen || _autoRegenPaused) {
      return;
    }
    final epoch = _epoch;
    _isRefreshingRegen = true;
    try {
      final key = _pendingRegenKey ??= _uuidV7.generate();
      final result = await _learnRepository.refreshHeartRegen(
        idempotencyKey: key,
      );
      if (isClosed || epoch != _epoch) {
        return;
      }
      switch (result) {
        case Err():
          _autoRegenPaused = true;
          _stopCountdownTimer();
        case Ok(:final value):
          _pendingRegenKey = null;
          final nowUtc = _nowUtcProvider().toUtc();
          final current = state;
          if (current is! LearnReady) {
            _stopCountdownTimer();
            return;
          }
          if (value.hearts >= 5) {
            _nextHeartTargetUtc = null;
            _stopCountdownTimer();
            _heartCountdown.value = null;
            emit(
              current.copyWith(
                user: current.user.copyWith(
                  hearts: value.hearts,
                  clearLastHeartRegenTimeUtc: true,
                ),
                clearNextHeartRemaining: true,
              ),
            );
            return;
          }
          final DateTime? nextTarget;
          if (value.nextHeartInSeconds case final seconds?) {
            nextTarget = nowUtc.add(Duration(seconds: seconds));
          } else if (value.lastHeartRegenAtUtc case final lastRegen?) {
            nextTarget = lastRegen.toUtc().add(_regenInterval);
          } else {
            nextTarget = null;
          }
          if (nextTarget == null || !nextTarget.isAfter(nowUtc)) {
            _autoRegenPaused = true;
            _nextHeartTargetUtc = nextTarget;
            _stopCountdownTimer();
            _heartCountdown.value = nextTarget == null ? null : Duration.zero;
            emit(
              current.copyWith(
                user: current.user.copyWith(
                  hearts: value.hearts,
                  lastHeartRegenTimeUtc: value.lastHeartRegenAtUtc,
                  clearLastHeartRegenTimeUtc: value.lastHeartRegenAtUtc == null,
                ),
                nextHeartRemaining: nextTarget == null ? null : Duration.zero,
                clearNextHeartRemaining: nextTarget == null,
              ),
            );
            return;
          }
          _nextHeartTargetUtc = nextTarget;
          final remaining = nextTarget.difference(nowUtc);
          _heartCountdown.value = remaining;
          emit(
            current.copyWith(
              user: current.user.copyWith(
                hearts: value.hearts,
                lastHeartRegenTimeUtc: value.lastHeartRegenAtUtc,
                clearLastHeartRegenTimeUtc: value.lastHeartRegenAtUtc == null,
              ),
              nextHeartRemaining: remaining,
            ),
          );
          _syncCountdownTimer(hearts: value.hearts, targetUtc: nextTarget);
      }
    } finally {
      if (_epoch == epoch) {
        _isRefreshingRegen = false;
      }
    }
  }

  Duration? _computeRemaining(int hearts, DateTime? targetUtc) {
    if (hearts >= 5 || targetUtc == null) {
      return null;
    }
    final nowUtc = _nowUtcProvider().toUtc();
    final diff = targetUtc.toUtc().difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }

  void _stopCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  @override
  Future<void> close() {
    _stopCountdownTimer();
    _heartCountdown.dispose();
    return super.close();
  }
}
