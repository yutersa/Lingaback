import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

abstract interface class SpeechSynthesizer() {
  Future<bool> isAvailable();

  Future<void> speak(String text, {String locale = 'en-US', double rate = 1.0});

  Future<void> stop();

  Future<void> dispose();
}

abstract interface class TtsFallbackAdapter() {
  Future<bool> isAvailable();

  Future<void> speak(
    String text, {
    required String locale,
    required double rate,
  });

  Future<void> stop();
}

final class FlutterTtsAdapter([FlutterTts? providedTts])
    implements TtsFallbackAdapter {
  FlutterTts? _tts = providedTts;

  FlutterTts get _instance => _tts ??= FlutterTts();

  @override
  Future<bool> isAvailable() async {
    try {
      final result = await _instance.isLanguageAvailable('en-US');
      if (result is bool) {
        return result;
      }
      if (result is num) {
        return result > 0;
      }
      return result != null;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on Exception {
      return false;
    }
  }

  @override
  Future<void> speak(
    String text, {
    required String locale,
    required double rate,
  }) async {
    final normalizedRate = (rate * 0.5).clamp(0.1, 1.0);
    final tts = _instance;
    await tts.setLanguage(locale);
    await tts.setSpeechRate(normalizedRate);
    await tts.speak(text);
  }

  @override
  Future<void> stop() async {
    if (_tts == null) {
      return;
    }
    await _instance.stop();
  }
}

final class HybridSpeechSynthesizer({
  MethodChannel channel = const MethodChannel('yazykoved/mlkit_genai_tts'),
  TtsFallbackAdapter? fallbackAdapter,
  FlutterTts? flutterTts,
}) implements SpeechSynthesizer {
  static const MethodChannel defaultChannel = MethodChannel(
    'yazykoved/mlkit_genai_tts',
  );

  final MethodChannel _channel = channel;
  final TtsFallbackAdapter? _providedFallback = fallbackAdapter;
  final FlutterTts? _providedFlutterTts = flutterTts;

  TtsFallbackAdapter? _fallbackInstance;
  final Map<String, bool> _primaryAvailableByLocale = <String, bool>{};
  bool _disposed = false;

  TtsFallbackAdapter get _fallback => _fallbackInstance ??=
      _providedFallback ?? FlutterTtsAdapter(_providedFlutterTts);

  @override
  Future<bool> isAvailable() async {
    if (_disposed) {
      return false;
    }
    if (await _isPrimaryAvailable('en-US')) {
      return true;
    }
    return await _fallback.isAvailable();
  }

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {
    if (_disposed || text.trim().isEmpty) {
      return;
    }
    if (await _isPrimaryAvailable(locale)) {
      try {
        await _channel.invokeMethod<void>('speak', <String, Object?>{
          'text': text,
          'locale': locale,
          'rate': rate,
        });
        return;
      } on MissingPluginException {
        _primaryAvailableByLocale[locale] = false;
      } on PlatformException catch (err) {
        if (err.code != 'UNSUPPORTED_RATE') {
          _primaryAvailableByLocale[locale] = false;
        }
      } on Exception {
        _primaryAvailableByLocale[locale] = false;
      }
    }
    await _speakWithFallback(text, locale: locale, rate: rate);
  }

  @override
  Future<void> stop() async {
    if (_primaryAvailableByLocale.values.any((available) => available)) {
      try {
        await _channel.invokeMethod<void>('stop');
      } on MissingPluginException {
        _primaryAvailableByLocale.clear();
      } on PlatformException {
        _primaryAvailableByLocale.clear();
      } on Exception {
        _primaryAvailableByLocale.clear();
      }
    }
    final fallback = _fallbackInstance;
    if (fallback != null) {
      try {
        await fallback.stop();
      } on MissingPluginException {
        return;
      } on PlatformException {
        return;
      } on Exception {
        return;
      }
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await stop();
  }

  Future<bool> _isPrimaryAvailable(String locale) async {
    if (_primaryAvailableByLocale[locale] case final bool cached) {
      return cached;
    }
    try {
      final result = await _channel.invokeMethod<bool>(
        'checkFeatureStatus',
        <String, Object?>{'locale': locale},
      );
      final available = result ?? false;
      _primaryAvailableByLocale[locale] = available;
      return available;
    } on MissingPluginException {
      _primaryAvailableByLocale[locale] = false;
      return false;
    } on PlatformException {
      _primaryAvailableByLocale[locale] = false;
      return false;
    } on Exception {
      _primaryAvailableByLocale[locale] = false;
      return false;
    }
  }

  Future<void> _speakWithFallback(
    String text, {
    required String locale,
    required double rate,
  }) async {
    try {
      await _fallback.speak(text, locale: locale, rate: rate);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } on Exception {
      return;
    }
  }
}
