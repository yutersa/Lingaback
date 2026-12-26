import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

final class const TtsEngineException(final String message)
    implements Exception {
  @override
  String toString() => 'TtsEngineException($message)';
}

abstract interface class NeuralTtsAdapter() {
  String get shortLabel;

  Future<bool> isModelReady();

  Future<bool> prefetchModel({
    void Function(double progress)? onDownloadProgress,
  });

  Future<void> downloadModel({void Function(double progress)? onProgress});

  Future<void> deleteModel();

  Future<int> getModelSizeBytes();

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
  required final int maxBytes,
});

final class PhononTtsAdapter({
  MethodChannel channel = const MethodChannel('yazykoved/mlkit_genai_tts'),
  Dio? dio,
  Future<Directory> Function()? supportDirProvider,
  String modelBaseUrl = defaultModelBaseUrl,
  String modelLabel = defaultModelLabel,
  String weightsFileName = defaultWeightsFileName,
  Map<String, String>? expectedSha256ByFile,
  double volumeBoostGain = 1.15,
}) implements NeuralTtsAdapter {
  static const String defaultModelBaseUrl = String.fromEnvironment(
    'PHONON_MODEL_BASE_URL',
    defaultValue: 'https://huggingface.co/gradium/phonon-31m-en/resolve/a924866d9e6e2ad91fc3c797d3ef28587f021026',
  );
  static const String defaultModelLabel = String.fromEnvironment(
    'PHONON_MODEL_LABEL',
    defaultValue: 'Phonon 31M',
  );
  static const String defaultWeightsFileName = String.fromEnvironment(
    'PHONON_WEIGHTS_FILE',
    defaultValue: 'model.q8.gguf',
  );
  static const Map<String, String> defaultExpectedSha256ByFile =
      <String, String>{
        'config.json':
            'b5d0f88353638370d94035b7d73d7d6577c0554d78f8d7ecfd40490aae39ae85',
        'tokenizer.json':
            '691a00068fa7b989f2f3e5ae5daa2d1a5bb319f2d5360deafcfb19a8bb6e7936',
        'default-voice.safetensors':
            'dc537478eaadc1a5257fcda2e3501ab81e14c111a5d95a5838f350db2afd0f1a',
        'model.q8.gguf':
            'a7d9aad2cd6dc66473f24a08bc6d2939030ef4d751ef82349361fbef3272dbae',
      };
  static const String _modelSubdir = 'tts_models/phonon_en';
  static const String _readyMarkerName = '.ready_phonon_v2';

  final MethodChannel _channel = channel;
  final Dio _dio =
      dio ??
      Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 120),
        ),
      );
  final Future<Directory> Function() _supportDirProvider =
      supportDirProvider ?? getApplicationSupportDirectory;
  final String _modelBaseUrl = modelBaseUrl.endsWith('/')
      ? modelBaseUrl.substring(0, modelBaseUrl.length - 1)
      : modelBaseUrl;
  final String _modelLabel = modelLabel;
  final String _weightsFileName = weightsFileName;
  final Map<String, String> _expectedSha256ByFile =
      expectedSha256ByFile ??
      (modelBaseUrl == defaultModelBaseUrl &&
              weightsFileName == defaultWeightsFileName
          ? defaultExpectedSha256ByFile
          : const <String, String>{});
  final double _volumeBoostGain = volumeBoostGain;

  Future<Directory>? _downloadInFlight;
  CancelToken? _activeCancelToken;
  final Set<void Function(double)> _progressListeners =
      <void Function(double)>{};
  double _lastDownloadProgress = 0.0;
  bool _disposed = false;

  List<_PhononDownloadSpec> get _requiredFiles => <_PhononDownloadSpec>[
    const _PhononDownloadSpec(
      fileName: 'config.json',
      startProgress: 0.00,
      endProgress: 0.01,
      maxBytes: 128 * 1024,
    ),
    const _PhononDownloadSpec(
      fileName: 'tokenizer.json',
      startProgress: 0.01,
      endProgress: 0.03,
      maxBytes: 2 * 1024 * 1024,
    ),
    const _PhononDownloadSpec(
      fileName: 'default-voice.safetensors',
      startProgress: 0.03,
      endProgress: 0.05,
      maxBytes: 2 * 1024 * 1024,
    ),
    _PhononDownloadSpec(
      fileName: _weightsFileName,
      startProgress: 0.05,
      endProgress: 0.99,
      maxBytes: 100 * 1024 * 1024,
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

  Future<bool> _verifySha256(File file, String fileName) async {
    final expected = _expectedSha256ByFile[fileName]?.trim().toLowerCase();
    if (expected == null || expected.isEmpty) {
      return true;
    }
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase() == expected;
  }

  @override
  Future<bool> prefetchModel({
    void Function(double progress)? onDownloadProgress,
  }) async {
    if (_disposed) {
      return false;
    }
    try {
      await _ensureModelReady(onDownloadProgress: onDownloadProgress);
      return !_disposed;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> downloadModel({
    void Function(double progress)? onProgress,
  }) async {
    if (_disposed) {
      return;
    }
    await _ensureModelReady(onDownloadProgress: onProgress);
  }

  @override
  Future<void> deleteModel() async {
    final cancelToken = _activeCancelToken;
    if (cancelToken != null && !cancelToken.isCancelled) {
      cancelToken.cancel('Model deleted');
    }
    final inFlight = _downloadInFlight;
    if (inFlight != null) {
      try {
        await inFlight;
      } on Object {
        await Future<void>.value();
      }
    }
    await stop();
    await _disposeNativePhonon();
    _lastDownloadProgress = 0.0;
    try {
      final modelDir = await _resolveModelDir();
      if (modelDir.existsSync()) {
        await modelDir.delete(recursive: true);
      }
    } on Exception {
      return;
    }
  }

  @override
  Future<int> getModelSizeBytes() async {
    if (_disposed) {
      return 0;
    }
    try {
      if (!await isModelReady()) {
        return 0;
      }
      final modelDir = await _resolveModelDir();
      final sep = Platform.pathSeparator;
      var totalBytes = 0;
      for (final spec in _requiredFiles) {
        final file = File('${modelDir.path}$sep${spec.fileName}');
        if (file.existsSync()) {
          totalBytes += await file.length();
        }
      }
      return totalBytes;
    } on Exception {
      return 0;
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
      onDownloadProgress?.call(1.0);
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
        if (finalFile.existsSync()) {
          final existingSize = await finalFile.length();
          if (existingSize > 0 &&
              existingSize <= spec.maxBytes &&
              await _verifySha256(finalFile, spec.fileName)) {
            _notifyProgress(spec.endProgress);
            continue;
          }
          await finalFile.delete();
        }
        final partFile = File('${modelDir.path}$sep.${spec.fileName}.part');
        if (partFile.existsSync()) {
          await partFile.delete();
        }
        partFiles.add(partFile);
        final url = '$_modelBaseUrl/${spec.fileName}';
        final cancelToken = CancelToken();
        _activeCancelToken = cancelToken;
        var exceededLimit = false;
        try {
          await _dio.download(
            url,
            partFile.path,
            cancelToken: cancelToken,
            onReceiveProgress: (received, total) {
              if (received > spec.maxBytes || total > spec.maxBytes) {
                exceededLimit = true;
                if (!cancelToken.isCancelled) {
                  cancelToken.cancel(
                    'File exceeds size limit: ${spec.fileName}',
                  );
                }
                return;
              }
              if (total > 0) {
                final ratio = (received / total).clamp(0.0, 1.0);
                final span = spec.endProgress - spec.startProgress;
                _notifyProgress(spec.startProgress + ratio * span);
              }
            },
          );
        } on DioException {
          if (exceededLimit) {
            throw TtsEngineException(
              'Downloaded file exceeds size limit: ${spec.fileName}',
            );
          }
          rethrow;
        } finally {
          if (identical(_activeCancelToken, cancelToken)) {
            _activeCancelToken = null;
          }
        }
        if (exceededLimit) {
          throw TtsEngineException(
            'Downloaded file exceeds size limit: ${spec.fileName}',
          );
        }
        if (!partFile.existsSync()) {
          throw TtsEngineException(
            'Downloaded file is empty: ${spec.fileName}',
          );
        }
        final downloadedSize = await partFile.length();
        if (downloadedSize == 0) {
          throw TtsEngineException(
            'Downloaded file is empty: ${spec.fileName}',
          );
        }
        if (downloadedSize > spec.maxBytes) {
          await partFile.delete();
          throw TtsEngineException(
            'Downloaded file exceeds size limit: ${spec.fileName}',
          );
        }
        if (!await _verifySha256(partFile, spec.fileName)) {
          await partFile.delete();
          throw TtsEngineException(
            'Downloaded file failed SHA-256 check: ${spec.fileName}',
          );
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
      await marker.writeAsString('v2', flush: true);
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

  Future<void> _disposeNativePhonon() async {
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

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    final cancelToken = _activeCancelToken;
    if (cancelToken != null && !cancelToken.isCancelled) {
      cancelToken.cancel('Phonon TTS disposed');
    }
    await stop();
    await _disposeNativePhonon();
  }
}
