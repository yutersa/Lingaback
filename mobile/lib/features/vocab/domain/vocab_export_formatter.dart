import 'package:lingua_math_core/lingua_math_core.dart';

enum VocabExportFormat({
  required final String fileName,
  required final String mimeType,
}) {
  csv(fileName: 'yazykoved_vocab.csv', mimeType: 'text/csv'),
  ankiTsv(
    fileName: 'yazykoved_anki.tsv',
    mimeType: 'text/tab-separated-values',
  ),
}

abstract final class const VocabExportFormatter._() {
  static String format(
    List<VocabItemDomainModel> items,
    VocabExportFormat format,
  ) => switch (format) {
    VocabExportFormat.csv => _formatCsv(items),
    VocabExportFormat.ankiTsv => _formatAnkiTsv(items),
  };

  static String _formatCsv(List<VocabItemDomainModel> items) {
    final buffer = StringBuffer(
      '\uFEFFword,translation,context,interval_days,repetitions\r\n',
    );
    for (final item in items) {
      final cells = <String>[
        _escapeCsvCell(item.word),
        _escapeCsvCell(item.translation),
        _escapeCsvCell(item.contextSentence ?? ''),
        '${item.interval}',
        '${item.repetition}',
      ];
      buffer
        ..write(cells.join(','))
        ..write('\r\n');
    }
    return buffer.toString();
  }

  static String _formatAnkiTsv(List<VocabItemDomainModel> items) {
    final buffer = StringBuffer(
      '#separator:tab\n#html:false\n#columns:Front\tBack\tTags\n',
    );
    for (final item in items) {
      final front = _sanitizeTsvField(item.word);
      final rawContext = item.contextSentence?.trim() ?? '';
      final backBase = _sanitizeTsvField(item.translation);
      final back = rawContext.isEmpty
          ? backBase
          : '$backBase — ${_sanitizeTsvField(rawContext)}';
      buffer
        ..write(front)
        ..write('\t')
        ..write(back)
        ..write('\tyazykoved\n');
    }
    return buffer.toString();
  }

  static String _escapeCsvCell(String raw) {
    var safe = raw.replaceAll('\r\n', ' ').replaceAll('\n', ' ').trim();
    if (safe.isNotEmpty && _isFormulaPrefix(safe[0])) {
      safe = "'$safe";
    }
    if (safe.contains(',') || safe.contains('"')) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }

  static String _sanitizeTsvField(String raw) => raw
      .replaceAll('\t', ' ')
      .replaceAll('\r\n', ' ')
      .replaceAll('\n', ' ')
      .replaceAll('\r', ' ')
      .trim();

  static bool _isFormulaPrefix(String ch) =>
      ch == '=' || ch == '+' || ch == '-' || ch == '@';
}
