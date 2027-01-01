import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/progress_stats_state.dart';

final class ProgressStatsCubit(
  final ProgressStatsRepository _repository, {
  ProgressPeriod initialPeriod = ProgressPeriod.days90,
}) extends Cubit<ProgressStatsState> {
  this : super(ProgressStatsLoading(period: initialPeriod));

  ProgressPeriod _selectedPeriod = initialPeriod;
  int _requestToken = 0;

  ProgressPeriod get selectedPeriod => _selectedPeriod;

  Future<void> load({ProgressPeriod? period, bool silent = false}) async {
    final targetPeriod = period ?? _selectedPeriod;
    _selectedPeriod = targetPeriod;
    final token = ++_requestToken;

    final current = state;
    if (current is ProgressStatsLoaded) {
      if (!silent) {
        emit(
          ProgressStatsLoaded(snapshot: current.snapshot, isRefreshing: true),
        );
      }
    } else {
      emit(ProgressStatsLoading(period: targetPeriod));
    }

    final result = await _repository.loadStats(period: targetPeriod);
    if (isClosed || token != _requestToken) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        emit(ProgressStatsLoaded(snapshot: value));
      case Err(:final failure):
        emit(ProgressStatsError(failure: failure, period: targetPeriod));
    }
  }

  Future<void> selectPeriod(ProgressPeriod period) async {
    if (period == _selectedPeriod && state is ProgressStatsLoaded) {
      return;
    }
    await load(period: period);
  }
}
