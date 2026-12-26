import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';

enum VocabLookupSource() {
  offline,
  yandexDict,
  wiktionary,
  mymemory,
  none;

  static VocabLookupSource fromWire(String? raw) => switch (raw?.trim()) {
    'offline' => .offline,
    'yandex_dict' => .yandexDict,
    'wiktionary' => .wiktionary,
    'mymemory' => .mymemory,
    _ => .none,
  };
}

final class const VocabTranslationSuggestion({
  required final String translation,
  final String? partOfSpeech,
});

final class const VocabLookupResult({
  required final String query,
  final String? lemma,
  final String? transcription,
  required final VocabLookupSource source,
  final String? attribution,
  required final List<VocabTranslationSuggestion> suggestions,
}) {
  bool get hasSuggestions => suggestions.isNotEmpty;
}

String? normalizePartOfSpeechTag(String? raw) {
  final normalized = raw?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) {
    return null;
  }
  return switch (normalized) {
    'n' || 'noun' => 'n',
    'v' || 'verb' => 'v',
    'adj' || 'adjective' => 'adj',
    'adv' || 'adverb' => 'adv',
    'prep' || 'preposition' => 'prep',
    'conj' || 'conjunction' => 'conj',
    'pron' || 'pronoun' => 'pron',
    'phr' || 'phrase' => 'phr',
    _ => null,
  };
}

Result<VocabLookupResult, AppFailure> vocabLookupResultFromJson(
  Map<String, Object?> json,
) {
  final rawQuery = json['query'];
  if (rawQuery is! String) {
    return Err(AppFailure.validation());
  }

  final rawSuggestions = json['suggestions'];
  if (rawSuggestions is! List<Object?>) {
    return Err(AppFailure.validation());
  }

  final parsedSuggestions = <VocabTranslationSuggestion>[];
  final seen = <String>{};
  for (final item in rawSuggestions) {
    if (item is! Map<Object?, Object?>) {
      continue;
    }
    final rawTranslation = item['translation'];
    if (rawTranslation is! String) {
      continue;
    }
    final translation = rawTranslation.trim();
    if (translation.isEmpty) {
      continue;
    }
    if (!seen.add(translation.toLowerCase())) {
      continue;
    }
    final rawPos = item['part_of_speech'];
    parsedSuggestions.add(
      VocabTranslationSuggestion(
        translation: translation,
        partOfSpeech: rawPos is String
            ? normalizePartOfSpeechTag(rawPos)
            : null,
      ),
    );
  }

  final rawLemma = json['lemma'];
  final lemma = rawLemma is String && rawLemma.trim().isNotEmpty
      ? rawLemma.trim()
      : null;

  final rawTranscription = json['transcription'];
  final transcription =
      rawTranscription is String && rawTranscription.trim().isNotEmpty
      ? rawTranscription.trim()
      : null;

  final rawSource = json['source'];
  final source = VocabLookupSource.fromWire(
    rawSource is String ? rawSource : null,
  );

  final rawAttribution = json['attribution'];
  final attribution =
      rawAttribution is String && rawAttribution.trim().isNotEmpty
      ? rawAttribution.trim()
      : null;

  return Ok(
    VocabLookupResult(
      query: rawQuery.trim(),
      lemma: lemma,
      transcription: transcription,
      source: source,
      attribution: attribution,
      suggestions: List<VocabTranslationSuggestion>.unmodifiable(
        parsedSuggestions,
      ),
    ),
  );
}
