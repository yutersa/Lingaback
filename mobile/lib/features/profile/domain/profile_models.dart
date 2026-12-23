import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class const EconomyLedgerEntry({
  required final String id,
  required final EconomyOperationType operationType,
  required final int gemsDelta,
  required final int xpDelta,
  required final int streakFreezesDelta,
  required final DateTime createdAtUtc,
}) {
  static Result<EconomyLedgerEntry, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'id': final String id,
      'operation_type': final String rawOpType,
      'gems_delta': final int gemsDelta,
      'xp_delta': final int xpDelta,
      'streak_freezes_delta': final int streakFreezesDelta,
      'created_at': final String rawCreatedAt,
    }) {
      final operationType = economyOperationFromWire(rawOpType);
      final createdAt = DateTime.tryParse(rawCreatedAt);
      if (operationType == null || createdAt == null) {
        return Err(AppFailure.validation());
      }
      return Ok(
        EconomyLedgerEntry(
          id: id,
          operationType: operationType,
          gemsDelta: gemsDelta,
          xpDelta: xpDelta,
          streakFreezesDelta: streakFreezesDelta,
          createdAtUtc: createdAt.toUtc(),
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const EconomyLedgerPage({
  required final List<EconomyLedgerEntry> entries,
  required final int total,
  required final int offset,
  required final int limit,
}) {
  bool get hasMore => offset + entries.length < total;

  static Result<EconomyLedgerPage, AppFailure> fromJson(
    Map<String, Object?> json, {
    required int offset,
    required int limit,
  }) {
    if (json case {
      'entries': final List<Object?> rawEntries,
      'total': final int total,
    }) {
      final parsed = <EconomyLedgerEntry>[];
      for (final rawEntry in rawEntries) {
        if (rawEntry is! Map<Object?, Object?>) {
          return Err(AppFailure.validation());
        }
        final entryMap = <String, Object?>{
          for (final entry in rawEntry.entries)
            if (entry.key case final String k) k: entry.value,
        };
        switch (EconomyLedgerEntry.fromJson(entryMap)) {
          case Ok(:final value):
            parsed.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }
      return Ok(
        EconomyLedgerPage(
          entries: List<EconomyLedgerEntry>.unmodifiable(parsed),
          total: total < parsed.length ? parsed.length : total,
          offset: offset < 0 ? 0 : offset,
          limit: limit < 1 ? 50 : limit,
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const ProfileSnapshot({
  required final UserDomainModel user,
  final UserSessionMode preferredSessionMode = UserSessionMode.microLesson,
  final bool isFromCache = false,
}) {
  double get cefrBandProgress {
    final level = user.currentLevel;
    if (level == CefrLevel.c2) {
      return 1.0;
    }
    final span = level.maxEloExclusive - level.minElo;
    if (span <= 0) {
      return 1.0;
    }
    return ((user.eloRating - level.minElo) / span).clamp(0.0, 1.0);
  }

  CefrLevel? get nextCefrLevel => switch (user.currentLevel) {
    CefrLevel.a1 => CefrLevel.a2,
    CefrLevel.a2 => CefrLevel.b1,
    CefrLevel.b1 => CefrLevel.b2,
    CefrLevel.b2 => CefrLevel.c1,
    CefrLevel.c1 => CefrLevel.c2,
    CefrLevel.c2 => null,
  };

  String get initials {
    final parts = user.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'Я';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    final first = parts[0].substring(0, 1).toUpperCase();
    final second = parts[1].substring(0, 1).toUpperCase();
    return '$first$second';
  }
}
