import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/security/voice_preference_store.dart';
import 'package:yazykoved_mobile/core/speech/phonon_tts_adapter.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';

final class _FakeNeuralTtsAdapter() implements NeuralTtsAdapter {
  bool ready = false;
  bool throwOnSpeak = false;
  bool prefetchResult = true;
  int sizeBytes = 0;
  final List<String> spokenTexts = <String>[];
  int prefetchCalls = 0;
  int downloadCalls = 0;
  int deleteCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;

  @override
  String get shortLabel => 'Phonon 31M';

  @override
  Future<bool> isModelReady() async => ready;

  @override
  Future<bool> prefetchModel({
    void Function(double progress)? onDownloadProgress,
  }) async {
    prefetchCalls += 1;
    onDownloadProgress?.call(1.0);
    return prefetchResult;
  }

  @override
  Future<void> downloadModel({
    void Function(double progress)? onProgress,
  }) async {
    downloadCalls += 1;
    onProgress?.call(0.5);
    ready = true;
    sizeBytes = 64 * 1024 * 1024;
    onProgress?.call(1.0);
  }

  @override
  Future<void> deleteModel() async {
    deleteCalls += 1;
    ready = false;
    sizeBytes = 0;
  }

  @override
  Future<int> getModelSizeBytes() async => ready ? sizeBytes : 0;

  @override
  Future<void> speak(
    String text, {
    required double rate,
    void Function(double progress)? onDownloadProgress,
  }) async {
    if (throwOnSpeak) {
      throw const TtsEngineException('offline');
    }
    onDownloadProgress?.call(0.5);
    onDownloadProgress?.call(1.0);
    spokenTexts.add('$rate:$text');
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
  }

  @override
  Future<void> dispose() async {
    disposeCalls += 1;
  }
}

final class _FakeTtsFallback() implements TtsFallbackAdapter {
  bool available = true;
  final List<String> spokenTexts = <String>[];
  int stopCalls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> speak(
    String text, {
    required String locale,
    required double rate,
  }) async {
    spokenTexts.add('$locale:$rate:$text');
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
  }
}

final class _FakeGenAiSpeechClient({
  final bool available = false,
  final bool throwOnCheck = false,
  final bool throwOnStart = false,
  final List<String> chunks = const <String>[],
}) implements GenAiSpeechClient {
  int stopCalls = 0;
  int closeCalls = 0;

  @override
  Future<bool> isAvailable() async {
    if (throwOnCheck) {
      throw PlatformException(code: 'genai_unavailable', message: 'No AICore');
    }
    return available;
  }

  @override
  Stream<String> startRecognition() {
    if (throwOnStart) {
      throw MissingPluginException('genai missing');
    }
    return Stream<String>.fromIterable(chunks);
  }

  @override
  Future<void> stopRecognition() async {
    stopCalls += 1;
  }

  @override
  Future<void> close() async {
    closeCalls += 1;
  }
}

final class _FakeFallbackSttClient({
  final bool initialized = true,
  final String words = 'hello world',
}) implements FallbackSttClient {
  int listenCalls = 0;
  int stopCalls = 0;

  @override
  Future<bool> initialize({
    required void Function(String errorMsg, bool permanent) onError,
    required void Function(String status) onStatus,
  }) async => initialized;

  @override
  Future<void> listen({
    required String locale,
    required Duration timeout,
    required void Function(String words, double confidence, bool isFinal)
    onResult,
  }) async {
    listenCalls += 1;
    onResult(words, 0.92, true);
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
  }

  @override
  Future<void> cancel() async {}
}

