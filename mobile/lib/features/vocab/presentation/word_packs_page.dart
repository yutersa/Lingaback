import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/features/vocab/domain/word_pack_catalog.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/word_packs_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/word_packs_state.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const WordPacksPage({
  final SpeechSynthesizer? speechSynthesizer,
  super.key,
}) extends StatefulWidget {
  @override
  State<WordPacksPage> createState() => _WordPacksPageState();
}

final class _WordPacksPageState() extends State<WordPacksPage> {
  SpeechSynthesizer? _activeSpeechSynthesizer;
  String? _speakingWord;
  int _speechGeneration = 0;
  bool _addedAnyWords = false;

  SpeechSynthesizer? _resolveSpeechSynthesizer() {
    if (widget.speechSynthesizer case final synth?) {
      return synth;
    }
    try {
      return context.read<SpeechSynthesizer>();
    } on Object {
      return null;
    }
  }

  @override
  void dispose() {
    _stopSpeaking(updateState: false);
    super.dispose();
  }

  void _stopSpeaking({bool updateState = true}) {
    _speechGeneration++;
    final synth = _activeSpeechSynthesizer ?? widget.speechSynthesizer;
    if (synth != null) {
      unawaited(synth.stop());
    }
    if (updateState && _speakingWord != null && mounted) {
      setState(() {
        _speakingWord = null;
      });
    } else {
      _speakingWord = null;
    }
  }

  Future<void> _toggleSpeakWord(String word) async {
    final synth = _resolveSpeechSynthesizer();
    if (synth == null) {
      return;
    }
    _activeSpeechSynthesizer = synth;
    if (_speakingWord == word) {
      _stopSpeaking();
      return;
    }
    final generation = ++_speechGeneration;
    setState(() {
      _speakingWord = word;
    });
    await synth.stop();
    if (!mounted || generation != _speechGeneration) {
      return;
    }
    try {
      await synth.speak(word);
    } on Object {
      await Future<void>.value();
    }
    if (mounted && generation == _speechGeneration && _speakingWord == word) {
      setState(() {
        _speakingWord = null;
      });
    }
  }

