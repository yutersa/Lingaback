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
  final bool isRefreshing = false,
  final bool isSubmittingWord = false,
  final String? wordError,
  final String? translationError,
  final String? formError,
  final AppFailure? bannerFailure,
  final int bannerTick = 0,
}) extends VocabState {
  int get dueCount => snapshot.dueItems(nowUtc).length;

  List<VocabItemDomainModel> get visibleItems =>
      snapshot.itemsForFilter(selectedFilter, nowUtc);

  VocabLoaded copyWith({
    VocabListSnapshot? snapshot,
    DateTime? nowUtc,
    VocabFilter? selectedFilter,
    bool? isRefreshing,
    bool? isSubmittingWord,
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
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isSubmittingWord: isSubmittingWord ?? this.isSubmittingWord,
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
