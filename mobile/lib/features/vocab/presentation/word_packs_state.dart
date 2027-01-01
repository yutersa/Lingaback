import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/vocab/domain/word_pack_catalog.dart';

final class const WordPacksState({
  final bool isLoading = true,
  final AppFailure? loadError,
  final Set<String> savedWords = const <String>{},
  final WordPackDefinition? activePack,
  final Set<String> selectedWords = const <String>{},
  final bool isSaving = false,
  final int? lastAddedCount,
  final AppFailure? saveError,
}) {
  static String normalizeWord(String word) => word.trim().toLowerCase();

  bool isWordSaved(String word) => savedWords.contains(normalizeWord(word));

  bool isWordSelected(String word) =>
      selectedWords.contains(normalizeWord(word));

  int savedCountFor(WordPackDefinition pack) {
    var count = 0;
    for (final entry in pack.entries) {
      if (isWordSaved(entry.word)) {
        count++;
      }
    }
    return count;
  }

  List<WordPackEntry> get unsavedEntriesInActivePack {
    final pack = activePack;
    if (pack == null) {
      return const <WordPackEntry>[];
    }
    return List<WordPackEntry>.unmodifiable(
      pack.entries.where((entry) => !isWordSaved(entry.word)),
    );
  }

  bool get allSavedInActivePack =>
      activePack != null && unsavedEntriesInActivePack.isEmpty;

  bool get allSelectedInActivePack {
    final unsaved = unsavedEntriesInActivePack;
    if (unsaved.isEmpty) {
      return false;
    }
    return unsaved.every((entry) => isWordSelected(entry.word));
  }

  int get selectedCount {
    var count = 0;
    for (final entry in unsavedEntriesInActivePack) {
      if (isWordSelected(entry.word)) {
        count++;
      }
    }
    return count;
  }

  WordPacksState copyWith({
    bool? isLoading,
    AppFailure? loadError,
    bool clearLoadError = false,
    Set<String>? savedWords,
    WordPackDefinition? activePack,
    bool clearActivePack = false,
    Set<String>? selectedWords,
    bool? isSaving,
    int? lastAddedCount,
    bool clearLastAddedCount = false,
    AppFailure? saveError,
    bool clearSaveError = false,
  }) => WordPacksState(
    isLoading: isLoading ?? this.isLoading,
    loadError: clearLoadError ? null : (loadError ?? this.loadError),
    savedWords: savedWords ?? this.savedWords,
    activePack: clearActivePack ? null : (activePack ?? this.activePack),
    selectedWords: selectedWords ?? this.selectedWords,
    isSaving: isSaving ?? this.isSaving,
    lastAddedCount: clearLastAddedCount
        ? null
        : (lastAddedCount ?? this.lastAddedCount),
    saveError: clearSaveError ? null : (saveError ?? this.saveError),
  );
}
