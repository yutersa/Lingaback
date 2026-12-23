import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_state.dart';

final class SyncCubit(
  final SyncRepository _repository, {
  void Function({bool? isOffline, bool? isSyncing})? onNetworkStatusChanged,
  void Function(AppFailure failure)? onBannerFailure,
}) extends Cubit<SyncState> {
  this : super(SyncState(snapshot: _repository.currentStatus)) {
    _syncStatusCallback(_repository.currentStatus);
    _subscription = _repository.watchStatus().listen((snapshot) {
      _syncStatusCallback(snapshot);
      emit(state.copyWith(snapshot: snapshot));
    });
  }

  final void Function({bool? isOffline, bool? isSyncing})?
  _onNetworkStatusChanged = onNetworkStatusChanged;
  final void Function(AppFailure failure)? _onBannerFailure = onBannerFailure;
  StreamSubscription<SyncStatusSnapshot>? _subscription;

  void _syncStatusCallback(SyncStatusSnapshot snapshot) {
    _onNetworkStatusChanged?.call(
      isOffline: snapshot.isOffline,
      isSyncing: snapshot.isSyncing,
    );
  }

  Future<void> triggerSync() async {
    final result = await _repository.syncNow();
    if (isClosed) {
      return;
    }
    if (result case Err(:final failure)) {
      if (failure.clientAction == ClientAction.showBanner) {
        _onBannerFailure?.call(failure);
      }
      emit(
        state.copyWith(
          lastFailure: failure,
          failureTick: state.failureTick + 1,
        ),
      );
    }
  }

  Future<void> setOnline(bool online) => _repository.setOnline(online);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
