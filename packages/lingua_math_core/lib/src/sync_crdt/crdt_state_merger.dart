import 'dart:math' as math;

import 'package:lingua_math_core/src/models/cefr_level.dart';
import 'package:lingua_math_core/src/models/user_domain_model.dart';
import 'package:lingua_math_core/src/models/vocab_item_domain_model.dart';

final class const CrdtStateMerger() {
  UserDomainModel mergeUserState({
    required UserDomainModel local,
    required UserDomainModel remote,
    int? xpDeltaFromOffline,
    int? gemsDeltaFromOffline,
  }) {
    final mergedStreak = math.max(local.currentStreak, remote.currentStreak);
    final mergedLongestStreak = math.max(
      math.max(local.longestStreak, remote.longestStreak),
      mergedStreak,
    );

    final mergedTotalXp = xpDeltaFromOffline != null
        ? remote.totalXp + xpDeltaFromOffline
        : math.max(local.totalXp, remote.totalXp);

    final mergedGems = gemsDeltaFromOffline != null
        ? remote.gems + gemsDeltaFromOffline
        : math.max(local.gems, remote.gems);

    final UserDomainModel eloBase =
        local.calibrationExercisesCompleted >=
            remote.calibrationExercisesCompleted
        ? local
        : remote;

    final mergedInterests = <String>{
      ...local.interests,
      ...remote.interests,
    }.toList();

    final effectiveLastPlayed =
        local.lastPlayedDate != null && remote.lastPlayedDate != null
        ? (local.lastPlayedDate!.isAfter(remote.lastPlayedDate!)
              ? local.lastPlayedDate
              : remote.lastPlayedDate)
        : (local.lastPlayedDate ?? remote.lastPlayedDate);

    final mergedFreezes = math
        .max(local.streakFreezes, remote.streakFreezes)
        .clamp(0, 2);

    return eloBase.copyWith(
      totalXp: mergedTotalXp,
      gems: mergedGems,
      currentStreak: mergedStreak,
      longestStreak: mergedLongestStreak,
      lastPlayedDate: effectiveLastPlayed,
      streakFreezes: mergedFreezes,
      interests: mergedInterests,
      currentLevel: CefrLevel.fromElo(eloBase.eloRating),
    );
  }

  List<VocabItemDomainModel> mergeVocabItems({
    required List<VocabItemDomainModel> localItems,
    required List<VocabItemDomainModel> remoteItems,
  }) {
    final localMap = {for (final item in localItems) item.id: item};
    final remoteMap = {for (final item in remoteItems) item.id: item};

    final allIds = {...localMap.keys, ...remoteMap.keys};
    final merged = <VocabItemDomainModel>[];

    for (final id in allIds) {
      final local = localMap[id];
      final remote = remoteMap[id];

      if (local != null && remote == null) {
        merged.add(local);
      } else if (local == null && remote != null) {
        merged.add(remote);
      } else if (local != null && remote != null) {
        final localReview = local.lastReviewedAtUtc;
        final remoteReview = remote.lastReviewedAtUtc;

        final VocabItemDomainModel winner;
        if (localReview != null && remoteReview != null) {
          if (localReview.isAfter(remoteReview)) {
            winner = local;
          } else if (remoteReview.isAfter(localReview)) {
            winner = remote;
          } else {
            winner = _tieBreakByUpdatedOrRepetition(local, remote);
          }
        } else if (localReview != null) {
          winner = local;
        } else if (remoteReview != null) {
          winner = remote;
        } else {
          winner = _tieBreakByUpdatedOrRepetition(local, remote);
        }

        final isAnyLeech = local.isLeech || remote.isLeech;
        final maxLapse = math.max(local.lapseCount, remote.lapseCount);

        merged.add(winner.copyWith(isLeech: isAnyLeech, lapseCount: maxLapse));
      }
    }

    return List<VocabItemDomainModel>.unmodifiable(merged);
  }

  static VocabItemDomainModel _tieBreakByUpdatedOrRepetition(
    VocabItemDomainModel local,
    VocabItemDomainModel remote,
  ) {
    final localUpdated = local.updatedAtUtc;
    final remoteUpdated = remote.updatedAtUtc;
    if (localUpdated != null && remoteUpdated != null) {
      if (localUpdated.isAfter(remoteUpdated)) return local;
      if (remoteUpdated.isAfter(localUpdated)) return remote;
    } else if (localUpdated != null) {
      return local;
    } else if (remoteUpdated != null) {
      return remote;
    }
    return local.repetition >= remote.repetition ? local : remote;
  }
}
