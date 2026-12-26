import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';

@immutable
final class const SyncState({
  required final SyncStatusSnapshot snapshot,
  final AppFailure? lastFailure,
  final int failureTick = 0,
}) {
  SyncState copyWith({
    SyncStatusSnapshot? snapshot,
    AppFailure? lastFailure,
    bool clearFailure = false,
    int? failureTick,
  }) => SyncState(
    snapshot: snapshot ?? this.snapshot,
    lastFailure: clearFailure ? null : (lastFailure ?? this.lastFailure),
    failureTick: failureTick ?? this.failureTick,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncState &&
          runtimeType == other.runtimeType &&
          snapshot.status == other.snapshot.status &&
          snapshot.pendingMutationCount ==
              other.snapshot.pendingMutationCount &&
          snapshot.hasPendingCrdt == other.snapshot.hasPendingCrdt &&
          snapshot.cachedExerciseCount == other.snapshot.cachedExerciseCount &&
          snapshot.cachedPassageCount == other.snapshot.cachedPassageCount &&
          lastFailure == other.lastFailure &&
          failureTick == other.failureTick;

  @override
  int get hashCode => Object.hash(
    snapshot.status,
    snapshot.pendingMutationCount,
    snapshot.hasPendingCrdt,
    snapshot.cachedExerciseCount,
    snapshot.cachedPassageCount,
    lastFailure,
    failureTick,
  );
}
