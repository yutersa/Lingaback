import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

final class const TtsEngineException(final String message) implements Exception {
  @override
  String toString() => 'TtsEngineException($message)';
}

abstract interface class NeuralTtsAdapter() {
  String get shortLabel;

  Future<bool> isModelReady();

  Future<void> speak(
    String text, {
    required double rate,
    void Function(double progress)? onDownloadProgress,
  });

  Future<void> stop();

  Future<void> dispose();
}

final class const _PhononDownloadSpec({
  required final String fileName,
  required final double startProgress,
  required final double endProgress,
});

final class PhononTtsAdapter({
  MethodChannel channel = const MethodChannel('yazykoved/mlkit_genai_tts'),
  Dio? dio,
  Future<Directory> Function()? supportDirProvider,
  String modelBaseUrl = defaultModelBaseUrl,
  String modelLabel = defaultModelLabel,
  String weightsFileName = defaultWeightsFileName,
  double volumeBoostGain = 1.15,
}) implements NeuralTtsAdapter {
  static const String defaultModelBaseUrl = String.fromEnvironment(
    'PHONON_MODEL_BASE_URL',
    defaultValue: 'https://huggingface.co/gradium/phonon-31m-en/resolve/main',
  );
  static const String defaultModelLabel = String.fromEnvironment(
    'PHONON_MODEL_LABEL',
    defaultValue: 'Phonon 31M',
  );
  static const String defaultWeightsFileName = String.fromEnvironment(
    'PHONON_WEIGHTS_FILE',
    defaultValue: 'model.q8.gguf',
  );
  static const String _modelSubdir = 'tts_models/phonon_en';
  static const String _readyMarkerName = '.ready_phonon_v1';

  final MethodChannel _channel = channel;
  final Dio _dio = dio ?? Dio();
  final Future<Directory> Function() _supportDirProvider =
      supportDirProvider ?? getApplicationSupportDirectory;
  final String _modelBaseUrl = modelBaseUrl.endsWith('/')
      ? modelBaseUrl.substring(0, modelBaseUrl.length - 1)
      : modelBaseUrl;
  final String _modelLabel = modelLabel;
  final String _weightsFileName = weightsFileName;
  final double _volumeBoostGain = volumeBoostGain;

  Future<Directory>? _downloadInFlight;
  final Set<void Function(double)> _progressListeners =
      <void Function(double)>{};
  double _lastDownloadProgress = 0.0;
  bool _disposed = false;

  List<_PhononDownloadSpec> get _requiredFiles => <_PhononDownloadSpec>[
    const _PhononDownloadSpec(
      fileName: 'config.json',
      startProgress: 0.00,
      endProgress: 0.01,
    ),
    const _PhononDownloadSpec(
      fileName: 'tokenizer.json',
      startProgress: 0.01,
      endProgress: 0.03,
    ),
    const _PhononDownloadSpec(
      fileName: 'default-voice.safetensors',
      startProgress: 0.03,
      endProgress: 0.05,
    ),
    _PhononDownloadSpec(
      fileName: _weightsFileName,
      startProgress: 0.05,
      endProgress: 0.99,
    ),
  ];

  void _notifyProgress(double progress) {
    final clamped = progress.clamp(0.0, 1.0);
    _lastDownloadProgress = clamped;
    for (final listener in List<void Function(double)>.of(_progressListeners)) {
      listener(clamped);
    }
  }

  @override
  String get shortLabel => _modelLabel;

  Future<Directory> _resolveModelDir() async {
    final baseDir = await _supportDirProvider();
    return Directory('${baseDir.path}${Platform.pathSeparator}$_modelSubdir');
  }

  Future<bool> _hasAllFiles(Directory modelDir) async {
    if (!modelDir.existsSync()) {
      return false;
    }
    final sep = Platform.pathSeparator;
    for (final spec in _requiredFiles) {
      final file = File('${modelDir.path}$sep${spec.fileName}');
      if (!file.existsSync() || await file.length() == 0) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<bool> isModelReady() async {
    if (_disposed) {
      return false;
    }
    try {
      final modelDir = await _resolveModelDir();
      final marker = File(
        '${modelDir.path}${Platform.pathSeparator}$_readyMarkerName',
      );
      if (!marker.existsSync()) {
        return false;
      }
      return await _hasAllFiles(modelDir);
    } on Exception {
      return false;
    }
  }

  @visibleForTesting
  Future<void> prepareModelForTest({
    void Function(double progress)? onDownloadProgress,
  }) async {
    await _ensureModelReady(onDownloadProgress: onDownloadProgress);
  }

  Future<Directory> _ensureModelReady({
    void Function(double progress)? onDownloadProgress,
  }) async {
    final modelDir = await _resolveModelDir();
    final marker = File(
      '${modelDir.path}${Platform.pathSeparator}$_readyMarkerName',
    );
    if (marker.existsSync() && await _hasAllFiles(modelDir)) {
      return modelDir;
    }
    if (onDownloadProgress != null) {
      _progressListeners.add(onDownloadProgress);
    }
    try {
      final inFlight = _downloadInFlight;
      if (inFlight != null) {
        onDownloadProgress?.call(_lastDownloadProgress);
        return await inFlight;
      }
      final future = _downloadModelFiles(modelDir, marker);
      _downloadInFlight = future;
      try {
        return await future;
      } finally {
        if (identical(_downloadInFlight, future)) {
          _downloadInFlight = null;
        }
      }
    } finally {
      if (onDownloadProgress != null) {
        _progressListeners.remove(onDownloadProgress);
      }
    }
  }

  Future<Directory> _downloadModelFiles(Directory modelDir, File marker) async {
    final sep = Platform.pathSeparator;
    final partFiles = <File>[];
    try {
      await modelDir.create(recursive: true);
      _notifyProgress(0.0);
      for (final spec in _requiredFiles) {
        final finalFile = File('${modelDir.path}$sep${spec.fileName}');
        if (finalFile.existsSync() && await finalFile.length() > 0) {
          _notifyProgress(spec.endProgress);
          continue;
        }
        final partFile = File('${modelDir.path}$sep.${spec.fileName}.part');
        partFiles.add(partFile);
        final url = '$_modelBaseUrl/${spec.fileName}';
        await _dio.download(
          url,
          partFile.path,
          onReceiveProgress: (received, total) {
            if (total > 0) {
              final ratio = (received / total).clamp(0.0, 1.0);
              final span = spec.endProgress - spec.startProgress;
              _notifyProgress(spec.startProgress + ratio * span);
            }
          },
        );
        if (!partFile.existsSync() || await partFile.length() == 0) {
          throw TtsEngineException('Downloaded file is empty: ${spec.fileName}');
        }
        if (finalFile.existsSync()) {
          await finalFile.delete();
        }
        await partFile.rename(finalFile.path);
        _notifyProgress(spec.endProgress);
      }
      if (!await _hasAllFiles(modelDir)) {
        throw const TtsEngineException('Downloaded Phonon model is incomplete');
      }
      await marker.writeAsString('v1', flush: true);
      _notifyProgress(1.0);
      return modelDir;
    } on TtsEngineException {
      rethrow;
    } on DioException catch (err) {
      throw TtsEngineException('Download failed: ${err.message ?? err.type}');
    } on Exception catch (err) {
      throw TtsEngineException('Model setup failed: $err');
    } catch (err) {
      throw TtsEngineException('Model setup failed: $err');
    } finally {
      for (final partFile in partFiles) {
        if (partFile.existsSync()) {
          try {
            await partFile.delete();
          } on Exception {
            await Future<void>.value();
          }
        }
      }
    }
  }

  @override
  Future<void> speak(
    String text, {
    required double rate,
    void Function(double progress)? onDownloadProgress,
  }) async {
    if (_disposed || text.trim().isEmpty) {
      return;
    }
    final modelDir = await _ensureModelReady(
      onDownloadProgress: onDownloadProgress,
    );
    if (_disposed) {
      return;
    }
    try {
      final played = await _channel.invokeMethod<bool>(
        'speakPhonon',
        <String, Object?>{
          'modelDir': modelDir.path,
          'text': text,
          'lang': 'en',
          'rate': rate.clamp(0.5, 1.5),
          'gain': _volumeBoostGain,
        },
      );
      if (played != true) {
        throw const TtsEngineException('Phonon playback failed');
      }
    } on MissingPluginException catch (err) {
      throw TtsEngineException('Audio channel unavailable: ${err.message}');
    } on PlatformException catch (err) {
      throw TtsEngineException('Phonon playback error: ${err.message}');
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } on Exception {
      return;
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await stop();
    try {
      await _channel.invokeMethod<void>('disposePhonon');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } on Exception {
      return;
    }
  }
}
