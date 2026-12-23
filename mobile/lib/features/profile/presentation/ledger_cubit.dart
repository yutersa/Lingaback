import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_state.dart';

final class LedgerCubit(
  final ProfileRepository _repository, {
  DateTime Function()? nowUtcProvider,
  final int pageSize = 50,
}) extends Cubit<LedgerState> {
  this : super(const LedgerLoading());

  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  Future<void> load({bool silent = false}) async {
    final previousLoaded = switch (state) {
      final LedgerLoaded loaded => loaded,
      _ => null,
    };
    if (!silent || previousLoaded == null) {
      emit(const LedgerLoading());
    }
    final (ledgerResult, profileResult) = await (
      _repository.loadLedger(limit: pageSize),
      _repository.loadProfile(),
    ).wait;
    if (isClosed) {
      return;
    }

    final latestLoaded = switch (state) {
      final LedgerLoaded loaded => loaded,
      _ => previousLoaded,
    };
    final currentGems = switch (profileResult) {
      Ok(:final value) => value.user.gems,
      Err() => latestLoaded?.currentGems ?? 0,
    };

    switch (ledgerResult) {
      case Ok(:final value):
        emit(
          LedgerLoaded(
            entries: value.entries,
            total: value.total,
            hasMore: value.hasMore,
            currentGems: currentGems,
            nowUtc: _nowUtcProvider(),
          ),
        );
      case Err(:final failure):
        if (silent) {
          if (state case final LedgerLoaded currentLoaded) {
            emit(
              currentLoaded.copyWith(
                currentGems: currentGems,
                bannerFailure: failure,
                bannerTick: currentLoaded.bannerTick + 1,
              ),
            );
            return;
          }
        }
        emit(LedgerError(failure: failure));
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! LedgerLoaded || !current.hasMore || current.isLoadingMore) {
      return;
    }

    emit(current.copyWith(isLoadingMore: true, clearBannerFailure: true));
    final result = await _repository.loadLedger(
      limit: pageSize,
      offset: current.entries.length,
    );
    if (isClosed) {
      return;
    }

    final latest = state;
    if (latest is! LedgerLoaded) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        final merged = List<EconomyLedgerEntry>.unmodifiable([
          ...latest.entries,
          ...value.entries,
        ]);
        final hasMore = merged.length < value.total && value.entries.isNotEmpty;
        emit(
          latest.copyWith(
            entries: merged,
            total: value.total,
            hasMore: hasMore,
            nowUtc: _nowUtcProvider(),
            isLoadingMore: false,
          ),
        );
      case Err(:final failure):
        emit(
          latest.copyWith(
            isLoadingMore: false,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
    }
  }

  void clearBannerFailure() {
    if (state case final LedgerLoaded loaded) {
      if (loaded.bannerFailure == null) {
        return;
      }
      emit(loaded.copyWith(clearBannerFailure: true));
    }
  }
}
