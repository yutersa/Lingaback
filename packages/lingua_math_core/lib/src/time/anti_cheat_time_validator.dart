import 'package:lingua_math_core/src/time/clock_provider.dart';
import 'package:meta/meta.dart';

@immutable
final class const TrustedTimeSnapshot({
  required final DateTime trustedUtc,
  required final bool isClockTampered,
  required final Duration detectedDrift,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrustedTimeSnapshot &&
          runtimeType == other.runtimeType &&
          trustedUtc == other.trustedUtc &&
          isClockTampered == other.isClockTampered &&
          detectedDrift == other.detectedDrift;

  @override
  int get hashCode => Object.hash(trustedUtc, isClockTampered, detectedDrift);
}

final class AntiCheatTimeValidator({
  DateTime? initialServerUtc,
  int? initialMonotonicMs,
  final Duration driftTolerance = const Duration(seconds: 120),
}) {
  DateTime? _serverSyncUtc = initialServerUtc?.toUtc();
  int? _syncMonotonicMs = initialMonotonicMs;
  bool get isSynchronized => _serverSyncUtc != null && _syncMonotonicMs != null;

  void syncWithServer(DateTime serverUtc, int currentMonotonicMs) {
    _serverSyncUtc = serverUtc.toUtc();
    _syncMonotonicMs = currentMonotonicMs;
  }

  TrustedTimeSnapshot evaluateTime(
    DateTime sysTimeUtc,
    int currentMonotonicMs,
  ) {
    final sysUtc = sysTimeUtc.toUtc();
    final srv = _serverSyncUtc;
    final syncMono = _syncMonotonicMs;

    if (srv == null || syncMono == null || currentMonotonicMs < syncMono) {
      return TrustedTimeSnapshot(
        trustedUtc: sysUtc,
        isClockTampered: false,
        detectedDrift: Duration.zero,
      );
    }

    final elapsedMonoMs = currentMonotonicMs - syncMono;
    final monotonicTime = srv.add(Duration(milliseconds: elapsedMonoMs));
    final drift = sysUtc.difference(monotonicTime);
    final isTampered = drift > driftTolerance;

    final trustedUtc = sysUtc.isBefore(monotonicTime) ? sysUtc : monotonicTime;

    return TrustedTimeSnapshot(
      trustedUtc: trustedUtc,
      isClockTampered: isTampered,
      detectedDrift: drift,
    );
  }

  TrustedTimeSnapshot getTrustedTime(ClockProvider clock) =>
      evaluateTime(clock.nowUtc(), clock.monotonicMilliseconds());
}
