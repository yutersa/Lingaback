import 'package:yazykoved_mobile/features/reading/domain/reading_text_utils.dart';

final class const CustomReadingDocument({
  required final String id,
  required final String title,
  required final String bodyText,
  required final DateTime updatedAtUtc,
}) {
  static final RegExp _lineBreakPattern = RegExp(r'\r?\n');

  List<String> get paragraphs {
    final result = <String>[];
    for (final line in bodyText.split(_lineBreakPattern)) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) {
        result.add(trimmed);
      }
    }
    return List<String>.unmodifiable(result);
  }

  int get wordCount {
    var count = 0;
    for (final token in tokenizeReadingParagraph(bodyText)) {
      if (token.isWord) {
        count++;
      }
    }
    return count;
  }

  CustomReadingDocument copyWith({
    String? id,
    String? title,
    String? bodyText,
    DateTime? updatedAtUtc,
  }) => CustomReadingDocument(
    id: id ?? this.id,
    title: title ?? this.title,
    bodyText: bodyText ?? this.bodyText,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'body_text': bodyText,
    'updated_at_utc': updatedAtUtc.toUtc().toIso8601String(),
  };

  static CustomReadingDocument? fromJson(Map<String, Object?> json) {
    final rawId = json['id'];
    if (rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    final rawBody = json['body_text'] ?? json['bodyText'];
    if (rawBody is! String || rawBody.trim().isEmpty) {
      return null;
    }
    final rawTitle = json['title'];
    final title = rawTitle is String ? rawTitle.trim() : '';
    final rawUpdated = json['updated_at_utc'] ?? json['updatedAtUtc'];
    final parsedUpdated = rawUpdated is String
        ? DateTime.tryParse(rawUpdated)?.toUtc()
        : null;
    if (parsedUpdated == null) {
      return null;
    }
    return CustomReadingDocument(
      id: rawId.trim(),
      title: title,
      bodyText: rawBody,
      updatedAtUtc: parsedUpdated,
    );
  }
}

abstract interface class CustomReadingStore() {
  Future<List<CustomReadingDocument>> loadAll();

  Future<void> save(CustomReadingDocument doc);

  Future<void> deleteById(String id);
}