  void _handleBack(WordPacksState state) {
    _stopSpeaking();
    if (state.activePack != null) {
      context.read<WordPacksCubit>().closePack();
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_addedAnyWords);
      return;
    }
    try {
      context.go(AppRoutes.vocab);
    } on Object {
      return;
    }
  }

  Future<void> _handleAddSelected(WordPacksCubit cubit) async {
    final added = await cubit.addSelectedWords();
    if (!mounted) {
      return;
    }
    if (added > 0) {
      _addedAnyWords = true;
      AppHaptics.success();
    } else if (cubit.state.saveError != null) {
      AppHaptics.error();
    }
  }

  static (SemanticCluster, SemanticGlyphShape) _visualForPack(WordPackId id) =>
      switch (id) {
        WordPackId.travel => (SemanticCluster.sky, SemanticGlyphShape.cloud),
        WordPackId.techIt => (
          SemanticCluster.mint,
          SemanticGlyphShape.roundedHexagon,
        ),
        WordPackId.phrasalVerbs => (
          SemanticCluster.amber,
          SemanticGlyphShape.zigzag,
        ),
        WordPackId.falseFriends => (
          SemanticCluster.coral,
          SemanticGlyphShape.butterfly,
        ),
        WordPackId.workEmail => (
          SemanticCluster.sky,
          SemanticGlyphShape.squircle,
        ),
        WordPackId.spokenEnglish => (
          SemanticCluster.mint,
          SemanticGlyphShape.flower,
        ),
      };

  static String _titleForPack(AppLocalizations l10n, WordPackId id) =>
      switch (id) {
        WordPackId.travel => l10n.vocabPackTravelTitle,
        WordPackId.techIt => l10n.vocabPackItTitle,
        WordPackId.phrasalVerbs => l10n.vocabPackPhrasalTitle,
        WordPackId.falseFriends => l10n.vocabPackFalseFriendsTitle,
        WordPackId.workEmail => l10n.vocabPackWorkTitle,
        WordPackId.spokenEnglish => l10n.vocabPackSpokenTitle,
      };

  static String _descForPack(AppLocalizations l10n, WordPackId id) =>
      switch (id) {
        WordPackId.travel => l10n.vocabPackTravelDesc,
        WordPackId.techIt => l10n.vocabPackItDesc,
        WordPackId.phrasalVerbs => l10n.vocabPackPhrasalDesc,
        WordPackId.falseFriends => l10n.vocabPackFalseFriendsDesc,
        WordPackId.workEmail => l10n.vocabPackWorkDesc,
        WordPackId.spokenEnglish => l10n.vocabPackSpokenDesc,
      };

  @override
  Widget build(BuildContext context) {
    final hasSpeech = _resolveSpeechSynthesizer() != null;

    return BlocBuilder<WordPacksCubit, WordPacksState>(
      builder: (context, state) {
        final activePack = state.activePack;
        return PopScope(
          canPop: activePack == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && activePack != null) {
              _stopSpeaking();
              context.read<WordPacksCubit>().closePack();
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: activePack == null
                  ? _buildCatalogView(context, state)
                  : _buildDetailView(
                      context,
                      state: state,
                      pack: activePack,
                      hasSpeech: hasSpeech,
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCatalogView(BuildContext context, WordPacksState state) {
    final l10n = context.l10n;
    final cubit = context.read<WordPacksCubit>();
    final loadFailure = state.loadError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Row(
            children: [
              DarkUtilityIconButton(
                icon: AppIcons.arrowLeft,
                size: 42,
                tooltip: l10n.readingBackTooltip,
                semanticsLabel: l10n.readingBackTooltip,
                onPressed: () => _handleBack(state),
              ),
            ],
          ),
        ),
        if (state.lastAddedCount case final addedCount?)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: _PackFeedbackBanner(
              message: l10n.vocabPacksAddedNotice(addedCount),
              closeLabel: l10n.actionClose,
              onDismiss: cubit.dismissNotice,
            ),
          ),
        Expanded(
          child: state.isLoading
              ? const EditorialLoadingState()
              : loadFailure != null && state.savedWords.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfacePrimary,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SemanticGlyph(
                              cluster: SemanticCluster.coral,
                              shape: SemanticGlyphShape.concaveSail,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              loadFailure.uiMessageRu,
                              style: AppTypography.subtitle,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            PrimaryPillButton(
                              label: l10n.actionRetry,
                              margin: EdgeInsets.zero,
                              onPressed: () =>
                                  unawaited(cubit.load(forceRefresh: true)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                  children: [
                    Text(l10n.vocabPacksPageTitle, style: AppTypography.h1),
                    const SizedBox(height: 8),
                    Text(
                      l10n.vocabPacksPageSubtitle,
                      style: AppTypography.subtitle,
                    ),
                    const SizedBox(height: 22),
                    for (var i = 0; i < wordPackCatalog.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      _buildPackCard(context, state, wordPackCatalog[i]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildPackCard(
    BuildContext context,
    WordPacksState state,
    WordPackDefinition pack,
  ) {
    final l10n = context.l10n;
    final (cluster, shape) = _visualForPack(pack.id);
    final savedCount = state.savedCountFor(pack);
    final totalCount = pack.entries.length;
    final isComplete = savedCount >= totalCount && totalCount > 0;
    final title = _titleForPack(l10n, pack.id);
    final description = _descForPack(l10n, pack.id);

    return Material(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          AppHaptics.lightTap();
          context.read<WordPacksCubit>().openPack(pack);
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              SemanticGlyph(cluster: cluster, shape: shape, size: 52),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          pack.cefrRange,
                          style: AppTypography.tabular(AppTypography.eyebrow)
                              .copyWith(color: cluster.accent),
                        ),
                        const Spacer(),
                        DecoratedBox(
                          decoration: ShapeDecoration(
                            color: isComplete
                                ? SemanticCluster.mint.chipFill
                                : AppColors.surfaceMattePill,
                            shape: const StadiumBorder(),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            child: Text(
                              '$savedCount/$totalCount',
                              style: AppTypography.tabular(AppTypography.micro)
                                  .copyWith(
                                    color: isComplete
                                        ? SemanticCluster.mint.accent
                                        : AppColors.inkSecondary,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h2.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.vocabPacksWordCount(totalCount),
                      style: AppTypography.tabular(AppTypography.meta),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                AppIcons.arrowRight,
                size: 18,
                color: AppColors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailView(
    BuildContext context, {
    required WordPacksState state,
    required WordPackDefinition pack,
    required bool hasSpeech,
  }) {
    final l10n = context.l10n;
    final cubit = context.read<WordPacksCubit>();
    final (cluster, _) = _visualForPack(pack.id);
    final title = _titleForPack(l10n, pack.id);
    final description = _descForPack(l10n, pack.id);
    final allSaved = state.allSavedInActivePack;
    final allSelected = state.allSelectedInActivePack;
    final selectedCount = state.selectedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Row(
            children: [
              DarkUtilityIconButton(
                icon: AppIcons.arrowLeft,
                size: 42,
                tooltip: l10n.readingBackTooltip,
                semanticsLabel: l10n.readingBackTooltip,
                onPressed: () => _handleBack(state),
              ),
              const Spacer(),
              if (!allSaved)
                _SelectionTogglePill(
                  label: allSelected
                      ? l10n.vocabPacksDeselectAll
                      : l10n.vocabPacksSelectAll,
                  onTap: state.isSaving
                      ? null
                      : () {
                          AppHaptics.selection();
                          if (allSelected) {
                            cubit.deselectAllInActivePack();
                          } else {
                            cubit.selectAllInActivePack();
                          }
                        },
                ),
            ],
          ),
        ),
        if (state.lastAddedCount case final addedCount?)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: _PackFeedbackBanner(
              message: l10n.vocabPacksAddedNotice(addedCount),
              closeLabel: l10n.actionClose,
              onDismiss: cubit.dismissNotice,
            ),
          ),
        if (state.saveError case final failure?)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: EditorialFormErrorNotice(message: failure.uiMessageRu),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(
                pack.cefrRange,
                style: AppTypography.tabular(AppTypography.eyebrow)
                    .copyWith(color: cluster.accent),
              ),
              const SizedBox(height: 6),
              Text(title, style: AppTypography.h1),
              const SizedBox(height: 6),
              Text(description, style: AppTypography.subtitle),
              const SizedBox(height: 18),
              for (var i = 0; i < pack.entries.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _WordPackRow(
                  entry: pack.entries[i],
                  cluster: cluster,
                  saved: state.isWordSaved(pack.entries[i].word),
                  selected: state.isWordSelected(pack.entries[i].word),
                  isSpeaking: _speakingWord == pack.entries[i].word,
                  showSpeakButton: hasSpeech,
                  onToggle: () {
                    AppHaptics.selection();
                    cubit.toggleWord(pack.entries[i].word);
                  },
                  onSpeak: hasSpeech
                      ? () => unawaited(_toggleSpeakWord(pack.entries[i].word))
                      : null,
                ),
              ],
            ],
          ),
        ),
        ColoredBox(
          color: AppColors.canvas,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: PrimaryPillButton(
              label: allSaved
                  ? l10n.vocabPacksAllSavedLabel
                  : l10n.vocabPacksAddSelectedAction(selectedCount),
              isLoading: state.isSaving,
              margin: EdgeInsets.zero,
              onPressed: allSaved || selectedCount == 0 || state.isSaving
                  ? null
                  : () => unawaited(_handleAddSelected(cubit)),
            ),
          ),
        ),
      ],
    );
  }
}

final class const _SelectionTogglePill({
  required final String label,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    child: Material(
      color: AppColors.surfaceMattePill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTypography.meta.copyWith(
                  color: onTap != null
                      ? AppColors.inkPrimary
                      : AppColors.inkTertiary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final class const _PackFeedbackBanner({
  required final String message,
  required final String closeLabel,
  required final VoidCallback onDismiss,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(AppRadii.actionRow),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          Icon(
            AppIcons.checkCircle,
            size: 18,
            color: SemanticCluster.mint.accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.meta.copyWith(
                color: AppColors.inkPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          DarkUtilityIconButton(
            icon: AppIcons.x,
            size: 32,
            tooltip: closeLabel,
            semanticsLabel: closeLabel,
            onPressed: onDismiss,
          ),
        ],
      ),
    ),
  );
}

final class const _WordPackRow({
  required final WordPackEntry entry,
  required final SemanticCluster cluster,
  required final bool saved,
  required final bool selected,
  required final bool isSpeaking,
  required final bool showSpeakButton,
  required final VoidCallback onToggle,
  required final VoidCallback? onSpeak,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final backgroundColor = !saved && selected
        ? AppColors.surfaceMattePill
        : AppColors.surfacePrimary;

    return Semantics(
      button: !saved,
      selected: !saved && selected,
      label: '${entry.word}, ${entry.translation}',
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.actionRow),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: saved ? null : onToggle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: _WordSelectionIndicator(
                    cluster: cluster,
                    saved: saved,
                    selected: selected,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            entry.word,
                            style: AppTypography.bodyStrong.copyWith(
                              color: saved
                                  ? AppColors.inkSecondary
                                  : AppColors.inkPrimary,
                            ),
                          ),
                          if (saved)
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
                                  l10n.vocabPacksAlreadySaved,
                                  style: AppTypography.micro.copyWith(
                                    color: AppColors.inkTertiary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.translation,
                        style: AppTypography.caption.copyWith(
                          color: saved
                              ? AppColors.inkTertiary
                              : AppColors.inkBodySoft,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.contextSentence,
                        style: AppTypography.meta.copyWith(
                          color: saved
                              ? AppColors.inkTertiary
                              : AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showSpeakButton) ...[
                  const SizedBox(width: 8),
                  DarkUtilityIconButton(
                    icon: isSpeaking ? AppIcons.stop : AppIcons.speakerHigh,
                    size: 36,
                    outlined: !isSpeaking,
                    tooltip: l10n.vocabSpeakTooltip,
                    semanticsLabel: l10n.vocabSpeakTooltip,
                    onPressed: onSpeak,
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

final class const _WordSelectionIndicator({
  required final SemanticCluster cluster,
  required final bool saved,
  required final bool selected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (saved) {
      return const SizedBox.square(
        dimension: 22,
        child: Center(
          child: Icon(
            AppIcons.checkCircle,
            size: 20,
            color: AppColors.inkTertiary,
          ),
        ),
      );
    }
    return AnimatedContainer(
      duration: AppMotion.chipTransition,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? cluster.chipFill : AppColors.surfaceUtility,
      ),
      child: selected
          ? Center(child: Icon(AppIcons.check, size: 13, color: cluster.accent))
          : null,
    );
  }
}
