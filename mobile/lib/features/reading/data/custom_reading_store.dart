import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:yazykoved_mobile/features/reading/domain/custom_reading_models.dart';

final class FileCustomReadingStore({
  Future<Directory> Function()? directoryProvider,
  int maxDocuments = 20,
}) implements CustomReadingStore {
  static const String _fileName = 'custom_readings.json';

  final Future<Directory> Function() _directoryProvider =
      directoryProvider ?? getApplicationDocumentsDirectory;
  final int _maxDocuments = maxDocuments < 1 ? 1 : maxDocuments;

  Future<File> _resolveFile() async {
    final dir = await _directoryProvider();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  List<CustomReadingDocument> _normalize(List<CustomReadingDocument> docs) {
    final sorted = List<CustomReadingDocument>.of(docs)
      ..sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
    final capped = sorted.length > _maxDocuments
        ? sorted.sublist(0, _maxDocuments)
        : sorted;
    return List<CustomReadingDocument>.unmodifiable(capped);
  }

  Future<void> _writeAll(List<CustomReadingDocument> docs) async {
    final file = await _resolveFile();
    final parent = file.parent;
    if (!parent.existsSync()) {
      await parent.create(recursive: true);
    }
    final payload = <Map<String, Object?>>[
      for (final doc in _normalize(docs)) doc.toJson(),
    ];
    await file.writeAsString(jsonEncode(payload));
  }

  @override
  Future<List<CustomReadingDocument>> loadAll() async {
    try {
      final file = await _resolveFile();
      if (!file.existsSync()) {
        return const <CustomReadingDocument>[];
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return const <CustomReadingDocument>[];
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return const <CustomReadingDocument>[];
      }
      final docs = <CustomReadingDocument>[];
      for (final entry in decoded) {
        if (entry is! Map<Object?, Object?>) {
          continue;
        }
        final map = <String, Object?>{
          for (final pair in entry.entries)
            if (pair.key case final String key) key: pair.value,
        };
        final doc = CustomReadingDocument.fromJson(map);
        if (doc != null) {
          docs.add(doc);
        }
      }
      return _normalize(docs);
    } on FormatException {
      return const <CustomReadingDocument>[];
    } on FileSystemException {
      return const <CustomReadingDocument>[];
    } on Exception {
      return const <CustomReadingDocument>[];
    }
  }

  @override
  Future<void> save(CustomReadingDocument doc) async {
    final existing = await loadAll();
    final updated = <CustomReadingDocument>[
      doc,
      for (final item in existing)
        if (item.id != doc.id) item,
    ];
    await _writeAll(updated);
  }

  @override
  Future<void> deleteById(String id) async {
    final existing = await loadAll();
    final remaining = <CustomReadingDocument>[
      for (final item in existing)
        if (item.id != id) item,
    ];
    await _writeAll(remaining);
  }
}

final class InMemoryCustomReadingStore({
  List<CustomReadingDocument> initialDocuments =
      const <CustomReadingDocument>[],
  int maxDocuments = 20,
}) implements CustomReadingStore {
  final int _maxDocuments = maxDocuments < 1 ? 1 : maxDocuments;
  final List<CustomReadingDocument> _documents = List<CustomReadingDocument>.of(
    initialDocuments,
  );

  List<CustomReadingDocument> _snapshot() {
    _documents.sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
    if (_documents.length > _maxDocuments) {
      _documents.removeRange(_maxDocuments, _documents.length);
    }
    return List<CustomReadingDocument>.unmodifiable(_documents);
  }

  @override
  Future<List<CustomReadingDocument>> loadAll() =>
      Future<List<CustomReadingDocument>>.value(_snapshot());

  @override
  Future<void> save(CustomReadingDocument doc) {
    _documents
      ..removeWhere((item) => item.id == doc.id)
      ..add(doc);
    _snapshot();
    return Future<void>.value();
  }

  @override
  Future<void> deleteById(String id) {
    _documents.removeWhere((item) => item.id == id);
    return Future<void>.value();
  }
}
