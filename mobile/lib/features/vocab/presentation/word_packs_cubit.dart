import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/word_pack_catalog.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/word_packs_state.dart';

final class WordPacksCubit(
  final VocabRepository _vocabRepository,
  final UuidV7 _uuidV7,
) extends Cubit<WordPacksState> {
  this : super(const WordPacksState()) {
    _initialLoadFuture = _fetchSavedWords();
  }

  Future<void>? _initialLoadFuture;
  int _loadEpoch = 0;

  Future<void> load({bool forceRefresh = false}) {
    if (!forceRefresh) {
      final existing = _initialLoadFuture;
      if (existing != null) {
        return existing;
      }
    }
    return _fetchSavedWords(showLoading: state.savedWords.isEmpty);
  }

  Future<void> _fetchSavedWords({bool showLoading = true}) async {
    final epoch = ++_loadEpoch;
    if (showLoading && !state.isLoading) {
      emit(state.copyWith(isLoading: true, clearLoadError: true));
    }
    final result = await _vocabRepository.loadVocab();
    if (isClosed || epoch != _loadEpoch) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        final saved = Set<String>.unmodifiable(<String>{
          for (final item in value.items)
            WordPacksState.normalizeWord(item.word),
        });
        final filteredSelection = state.activePack == null
            ? state.selectedWords
            : Set<String>.unmodifiable(<String>{
                for (final word in state.selectedWords)
                  if (!saved.contains(word)) word,
              });
        emit(
          state.copyWith(
            isLoading: false,
            clearLoadError: true,
            savedWords: saved,
            selectedWords: filteredSelection,
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(isLoading: false, loadError: failure));
    }
  }

  void openPack(WordPackDefinition pack) {
    final initialSelection = Set<String>.unmodifiable(<String>{
      for (final entry in pack.entries)
        if (!state.isWordSaved(entry.word))
          WordPacksState.normalizeWord(entry.word),
    });
    emit(
      state.copyWith(
        activePack: pack,
        selectedWords: initialSelection,
        clearLastAddedCount: true,
        clearSaveError: true,
      ),
    );
  }

  void closePack() {
    emit(
      state.copyWith(
        clearActivePack: true,
        selectedWords: const <String>{},
        clearSaveError: true,
      ),
    );
  }

  void toggleWord(String word) {
    if (state.isSaving) {
      return;
    }
    final normalized = WordPacksState.normalizeWord(word);
    if (normalized.isEmpty || state.savedWords.contains(normalized)) {
      return;
    }
    final nextSelected = Set<String>.of(state.selectedWords);
    if (!nextSelected.add(normalized)) {
      nextSelected.remove(normalized);
    }
    emit(
      state.copyWith(
        selectedWords: Set<String>.unmodifiable(nextSelected),
        clearSaveError: true,
      ),
    );
  }

  void selectAllInActivePack() {
    if (state.isSaving) {
      return;
    }
    final pack = state.activePack;
    if (pack == null) {
      return;
    }
    final allUnsaved = Set<String>.unmodifiable(<String>{
      for (final entry in pack.entries)
        if (!state.isWordSaved(entry.word))
          WordPacksState.normalizeWord(entry.word),
    });
    emit(state.copyWith(selectedWords: allUnsaved, clearSaveError: true));
  }

  void deselectAllInActivePack() {
    if (state.isSaving) {
      return;
    }
    emit(state.copyWith(selectedWords: const <String>{}, clearSaveError: true));
  }

  void dismissNotice() {
    emit(state.copyWith(clearLastAddedCount: true, clearSaveError: true));
  }

  Future<int> addSelectedWords() async {
    if (state.isSaving) {
      return 0;
    }
    final pack = state.activePack;
    if (pack == null) {
      return 0;
    }
    final entriesToSave = <WordPackEntry>[
      for (final entry in pack.entries)
        if (!state.isWordSaved(entry.word) && state.isWordSelected(entry.word))
          entry,
    ];
    if (entriesToSave.isEmpty) {
      return 0;
    }

    emit(
      state.copyWith(
        isSaving: true,
        clearLastAddedCount: true,
        clearSaveError: true,
      ),
    );

    final updatedSaved = Set<String>.of(state.savedWords);
    final remainingSelected = Set<String>.of(state.selectedWords);
    var addedCount = 0;
    AppFailure? lastFailure;

    for (final entry in entriesToSave) {
      if (isClosed) {
        return addedCount;
      }
      final normalized = WordPacksState.normalizeWord(entry.word);
      final result = await _vocabRepository.addWord(
        word: entry.word,
        translation: entry.translation,
        contextSentence: entry.contextSentence,
        idempotencyKey: _uuidV7.generate(),
      );
      if (isClosed) {
        return addedCount;
      }
      switch (result) {
        case Ok():
          updatedSaved.add(normalized);
          remainingSelected.remove(normalized);
          addedCount++;
        case Err(:final failure):
          if (failure.errorCode == 'VOCAB_ALREADY_EXISTS') {
            updatedSaved.add(normalized);
            remainingSelected.remove(normalized);
          } else {
            lastFailure = failure;
          }
      }
    }

    emit(
      state.copyWith(
        savedWords: Set<String>.unmodifiable(updatedSaved),
        selectedWords: Set<String>.unmodifiable(remainingSelected),
        isSaving: false,
        lastAddedCount: addedCount > 0 ? addedCount : null,
        clearLastAddedCount: addedCount == 0,
        saveError: lastFailure,
        clearSaveError: lastFailure == null,
      ),
    );
    return addedCount;
  }
}
