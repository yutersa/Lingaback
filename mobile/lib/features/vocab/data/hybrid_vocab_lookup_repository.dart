import 'package:yazykoved_mobile/core/dictionary/offline_dictionary_service.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_remote_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';

final class HybridVocabLookupRepository({
  required final OfflineDictionaryService offlineDictionary,
  final VocabRemoteDataSource? remoteDataSource,
  final int maxCacheEntries = 200,
  final int maxSuggestions = 6,
}) implements VocabLookupRepository {
  final Map<String, VocabLookupResult> _cache = <String, VocabLookupResult>{};

  @override
  Future<VocabLookupResult> lookup({
    required String query,
    String? contextSentence,
    bool includeOnline = false,
  }) async {
    final normalized = OfflineDictionaryService.normalizeQuery(query);
    if (normalized.isEmpty) {
      return VocabLookupResult(
        query: query.trim(),
        source: .none,
        suggestions: const <VocabTranslationSuggestion>[],
      );
    }

    final cacheKey = '$normalized|$includeOnline';
    final cached = _readCache(cacheKey);
    if (cached != null) {
      return cached;
    }

    final offlineEntry = await offlineDictionary.lookup(normalized);
    final offlineResult =
        offlineEntry != null && offlineEntry.suggestions.isNotEmpty
        ? VocabLookupResult(
            query: normalized,
            lemma: offlineEntry.lemma,
            transcription: offlineEntry.transcription,
            source: .offline,
            suggestions: offlineEntry.suggestions,
          )
        : null;

    if (offlineResult != null && !includeOnline) {
      _writeCache(cacheKey, offlineResult);
      return offlineResult;
    }

    final remote = remoteDataSource;
    if (remote == null) {
      final fallback =
          offlineResult ??
          VocabLookupResult(
            query: normalized,
            source: .none,
            suggestions: const <VocabTranslationSuggestion>[],
          );
      _writeCache(cacheKey, fallback);
      return fallback;
    }

    try {
      final remoteCall = await remote.lookupTranslations(
        query: normalized,
        contextSentence: contextSentence,
      );
      switch (remoteCall) {
        case Ok(value: final remoteResult):
          final merged = _mergeResults(
            query: normalized,
            offline: offlineResult,
            remote: remoteResult,
          );
          _writeCache(cacheKey, merged);
          return merged;
        case Err():
          return offlineResult ??
              VocabLookupResult(
                query: normalized,
                source: .none,
                suggestions: const <VocabTranslationSuggestion>[],
              );
      }
    } on Object {
      return offlineResult ??
          VocabLookupResult(
            query: normalized,
            source: .none,
            suggestions: const <VocabTranslationSuggestion>[],
          );
    }
  }

  VocabLookupResult _mergeResults({
    required String query,
    required VocabLookupResult? offline,
    required VocabLookupResult remote,
  }) {
    if (offline == null) {
      final deduped = _dedupeSuggestions(remote.suggestions);
      return VocabLookupResult(
        query: query,
        lemma: remote.lemma,
        transcription: remote.transcription,
        source: deduped.isEmpty ? .none : remote.source,
        attribution: remote.attribution,
        suggestions: deduped,
      );
    }

    final combined = <VocabTranslationSuggestion>[];
    final seen = <String>{};

    void addSuggestion(VocabTranslationSuggestion suggestion) {
      if (combined.length >= maxSuggestions) {
        return;
      }
      final key = suggestion.translation.trim().toLowerCase();
      if (key.isEmpty || !seen.add(key)) {
        return;
      }
      combined.add(suggestion);
    }

    if (offline.suggestions.length >= maxSuggestions &&
        remote.suggestions.isNotEmpty) {
      final headCount = maxSuggestions ~/ 2;
      for (var i = 0; i < headCount && i < offline.suggestions.length; i++) {
        addSuggestion(offline.suggestions[i]);
      }
      for (final suggestion in remote.suggestions) {
        addSuggestion(suggestion);
      }
      for (final suggestion in offline.suggestions) {
        addSuggestion(suggestion);
      }
    } else {
      for (final suggestion in offline.suggestions) {
        addSuggestion(suggestion);
      }
      for (final suggestion in remote.suggestions) {
        addSuggestion(suggestion);
      }
    }

    final resolvedSource =
        remote.suggestions.isNotEmpty && remote.source != VocabLookupSource.none
        ? remote.source
        : offline.source;

    return VocabLookupResult(
      query: query,
      lemma: remote.lemma ?? offline.lemma,
      transcription: remote.transcription ?? offline.transcription,
      source: resolvedSource,
      attribution: remote.attribution ?? offline.attribution,
      suggestions: List<VocabTranslationSuggestion>.unmodifiable(combined),
    );
  }

  List<VocabTranslationSuggestion> _dedupeSuggestions(
    List<VocabTranslationSuggestion> items,
  ) {
    final result = <VocabTranslationSuggestion>[];
    final seen = <String>{};
    for (final item in items) {
      if (result.length >= maxSuggestions) {
        break;
      }
      final key = item.translation.trim().toLowerCase();
      if (key.isNotEmpty && seen.add(key)) {
        result.add(item);
      }
    }
    return List<VocabTranslationSuggestion>.unmodifiable(result);
  }

  VocabLookupResult? _readCache(String key) {
    final existing = _cache.remove(key);
    if (existing != null) {
      _cache[key] = existing;
    }
    return existing;
  }

  void _writeCache(String key, VocabLookupResult value) {
    _cache.remove(key);
    _cache[key] = value;
    while (_cache.length > maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
  }
}
