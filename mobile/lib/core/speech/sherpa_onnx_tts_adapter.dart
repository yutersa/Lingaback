import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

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

final class const _ResolvedModelFiles({
  required final String modelPath,
  required final String tokensPath,
  required final String lexiconPath,
});

final class const _WorkerInitPayload({
  required final SendPort readyPort,
  required final String modelPath,
  required final String tokensPath,
  required final String lexiconPath,
});

final class const _SynthesizeCommand({
  required final String text,
  required final double speed,
  required final SendPort replyPort,
});

final class const _DisposeCommand(final SendPort replyPort);

final class const _SynthesizeReply({
  final TransferableTypedData? samples,
  final int sampleRate = 0,
  final String? error,
});

void _sherpaWorkerEntry(_WorkerInitPayload init) {
  final commandPort = ReceivePort();
  sherpa_onnx.OfflineTts? tts;
  try {
    sherpa_onnx.initBindings();
    final config = sherpa_onnx.OfflineTtsConfig(
      model: sherpa_onnx.OfflineTtsModelConfig(
        vits: sherpa_onnx.OfflineTtsVitsModelConfig(
          model: init.modelPath,
          tokens: init.tokensPath,
          lexicon: init.lexiconPath,
        ),
        numThreads: 2,
      ),
    );
    tts = sherpa_onnx.OfflineTts(config);
    init.readyPort.send(commandPort.sendPort);
  } on Exception catch (err) {
    commandPort.close();
    init.readyPort.send('init_error:$err');
    return;
  } catch (err) {
    commandPort.close();
    init.readyPort.send('init_error:$err');
    return;
  }

  final activeTts = tts;
  commandPort.listen((Object? message) {
    if (message is _DisposeCommand) {
      activeTts.free();
      commandPort.close();
      message.replyPort.send(true);
      Isolate.current.kill();
      return;
    }
    if (message is _SynthesizeCommand) {
      try {
        final audio = activeTts.generate(
          text: message.text,
          speed: message.speed.clamp(0.5, 1.5),
        );
        if (audio.samples.isEmpty || audio.sampleRate <= 0) {
          message.replyPort.send(
            const _SynthesizeReply(error: 'Empty audio generated'),
          );
          return;
        }
        final transferable = TransferableTypedData.fromList(<TypedData>[
          audio.samples,
        ]);
        message.replyPort.send(
          _SynthesizeReply(
            samples: transferable,
            sampleRate: audio.sampleRate,
          ),
        );
      } on Exception catch (err) {
        message.replyPort.send(_SynthesizeReply(error: '$err'));
      } catch (err) {
        message.replyPort.send(_SynthesizeReply(error: '$err'));
      }
    }
  });
}

Future<void> _extractTarBz2Safely(
  String archivePath,
  String targetDirPath,
) async {
  final archiveFile = File(archivePath);
  final bytes = await archiveFile.readAsBytes();
  final tarBytes = BZip2Decoder().decodeBytes(bytes);
  final archive = TarDecoder().decodeBytes(tarBytes);
  final targetRoot = Directory(targetDirPath).absolute.path;
  final rootWithSep = targetRoot.endsWith(Platform.pathSeparator)
      ? targetRoot
      : '$targetRoot${Platform.pathSeparator}';

  for (final entry in archive) {
    final normalizedName = entry.name
        .replaceAll('\\', '/')
        .replaceAll(RegExp('^/+'), '');
    if (normalizedName.isEmpty || normalizedName.contains(':')) {
      continue;
    }
    final segments = normalizedName.split('/');
    if (segments.any((part) => part == '..' || part == '.')) {
      continue;
    }
    final resolvedPath = '$rootWithSep${segments.join(Platform.pathSeparator)}';
    final absolutePath = File(resolvedPath).absolute.path;
    if (!absolutePath.startsWith(rootWithSep)) {
      continue;
    }
    if (entry.isFile) {
      final outFile = File(absolutePath);
      await outFile.parent.create(recursive: true);
      await outFile.writeAsBytes(entry.content, flush: true);
    } else {
      await Directory(absolutePath).create(recursive: true);
    }
  }
}

