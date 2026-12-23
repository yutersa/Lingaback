import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/domain/league_repository.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_state.dart';

final class LeagueCubit(
  final LeagueRepository _repository,
  final UuidV7 _uuidV7, {
  DateTime Function()? nowUtcProvider,
}) extends Cubit<LeagueState> {
  this : super(const LeagueLoading());

  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;

  String? _pendingHeartsKey;
  String? _pendingFreezeKey;
  final Map<String, String> _pendingQuestKeys = {};
  int _loadEpoch = 0;

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  Future<void> load({bool silent = false}) async {
    final epoch = ++_loadEpoch;
    final previous = state;
    if (!silent || previous is! LeagueLoaded) {
      emit(const LeagueLoading());
    } else {
      emit(previous.copyWith(isRefreshing: true));
    }

    final result = await _repository.loadDashboard();
    if (isClosed || epoch != _loadEpoch) {
      return;
    }

    final nowUtc = _nowUtcProvider();
    switch (result) {
      case Ok(:final value):
        emit(LeagueLoaded(dashboard: value, nowUtc: nowUtc));
      case Err(:final failure):
        if (previous is LeagueLoaded) {
          emit(
            previous.copyWith(
              isRefreshing: false,
              nowUtc: nowUtc,
              bannerFailure: failure,
              bannerTick: previous.bannerTick + 1,
            ),
          );
          return;
        }
        emit(LeagueError(failure: failure));
    }
  }

  Future<void> purchaseHearts() async {
    final current = state;
    if (current is! LeagueLoaded ||
        current.isPurchasingHearts ||
        current.dashboard.balance.hearts >= 5) {
      return;
    }

    final key = _pendingHeartsKey ??= _uuidV7.generate();
    emit(current.copyWith(isPurchasingHearts: true, clearBannerFailure: true));

    final result = await _repository.purchaseHeartRefill(idempotencyKey: key);
    if (isClosed) {
      return;
    }

    final latest = state;
    if (latest is! LeagueLoaded) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        _pendingHeartsKey = null;
        emit(
          latest.copyWith(
            isPurchasingHearts: false,
            dashboard: LeagueDashboardSnapshot(
              quests: latest.dashboard.quests,
              standings: latest.dashboard.standings,
              balance: value,
              currentUserId: latest.dashboard.currentUserId,
              leagueUnavailable: latest.dashboard.leagueUnavailable,
              isFromCache: latest.dashboard.isFromCache,
            ),
          ),
        );
      case Err(:final failure):
        if (!failure.retryable) {
          _pendingHeartsKey = null;
        }
        emit(
          latest.copyWith(
            isPurchasingHearts: false,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }

  Future<void> purchaseStreakFreeze() async {
    final current = state;
    if (current is! LeagueLoaded ||
        current.isPurchasingFreeze ||
        current.dashboard.balance.streakFreezes >= 2) {
      return;
    }

    final key = _pendingFreezeKey ??= _uuidV7.generate();
    emit(current.copyWith(isPurchasingFreeze: true, clearBannerFailure: true));

    final result = await _repository.purchaseStreakFreeze(idempotencyKey: key);
    if (isClosed) {
      return;
    }

    final latest = state;
    if (latest is! LeagueLoaded) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        _pendingFreezeKey = null;
        emit(
          latest.copyWith(
            isPurchasingFreeze: false,
            dashboard: LeagueDashboardSnapshot(
              quests: latest.dashboard.quests,
              standings: latest.dashboard.standings,
              balance: value,
              currentUserId: latest.dashboard.currentUserId,
              leagueUnavailable: latest.dashboard.leagueUnavailable,
              isFromCache: latest.dashboard.isFromCache,
            ),
          ),
        );
      case Err(:final failure):
        if (!failure.retryable) {
          _pendingFreezeKey = null;
        }
        emit(
          latest.copyWith(
            isPurchasingFreeze: false,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }

  Future<void> claimQuest(String questId) async {
    final current = state;
    if (current is! LeagueLoaded || current.claimingQuestId != null) {
      return;
    }
    final quest = current.dashboard.quests
        .where((item) => item.id == questId)
        .firstOrNull;
    if (quest == null || !quest.isCompleted || quest.rewardClaimed) {
      return;
    }

    final key = _pendingQuestKeys[questId] ??= _uuidV7.generate();
    emit(current.copyWith(claimingQuestId: questId, clearBannerFailure: true));

    final result = await _repository.claimQuest(
      questId: questId,
      idempotencyKey: key,
    );
    if (isClosed) {
      return;
    }

    final latest = state;
    if (latest is! LeagueLoaded) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        _pendingQuestKeys.remove(questId);
        final updatedQuests = [
          for (final item in latest.dashboard.quests)
            if (item.id == questId) value.quest else item,
        ];
        emit(
          latest.copyWith(
            clearClaimingQuestId: true,
            dashboard: LeagueDashboardSnapshot(
              quests: List<LeagueQuestItem>.unmodifiable(updatedQuests),
              standings: latest.dashboard.standings,
              balance: value.balance,
              currentUserId: latest.dashboard.currentUserId,
              leagueUnavailable: latest.dashboard.leagueUnavailable,
              isFromCache: latest.dashboard.isFromCache,
            ),
          ),
        );
      case Err(:final failure):
        if (!failure.retryable) {
          _pendingQuestKeys.remove(questId);
        }
        emit(
          latest.copyWith(
            clearClaimingQuestId: true,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }

  void clearBannerFailure() {
    if (state case final LeagueLoaded loaded) {
      if (loaded.bannerFailure == null) {
        return;
      }
      emit(loaded.copyWith(clearBannerFailure: true));
    }
  }
}
