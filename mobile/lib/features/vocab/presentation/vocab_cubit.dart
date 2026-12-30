import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_state.dart';

final class VocabCubit(
  final VocabRepository _repository,
  final UuidV7 _uuidV7, {
  DateTime Function()? nowUtcProvider,
}) extends Cubit<VocabState> {
  this : super(const VocabLoading());

  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;

  String? _draftKey;
  String? _draftWord;
  String? _draftTranslation;
  String? _draftContext;
  String? _editDraftKey;
  String? _editDraftSignature;
  String? _deleteDraftKey;
  String? _deleteDraftVocabId;
  int _loadEpoch = 0;

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  bool get supportsWordCrud => _repository is VocabCrudPort;

  Future<void> load({bool silent = false}) async {
    final epoch = ++_loadEpoch;
    final previous = state;
    if (!silent || previous is! VocabLoaded) {
      emit(const VocabLoading());
    } else {
      emit(previous.copyWith(isRefreshing: true));
    }

    final result = await _repository.loadVocab();
    if (isClosed || epoch != _loadEpoch) {
      return;
    }

    final nowUtc = _nowUtcProvider();
    switch (result) {
      case Ok(:final value):
        final selectedFilter = previous is VocabLoaded
            ? previous.selectedFilter
            : VocabFilter.due;
        final searchQuery = previous is VocabLoaded ? previous.searchQuery : '';
        emit(
          VocabLoaded(
            snapshot: value,
            nowUtc: nowUtc,
            selectedFilter: selectedFilter,
            searchQuery: searchQuery,
          ),
        );
      case Err(:final failure):
        if (previous is VocabLoaded) {
          emit(
            previous.copyWith(
              isRefreshing: false,
              bannerFailure: failure,
              bannerTick: previous.bannerTick + 1,
            ),
          );
          return;
        }
        emit(VocabError(failure: failure));
    }
  }

  void selectFilter(VocabFilter filter) {
    if (state case final VocabLoaded loaded) {
      if (loaded.selectedFilter == filter) {
        return;
      }
      emit(loaded.copyWith(selectedFilter: filter, nowUtc: _nowUtcProvider()));
    }
  }

  void setSearchQuery(String query) {
    if (state case final VocabLoaded loaded) {
      if (loaded.searchQuery == query) {
        return;
      }
      emit(loaded.copyWith(searchQuery: query));
    }
  }

  void clearDraftErrors() {
    if (state case final VocabLoaded loaded) {
      emit(
        loaded.copyWith(
          clearWordError: true,
          clearTranslationError: true,
          clearFormError: true,
        ),
      );
    }
  }

  void clearBannerFailure() {
    if (state case final VocabLoaded loaded) {
      if (loaded.bannerFailure == null) {
        return;
      }
      emit(loaded.copyWith(clearBannerFailure: true));
    }
  }

  Future<bool> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String emptyWordMessage,
    required String wordTooLongMessage,
    required String emptyTranslationMessage,
    required String translationTooLongMessage,
  }) async {
    final current = state;
    if (current is! VocabLoaded || current.isSubmittingWord) {
      return false;
    }

    final trimmedWord = word.trim();
    final trimmedTranslation = translation.trim();
    final rawContext = contextSentence?.trim();
    final normalizedContext = rawContext != null && rawContext.isNotEmpty
        ? (rawContext.length > 500 ? rawContext.substring(0, 500) : rawContext)
        : null;

    String? wordError;
    if (trimmedWord.isEmpty) {
      wordError = emptyWordMessage;
    } else if (trimmedWord.length > 120) {
      wordError = wordTooLongMessage;
    }

    String? translationError;
    if (trimmedTranslation.isEmpty) {
      translationError = emptyTranslationMessage;
    } else if (trimmedTranslation.length > 200) {
      translationError = translationTooLongMessage;
    }

    if (wordError != null || translationError != null) {
      emit(
        current.copyWith(
          wordError: wordError,
          clearWordError: wordError == null,
          translationError: translationError,
          clearTranslationError: translationError == null,
          clearFormError: true,
        ),
      );
      return false;
    }

    if (_draftKey == null ||
        _draftWord != trimmedWord ||
        _draftTranslation != trimmedTranslation ||
        _draftContext != normalizedContext) {
      _draftKey = _uuidV7.generate();
      _draftWord = trimmedWord;
      _draftTranslation = trimmedTranslation;
      _draftContext = normalizedContext;
    }

    emit(
      current.copyWith(
        isSubmittingWord: true,
        clearWordError: true,
        clearTranslationError: true,
        clearFormError: true,
      ),
    );

    final result = await _repository.addWord(
      word: trimmedWord,
      translation: trimmedTranslation,
      contextSentence: normalizedContext,
      idempotencyKey: _draftKey ?? _uuidV7.generate(),
    );
    if (isClosed) {
      return false;
    }

    final latest = state;
    if (latest is! VocabLoaded) {
      return false;
    }

    switch (result) {
      case Ok(:final value):
        _draftKey = null;
        _draftWord = null;
        _draftTranslation = null;
        _draftContext = null;
        final nextItems = List<VocabItemDomainModel>.unmodifiable([
          value.item,
          for (final existing in latest.snapshot.items)
            if (existing.id != value.item.id &&
                existing.word.toLowerCase() != value.item.word.toLowerCase())
              existing,
        ]);
        emit(
          latest.copyWith(
            snapshot: VocabListSnapshot(
              items: nextItems,
              total: nextItems.length,
              isFromCache: latest.snapshot.isFromCache || value.stagedOffline,
            ),
            nowUtc: _nowUtcProvider(),
            isSubmittingWord: false,
            clearWordError: true,
            clearTranslationError: true,
            clearFormError: true,
          ),
        );
        return true;
      case Err(:final failure):
        if (failure.clientAction == ClientAction.showInline) {
          String? inlineWordError;
          String? inlineTranslationError;
          String? inlineFormError;
          for (final detail in failure.details) {
            if (detail.field == 'word') {
              inlineWordError = detail.issue;
            } else if (detail.field == 'translation') {
              inlineTranslationError = detail.issue;
            } else {
              inlineFormError = detail.issue;
            }
          }
          if (inlineWordError == null &&
              inlineTranslationError == null &&
              inlineFormError == null) {
            if (failure.errorCode == 'VOCAB_ALREADY_EXISTS') {
              inlineWordError = failure.uiMessageRu;
            } else {
              inlineFormError = failure.uiMessageRu;
            }
          }
          emit(
            latest.copyWith(
              isSubmittingWord: false,
              wordError: inlineWordError,
              clearWordError: inlineWordError == null,
              translationError: inlineTranslationError,
              clearTranslationError: inlineTranslationError == null,
              formError: inlineFormError,
              clearFormError: inlineFormError == null,
            ),
          );
          return false;
        }

        emit(
          latest.copyWith(
            isSubmittingWord: false,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
        return false;
    }
  }

  Future<bool> editWord({
    required VocabItemDomainModel original,
    required String word,
    required String translation,
    String? contextSentence,
    required String emptyWordMessage,
    required String wordTooLongMessage,
    required String emptyTranslationMessage,
    required String translationTooLongMessage,
  }) async {
    final current = state;
    final VocabCrudPort? crudRepo = switch (_repository) {
      final VocabCrudPort port => port,
      _ => null,
    };
    if (current is! VocabLoaded ||
        current.isSubmittingWord ||
        crudRepo == null) {
      return false;
    }

    final trimmedWord = word.trim();
    final trimmedTranslation = translation.trim();
    final rawContext = contextSentence?.trim();
    final normalizedContext = rawContext != null && rawContext.isNotEmpty
        ? (rawContext.length > 500 ? rawContext.substring(0, 500) : rawContext)
        : null;

    String? wordError;
    if (trimmedWord.isEmpty) {
      wordError = emptyWordMessage;
    } else if (trimmedWord.length > 120) {
      wordError = wordTooLongMessage;
    }

    String? translationError;
    if (trimmedTranslation.isEmpty) {
      translationError = emptyTranslationMessage;
    } else if (trimmedTranslation.length > 200) {
      translationError = translationTooLongMessage;
    }

    if (wordError != null || translationError != null) {
      emit(
        current.copyWith(
          wordError: wordError,
          clearWordError: wordError == null,
          translationError: translationError,
          clearTranslationError: translationError == null,
          clearFormError: true,
        ),
      );
      return false;
    }

    final originalWord = original.word.trim();
    final originalTranslation = original.translation.trim();
    final rawOriginalContext = original.contextSentence?.trim();
    final originalContext =
        rawOriginalContext != null && rawOriginalContext.isNotEmpty
        ? rawOriginalContext
        : null;

    final wordChanged = trimmedWord != originalWord;
    final translationChanged = trimmedTranslation != originalTranslation;
    final clearContext = originalContext != null && normalizedContext == null;
    final contextChanged =
        !clearContext && normalizedContext != originalContext;

    if (!wordChanged &&
        !translationChanged &&
        !contextChanged &&
        !clearContext) {
      clearDraftErrors();
      return true;
    }

    final signature =
        '${original.id}|$trimmedWord|$trimmedTranslation|${normalizedContext ?? ''}|$clearContext';
    if (_editDraftKey == null || _editDraftSignature != signature) {
      _editDraftKey = _uuidV7.generate();
      _editDraftSignature = signature;
    }

    emit(
      current.copyWith(
        isSubmittingWord: true,
        clearWordError: true,
        clearTranslationError: true,
        clearFormError: true,
      ),
    );

    final result = await crudRepo.updateWord(
      vocabId: original.id,
      word: wordChanged ? trimmedWord : null,
      translation: translationChanged ? trimmedTranslation : null,
      contextSentence: contextChanged ? normalizedContext : null,
      clearContextSentence: clearContext,
      idempotencyKey: _editDraftKey ?? _uuidV7.generate(),
    );
    if (isClosed) {
      return false;
    }

    final latest = state;
    if (latest is! VocabLoaded) {
      return false;
    }

    switch (result) {
      case Ok(:final value):
        _editDraftKey = null;
        _editDraftSignature = null;
        final nextItems = List<VocabItemDomainModel>.unmodifiable([
          for (final existing in latest.snapshot.items)
            if (existing.id == original.id || existing.id == value.id)
              value
            else if (existing.word.toLowerCase() != value.word.toLowerCase())
              existing,
        ]);
        emit(
          latest.copyWith(
            snapshot: VocabListSnapshot(
              items: nextItems,
              total: nextItems.length,
              isFromCache: latest.snapshot.isFromCache,
            ),
            nowUtc: _nowUtcProvider(),
            isSubmittingWord: false,
            clearWordError: true,
            clearTranslationError: true,
            clearFormError: true,
          ),
        );
        return true;
      case Err(:final failure):
        if (failure.clientAction == ClientAction.showInline) {
          String? inlineWordError;
          String? inlineTranslationError;
          String? inlineFormError;
          for (final detail in failure.details) {
            if (detail.field == 'word') {
              inlineWordError = detail.issue;
            } else if (detail.field == 'translation') {
              inlineTranslationError = detail.issue;
            } else {
              inlineFormError = detail.issue;
            }
          }
          if (inlineWordError == null &&
              inlineTranslationError == null &&
              inlineFormError == null) {
            if (failure.errorCode == 'VOCAB_ALREADY_EXISTS') {
              inlineWordError = failure.uiMessageRu;
            } else {
              inlineFormError = failure.uiMessageRu;
            }
          }
          emit(
            latest.copyWith(
              isSubmittingWord: false,
              wordError: inlineWordError,
              clearWordError: inlineWordError == null,
              translationError: inlineTranslationError,
              clearTranslationError: inlineTranslationError == null,
              formError: inlineFormError,
              clearFormError: inlineFormError == null,
            ),
          );
          return false;
        }

        emit(
          latest.copyWith(
            isSubmittingWord: false,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
        return false;
    }
  }

  Future<bool> deleteWord(String vocabId) async {
    final current = state;
    final VocabCrudPort? crudRepo = switch (_repository) {
      final VocabCrudPort port => port,
      _ => null,
    };
    if (current is! VocabLoaded ||
        current.deletingWordId != null ||
        crudRepo == null) {
      return false;
    }

    if (_deleteDraftKey == null || _deleteDraftVocabId != vocabId) {
      _deleteDraftKey = _uuidV7.generate();
      _deleteDraftVocabId = vocabId;
    }

    emit(current.copyWith(deletingWordId: vocabId));

    final result = await crudRepo.deleteWord(
      vocabId: vocabId,
      idempotencyKey: _deleteDraftKey ?? _uuidV7.generate(),
    );
    if (isClosed) {
      return false;
    }

    final latest = state;
    if (latest is! VocabLoaded) {
      return false;
    }

    switch (result) {
      case Ok():
        _deleteDraftKey = null;
        _deleteDraftVocabId = null;
        final nextItems = List<VocabItemDomainModel>.unmodifiable([
          for (final existing in latest.snapshot.items)
            if (existing.id != vocabId) existing,
        ]);
        emit(
          latest.copyWith(
            snapshot: VocabListSnapshot(
              items: nextItems,
              total: nextItems.length,
              isFromCache: latest.snapshot.isFromCache,
            ),
            nowUtc: _nowUtcProvider(),
            clearDeletingWordId: true,
          ),
        );
        return true;
      case Err(:final failure):
        emit(
          latest.copyWith(
            clearDeletingWordId: true,
            bannerFailure: failure,
            bannerTick: latest.bannerTick + 1,
          ),
        );
        return false;
    }
  }
}
