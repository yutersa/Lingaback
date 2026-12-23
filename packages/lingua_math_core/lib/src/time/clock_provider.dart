abstract interface class ClockProvider() {
  DateTime nowUtc();
  int monotonicMilliseconds();
}

final class SystemClockProvider() implements ClockProvider {
  this : _stopwatch = Stopwatch()..start();

  final Stopwatch _stopwatch;

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  int monotonicMilliseconds() => _stopwatch.elapsedMilliseconds;
}

final class ControllableVirtualClock({
  required DateTime initialUtc,
  int initialMonotonicMs = 0,
}) implements ClockProvider {
  DateTime _utc = initialUtc.toUtc();
  int _monotonicMs = initialMonotonicMs;

  @override
  DateTime nowUtc() => _utc;

  @override
  int monotonicMilliseconds() => _monotonicMs;

  void advance(Duration duration) {
    _utc = _utc.add(duration);
    _monotonicMs += duration.inMilliseconds;
  }

  void advanceByMilliseconds(int ms) {
    _utc = _utc.add(Duration(milliseconds: ms));
    _monotonicMs += ms;
  }

  void resetTo({DateTime? utc, int? monotonicMs}) {
    if (utc != null) {
      _utc = utc.toUtc();
    }
    if (monotonicMs != null) {
      _monotonicMs = monotonicMs;
    }
  }
}
