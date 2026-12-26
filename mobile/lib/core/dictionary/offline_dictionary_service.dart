import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';

final class const OfflineDictionaryEntry({
  required final String lemma,
  final String? transcription,
  required final List<VocabTranslationSuggestion> suggestions,
});

Map<String, String> _decodeAndParseGzipTsv(Uint8List gzipBytes) {
  final decompressed = gzip.decode(gzipBytes);
  final text = utf8.decode(decompressed);
  return _parseTsvContent(text);
}

Map<String, String> _parseTsvContent(String content) {
  final entries = <String, String>{};
  final lines = content.split('\n');
  for (final rawLine in lines) {
    final end = rawLine.endsWith('\r') ? rawLine.length - 1 : rawLine.length;
    if (end <= 0) {
      continue;
    }
    final firstTab = rawLine.indexOf('\t');
    if (firstTab <= 0 || firstTab >= end) {
      continue;
    }
    final word = rawLine.substring(0, firstTab).trim().toLowerCase();
    if (word.isEmpty) {
      continue;
    }
    entries[word] = rawLine.substring(firstTab + 1, end);
  }
  return entries;
}

final class OfflineDictionaryService({
  final Future<Uint8List> Function()? assetLoader,
  Map<String, String>? preloadedEntries,
}) {
  factory fromTsvString(String tsv) =>
      .new(preloadedEntries: _parseTsvContent(tsv));

  static const String assetPath = 'assets/dictionary/en_ru_compact.tsv.gz';
  static const int maxSuggestions = 6;

  static final RegExp _outerPunctuationPattern = RegExp(
    r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$',
    unicode: true,
  );
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  static const Set<String> _knownPosTags = <String>{
    'n',
    'v',
    'adj',
    'adv',
    'prep',
    'conj',
    'pron',
    'phr',
  };

  static const Map<String, String> _irregularLemmas = <String, String>{
    'am': 'be',
    'is': 'be',
    'are': 'be',
    'was': 'be',
    'were': 'be',
    'been': 'be',
    'being': 'be',
    'had': 'have',
    'has': 'have',
    'did': 'do',
    'done': 'do',
    'does': 'do',
    'went': 'go',
    'gone': 'go',
    'goes': 'go',
    'said': 'say',
    'made': 'make',
    'took': 'take',
    'taken': 'take',
    'came': 'come',
    'saw': 'see',
    'seen': 'see',
    'knew': 'know',
    'known': 'know',
    'got': 'get',
    'gotten': 'get',
    'gave': 'give',
    'given': 'give',
    'found': 'find',
    'thought': 'think',
    'told': 'tell',
    'became': 'become',
    'left': 'leave',
    'felt': 'feel',
    'brought': 'bring',
    'began': 'begin',
    'begun': 'begin',
    'kept': 'keep',
    'held': 'hold',
    'wrote': 'write',
    'written': 'write',
    'stood': 'stand',
    'heard': 'hear',
    'meant': 'mean',
    'met': 'meet',
    'ran': 'run',
    'paid': 'pay',
    'sat': 'sit',
    'spoke': 'speak',
    'spoken': 'speak',
    'lay': 'lie',
    'lain': 'lie',
    'led': 'lead',
    'grew': 'grow',
    'grown': 'grow',
    'lost': 'lose',
    'fell': 'fall',
    'fallen': 'fall',
    'sent': 'send',
    'built': 'build',
    'understood': 'understand',
    'drew': 'draw',
    'drawn': 'draw',
    'broke': 'break',
    'broken': 'break',
    'spent': 'spend',
    'rose': 'rise',
    'risen': 'rise',
    'drove': 'drive',
    'driven': 'drive',
    'bought': 'buy',
    'wore': 'wear',
    'worn': 'wear',
    'chose': 'choose',
    'chosen': 'choose',
    'ate': 'eat',
    'eaten': 'eat',
    'drank': 'drink',
    'drunk': 'drink',
    'flew': 'fly',
    'flown': 'fly',
    'forgot': 'forget',
    'forgotten': 'forget',
    'forgave': 'forgive',
    'forgiven': 'forgive',
    'froze': 'freeze',
    'frozen': 'freeze',
    'hid': 'hide',
    'hidden': 'hide',
    'rode': 'ride',
    'ridden': 'ride',
    'rang': 'ring',
    'rung': 'ring',
    'shook': 'shake',
    'shaken': 'shake',
    'shone': 'shine',
    'shot': 'shoot',
    'sang': 'sing',
    'sung': 'sing',
    'sank': 'sink',
    'sunk': 'sink',
    'slept': 'sleep',
    'sold': 'sell',
    'swam': 'swim',
    'swum': 'swim',
    'taught': 'teach',
    'tore': 'tear',
    'torn': 'tear',
    'threw': 'throw',
    'thrown': 'throw',
    'woke': 'wake',
    'woken': 'wake',
    'won': 'win',
    'caught': 'catch',
    'fought': 'fight',
    'sought': 'seek',
    'beaten': 'beat',
    'bent': 'bend',
    'bit': 'bite',
    'bitten': 'bite',
    'bled': 'bleed',
    'blew': 'blow',
    'blown': 'blow',
    'bound': 'bind',
    'bred': 'breed',
    'burnt': 'burn',
    'crept': 'creep',
    'dealt': 'deal',
    'dreamt': 'dream',
    'dug': 'dig',
    'fed': 'feed',
    'fled': 'flee',
    'forbade': 'forbid',
    'forbidden': 'forbid',
    'ground': 'grind',
    'hung': 'hang',
    'knelt': 'kneel',
    'laid': 'lay',
    'leapt': 'leap',
    'learnt': 'learn',
    'lent': 'lend',
    'lit': 'light',
    'mistook': 'mistake',
    'mistaken': 'mistake',
    'overcame': 'overcome',
    'proven': 'prove',
    'shrank': 'shrink',
    'shrunk': 'shrink',
    'slid': 'slide',
    'smelt': 'smell',
    'sown': 'sow',
    'sped': 'speed',
    'spelt': 'spell',
    'spilt': 'spill',
    'spoilt': 'spoil',
    'spun': 'spin',
    'stank': 'stink',
    'stunk': 'stink',
    'stole': 'steal',
    'stolen': 'steal',
    'strode': 'stride',
    'stridden': 'stride',
    'strove': 'strive',
    'striven': 'strive',
    'struck': 'strike',
    'stuck': 'stick',
    'stung': 'sting',
    'swept': 'sweep',
    'swollen': 'swell',
    'swore': 'swear',
    'sworn': 'swear',
    'swung': 'swing',
    'underwent': 'undergo',
    'undergone': 'undergo',
    'wept': 'weep',
    'withdrew': 'withdraw',
    'withdrawn': 'withdraw',
    'wove': 'weave',
    'woven': 'weave',
    'wrung': 'wring',
    'children': 'child',
    'men': 'man',
    'women': 'woman',
    'people': 'person',
    'mice': 'mouse',
    'teeth': 'tooth',
    'feet': 'foot',
    'geese': 'goose',
    'lives': 'life',
    'knives': 'knife',
    'wives': 'wife',
    'leaves': 'leaf',
    'wolves': 'wolf',
    'halves': 'half',
    'shelves': 'shelf',
    'thieves': 'thief',
    'calves': 'calf',
    'loaves': 'loaf',
    'scarves': 'scarf',
    'oxen': 'ox',
    'lice': 'louse',
    'cacti': 'cactus',
    'fungi': 'fungus',
    'nuclei': 'nucleus',
    'syllabi': 'syllabus',
    'alumni': 'alumnus',
    'analyses': 'analysis',
    'bases': 'basis',
    'crises': 'crisis',
    'diagnoses': 'diagnosis',
    'hypotheses': 'hypothesis',
    'oases': 'oasis',
    'theses': 'thesis',
    'criteria': 'criterion',
    'phenomena': 'phenomenon',
    'indices': 'index',
    'appendices': 'appendix',
    'matrices': 'matrix',
    'vertices': 'vertex',
    'better': 'good',
    'best': 'good',
    'worse': 'bad',
    'worst': 'bad',
    'further': 'far',
    'furthest': 'far',
    'farther': 'far',
    'farthest': 'far',
    'elder': 'old',
    'eldest': 'old',
  };

  Map<String, String>? _entries = preloadedEntries;
  Future<void>? _loadFuture;

  bool get isLoaded => _entries != null;

  static String normalizeQuery(String raw) => raw
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .trim()
      .replaceAll(_outerPunctuationPattern, '')
      .replaceAll(_whitespacePattern, ' ')
      .trim()
      .toLowerCase();

  static List<String> resolveCandidateLemmas(String normalized) {
    final clean = normalizeQuery(normalized);
    if (clean.isEmpty) {
      return const <String>[];
    }

    final candidates = <String>[];
    final seen = <String>{};

    void addCandidate(String value) {
      if (value.isNotEmpty && seen.add(value)) {
        candidates.add(value);
      }
    }

    addCandidate(clean);

    if (_irregularLemmas[clean] case final irregular?) {
      addCandidate(irregular);
    }

    if (!clean.contains(' ')) {
      _appendRegularMorphology(clean, addCandidate);
      return List<String>.unmodifiable(candidates);
    }

    final firstSpace = clean.indexOf(' ');
    if (firstSpace > 0) {
      final firstWord = clean.substring(0, firstSpace);
      final suffix = clean.substring(firstSpace);
      for (final lemma in _singleWordLemmas(firstWord)) {
        addCandidate('$lemma$suffix');
      }
    }

    final lastSpace = clean.lastIndexOf(' ');
    if (lastSpace > 0 && lastSpace < clean.length - 1) {
      final prefix = clean.substring(0, lastSpace + 1);
      final lastWord = clean.substring(lastSpace + 1);
      for (final lemma in _singleWordLemmas(lastWord)) {
        addCandidate('$prefix$lemma');
      }
    }

    return List<String>.unmodifiable(candidates);
  }

  static List<String> _singleWordLemmas(String word) {
    final results = <String>[];
    final seen = <String>{word};

    void add(String value) {
      if (value.isNotEmpty && seen.add(value)) {
        results.add(value);
      }
    }

    if (_irregularLemmas[word] case final irregular?) {
      add(irregular);
    }
    _appendRegularMorphology(word, add);
    return results;
  }

  static void _appendRegularMorphology(
    String word,
    void Function(String) addCandidate,
  ) {
    if (word.endsWith('ies') && word.length > 4) {
      addCandidate('${word.substring(0, word.length - 3)}y');
    }
    if (word.endsWith('ves') && word.length > 4) {
      final stem = word.substring(0, word.length - 3);
      addCandidate('${stem}f');
      addCandidate('${stem}fe');
    }
    if (word.endsWith('s') &&
        word.length > 3 &&
        !word.endsWith('ss') &&
        !word.endsWith('us') &&
        !word.endsWith('is')) {
      addCandidate(word.substring(0, word.length - 1));
    }
    if (word.endsWith('es') && word.length > 3) {
      addCandidate(word.substring(0, word.length - 2));
    }

    if (word.endsWith('ied') && word.length > 4) {
      addCandidate('${word.substring(0, word.length - 3)}y');
    } else if (word.endsWith('ed') && word.length > 3) {
      final stem = word.substring(0, word.length - 2);
      if (_hasDoubledFinalConsonant(stem)) {
        addCandidate(stem);
        addCandidate(stem.substring(0, stem.length - 1));
      } else {
        addCandidate('${stem}e');
        addCandidate(stem);
      }
    }

    if (word.endsWith('ying') && word.length > 4) {
      final stem = word.substring(0, word.length - 4);
      addCandidate('${stem}ie');
      addCandidate('${stem}y');
    } else if (word.endsWith('ing') && word.length > 4) {
      final stem = word.substring(0, word.length - 3);
      if (_hasDoubledFinalConsonant(stem)) {
        addCandidate(stem);
        addCandidate(stem.substring(0, stem.length - 1));
      } else {
        addCandidate('${stem}e');
        addCandidate(stem);
      }
    }

    if (word.endsWith('ier') && word.length > 4) {
      addCandidate('${word.substring(0, word.length - 3)}y');
    } else if (word.endsWith('er') && word.length > 4) {
      final stem = word.substring(0, word.length - 2);
      if (_hasDoubledFinalConsonant(stem)) {
        addCandidate(stem);
        addCandidate(stem.substring(0, stem.length - 1));
      } else {
        addCandidate('${stem}e');
        addCandidate(stem);
      }
    }

    if (word.endsWith('iest') && word.length > 5) {
      addCandidate('${word.substring(0, word.length - 4)}y');
    } else if (word.endsWith('est') && word.length > 4) {
      final stem = word.substring(0, word.length - 3);
      if (_hasDoubledFinalConsonant(stem)) {
        addCandidate(stem);
        addCandidate(stem.substring(0, stem.length - 1));
      } else {
        addCandidate('${stem}e');
        addCandidate(stem);
      }
    }

    if (word.endsWith('ily') && word.length > 4) {
      addCandidate('${word.substring(0, word.length - 3)}y');
    } else if (word.endsWith('ly') && word.length > 4) {
      final stem = word.substring(0, word.length - 2);
      addCandidate(stem);
      addCandidate('${stem}e');
      if (word.codeUnitAt(word.length - 3) != 108) {
        addCandidate('${word.substring(0, word.length - 1)}e');
      }
    }
  }

  static bool _hasDoubledFinalConsonant(String stem) {
    if (stem.length < 3) {
      return false;
    }
    final last = stem.codeUnitAt(stem.length - 1);
    final prev = stem.codeUnitAt(stem.length - 2);
    if (last != prev) {
      return false;
    }
    const vowels = <int>{97, 101, 105, 111, 117, 121};
    return last >= 97 && last <= 122 && !vowels.contains(last);
  }

  Future<void> _ensureLoaded() {
    if (_entries != null) {
      return Future<void>.value();
    }
    return _loadFuture ??= _loadDictionary();
  }

  Future<void> _loadDictionary() async {
    try {
      final loader = assetLoader;
      final bytes = loader != null
          ? await loader()
          : await _loadDefaultAssetBytes();
      _entries = await compute(_decodeAndParseGzipTsv, bytes);
    } on Object {
      _loadFuture = null;
    }
  }

  static Future<Uint8List> _loadDefaultAssetBytes() async {
    final data = await rootBundle.load(assetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<OfflineDictionaryEntry?> lookup(String query) async {
    final normalized = normalizeQuery(query);
    if (normalized.isEmpty) {
      return null;
    }
    await _ensureLoaded();
    final entries = _entries;
    if (entries == null || entries.isEmpty) {
      return null;
    }
    final candidates = resolveCandidateLemmas(normalized);
    for (final candidate in candidates) {
      final rawTail = entries[candidate];
      if (rawTail == null) {
        continue;
      }
      final parsed = _parseTail(candidate, rawTail);
      if (parsed != null && parsed.suggestions.isNotEmpty) {
        return parsed;
      }
    }
    return null;
  }

  static OfflineDictionaryEntry? _parseTail(String lemma, String tail) {
    final tabIndex = tail.indexOf('\t');
    if (tabIndex < 0) {
      return null;
    }
    final rawIpa = tail.substring(0, tabIndex).trim();
    final transcription = rawIpa.isEmpty ? null : rawIpa;
    final rawSenses = tail.substring(tabIndex + 1).trim();
    if (rawSenses.isEmpty) {
      return null;
    }

    final suggestions = <VocabTranslationSuggestion>[];
    final seen = <String>{};

    for (final rawSense in rawSenses.split(';')) {
      if (suggestions.length >= maxSuggestions) {
        break;
      }
      final sense = rawSense.trim();
      if (sense.isEmpty) {
        continue;
      }
      String? partOfSpeech;
      var translationsPart = sense;
      final colonIndex = sense.indexOf(':');
      if (colonIndex > 0) {
        final maybePos = sense.substring(0, colonIndex).trim().toLowerCase();
        if (_knownPosTags.contains(maybePos)) {
          partOfSpeech = maybePos;
          translationsPart = sense.substring(colonIndex + 1);
        }
      }
      for (final rawTranslation in translationsPart.split('|')) {
        if (suggestions.length >= maxSuggestions) {
          break;
        }
        final translation = rawTranslation.trim();
        if (translation.isEmpty) {
          continue;
        }
        if (seen.add(translation.toLowerCase())) {
          suggestions.add(
            VocabTranslationSuggestion(
              translation: translation,
              partOfSpeech: partOfSpeech,
            ),
          );
        }
      }
    }

    if (suggestions.isEmpty) {
      return null;
    }

    return OfflineDictionaryEntry(
      lemma: lemma,
      transcription: transcription,
      suggestions: List<VocabTranslationSuggestion>.unmodifiable(suggestions),
    );
  }
}
