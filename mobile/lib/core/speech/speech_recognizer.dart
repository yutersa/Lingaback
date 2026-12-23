import 'dart:async';

import 'package:flutter/services.dart';
import 'package:google_mlkit_genai_speech_recognition/google_mlkit_genai_speech_recognition.dart'
    as mlkit_genai;
import 'package:speech_to_text/speech_to_text.dart';

enum MicPermissionStatus() {
  granted,
  denied,
  permanentlyDenied,
}

final class const SpeechCaptureResult({
  required final String transcript,
  required final bool isSilentOrNoise,
  final double confidence = 0.0,
  final bool isPermissionDenied = false,
  final bool isPermissionPermanentlyDenied = false,
});

abstract interface class SpeechRecognizer() {
  Future<bool> isAvailable();

  Future<SpeechCaptureResult> listen({
    String locale = 'en-US',
    Duration timeout = const Duration(seconds: 8),
  });

  Future<void> stop();

  Future<void> dispose();

  SpeechCaptureResult simulateSilence();
}

abstract interface class GenAiSpeechClient() {
  Future<bool> isAvailable();

  Stream<String> startRecognition();

  Future<void> stopRecognition();

  Future<void> close();
}

abstract interface class FallbackSttClient() {
  Future<bool> initialize({
    required void Function(String errorMsg, bool permanent) onError,
    required void Function(String status) onStatus,
  });

  Future<void> listen({
    required String locale,
    required Duration timeout,
    required void Function(String words, double confidence, bool isFinal)
    onResult,
  });

  Future<void> stop();

  Future<void> cancel();
}

final class MlKitGenAiSpeechClient([
  mlkit_genai.SpeechRecognizer? providedRecognizer,
]) implements GenAiSpeechClient {
  mlkit_genai.SpeechRecognizer? _recognizer = providedRecognizer;

  mlkit_genai.SpeechRecognizer get _instance =>
      _recognizer ??= mlkit_genai.SpeechRecognizer();

  @override
  Future<bool> isAvailable() async {
    final status = await _instance.checkStatus();
    return status.name == 'available';
  }

  @override
  Stream<String> startRecognition() => _instance.startRecognition();

  @override
  Future<void> stopRecognition() => _instance.stopRecognition();

  @override
  Future<void> close() async {
    if (_recognizer == null) {
      return;
    }
    await _instance.close();
  }
}

final class SpeechToTextFallbackClient([SpeechToText? providedSpeech])
    implements FallbackSttClient {
  SpeechToText? _speech = providedSpeech;

  SpeechToText get _instance => _speech ??= SpeechToText();

  @override
  Future<bool> initialize({
    required void Function(String errorMsg, bool permanent) onError,
    required void Function(String status) onStatus,
  }) => _instance.initialize(
    onError: (error) => onError(error.errorMsg, error.permanent),
    onStatus: onStatus,
  );

  @override
  Future<void> listen({
    required String locale,
    required Duration timeout,
    required void Function(String words, double confidence, bool isFinal)
    onResult,
  }) => _instance.listen(
    onResult: (result) => onResult(
      result.recognizedWords,
      result.confidence < 0 ? 0.0 : result.confidence,
      result.finalResult,
    ),
    listenOptions: SpeechListenOptions(localeId: locale, listenFor: timeout),
  );

  @override
  Future<void> stop() async {
    if (_speech == null) {
      return;
    }
    await _instance.stop();
  }

  @override
  Future<void> cancel() async {
    if (_speech == null) {
      return;
    }
    await _instance.cancel();
  }
}

