import 'package:flutter/foundation.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';

@immutable
sealed class const VocabState();

final class const VocabLoading() extends VocabState;

final class const VocabError({required final AppFailure failure})
    extends VocabState;

final class const VocabLoaded({
  required final VocabListSnapshot snapshot,
  required final DateTime nowUtc,
  final VocabFilter selectedFilter = VocabFilter.due,
  final String searchQuery = '',
  final bool isRefreshing = false,
  final bool isSubmittingWord = false,
  final String? deletingWordId,
  final String? wordError,
  final String? translationError,
  final String? formError,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends VocabState {
  int get dueCount => snapshot.dueItems(nowUtc).length;

  List<VocabItemDomainModel> get visibleItems {
    final filtered = snapshot.itemsForFilter(selectedFilter, nowUtc);
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return filtered;
    }
    return List<VocabItemDomainModel>.unmodifiable([
      for (final item in filtered)
        if (_matchesQuery(item, query)) item,
    ]);
  }

  static bool _matchesQuery(VocabItemDomainModel item, String query) {
    if (item.word.toLowerCase().contains(query) ||
        item.translation.toLowerCase().contains(query)) {
      return true;
    }
    final contextSentence = item.contextSentence;
    return contextSentence != null &&
        contextSentence.toLowerCase().contains(query);
  }

  VocabLoaded copyWith({
    VocabListSnapshot? snapshot,
    DateTime? nowUtc,
    VocabFilter? selectedFilter,
    String? searchQuery,
    bool? isRefreshing,
    bool? isSubmittingWord,
    String? deletingWordId,
    bool clearDeletingWordId = false,
    String? wordError,
    bool clearWordError = false,
    String? translationError,
    bool clearTranslationError = false,
    String? formError,
    bool clearFormError = false,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    int? bannerTick,
  }) => VocabLoaded(
    snapshot: snapshot ?? this.snapshot,
    nowUtc: nowUtc ?? this.nowUtc,
    selectedFilter: selectedFilter ?? this.selectedFilter,
    searchQuery: searchQuery ?? this.searchQuery,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isSubmittingWord: isSubmittingWord ?? this.isSubmittingWord,
    deletingWordId: clearDeletingWordId
        ? null
        : (deletingWordId ?? this.deletingWordId),
    wordError: clearWordError ? null : (wordError ?? this.wordError),
    translationError: clearTranslationError
        ? null
        : (translationError ?? this.translationError),
    formError: clearFormError ? null : (formError ?? this.formError),
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    bannerTick: bannerTick ?? this.bannerTick,
  );
}