final class _FakeHttpClientAdapter(final Map<String, List<int>> _responses)
    implements HttpClientAdapter {
  int requestCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount += 1;
    final body = _responses[options.uri.toString()];
    if (body == null) {
      return ResponseBody.fromString('not found', 404);
    }
    return ResponseBody.fromBytes(
      Uint8List.fromList(body),
      200,
      headers: <String, List<String>>{
        Headers.contentLengthHeader: <String>['${body.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = HybridSpeechSynthesizer.defaultChannel;

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('HybridSpeechSynthesizer', () {
    test('uses primary MethodChannel when available', () async {
      final methodCalls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            methodCalls.add(call.method);
            if (call.method == 'checkFeatureStatus') {
              return true;
            }
            return null;
          });
      final fallback = _FakeTtsFallback();
      final synth = HybridSpeechSynthesizer(fallbackAdapter: fallback);
      addTearDown(synth.dispose);

      expect(await synth.isAvailable(), isTrue);
      await synth.speak('Hello', rate: 0.9);
      await synth.stop();

      expect(methodCalls, ['checkFeatureStatus', 'speak', 'stop']);
      expect(fallback.spokenTexts, isEmpty);
    });

    test(
      'falls back to TtsFallbackAdapter when primary returns false',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'checkFeatureStatus') {
                return false;
              }
              return null;
            });
        final fallback = _FakeTtsFallback();
        final synth = HybridSpeechSynthesizer(fallbackAdapter: fallback);
        addTearDown(synth.dispose);

        expect(await synth.isAvailable(), isTrue);
        await synth.speak('Good morning', locale: 'en-GB');
        await synth.stop();

        expect(fallback.spokenTexts, ['en-GB:1.0:Good morning']);
        expect(fallback.stopCalls, 1);
      },
    );

    test('falls back to TtsFallbackAdapter when primary throws MissingPluginException or PlatformException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) =>
                Future<Object?>.error(PlatformException(code: 'unavailable')),
          );
      final fallback = _FakeTtsFallback();
      final synth = HybridSpeechSynthesizer(fallbackAdapter: fallback);
      addTearDown(synth.dispose);

      expect(await synth.isAvailable(), isTrue);
      await synth.speak('Resilience');
      expect(fallback.spokenTexts, ['en-US:1.0:Resilience']);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      final missingFallback = _FakeTtsFallback();
      final synthMissing = HybridSpeechSynthesizer(
        fallbackAdapter: missingFallback,
      );
      addTearDown(synthMissing.dispose);

      await synthMissing.speak('Fallback');
      expect(missingFallback.spokenTexts, ['en-US:1.0:Fallback']);
    });

    test('speakWithEngine routes explicitly to system or neural without silent fallback on neural failure', () async {
      final fallback = _FakeTtsFallback();
      final neural = _FakeNeuralTtsAdapter();
      final synth = HybridSpeechSynthesizer(
        fallbackAdapter: fallback,
        neuralAdapter: neural,
      );
      addTearDown(synth.dispose);

      expect(synth.describeEngine(TtsEngineKind.system), 'Android TTS');
      expect(synth.describeEngine(TtsEngineKind.neural), 'Phonon 31M');

      await synth.speakWithEngine('System check', engine: TtsEngineKind.system);
      expect(fallback.spokenTexts, ['en-US:1.0:System check']);
      expect(neural.spokenTexts, isEmpty);

      await synth.speakWithEngine(
        'Neural check',
        engine: TtsEngineKind.neural,
        rate: 0.6,
      );
      expect(neural.spokenTexts, ['0.6:Neural check']);
      expect(fallback.spokenTexts, ['en-US:1.0:System check']);

      neural.throwOnSpeak = true;
      await expectLater(
        () =>
            synth.speakWithEngine('Should fail', engine: TtsEngineKind.neural),
        throwsA(isA<TtsEngineException>()),
      );
      expect(fallback.spokenTexts, ['en-US:1.0:System check']);
    });

    test('FlutterTtsAdapter.pickBestVoice skips notInstalled and prefers high quality installed English voice', () {
      final chosen = FlutterTtsAdapter.pickBestVoice(<Map<String, String>>[
        <String, String>{
          'name': 'ru-ru-x-ruf-local',
          'locale': 'ru-RU',
          'quality': 'very high',
          'network_required': '0',
          'features': '',
        },
        <String, String>{
          'name': 'en-us-x-missing-local',
          'locale': 'en-US',
          'quality': 'very high',
          'network_required': '0',
          'features': 'notInstalled',
        },
        <String, String>{
          'name': 'en-us-x-low-local',
          'locale': 'en-US',
          'quality': 'low',
          'network_required': '0',
          'features': '',
        },
        <String, String>{
          'name': 'en-us-x-tpf-local',
          'locale': 'en-US',
          'quality': 'high',
          'network_required': '0',
          'features': '',
        },
      ], 'en-US');

      expect(chosen, <String, String>{
        'name': 'en-us-x-tpf-local',
        'locale': 'en-US',
      });
    });

    test('PhononTtsAdapter downloads all four files once, checkpoints completed files, and invokes speakPhonon', () async {
      final tempDir = await Directory.systemTemp.createTemp('phonon_test_');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      const baseUrl = 'https://example.test/phonon-31m';
      final fakeAdapter = _FakeHttpClientAdapter(<String, List<int>>{
        '$baseUrl/config.json': utf8.encode('{}'),
        '$baseUrl/tokenizer.json': utf8.encode('{}'),
        '$baseUrl/default-voice.safetensors': <int>[1, 2, 3, 4],
        '$baseUrl/model.q8.gguf': <int>[5, 6, 7, 8, 9],
      });
      final dio = Dio()..httpClientAdapter = fakeAdapter;

      final invokedMethods = <String>[];
      Map<Object?, Object?>? speakArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            invokedMethods.add(call.method);
            if (call.method == 'speakPhonon') {
              speakArgs = call.arguments as Map<Object?, Object?>?;
              return true;
            }
            return null;
          });

      final adapter = PhononTtsAdapter(
        dio: dio,
        supportDirProvider: () async => tempDir,
        modelBaseUrl: baseUrl,
      );
      addTearDown(adapter.dispose);

      final unsendablePort = ReceivePort();
      addTearDown(unsendablePort.close);
      final progressEvents = <double>[];

      await adapter.speak(
        'Hello from Phonon',
        rate: 0.6,
        onDownloadProgress: (progress) {
          unsendablePort.sendPort;
          progressEvents.add(progress);
        },
      );

      expect(adapter.shortLabel, 'Phonon 31M');
      expect(await adapter.isModelReady(), isTrue);
      expect(fakeAdapter.requestCount, 4);
      expect(progressEvents, isNotEmpty);
      expect(progressEvents.last, 1.0);
      expect(invokedMethods, <String>['speakPhonon']);
      expect(speakArgs?['text'], 'Hello from Phonon');
      expect(speakArgs?['lang'], 'en');
      expect(speakArgs?['rate'], 0.6);
      expect(speakArgs?['gain'], 1.15);

      await adapter.prepareModelForTest();
      expect(fakeAdapter.requestCount, 4);

      final allFiles = tempDir
          .listSync(recursive: true)
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .toList();
      expect(allFiles, contains('config.json'));
      expect(allFiles, contains('tokenizer.json'));
      expect(allFiles, contains('default-voice.safetensors'));
      expect(allFiles, contains('model.q8.gguf'));
      expect(allFiles, contains('.ready_phonon_v2'));
    });

    test('PhononTtsAdapter verifies SHA-256 digests and rejects tampered files or stale pre-existing files', () async {
      final tempDir = await Directory.systemTemp.createTemp('phonon_sha_test_');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      const baseUrl = 'https://example.test/phonon-sha';
      final validConfig = utf8.encode('{"ok":true}');
      final validTokenizer = utf8.encode('{"tok":1}');
      final validVoice = <int>[1, 2, 3, 4];
      final validWeights = <int>[5, 6, 7, 8, 9];
      String digestOf(List<int> bytes) => sha256.convert(bytes).toString();

      final expectedHashes = <String, String>{
        'config.json': digestOf(validConfig),
        'tokenizer.json': digestOf(validTokenizer),
        'default-voice.safetensors': digestOf(validVoice),
        'model.q8.gguf': digestOf(validWeights),
      };

      final tamperedAdapter = _FakeHttpClientAdapter(<String, List<int>>{
        '$baseUrl/config.json': validConfig,
        '$baseUrl/tokenizer.json': validTokenizer,
        '$baseUrl/default-voice.safetensors': validVoice,
        '$baseUrl/model.q8.gguf': <int>[9, 9, 9, 9],
      });
      final badDio = Dio()..httpClientAdapter = tamperedAdapter;
      final badPhonon = PhononTtsAdapter(
        dio: badDio,
        supportDirProvider: () async => tempDir,
        modelBaseUrl: baseUrl,
        expectedSha256ByFile: expectedHashes,
      );
      addTearDown(badPhonon.dispose);

      expect(await badPhonon.prefetchModel(), isFalse);
      await expectLater(
        badPhonon.prepareModelForTest,
        throwsA(isA<TtsEngineException>()),
      );
      expect(await badPhonon.isModelReady(), isFalse);

      final modelDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}tts_models${Platform.pathSeparator}phonon_en',
      );
      await modelDir.create(recursive: true);
      await File('${modelDir.path}${Platform.pathSeparator}config.json')
          .writeAsBytes(utf8.encode('corrupted'));
      await File('${modelDir.path}${Platform.pathSeparator}.ready_phonon_v1')
          .writeAsString('v1');

      final goodAdapter = _FakeHttpClientAdapter(<String, List<int>>{
        '$baseUrl/config.json': validConfig,
        '$baseUrl/tokenizer.json': validTokenizer,
        '$baseUrl/default-voice.safetensors': validVoice,
        '$baseUrl/model.q8.gguf': validWeights,
      });
      final goodDio = Dio()..httpClientAdapter = goodAdapter;
      final goodPhonon = PhononTtsAdapter(
        dio: goodDio,
        supportDirProvider: () async => tempDir,
        modelBaseUrl: baseUrl,
        expectedSha256ByFile: expectedHashes,
      );
      addTearDown(goodPhonon.dispose);

      expect(await goodPhonon.prefetchModel(), isTrue);
      expect(await goodPhonon.isModelReady(), isTrue);
      expect(goodAdapter.requestCount, 2);
      expect(
        File('${modelDir.path}${Platform.pathSeparator}.ready_phonon_v2')
            .existsSync(),
        isTrue,
      );
    });

    test('HybridSpeechSynthesizer falls back immediately to System TTS and prefetches Phonon when not ready', () async {
      final fallback = _FakeTtsFallback();
      final neural = _FakeNeuralTtsAdapter();
      final synth = HybridSpeechSynthesizer(
        fallbackAdapter: fallback,
        neuralAdapter: neural,
      );
      addTearDown(synth.dispose);

      await synth.speak('Immediate playback', rate: 0.9);
      expect(fallback.spokenTexts, ['en-US:0.9:Immediate playback']);
      expect(neural.spokenTexts, isEmpty);
      expect(neural.prefetchCalls, 1);

      neural
        ..ready = true
        ..throwOnSpeak = true;
      await synth.speak('Recovered playback', locale: 'en-GB');
      expect(fallback.spokenTexts, [
        'en-US:0.9:Immediate playback',
        'en-GB:1.0:Recovered playback',
      ]);
      expect(neural.prefetchCalls, 1);
    });

    test('HybridSpeechSynthesizer gates background neural prefetch via canPrefetchNeural and delegates voice manager calls', () async {
      final fallback = _FakeTtsFallback();
      final neural = _FakeNeuralTtsAdapter();
      final gatedSynth = HybridSpeechSynthesizer(
        fallbackAdapter: fallback,
        neuralAdapter: neural,
        canPrefetchNeural: () async => false,
      );
      addTearDown(gatedSynth.dispose);

      await gatedSynth.speak('Cellular playback');
      await Future<void>.delayed(Duration.zero);
      expect(fallback.spokenTexts, ['en-US:1.0:Cellular playback']);
      expect(neural.prefetchCalls, 0);

      final throwingGateSynth = HybridSpeechSynthesizer(
        fallbackAdapter: fallback,
        neuralAdapter: neural,
        canPrefetchNeural: () async => throw StateError('connectivity error'),
      );
      addTearDown(throwingGateSynth.dispose);

      await throwingGateSynth.speak('Safe playback');
      await Future<void>.delayed(Duration.zero);
      expect(neural.prefetchCalls, 0);

      expect(await gatedSynth.getNeuralModelSizeBytes(), 0);
      final progress = <double>[];
      await gatedSynth.downloadNeuralModel(onProgress: progress.add);
      expect(neural.downloadCalls, 1);
      expect(progress, <double>[0.5, 1.0]);
      expect(await gatedSynth.isNeuralModelReady(), isTrue);
      expect(await gatedSynth.getNeuralModelSizeBytes(), 64 * 1024 * 1024);

      await gatedSynth.deleteNeuralModel();
      expect(neural.deleteCalls, 1);
      expect(await gatedSynth.isNeuralModelReady(), isFalse);
      expect(await gatedSynth.getNeuralModelSizeBytes(), 0);
    });

    test('PhononTtsAdapter downloadModel, getModelSizeBytes, and deleteModel manage cache lifecycle cleanly', () async {
      final tempDir = await Directory.systemTemp.createTemp('phonon_mgr_');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      const baseUrl = 'https://example.test/phonon-mgr';
      final configBytes = utf8.encode('{"v":1}');
      final tokenizerBytes = utf8.encode('{"t":2}');
      final voiceBytes = <int>[10, 20, 30, 40];
      final weightsBytes = <int>[1, 2, 3, 4, 5, 6, 7, 8];
      final expectedBytes =
          configBytes.length +
          tokenizerBytes.length +
          voiceBytes.length +
          weightsBytes.length;
      final fakeAdapter = _FakeHttpClientAdapter(<String, List<int>>{
        '$baseUrl/config.json': configBytes,
        '$baseUrl/tokenizer.json': tokenizerBytes,
        '$baseUrl/default-voice.safetensors': voiceBytes,
        '$baseUrl/model.q8.gguf': weightsBytes,
      });
      final dio = Dio()..httpClientAdapter = fakeAdapter;

      final invokedMethods = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            invokedMethods.add(call.method);
            return null;
          });

      final adapter = PhononTtsAdapter(
        dio: dio,
        supportDirProvider: () async => tempDir,
        modelBaseUrl: baseUrl,
      );
      addTearDown(adapter.dispose);

      expect(await adapter.isModelReady(), isFalse);
      expect(await adapter.getModelSizeBytes(), 0);

      final progressEvents = <double>[];
      await adapter.downloadModel(onProgress: progressEvents.add);
      expect(await adapter.isModelReady(), isTrue);
      expect(await adapter.getModelSizeBytes(), expectedBytes);
      expect(progressEvents, isNotEmpty);
      expect(progressEvents.last, 1.0);

      await adapter.deleteModel();
      expect(invokedMethods, containsAll(<String>['stop', 'disposePhonon']));
      expect(await adapter.isModelReady(), isFalse);
      expect(await adapter.getModelSizeBytes(), 0);

      await adapter.downloadModel();
      expect(await adapter.isModelReady(), isTrue);
      expect(await adapter.getModelSizeBytes(), expectedBytes);
      expect(fakeAdapter.requestCount, 8);
    });

    test(
      'InMemoryVoicePreferenceStore defaults and persists toggles',
      () async {
        final store = InMemoryVoicePreferenceStore();
        expect(await store.readWifiOnly(), isTrue);
        expect(await store.readNotificationsEnabled(), isTrue);

        await store.writeWifiOnly(false);
        await store.writeNotificationsEnabled(false);
        expect(await store.readWifiOnly(), isFalse);
        expect(await store.readNotificationsEnabled(), isFalse);
      },
    );

    test('FlutterTtsAdapter synthesizes boosted wav and falls back to speak when channel returns false', () async {
      const ttsChannel = MethodChannel('flutter_tts');
      final tempDir = await Directory.systemTemp.createTemp('tts_boost_test_');
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(ttsChannel, null);
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final ttsMethods = <String>[];
      final createdPaths = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ttsChannel, (call) async {
            ttsMethods.add(call.method);
            switch (call.method) {
              case 'getEngines':
                return <String>['com.google.android.tts'];
              case 'getVoices':
                return <Map<String, String>>[];
              case 'setLanguage':
                return 1;
              case 'synthesizeToFile':
                final args = call.arguments as Map<Object?, Object?>?;
                final fileName = args?['fileName'] as String?;
                if (fileName != null) {
                  createdPaths.add(fileName);
                  await File(fileName).writeAsBytes(List<int>.filled(64, 1));
                }
                return 1;
              default:
                return 1;
            }
          });

      var playWavResult = true;
      double? capturedGain;
      var playWavCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'playWavBoosted') {
              playWavCalls += 1;
              final args = call.arguments as Map<Object?, Object?>?;
              capturedGain = args?['gain'] as double?;
              return playWavResult;
            }
            return null;
          });

      final adapter = FlutterTtsAdapter(
        tempDirProvider: () async => tempDir,
        useBoostedPlaybackOverride: true,
      );

      await adapter.speak('Hello', locale: 'en-US', rate: 1.0);
      expect(playWavCalls, 1);
      expect(capturedGain, 1.35);
      expect(ttsMethods, contains('synthesizeToFile'));
      expect(ttsMethods, isNot(contains('speak')));
      expect(File(createdPaths.last).existsSync(), isFalse);

      playWavResult = false;
      await adapter.speak('Fallback', locale: 'en-US', rate: 1.0);
      expect(playWavCalls, 2);
      expect(ttsMethods, contains('speak'));
      expect(File(createdPaths.last).existsSync(), isFalse);
    });
  });

  group('HybridSpeechRecognizer', () {
    test('uses primary GenAiSpeechClient when available', () async {
      final primary = _FakeGenAiSpeechClient(
        available: true,
        chunks: const <String>['good ', 'good evening'],
      );
      final fallback = _FakeFallbackSttClient();
      final recognizer = HybridSpeechRecognizer(
        primaryClient: primary,
        fallbackClient: fallback,
      );
      addTearDown(recognizer.dispose);

      expect(await recognizer.isAvailable(), isTrue);
      final result = await recognizer.listen();

      expect(result.transcript, 'good evening');
      expect(result.isSilentOrNoise, isFalse);
      expect(fallback.listenCalls, 0);
    });

    test('falls back to FallbackSttClient when primary checkStatus is unavailable or throws', () async {
      final primaryUnavailable = _FakeGenAiSpeechClient();
      final fallback1 = _FakeFallbackSttClient(words: 'fallback speech');
      final rec1 = HybridSpeechRecognizer(
        primaryClient: primaryUnavailable,
        fallbackClient: fallback1,
      );
      addTearDown(rec1.dispose);

      expect(await rec1.isAvailable(), isTrue);
      final res1 = await rec1.listen();
      expect(res1.transcript, 'fallback speech');
      expect(res1.isSilentOrNoise, isFalse);
      expect(fallback1.listenCalls, 1);

      final primaryThrowing = _FakeGenAiSpeechClient(throwOnCheck: true);
      final fallback2 = _FakeFallbackSttClient(words: 'recovered speech');
      final rec2 = HybridSpeechRecognizer(
        primaryClient: primaryThrowing,
        fallbackClient: fallback2,
      );
      addTearDown(rec2.dispose);

      expect(await rec2.isAvailable(), isTrue);
      final res2 = await rec2.listen();
      expect(res2.transcript, 'recovered speech');
      expect(res2.isSilentOrNoise, isFalse);
      expect(fallback2.listenCalls, 1);
    });

    test('falls back when primary stream throws and simulateSilence returns silent capture', () async {
      final primaryThrowsStream = _FakeGenAiSpeechClient(
        available: true,
        throwOnStart: true,
      );
      final fallback = _FakeFallbackSttClient(words: '');
      final recognizer = HybridSpeechRecognizer(
        primaryClient: primaryThrowsStream,
        fallbackClient: fallback,
      );
      addTearDown(recognizer.dispose);

      final res = await recognizer.listen();
      expect(res.isSilentOrNoise, isTrue);
      expect(res.transcript, isEmpty);

      final unavailableFallback = _FakeFallbackSttClient(initialized: false);
      final recUnavailable = HybridSpeechRecognizer(
        primaryClient: _FakeGenAiSpeechClient(),
        fallbackClient: unavailableFallback,
      );
      addTearDown(recUnavailable.dispose);
      expect(await recUnavailable.isAvailable(), isFalse);

      final simulated = recognizer.simulateSilence();
      expect(simulated.isSilentOrNoise, isTrue);
      expect(simulated.transcript, isEmpty);
    });
  });
}
