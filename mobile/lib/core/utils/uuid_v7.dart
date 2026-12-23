import 'dart:math';

import 'package:uuid/data.dart';
import 'package:uuid/rng.dart';
import 'package:uuid/uuid.dart';

final class UuidV7({
  int Function()? nowMsProvider,
  Random? secureRandom,
  RNG? rng,
}) {
  static final RegExp _uuidV7Pattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-7[0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;
  final Random _secureRandom = secureRandom ?? Random.secure();
  final Uuid _uuid = Uuid(goptions: GlobalOptions(rng ?? const CryptoRNG()));
  final RNG _rng = rng ?? const CryptoRNG();

  int _lastMs = -1;
  int _randA = 0;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  static bool isValid(String value) =>
      value.length == 36 && _uuidV7Pattern.hasMatch(value);

  static int? extractTimestampMs(String value) {
    if (!isValid(value)) {
      return null;
    }
    final hex48 = '${value.substring(0, 8)}${value.substring(9, 13)}';
    return int.tryParse(hex48, radix: 16);
  }

  String generate() {
    final nowMs = _nowMsProvider();
    if (nowMs > _lastMs) {
      _lastMs = nowMs;
      _randA = _secureRandom.nextInt(0x0800);
    } else {
      _randA += 1;
      if (_randA > 0x0FFF) {
        _lastMs += 1;
        _randA = 0;
      }
    }

    final randomBytes = _rng.generate();
    randomBytes[0] = (_randA >> 8) & 0x0F;
    randomBytes[1] = _randA & 0xFF;

    return _uuid.v7(config: V7Options(_lastMs, randomBytes));
  }
}
