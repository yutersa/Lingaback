import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:yazykoved_mobile/core/speech/phonon_tts_adapter.dart';

export 'package:yazykoved_mobile/core/speech/phonon_tts_adapter.dart'
    show NeuralTtsAdapter, TtsEngineException;

enum TtsEngineKind() {
  system,
  neural,
}

abstract interface class SpeechSynthesizer() {
  Future<bool> isAvailable();

  Future<void> speak(String text, {String locale = 'en-US', double rate = 1.0});

  Future<void> stop();

  Future<void> dispose();
}

abstract interface class MultiEngineSpeechSynthesizer()
    implements SpeechSynthesizer {
  Future<void> speakWithEngine(
    String text, {
    required TtsEngineKind engine,
    String locale = 'en-US',
    double rate = 1.0,
    void Function(double progress)? onDownloadProgress,
  });

  String describeEngine(TtsEngineKind engine);

  Future<bool> isNeuralModelReady();

  Future<void> downloadNeuralModel({
    void Function(double progress)? onProgress,
  });

  Future<void> deleteNeuralModel();

  Future<int> getNeuralModelSizeBytes();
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

final class FlutterTtsAdapter({
  FlutterTts? providedTts,
  MethodChannel playbackChannel = const MethodChannel(
    'yazykoved/mlkit_genai_tts',
  ),
  Future<Directory> Function()? tempDirProvider,
  double volumeBoostGain = 1.35,
  bool? useBoostedPlaybackOverride,
}) implements TtsFallbackAdapter {
  static const List<String> _neuralVoiceMarkers = <String>[
    'tpf',
    'tpd',
    'iom',
    'iol',
    'sfg',
    'gba',
    'gbd',
    'neural',
    'wavenet',
    'studio',
  ];

  FlutterTts? _tts = providedTts;
  final MethodChannel _playbackChannel = playbackChannel;
  final Future<Directory> Function()? _tempDirProvider = tempDirProvider;
  final double _volumeBoostGain = volumeBoostGain;
  final bool? _useBoostedPlaybackOverride = useBoostedPlaybackOverride;
  bool _isConfigured = false;
  String? _configuredLocale;
  String _activeEngineLabel = 'Android TTS';
  int _speakGeneration = 0;
  bool _isPlayingBoosted = false;

  String get shortLabel => _activeEngineLabel;

  FlutterTts get _instance => _tts ??= FlutterTts();

  static Map<String, String>? pickBestVoice(
    List<Map<String, String>> voices,
    String preferredLocale,
  ) {
    final normalizedPreferred = preferredLocale.trim().toLowerCase().replaceAll(
      '_',
      '-',
    );
    final langPrefix = normalizedPreferred.split('-').first;
    if (langPrefix.isEmpty) {
      return null;
    }

    Map<String, String>? bestVoice;
    var bestScore = -1000;

    for (final voice in voices) {
      final name = (voice['name'] ?? '').trim();
      final localeRaw = (voice['locale'] ?? '').trim();
      if (name.isEmpty || localeRaw.isEmpty) {
        continue;
      }
      final features = (voice['features'] ?? '').toLowerCase();
      if (features.contains('notinstalled')) {
        continue;
      }
      final locale = localeRaw.toLowerCase().replaceAll('_', '-');
      if (!locale.startsWith(langPrefix)) {
        continue;
      }

      var score = 0;
      if (locale == normalizedPreferred) {
        score += 40;
      } else if (locale == 'en-us' || locale == 'en-gb') {
        score += 25;
      } else if (locale.startsWith('en-')) {
        score += 10;
      }

      final quality = (voice['quality'] ?? '').toLowerCase();
      score += switch (quality) {
        'very high' => 50,
        'high' => 35,
        'normal' => 15,
        'low' => -10,
        'very low' => -25,
        _ => 0,
      };

      if (voice['network_required'] != '1') {
        score += 20;
      }

      final lowerName = name.toLowerCase();
      if (_neuralVoiceMarkers.any(lowerName.contains)) {
        score += 10;
      }

      if (score > bestScore) {
        bestScore = score;
        bestVoice = <String, String>{'name': name, 'locale': localeRaw};
      }
    }

    return bestVoice;
  }

  static Future<void> _ignoreErrors(Future<void> Function() action) async {
    try {
      await action();
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } on Exception {
      return;
    }
  }

  Future<void> _configureIfNeeded(FlutterTts tts, String locale) async {
    if (_isConfigured && _configuredLocale == locale) {
      return;
    }

    await _ignoreErrors(() async {
      await tts.awaitSpeakCompletion(true);
    });
    await _ignoreErrors(() async {
      await tts.awaitSynthCompletion(true);
    });

    await _ignoreErrors(() async {
      final enginesRaw = await tts.getEngines;
      if (enginesRaw is List<Object?>) {
        final hasGoogle = enginesRaw.any(
          (engine) => engine?.toString() == 'com.google.android.tts',
        );
        if (hasGoogle) {
          await tts.setEngine('com.google.android.tts');
          _activeEngineLabel = 'Android TTS · Google';
        }
      }
    });

    var appliedLocale = locale;
    final candidates = <String>[
      locale,
      if (locale != 'en-US') 'en-US',
      if (locale != 'en-GB') 'en-GB',
      if (locale != 'en') 'en',
    ];
    for (final candidate in candidates) {
      try {
        final result = await tts.setLanguage(candidate);
        final ok =
            result == true ||
            (result is num && result > 0) ||
            (result is String && result == '1');
        if (ok) {
          appliedLocale = candidate;
          break;
        }
      } on MissingPluginException {
        break;
      } on PlatformException {
        continue;
      } on Exception {
        continue;
      }
    }

    await _ignoreErrors(() async {
      final rawVoices = await tts.getVoices;
      if (rawVoices is List<Object?>) {
        final parsedVoices = <Map<String, String>>[];
        for (final entry in rawVoices) {
          if (entry is Map<Object?, Object?>) {
            final converted = <String, String>{};
            for (final pair in entry.entries) {
              if (pair.key != null && pair.value != null) {
                converted[pair.key.toString()] = pair.value.toString();
              }
            }
            if (converted.isNotEmpty) {
              parsedVoices.add(converted);
            }
          }
        }
        final best = pickBestVoice(parsedVoices, appliedLocale);
        if (best != null) {
          await tts.setVoice(best);
        }
      }
    });

    await _ignoreErrors(() async {
      await tts.setPitch(1.0);
    });
    await _ignoreErrors(() async {
      await tts.setVolume(1.0);
    });

    _isConfigured = true;
    _configuredLocale = locale;
  }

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

  Future<void> _stopBoostedPlayback() async {
    if (!_isPlayingBoosted) {
      return;
    }
    _isPlayingBoosted = false;
    await _ignoreErrors(() async {
      await _playbackChannel.invokeMethod<void>('stop');
    });
  }

  Future<bool> _speakBoosted(
    FlutterTts tts,
    String text,
    int generation,
  ) async {
    File? wavFile;
    try {
      final dir = await (_tempDirProvider ?? getTemporaryDirectory)();
      final file = File(
        '${dir.path}${Platform.pathSeparator}yazykoved_tts_$generation.wav',
      );
      wavFile = file;
      final Object? synthResult = await tts
          .synthesizeToFile(text, file.path, true)
          .timeout(const Duration(seconds: 6), onTimeout: () => 0);
      if (generation != _speakGeneration) {
        return true;
      }
      final synthOk =
          synthResult == 1 || synthResult == true || synthResult == '1';
      if (!synthOk || !file.existsSync() || await file.length() <= 44) {
        return false;
      }
      _isPlayingBoosted = true;
      final played = await _playbackChannel.invokeMethod<bool>(
        'playWavBoosted',
        <String, Object?>{'path': file.path, 'gain': _volumeBoostGain},
      );
      return played == true || generation != _speakGeneration;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on Exception {
      return false;
    } finally {
      _isPlayingBoosted = false;
      if (wavFile != null && wavFile.existsSync()) {
        try {
          await wavFile.delete();
        } on Exception {
          await Future<void>.value();
        }
      }
    }
  }

  @override
  Future<void> speak(
    String text, {
    required String locale,
    required double rate,
  }) async {
    final tts = _instance;
    final generation = ++_speakGeneration;
    await _stopBoostedPlayback();
    await _configureIfNeeded(tts, locale);
    final normalizedRate = (rate * 0.45).clamp(0.15, 0.9);
    await tts.stop();
    await tts.setSpeechRate(normalizedRate);
    if (generation != _speakGeneration) {
      return;
    }
    final useBoosted = _useBoostedPlaybackOverride ?? Platform.isAndroid;
    if (useBoosted) {
      final boostedHandled = await _speakBoosted(tts, text, generation);
      if (boostedHandled || generation != _speakGeneration) {
        return;
      }
    }
    await tts.speak(text);
  }

  @override
  Future<void> stop() async {
    _speakGeneration += 1;
    await _stopBoostedPlayback();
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
  NeuralTtsAdapter? neuralAdapter,
  Future<bool> Function()? canPrefetchNeural,
}) implements MultiEngineSpeechSynthesizer {
  static const MethodChannel defaultChannel = MethodChannel(
    'yazykoved/mlkit_genai_tts',
  );

  static Future<bool> _defaultCanPrefetchNeural() async => true;

  final MethodChannel _channel = channel;
  final TtsFallbackAdapter? _providedFallback = fallbackAdapter;
  final FlutterTts? _providedFlutterTts = flutterTts;
  final NeuralTtsAdapter? _providedNeural = neuralAdapter;
  final Future<bool> Function() _canPrefetchNeural =
      canPrefetchNeural ?? _defaultCanPrefetchNeural;

  TtsFallbackAdapter? _fallbackInstance;
  NeuralTtsAdapter? _neuralInstance;
  final Map<String, bool> _primaryAvailableByLocale = <String, bool>{};
  bool _disposed = false;

  TtsFallbackAdapter get _fallback => _fallbackInstance ??=
      _providedFallback ?? FlutterTtsAdapter(providedTts: _providedFlutterTts);

  NeuralTtsAdapter get _neural => _neuralInstance ??=
      _providedNeural ?? PhononTtsAdapter(channel: _channel);

  @override
  String describeEngine(TtsEngineKind engine) => switch (engine) {
    TtsEngineKind.system => switch (_fallbackInstance ?? _providedFallback) {
      final FlutterTtsAdapter adapter => adapter.shortLabel,
      _ => 'Android TTS',
    },
    TtsEngineKind.neural => _neural.shortLabel,
  };

  @override
  Future<bool> isNeuralModelReady() => _neural.isModelReady();

  @override
  Future<void> downloadNeuralModel({
    void Function(double progress)? onProgress,
  }) => _neural.downloadModel(onProgress: onProgress);

  @override
  Future<void> deleteNeuralModel() => _neural.deleteModel();

  @override
  Future<int> getNeuralModelSizeBytes() => _neural.getModelSizeBytes();

  Future<void> _maybePrefetchNeural() async {
    if (_disposed) {
      return;
    }
    var allowed = false;
    try {
      allowed = await _canPrefetchNeural();
    } on Object {
      allowed = false;
    }
    if (!allowed || _disposed) {
      return;
    }
    await _neural.prefetchModel();
  }

  @override
  Future<bool> isAvailable() async {
    if (_disposed) {
      return false;
    }
    if (await _neural.isModelReady()) {
      return true;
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
    if (await _neural.isModelReady()) {
      try {
        await _neural.speak(text, rate: rate);
        return;
      } on TtsEngineException {
        await Future<void>.value();
      } on Exception {
        await Future<void>.value();
      }
      if (!_disposed) {
        await _speakWithFallback(text, locale: locale, rate: rate);
      }
      return;
    }
    unawaited(_maybePrefetchNeural());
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
  Future<void> speakWithEngine(
    String text, {
    required TtsEngineKind engine,
    String locale = 'en-US',
    double rate = 1.0,
    void Function(double progress)? onDownloadProgress,
  }) async {
    if (_disposed || text.trim().isEmpty) {
      return;
    }
    await stop();
    switch (engine) {
      case TtsEngineKind.system:
        await _speakWithFallback(text, locale: locale, rate: rate);
      case TtsEngineKind.neural:
        await _neural.speak(
          text,
          rate: rate,
          onDownloadProgress: onDownloadProgress,
        );
    }
  }

  @override
  Future<void> stop() async {
    final neural = _neuralInstance;
    if (neural != null) {
      await neural.stop();
    } else if (_primaryAvailableByLocale.values.any((available) => available)) {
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
    final neural = _neuralInstance;
    if (neural != null) {
      await neural.dispose();
    }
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
