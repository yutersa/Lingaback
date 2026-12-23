import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_state.dart';

final class ReadingListCubit(final ReadingRepository _repository)
    extends Cubit<ReadingListState> {
  this : super(const ReadingListLoading());

  int _epoch = 0;

  Future<void> load({String? interest, bool silent = false}) async {
    final epoch = ++_epoch;
    final previous = state;
    if (!silent || previous is! ReadingListReady) {
      emit(const ReadingListLoading());
    } else {
      emit(
        previous.copyWith(
          isRefreshing: true,
          selectedInterest: interest,
          clearSelectedInterest: interest == null,
        ),
      );
    }

    final result = await _repository.listPassages(interest: interest);
    if (isClosed || epoch != _epoch) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        emit(ReadingListReady(passages: value, selectedInterest: interest));
      case Err(:final failure):
        if (previous is ReadingListReady) {
          emit(
            previous.copyWith(
              isRefreshing: false,
              bannerFailure: failure,
              bannerTick: previous.bannerTick + 1,
            ),
          );
          return;
        }
        emit(ReadingListError(failure: failure));
    }
  }

  void clearBannerFailure() {
    if (state case final ReadingListReady ready) {
      if (ready.bannerFailure == null) {
        return;
      }
      emit(ready.copyWith(clearBannerFailure: true));
    }
  }
}
