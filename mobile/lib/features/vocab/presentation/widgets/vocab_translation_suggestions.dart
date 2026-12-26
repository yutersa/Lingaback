import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const VocabTranslationSuggestions({
  required final VocabLookupResult? result,
  required final bool isLoading,
  required final String currentTranslationText,
  required final ValueChanged<String> onToggleTranslation,
  final VoidCallback? onSearchMoreOnline,
  final bool canSearchMoreOnline = false,
  super.key,
}) extends StatelessWidget {
  static String toggleTranslationSelection(
    String currentText,
    String translation,
  ) {
    final trimmedTarget = translation.trim();
    if (trimmedTarget.isEmpty) {
      return currentText;
    }
    final targetLower = trimmedTarget.toLowerCase();
    final existingParts = <String>[
      for (final segment in currentText.split(','))
        if (segment.trim().isNotEmpty) segment.trim(),
    ];
    final hasTarget = existingParts.any(
      (part) => part.toLowerCase() == targetLower,
    );
    if (hasTarget) {
      final remaining = existingParts
          .where((part) => part.toLowerCase() != targetLower)
          .toList(growable: false);
      return remaining.join(', ');
    }
    return [...existingParts, trimmedTarget].join(', ');
  }

  static bool isTranslationSelected(String currentText, String translation) {
    final targetLower = translation.trim().toLowerCase();
    if (targetLower.isEmpty) {
      return false;
    }
    for (final segment in currentText.split(',')) {
      if (segment.trim().toLowerCase() == targetLower) {
        return true;
      }
    }
    return false;
  }

  static String? _localizePos(AppLocalizations l10n, String? rawPos) =>
      switch (rawPos?.trim().toLowerCase()) {
        'n' || 'noun' => l10n.vocabPosNoun,
        'v' || 'verb' => l10n.vocabPosVerb,
        'adj' || 'adjective' => l10n.vocabPosAdj,
        'adv' || 'adverb' => l10n.vocabPosAdv,
        'prep' || 'preposition' => l10n.vocabPosPrep,
        'conj' || 'conjunction' => l10n.vocabPosConj,
        'pron' || 'pronoun' => l10n.vocabPosPron,
        'phr' || 'phrase' => l10n.vocabPosPhrase,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final lookup = result;
    if (!isLoading && lookup == null) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final transcription = lookup?.transcription?.trim();
    final hasTranscription = transcription != null && transcription.isNotEmpty;
    final lemma = lookup?.lemma?.trim();
    final normalizedQuery = lookup?.query.trim().toLowerCase() ?? '';
    final showLemmaHint =
        lemma != null &&
        lemma.isNotEmpty &&
        lemma.toLowerCase() != normalizedQuery;
    final suggestions =
        lookup?.suggestions ?? const <VocabTranslationSuggestion>[];
    final attribution = lookup?.attribution?.trim();
    final hasAttribution = attribution != null && attribution.isNotEmpty;
    final searchMoreCallback = onSearchMoreOnline;
    final showSearchMore =
        !isLoading &&
        canSearchMoreOnline &&
        searchMoreCallback != null &&
        lookup != null &&
        lookup.source == VocabLookupSource.offline;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(AppRadii.actionRow),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.vocabSuggestionsTitle,
                  style: AppTypography.meta.copyWith(
                    color: AppColors.inkSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (hasTranscription)
                  DecoratedBox(
                    decoration: const ShapeDecoration(
                      color: AppColors.surfaceMattePill,
                      shape: StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Text(
                        transcription,
                        style: AppTypography.meta.copyWith(
                          color: AppColors.inkBodySoft,
                        ),
                      ),
                    ),
                  ),
                if (showLemmaHint)
                  Text(
                    l10n.vocabSuggestionsLemmaHint(lemma),
                    style: AppTypography.meta.copyWith(
                      color: SemanticCluster.sky.accent,
                    ),
                  ),
              ],
            ),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final suggestion in suggestions)
                    _SuggestionChip(
                      translation: suggestion.translation,
                      posLabel: _localizePos(l10n, suggestion.partOfSpeech),
                      selected: isTranslationSelected(
                        currentTranslationText,
                        suggestion.translation,
                      ),
                      onTap: () => onToggleTranslation(suggestion.translation),
                    ),
                ],
              ),
            ],
            if (isLoading) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SemanticCluster.sky.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.vocabSuggestionsSearching,
                      style: AppTypography.meta,
                    ),
                  ),
                ],
              ),
            ] else if (lookup != null && suggestions.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l10n.vocabSuggestionsEmpty,
                style: AppTypography.meta.copyWith(
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
            if (showSearchMore) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: _SearchMoreOnlinePill(
                  label: l10n.vocabSuggestionsMoreOnline,
                  onTap: searchMoreCallback,
                ),
              ),
            ],
            if (hasAttribution) ...[
              const SizedBox(height: 8),
              Text(
                attribution,
                style: AppTypography.micro.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: AppColors.inkTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final class const _SuggestionChip({
  required final String translation,
  required final String? posLabel,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pos = posLabel;
    return Semantics(
      button: true,
      selected: selected,
      label: translation,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: AnimatedContainer(
            duration: AppMotion.chipTransition,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: ShapeDecoration(
              color: selected
                  ? SemanticCluster.sky.chipFill
                  : AppColors.surfaceMattePill,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(
                    AppIcons.check,
                    size: 13,
                    color: SemanticCluster.sky.accent,
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    translation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? SemanticCluster.sky.accent
                          : AppColors.inkPrimary,
                    ),
                  ),
                ),
                if (pos != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    pos,
                    style: AppTypography.micro.copyWith(
                      fontWeight: FontWeight.w500,
                      color: selected
                          ? SemanticCluster.sky.accent.withValues(alpha: 0.8)
                          : AppColors.inkTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class const _SearchMoreOnlinePill({
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: AppColors.surfaceMattePill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.globe, size: 13, color: SemanticCluster.sky.accent),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.meta.copyWith(
                  color: SemanticCluster.sky.accent,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