final class HybridSpeechRecognizer({
  GenAiSpeechClient? primaryClient,
  FallbackSttClient? fallbackClient,
  mlkit_genai.SpeechRecognizer? mlkitRecognizer,
  SpeechToText? speechToText,
  MethodChannel permissionChannel = const MethodChannel(
    'yazykoved/permissions',
  ),
}) implements SpeechRecognizer {
  final GenAiSpeechClient? _providedPrimary = primaryClient;
  final FallbackSttClient? _providedFallback = fallbackClient;
  final mlkit_genai.SpeechRecognizer? _providedMlkit = mlkitRecognizer;
  final SpeechToText? _providedSpeechToText = speechToText;
  final MethodChannel _permissionChannel = permissionChannel;

  GenAiSpeechClient? _primaryInstance;
  FallbackSttClient? _fallbackInstance;
  bool? _primaryAvailable;
  bool? _fallbackInitialized;
  bool _disposed = false;
  bool _stopRequested = false;
  bool _isListening = false;
  Timer? _activeTimer;
  void Function()? _completeActive;

  static Future<bool> openPermissionSettings({
    MethodChannel permissionChannel = const MethodChannel(
      'yazykoved/permissions',
    ),
  }) async {
    try {
      final opened = await permissionChannel.invokeMethod<bool>(
        'openAppSettings',
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on Exception {
      return false;
    }
  }

  GenAiSpeechClient get _primary => _primaryInstance ??=
      _providedPrimary ?? MlKitGenAiSpeechClient(_providedMlkit);

  FallbackSttClient get _fallback => _fallbackInstance ??=
      _providedFallback ?? SpeechToTextFallbackClient(_providedSpeechToText);

  @override
  Future<bool> isAvailable() async {
    if (_disposed) {
      return false;
    }
    if (await _isPrimaryAvailable()) {
      return true;
    }
    return await _ensureFallbackInitialized();
  }

  @override
  Future<SpeechCaptureResult> listen({
    String locale = 'en-US',
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (_disposed || _isListening) {
      return simulateSilence();
    }
    final permissionStatus = await _requestRecordAudioPermission();
    if (permissionStatus != MicPermissionStatus.granted) {
      return SpeechCaptureResult(
        transcript: '',
        isSilentOrNoise: false,
        isPermissionDenied: true,
        isPermissionPermanentlyDenied:
            permissionStatus == MicPermissionStatus.permanentlyDenied,
      );
    }
    _isListening = true;
    _stopRequested = false;

    try {
      if (await _isPrimaryAvailable()) {
        final primaryResult = await _listenWithPrimary(timeout);
        if (primaryResult != null) {
          return primaryResult;
        }
        if (_disposed || _stopRequested) {
          return simulateSilence();
        }
      }

      return await _listenWithFallback(locale: locale, timeout: timeout);
    } finally {
      _isListening = false;
    }
  }

  @override
  Future<void> stop() async {
    _stopRequested = true;
    _activeTimer?.cancel();
    _activeTimer = null;
    _completeActive?.call();
    _completeActive = null;

    if (_primaryAvailable == true) {
      try {
        await _primary.stopRecognition();
      } on MissingPluginException {
        _primaryAvailable = false;
      } on PlatformException {
        _primaryAvailable = false;
      } on Exception {
        _primaryAvailable = false;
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
    final primary = _primaryInstance;
    if (primary != null) {
      try {
        await primary.close();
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
  SpeechCaptureResult simulateSilence() =>
      const SpeechCaptureResult(transcript: '', isSilentOrNoise: true);

  Future<MicPermissionStatus> _requestRecordAudioPermission() async {
    try {
      final raw = await _permissionChannel.invokeMethod<String>(
        'requestRecordAudioStatus',
      );
      return switch (raw) {
        'granted' => MicPermissionStatus.granted,
        'permanently_denied' => MicPermissionStatus.permanentlyDenied,
        'denied' => MicPermissionStatus.denied,
        _ => MicPermissionStatus.granted,
      };
    } on MissingPluginException {
      return await _ensureLegacyRecordAudioPermission();
    } on PlatformException {
      return MicPermissionStatus.denied;
    } on Exception {
      return MicPermissionStatus.granted;
    }
  }

  Future<MicPermissionStatus> _ensureLegacyRecordAudioPermission() async {
    try {
      final granted = await _permissionChannel.invokeMethod<bool>(
        'ensureRecordAudio',
      );
      return (granted ?? true)
          ? MicPermissionStatus.granted
          : MicPermissionStatus.denied;
    } on MissingPluginException {
      return MicPermissionStatus.granted;
    } on PlatformException {
      return MicPermissionStatus.denied;
    } on Exception {
      return MicPermissionStatus.granted;
    }
  }

  Future<bool> _isPrimaryAvailable() async {
    if (_primaryAvailable case final bool cached) {
      return cached;
    }
    try {
      final available = await _primary.isAvailable();
      _primaryAvailable = available;
      return available;
    } on MissingPluginException {
      _primaryAvailable = false;
      return false;
    } on PlatformException {
      _primaryAvailable = false;
      return false;
    } on Exception {
      _primaryAvailable = false;
      return false;
    }
  }

  Future<bool> _ensureFallbackInitialized() async {
    if (_fallbackInitialized == true) {
      return true;
    }
    try {
      final initialized = await _fallback.initialize(
        onError: (errorMsg, permanent) {},
        onStatus: (status) {},
      );
      _fallbackInitialized = initialized;
      return initialized;
    } on MissingPluginException {
      _fallbackInitialized = false;
      return false;
    } on PlatformException {
      _fallbackInitialized = false;
      return false;
    } on Exception {
      _fallbackInitialized = false;
      return false;
    }
  }

  Future<SpeechCaptureResult?> _listenWithPrimary(Duration timeout) async {
    final completer = Completer<SpeechCaptureResult?>();
    var latestTranscript = '';
    StreamSubscription<String>? subscription;
    Timer? timer;

    void finish(SpeechCaptureResult? result) {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }

    _completeActive = () {
      if (latestTranscript.isEmpty) {
        finish(null);
      } else {
        finish(
          SpeechCaptureResult(
            transcript: latestTranscript,
            isSilentOrNoise: false,
            confidence: 1.0,
          ),
        );
      }
    };

    try {
      subscription = _primary.startRecognition().listen(
        (chunk) {
          final trimmed = chunk.trim();
          if (trimmed.isEmpty) {
            return;
          }
          if (latestTranscript.isEmpty ||
              trimmed.startsWith(latestTranscript)) {
            latestTranscript = trimmed;
          } else if (trimmed != latestTranscript &&
              !latestTranscript.endsWith(trimmed)) {
            latestTranscript = '$latestTranscript $trimmed';
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          finish(null);
        },
        onDone: () {
          if (latestTranscript.isEmpty) {
            finish(null);
          } else {
            finish(
              SpeechCaptureResult(
                transcript: latestTranscript,
                isSilentOrNoise: false,
                confidence: 1.0,
              ),
            );
          }
        },
        cancelOnError: true,
      );

      timer = Timer(timeout, () {
        if (latestTranscript.isEmpty) {
          finish(null);
        } else {
          finish(
            SpeechCaptureResult(
              transcript: latestTranscript,
              isSilentOrNoise: false,
              confidence: 1.0,
            ),
          );
        }
      });
      _activeTimer = timer;

      return await completer.future;
    } on MissingPluginException {
      finish(null);
      return null;
    } on PlatformException {
      finish(null);
      return null;
    } on Exception {
      finish(null);
      return null;
    } finally {
      timer?.cancel();
      if (identical(_activeTimer, timer)) {
        _activeTimer = null;
      }
      _completeActive = null;
      await subscription?.cancel();
      try {
        await _primary.stopRecognition();
      } on MissingPluginException {
        _primaryAvailable = false;
      } on PlatformException {
        _primaryAvailable = false;
      } on Exception {
        _primaryAvailable = false;
      }
    }
  }

  Future<SpeechCaptureResult> _listenWithFallback({
    required String locale,
    required Duration timeout,
  }) async {
    final completer = Completer<SpeechCaptureResult>();
    var latestWords = '';
    var latestConfidence = 0.0;
    Timer? timer;

    void finish(SpeechCaptureResult result) {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }

    SpeechCaptureResult buildCapture() {
      final trimmed = latestWords.trim();
      if (trimmed.isEmpty) {
        return simulateSilence();
      }
      return SpeechCaptureResult(
        transcript: trimmed,
        isSilentOrNoise: false,
        confidence: latestConfidence,
      );
    }

    _completeActive = () => finish(buildCapture());

    try {
      final initialized = await _fallback.initialize(
        onError: (errorMsg, permanent) {
          if (permanent) {
            finish(buildCapture());
          }
        },
        onStatus: (status) {
          if (status == 'done') {
            finish(buildCapture());
          }
        },
      );
      _fallbackInitialized = initialized;

      if (!initialized || _disposed || _stopRequested) {
        finish(simulateSilence());
        return await completer.future;
      }

      timer = Timer(timeout, () => finish(buildCapture()));
      _activeTimer = timer;

      await _fallback.listen(
        locale: locale,
        timeout: timeout,
        onResult: (words, confidence, isFinal) {
          final trimmed = words.trim();
          if (trimmed.isNotEmpty) {
            latestWords = trimmed;
            latestConfidence = confidence;
          }
          if (isFinal) {
            finish(buildCapture());
          }
        },
      );

      return await completer.future;
    } on MissingPluginException {
      finish(simulateSilence());
      return simulateSilence();
    } on PlatformException {
      finish(simulateSilence());
      return simulateSilence();
    } on Exception {
      finish(simulateSilence());
      return simulateSilence();
    } finally {
      timer?.cancel();
      if (identical(_activeTimer, timer)) {
        _activeTimer = null;
      }
      _completeActive = null;
      try {
        await _fallback.stop();
      } on MissingPluginException {
        _fallbackInitialized = false;
      } on PlatformException {
        _fallbackInitialized = false;
      } on Exception {
        _fallbackInitialized = false;
      }
    }
  }
}
