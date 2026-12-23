import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

enum VocabFilter() {
  due,
  all,
  hard,
}

enum VocabMemoryStatus() {
  hard,
  fresh,
  mastered,
  learning,
}

VocabMemoryStatus resolveVocabMemoryStatus(VocabItemDomainModel item) {
  if (item.isLeech) {
    return VocabMemoryStatus.hard;
  }
  if (item.repetition == 0) {
    return VocabMemoryStatus.fresh;
  }
  if (item.interval >= 14) {
    return VocabMemoryStatus.mastered;
  }
  return VocabMemoryStatus.learning;
}

enum VocabReviewRating(final int wireValue) {
  again(1),
  hard(2),
  good(3),
  easy(4),
}

final class const VocabListSnapshot({
  required final List<VocabItemDomainModel> items,
  required final int total,
  final bool isFromCache = false,
}) {
  static bool isDue(VocabItemDomainModel item, DateTime nowUtc) {
    final next = item.nextReviewDateUtc;
    if (next == null) {
      return true;
    }
    return !next.isAfter(nowUtc);
  }

  List<VocabItemDomainModel> dueItems(DateTime nowUtc) {
    final filtered = items.where((item) => isDue(item, nowUtc)).toList()
      ..sort((a, b) {
        final aDate = a.nextReviewDateUtc;
        final bDate = b.nextReviewDateUtc;
        if (aDate == null && bDate == null) {
          return a.word.compareTo(b.word);
        }
        if (aDate == null) {
          return -1;
        }
        if (bDate == null) {
          return 1;
        }
        return aDate.compareTo(bDate);
      });
    return List<VocabItemDomainModel>.unmodifiable(filtered);
  }

  List<VocabItemDomainModel> hardItems() =>
      List<VocabItemDomainModel>.unmodifiable(
        items.where((item) => item.isLeech),
      );

  List<VocabItemDomainModel> itemsForFilter(
    VocabFilter filter,
    DateTime nowUtc,
  ) => switch (filter) {
    VocabFilter.due => dueItems(nowUtc),
    VocabFilter.all => items,
    VocabFilter.hard => hardItems(),
  };
}

final class const VocabCreateOutcome({
  required final VocabItemDomainModel item,
  required final bool stagedOffline,
});

final class const VocabReviewOutcome({
  required final VocabItemDomainModel item,
  required final bool stagedOffline,
});

final class const VocabReviewResponseDto({
  required final VocabItemDomainModel item,
  required final SrsEngineMode algorithm,
  required final double retrievability,
  required final int scheduledIntervalDays,
}) {
  static Result<VocabReviewResponseDto, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'item': final Map<Object?, Object?> rawItem,
      'algorithm': final String rawAlgorithm,
      'retrievability': final num rawRetrievability,
      'scheduled_interval_days': final int scheduledIntervalDays,
    }) {
      final algorithm = srsModeFromWire(rawAlgorithm);
      final retrievability = rawRetrievability.toDouble();
      if (algorithm == null || !retrievability.isFinite) {
        return Err(AppFailure.validation());
      }
      final itemMap = <String, Object?>{
        for (final entry in rawItem.entries)
          if (entry.key case final String k) k: entry.value,
      };
      switch (vocabItemFromJson(itemMap)) {
        case Ok(:final value):
          return Ok(
            VocabReviewResponseDto(
              item: value,
              algorithm: algorithm,
              retrievability: retrievability.clamp(0.0, 1.0),
              scheduledIntervalDays: scheduledIntervalDays < 0
                  ? 0
                  : scheduledIntervalDays,
            ),
          );
        case Err(:final failure):
          return Err(failure);
      }
    }
    return Err(AppFailure.validation());
  }
}

Result<VocabListSnapshot, AppFailure> vocabListFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'items': final List<Object?> rawItems,
    'total': final int total,
  }) {
    final parsed = <VocabItemDomainModel>[];
    for (final rawItem in rawItems) {
      if (rawItem is! Map<Object?, Object?>) {
        return Err(AppFailure.validation());
      }
      final itemMap = <String, Object?>{
        for (final entry in rawItem.entries)
          if (entry.key case final String k) k: entry.value,
      };
      switch (vocabItemFromJson(itemMap)) {
        case Ok(:final value):
          parsed.add(value);
        case Err(:final failure):
          return Err(failure);
      }
    }
    return Ok(
      VocabListSnapshot(
        items: List<VocabItemDomainModel>.unmodifiable(parsed),
        total: total < parsed.length ? parsed.length : total,
      ),
    );
  }
  return Err(AppFailure.validation());
}
