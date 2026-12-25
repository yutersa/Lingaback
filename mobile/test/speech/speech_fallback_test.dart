import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';

final class _FakeNeuralTtsAdapter() implements NeuralTtsAdapter {
  bool ready = false;
  bool throwOnSpeak = false;
  final List<String> spokenTexts = <String>[];
  int stopCalls = 0;
  int disposeCalls = 0;

  @override
  String get shortLabel => 'Piper VITS';

  @override
  Future<bool> isModelReady() async => ready;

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
      expect(synth.describeEngine(TtsEngineKind.neural), 'Piper VITS');

      await synth.speakWithEngine(
        'System check',
        engine: TtsEngineKind.system,
      );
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
        () => synth.speakWithEngine(
          'Should fail',
          engine: TtsEngineKind.neural,
        ),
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