final class SherpaOnnxTtsAdapter({
  MethodChannel channel = const MethodChannel('yazykoved/mlkit_genai_tts'),
  Dio? dio,
  Future<Directory> Function()? supportDirProvider,
}) implements NeuralTtsAdapter {
  static const String modelArchiveUrl =
      'https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/vits-piper-en_US-lessac-medium-int8.tar.bz2';
  static const String lexiconUrl =
      'https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/lexicon-en-us.txt';
  static const String _modelSubdir = 'tts_models/piper_lessac_int8';
  static const String _readyMarkerName = '.ready_v2';
  static const String _lexiconFileName = 'lexicon-en-us.txt';

  final MethodChannel _channel = channel;
  final Dio _dio = dio ?? Dio();
  final Future<Directory> Function() _supportDirProvider =
      supportDirProvider ?? getApplicationSupportDirectory;

  Future<_ResolvedModelFiles>? _downloadInFlight;
  SendPort? _workerSendPort;
  Isolate? _workerIsolate;
  Future<void>? _workerStartup;
  bool _disposed = false;

  @override
  String get shortLabel => 'Piper VITS';

  Future<Directory> _resolveModelDir() async {
    final baseDir = await _supportDirProvider();
    return Directory(
      '${baseDir.path}${Platform.pathSeparator}$_modelSubdir',
    );
  }

  Future<_ResolvedModelFiles?> _findModelFiles(Directory modelDir) async {
    if (!modelDir.existsSync()) {
      return null;
    }
    String? onnxPath;
    String? tokensPath;
    String? lexiconPath;
    await for (final entity in modelDir.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File) {
        continue;
      }
      final fileName = entity.uri.pathSegments.last;
      if (fileName.endsWith('.onnx') && await entity.length() > 0) {
        onnxPath = entity.path;
      } else if (fileName == 'tokens.txt' && await entity.length() > 0) {
        tokensPath = entity.path;
      } else if (fileName == _lexiconFileName && await entity.length() > 0) {
        lexiconPath = entity.path;
      }
    }
    if (onnxPath == null || tokensPath == null || lexiconPath == null) {
      return null;
    }
    return _ResolvedModelFiles(
      modelPath: onnxPath,
      tokensPath: tokensPath,
      lexiconPath: lexiconPath,
    );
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
      return (await _findModelFiles(modelDir)) != null;
    } on Exception {
      return false;
    }
  }

  Future<_ResolvedModelFiles> _ensureModelReady({
    void Function(double progress)? onDownloadProgress,
  }) async {
    final modelDir = await _resolveModelDir();
    final marker = File(
      '${modelDir.path}${Platform.pathSeparator}$_readyMarkerName',
    );
    if (marker.existsSync()) {
      final existing = await _findModelFiles(modelDir);
      if (existing != null) {
        return existing;
      }
    }
    final inFlight = _downloadInFlight;
    if (inFlight != null) {
      return await inFlight;
    }
    final future = _downloadAndExtract(
      modelDir,
      marker,
      onDownloadProgress: onDownloadProgress,
    );
    _downloadInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_downloadInFlight, future)) {
        _downloadInFlight = null;
      }
    }
  }

  Future<_ResolvedModelFiles> _downloadAndExtract(
    Directory modelDir,
    File marker, {
    void Function(double progress)? onDownloadProgress,
  }) async {
    final sep = Platform.pathSeparator;
    final archivePart = File('${modelDir.path}$sep.model.tar.bz2.part');
    final lexiconPart = File('${modelDir.path}$sep$_lexiconFileName.part');
    final lexiconFinal = File('${modelDir.path}$sep$_lexiconFileName');
    try {
      await modelDir.create(recursive: true);
      onDownloadProgress?.call(0.0);
      await _dio.download(
        modelArchiveUrl,
        archivePart.path,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            onDownloadProgress?.call((received / total) * 0.72);
          }
        },
      );
      onDownloadProgress?.call(0.72);
      final archivePath = archivePart.path;
      final targetPath = modelDir.path;
      await Isolate.run(() => _extractTarBz2Safely(archivePath, targetPath));
      if (archivePart.existsSync()) {
        await archivePart.delete();
      }
      onDownloadProgress?.call(0.80);
      await _dio.download(
        lexiconUrl,
        lexiconPart.path,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            onDownloadProgress?.call(0.80 + (received / total) * 0.18);
          }
        },
      );
      if (lexiconFinal.existsSync()) {
        await lexiconFinal.delete();
      }
      await lexiconPart.rename(lexiconFinal.path);
      final resolved = await _findModelFiles(modelDir);
      if (resolved == null) {
        throw const TtsEngineException('Downloaded voice model is incomplete');
      }
      await marker.writeAsString('v2', flush: true);
      onDownloadProgress?.call(1.0);
      return resolved;
    } on TtsEngineException {
      rethrow;
    } on DioException catch (err) {
      throw TtsEngineException('Download failed: ${err.message ?? err.type}');
    } on Exception catch (err) {
      throw TtsEngineException('Model setup failed: $err');
    } finally {
      if (archivePart.existsSync()) {
        try {
          await archivePart.delete();
        } on Exception {
          await Future<void>.value();
        }
      }
      if (lexiconPart.existsSync()) {
        try {
          await lexiconPart.delete();
        } on Exception {
          await Future<void>.value();
        }
      }
    }
  }

  Future<SendPort> _ensureWorker(_ResolvedModelFiles files) async {
    final existing = _workerSendPort;
    if (existing != null) {
      return existing;
    }
    final startup = _workerStartup;
    if (startup != null) {
      await startup;
      final started = _workerSendPort;
      if (started != null) {
        return started;
      }
    }
    final future = _spawnWorker(files);
    _workerStartup = future;
    try {
      await future;
    } finally {
      if (identical(_workerStartup, future)) {
        _workerStartup = null;
      }
    }
    final sendPort = _workerSendPort;
    if (sendPort == null) {
      throw const TtsEngineException('Failed to initialize Piper worker');
    }
    return sendPort;
  }

  Future<void> _spawnWorker(_ResolvedModelFiles files) async {
    final readyPort = ReceivePort();
    final isolate = await Isolate.spawn<_WorkerInitPayload>(
      _sherpaWorkerEntry,
      _WorkerInitPayload(
        readyPort: readyPort.sendPort,
        modelPath: files.modelPath,
        tokensPath: files.tokensPath,
        lexiconPath: files.lexiconPath,
      ),
    );
    final response = await readyPort.first;
    readyPort.close();
    if (response is SendPort) {
      _workerIsolate = isolate;
      _workerSendPort = response;
      return;
    }
    isolate.kill(priority: Isolate.immediate);
    throw TtsEngineException(
      response is String ? response : 'Failed to load Piper VITS model',
    );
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
    final files = await _ensureModelReady(
      onDownloadProgress: onDownloadProgress,
    );
    if (_disposed) {
      return;
    }
    final sendPort = await _ensureWorker(files);
    final replyPort = ReceivePort();
    sendPort.send(
      _SynthesizeCommand(
        text: text,
        speed: rate.clamp(0.5, 1.5),
        replyPort: replyPort.sendPort,
      ),
    );
    final rawReply = await replyPort.first;
    replyPort.close();
    if (rawReply is! _SynthesizeReply) {
      throw const TtsEngineException('Unexpected response from Piper worker');
    }
    final error = rawReply.error;
    final transferable = rawReply.samples;
    if (error != null || transferable == null || rawReply.sampleRate <= 0) {
      throw TtsEngineException(error ?? 'Piper synthesis failed');
    }
    final samples = transferable.materialize().asFloat32List();
    try {
      final played = await _channel.invokeMethod<bool>(
        'playPcmFloat',
        <String, Object?>{
          'samples': samples,
          'sampleRate': rawReply.sampleRate,
        },
      );
      if (played != true) {
        throw const TtsEngineException('Audio playback failed');
      }
    } on MissingPluginException catch (err) {
      throw TtsEngineException('Audio channel unavailable: ${err.message}');
    } on PlatformException catch (err) {
      throw TtsEngineException('Audio playback error: ${err.message}');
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
    final port = _workerSendPort;
    final isolate = _workerIsolate;
    _workerSendPort = null;
    _workerIsolate = null;
    if (port != null) {
      final donePort = ReceivePort();
      port.send(_DisposeCommand(donePort.sendPort));
      await donePort.first.timeout(
        const Duration(seconds: 2),
        onTimeout: () => false,
      );
      donePort.close();
    }
    isolate?.kill(priority: Isolate.immediate);
  }
}
