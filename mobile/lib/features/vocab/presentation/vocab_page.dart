import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/platform/android_platform_bridge.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_export_formatter.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_state.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/widgets/vocab_translation_suggestions.dart';

final class const VocabPage({
  final SpeechSynthesizer? speechSynthesizer,
  final VocabLookupRepository? vocabLookupRepository,
  super.key,
}) extends StatefulWidget {
  @override
  State<VocabPage> createState() => _VocabPageState();
}

final class _VocabPageState() extends State<VocabPage> {
  final Set<String> _expandedIds = <String>{};
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isWordSheetOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    final synth = widget.speechSynthesizer;
    if (synth != null) {
      unawaited(synth.stop());
    }
    super.dispose();
  }

  void _speakWord(String word) {
    final synth = widget.speechSynthesizer;
    if (synth == null) {
      return;
    }
    unawaited(synth.speak(word));
  }

  void _toggleExpanded(String itemId) {
    setState(() {
      if (!_expandedIds.remove(itemId)) {
        _expandedIds.add(itemId);
      }
    });
  }

  VocabLookupRepository? _resolveLookupRepository(BuildContext context) {
    if (widget.vocabLookupRepository case final repo?) {
      return repo;
    }
    try {
      return context.read<VocabLookupRepository>();
    } on Object {
      return null;
    }
  }

  Future<void> _openWordSheet(
    BuildContext context, {
    VocabItemDomainModel? initialItem,
  }) async {
    final cubit = context.read<VocabCubit>()..clearDraftErrors();
    final lookupRepository = _resolveLookupRepository(context);
    _searchFocusNode.unfocus();
    setState(() {
      _isWordSheetOpen = true;
    });
    bool? saved;
    try {
      saved = await showModalBottomSheet<bool>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: AppColors.surfaceElevated,
        barrierColor: AppColors.scrimBarrier,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.modal),
          ),
        ),
        builder: (_) => BlocProvider<VocabCubit>.value(
          value: cubit,
          child: _WordFormSheet(
            initialItem: initialItem,
            lookupRepository: lookupRepository,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isWordSheetOpen = false;
        });
      }
    }
    if (saved == true && context.mounted) {
      cubit.clearDraftErrors();
    }
  }

  Future<void> _confirmDeleteWord(
    BuildContext context,
    VocabItemDomainModel item,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<VocabCubit>();
    final confirmed = await EditorialConfirmDialog.show(
      context: context,
      title: l10n.vocabDeleteConfirmTitle,
      body: l10n.vocabDeleteConfirmBody(item.word),
      confirmLabel: l10n.vocabDeleteAction,
      cancelLabel: l10n.profileCancelAction,
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final deleted = await cubit.deleteWord(item.id);
    if (deleted && mounted) {
      setState(() {
        _expandedIds.remove(item.id);
      });
    }
  }

  Future<void> _openReview(BuildContext context) async {
    final cubit = context.read<VocabCubit>();
    await context.push(AppRoutes.vocabReview);
    if (context.mounted) {
      unawaited(cubit.load(silent: true));
    }
  }

  Future<void> _openWordPacks(BuildContext context) async {
    AppHaptics.lightTap();
    final cubit = context.read<VocabCubit>();
    await context.push(AppRoutes.vocabPacks);
    if (context.mounted) {
      unawaited(cubit.load(silent: true));
    }
  }

  Future<void> _openExportSheet(
    BuildContext context,
    List<VocabItemDomainModel> items,
  ) async {
    if (items.isEmpty) {
      return;
    }
    AppHaptics.lightTap();
    AndroidPlatformBridge? bridge;
    try {
      bridge = context.read<AndroidPlatformBridge>();
    } on Object {
      bridge = null;
    }
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surfaceElevated,
      barrierColor: AppColors.scrimBarrier,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.modal),
        ),
      ),
      builder: (sheetContext) => _VocabExportSheet(
        itemCount: items.length,
        onExport: (format) async {
          Navigator.of(sheetContext).pop();
          final content = VocabExportFormatter.format(items, format);
          if (bridge == null) {
            return;
          }
          final ok = await bridge.shareTextFile(
            fileName: format.fileName,
            mimeType: format.mimeType,
            content: content,
            subject: context.mounted
                ? context.l10n.vocabExportSheetTitle
                : null,
          );
          if (ok) {
            AppHaptics.success();
          } else {
            AppHaptics.error();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final topBarOffset = topInset + 76;

    return BlocListener<VocabCubit, VocabState>(
      listenWhen: (previous, current) {
        final prevTick = previous is VocabLoaded ? previous.bannerTick : 0;
        final currTick = current is VocabLoaded ? current.bannerTick : 0;
        return currTick > prevTick;
      },
      listener: (context, state) {
        if (state case VocabLoaded(:final bannerFailure?)) {
          ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
          context.read<VocabCubit>().clearBannerFailure();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Stack(
          children: [
            Positioned.fill(
              child: BlocBuilder<VocabCubit, VocabState>(
                builder: (context, state) {
                  final cubit = context.read<VocabCubit>();
                  final canCrud = cubit.supportsWordCrud;
                  return switch (state) {
                    VocabLoading() => Padding(
                      padding: EdgeInsets.only(top: topBarOffset, bottom: 104),
                      child: const EditorialLoadingState(
                        cluster: SemanticCluster.sky,
                        shape: SemanticGlyphShape.softPlus,
                      ),
                    ),
                    VocabError(:final failure) => Padding(
                      padding: EdgeInsets.only(top: topBarOffset, bottom: 104),
                      child: _VocabErrorView(
                        message: failure.uiMessageRu,
                        onRetry: () => unawaited(cubit.load()),
                      ),
                    ),
                    final VocabLoaded loaded => _buildLoadedView(
                      context,
                      loaded: loaded,
                      canCrud: canCrud,
                      topBarOffset: topBarOffset,
                      bottomInset: bottomInset,
                    ),
                  };
                },
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: EditorialScrim(
                direction: ScrimDirection.top,
                height: topBarOffset,
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.vocabTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h1,
                        ),
                      ),
                      const SizedBox(width: 12),
                      BlocBuilder<VocabCubit, VocabState>(
                        builder: (context, state) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (state case final VocabLoaded loaded
                                when loaded.snapshot.items.isNotEmpty) ...[
                              DarkUtilityIconButton(
                                icon: AppIcons.exportIcon,
                                size: 44,
                                tooltip: context.l10n.vocabExportTooltip,
                                semanticsLabel: context.l10n.vocabExportTooltip,
                                onPressed: () => unawaited(
                                  _openExportSheet(
                                    context,
                                    loaded.snapshot.items,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            DarkUtilityIconButton(
                              icon: AppIcons.plus,
                              size: 44,
                              tooltip: context.l10n.vocabAddWordTooltip,
                              semanticsLabel: context.l10n.vocabAddWordTooltip,
                              onPressed: state is VocabLoaded
                                  ? () => unawaited(_openWordSheet(context))
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadedView(
    BuildContext context, {
    required VocabLoaded loaded,
    required bool canCrud,
    required double topBarOffset,
    required double bottomInset,
  }) {
    final visibleItems = loaded.visibleItems;
    final hasSearchQuery = loaded.searchQuery.trim().isNotEmpty;
    final cubit = context.read<VocabCubit>();

    return RefreshIndicator(
      edgeOffset: topBarOffset,
      color: AppColors.inkPrimary,
      backgroundColor: AppColors.surfaceElevated,
      onRefresh: () => cubit.load(silent: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, topBarOffset, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SyncStatusBanner(),
                  _VocabSearchField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    query: loaded.searchQuery,
                    isSheetOpen: _isWordSheetOpen,
                    onChanged: cubit.setSearchQuery,
                    onClear: () {
                      _searchController.clear();
                      cubit.setSearchQuery('');
                    },
                  ),
                  const SizedBox(height: 12),
                  _VocabFilterBar(
                    selected: loaded.selectedFilter,
                    onSelected: cubit.selectFilter,
                  ),
                  const SizedBox(height: 12),
                  _WordPacksEntryCard(
                    title: context.l10n.vocabPacksRowTitle,
                    subtitle: context.l10n.vocabPacksRowSubtitle,
                    onTap: () => unawaited(_openWordPacks(context)),
                  ),
                  if (loaded.dueCount > 0) ...[
                    const SizedBox(height: 16),
                    PrimaryPillButton(
                      label: context.l10n.vocabReviewNowCta(loaded.dueCount),
                      margin: EdgeInsets.zero,
                      onPressed: () => unawaited(_openReview(context)),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 104 + bottomInset),
            sliver: visibleItems.isEmpty
                ? SliverToBoxAdapter(
                    child: _VocabEmptyCard(
                      key: ValueKey<String>(
                        hasSearchQuery
                            ? 'empty_search'
                            : 'empty_${loaded.selectedFilter.name}',
                      ),
                      filter: loaded.selectedFilter,
                      isSearchEmpty: hasSearchQuery,
                    ),
                  )
                : SliverList.builder(
                    itemCount: visibleItems.length,
                    itemBuilder: (context, index) {
                      final item = visibleItems[index];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index < visibleItems.length - 1 ? 10 : 0,
                        ),
                        child: _VocabItemCard(
                          key: ValueKey<String>(item.id),
                          item: item,
                          nowUtc: loaded.nowUtc,
                          isExpanded: _expandedIds.contains(item.id),
                          isDeleting: loaded.deletingWordId == item.id,
                          onToggle: () => _toggleExpanded(item.id),
                          onSpeak: widget.speechSynthesizer != null
                              ? () => _speakWord(item.word)
                              : null,
                          onEdit: canCrud
                              ? () => unawaited(
                                  _openWordSheet(context, initialItem: item),
                                )
                              : null,
                          onDelete: canCrud
                              ? () =>
                                    unawaited(_confirmDeleteWord(context, item))
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

final class const _VocabSearchField({
  required final TextEditingController controller,
  required final FocusNode focusNode,
  required final String query,
  required final bool isSheetOpen,
  required final ValueChanged<String> onChanged,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasQuery = query.isNotEmpty;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceMattePill,
        borderRadius: BorderRadius.circular(AppRadii.actionRow),
      ),
      child: SizedBox(
        height: 46,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(
                AppIcons.magnifyingGlass,
                size: 18,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: isSheetOpen
                    ? Text(
                        hasQuery ? query : l10n.vocabSearchHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hasQuery
                            ? AppTypography.body
                            : AppTypography.subtitle,
                      )
                    : TextField(
                        controller: controller,
                        focusNode: focusNode,
                        textInputAction: TextInputAction.search,
                        cursorColor: SemanticCluster.sky.accent,
                        style: AppTypography.body,
                        onChanged: onChanged,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: l10n.vocabSearchHint,
                          hintStyle: AppTypography.subtitle,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
              ),
              if (hasQuery) ...[
                const SizedBox(width: 6),
                Semantics(
                  button: true,
                  label: l10n.actionClose,
                  child: Tooltip(
                    message: l10n.actionClose,
                    child: Material(
                      type: MaterialType.transparency,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          AppHaptics.selection();
                          onClear();
                        },
                        child: const SizedBox.square(
                          dimension: 30,
                          child: Center(
                            child: Icon(
                              AppIcons.x,
                              size: 16,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

final class const _VocabFilterBar({
  required final VocabFilter selected,
  required final ValueChanged<VocabFilter> onSelected,
}) extends StatelessWidget {
  static const List<VocabFilter> _filters = <VocabFilter>[
    VocabFilter.due,
    VocabFilter.all,
    VocabFilter.hard,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SegmentedPillBar(
      labels: [l10n.vocabFilterDue, l10n.vocabFilterAll, l10n.vocabFilterHard],
      selectedIndex: _filters.indexOf(selected),
      onChanged: (index) => onSelected(_filters[index]),
    );
  }
}

final class const _VocabItemCard({
  required final VocabItemDomainModel item,
  required final DateTime nowUtc,
  required final bool isExpanded,
  required final VoidCallback onToggle,
  final bool isDeleting = false,
  final VoidCallback? onSpeak,
  final VoidCallback? onEdit,
  final VoidCallback? onDelete,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = resolveVocabMemoryStatus(item);
    final (statusLabel, cluster, shape) = switch (status) {
      VocabMemoryStatus.hard => (
        l10n.vocabStatusHard,
        SemanticCluster.coral,
        SemanticGlyphShape.zigzag,
      ),
      VocabMemoryStatus.learning => (
        l10n.vocabStatusLearning,
        SemanticCluster.amber,
        SemanticGlyphShape.squircle,
      ),
      VocabMemoryStatus.mastered => (
        l10n.vocabStatusMastered,
        SemanticCluster.mint,
        SemanticGlyphShape.roundedHexagon,
      ),
      VocabMemoryStatus.fresh => (
        l10n.vocabStatusNew,
        SemanticCluster.sky,
        SemanticGlyphShape.softPlus,
      ),
    };
    final nextReviewText = formatRelativeDateRu(
      item.nextReviewDateUtc ?? nowUtc,
      nowUtc: nowUtc,
      l10n: l10n,
    );
    final rawSentence = item.contextSentence?.trim();
    final hasSentence = rawSentence != null && rawSentence.isNotEmpty;
    final contextText = hasSentence ? rawSentence : l10n.vocabNoContextHint;
    final editCallback = onEdit;
    final deleteCallback = onDelete;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: AmbientColorWashCard(
        cluster: cluster,
        borderRadius: AppRadii.card,
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  statusLabel.toUpperCase(),
                                  style: AppTypography.eyebrow.copyWith(
                                    color: cluster.accent,
                                  ),
                                ),
                                Text(
                                  nextReviewText,
                                  style: AppTypography.tabular(
                                    AppTypography.meta,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(item.word, style: AppTypography.h2),
                            const SizedBox(height: 4),
                            Text(
                              item.translation,
                              style: AppTypography.subtitle,
                            ),
                            if (hasSentence && !isExpanded) ...[
                              const SizedBox(height: 6),
                              Text(
                                rawSentence,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.meta.copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SemanticGlyph(
                        cluster: cluster,
                        shape: shape,
                        size: onSpeak != null ? 40 : 48,
                      ),
                      if (onSpeak case final speakCallback?) ...[
                        const SizedBox(width: 8),
                        DarkUtilityIconButton(
                          icon: AppIcons.speakerHigh,
                          size: 36,
                          tooltip: l10n.vocabSpeakTooltip,
                          semanticsLabel: l10n.vocabSpeakTooltip,
                          onPressed: speakCallback,
                        ),
                      ],
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: AppMotion.chipTransition,
                        curve: Curves.easeOutCubic,
                        child: const Icon(
                          AppIcons.caretDown,
                          size: 16,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previousChildren, ?currentChild],
                    ),
                    transitionBuilder: (child, animation) => SizeTransition(
                      sizeFactor: animation,
                      alignment: Alignment.topCenter,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: isExpanded
                        ? Column(
                            key: const ValueKey<bool>(true),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 12),
                              Text(
                                contextText,
                                style: hasSentence
                                    ? AppTypography.body.copyWith(
                                        color: AppColors.inkSkip,
                                      )
                                    : AppTypography.meta,
                              ),
                              if (editCallback != null ||
                                  deleteCallback != null) ...[
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (editCallback != null)
                                      _VocabCardActionPill(
                                        icon: AppIcons.pencilSimple,
                                        label: l10n.vocabEditAction,
                                        onTap: isDeleting ? null : editCallback,
                                      ),
                                    if (deleteCallback != null)
                                      _VocabCardActionPill(
                                        icon: AppIcons.trash,
                                        label: l10n.vocabDeleteAction,
                                        isDestructive: true,
                                        isLoading: isDeleting,
                                        onTap: isDeleting
                                            ? null
                                            : deleteCallback,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          )
                        : const SizedBox.shrink(key: ValueKey<bool>(false)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _VocabCardActionPill({
  required final IconData icon,
  required final String label,
  required final VoidCallback? onTap,
  final bool isDestructive = false,
  final bool isLoading = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tapCallback = onTap;
    final foreground = isDestructive
        ? SemanticCluster.coral.accent
        : AppColors.inkPrimary;
    final background = isDestructive
        ? SemanticCluster.coral.chipFill
        : AppColors.surfaceMattePill;

    return Semantics(
      button: true,
      enabled: tapCallback != null && !isLoading,
      label: label,
      child: Material(
        color: background,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: tapCallback == null || isLoading
              ? null
              : () {
                  AppHaptics.selection();
                  tapCallback();
                },
          child: SizedBox(
            height: 36,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isLoading)
                    SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    )
                  else
                    Icon(icon, size: 15, color: foreground),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTypography.meta.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _VocabEmptyCard({
  required final VocabFilter filter,
  final bool isSearchEmpty = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (message, cluster, shape) = isSearchEmpty
        ? (
            l10n.vocabSearchEmpty,
            SemanticCluster.sky,
            SemanticGlyphShape.softPlus,
          )
        : switch (filter) {
            VocabFilter.due => (
              l10n.vocabEmptyDue,
              SemanticCluster.mint,
              SemanticGlyphShape.roundedHexagon,
            ),
            VocabFilter.all => (
              l10n.vocabEmptyAll,
              SemanticCluster.sky,
              SemanticGlyphShape.softPlus,
            ),
            VocabFilter.hard => (
              l10n.vocabEmptyHard,
              SemanticCluster.coral,
              SemanticGlyphShape.zigzag,
            ),
          };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SemanticGlyph(cluster: cluster, shape: shape, size: 44),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.subtitle,
            ),
          ],
        ),
      ),
    );
  }
}

final class const _VocabErrorView({
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SemanticGlyph(
                cluster: SemanticCluster.coral,
                shape: SemanticGlyphShape.zigzag,
                size: 52,
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.vocabErrorTitle,
                textAlign: TextAlign.center,
                style: AppTypography.h2,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.subtitle,
              ),
              const SizedBox(height: 20),
              InlinePillButton(
                label: context.l10n.actionRetry,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

final class const _WordFormSheet({
  final VocabItemDomainModel? initialItem,
  final VocabLookupRepository? lookupRepository,
}) extends StatefulWidget {
  @override
  State<_WordFormSheet> createState() => _WordFormSheetState();
}

final class _WordFormSheetState() extends State<_WordFormSheet> {
  late final TextEditingController _wordController = TextEditingController(
    text: widget.initialItem?.word ?? '',
  );
  late final TextEditingController _translationController =
      TextEditingController(text: widget.initialItem?.translation ?? '');
  late final TextEditingController _contextController = TextEditingController(
    text: widget.initialItem?.contextSentence ?? '',
  );
  bool _canSubmit = false;
  Timer? _lookupDebounce;
  int _lookupGeneration = 0;
  VocabLookupResult? _lookupResult;
  bool _isLookingUp = false;
  bool _onlineSearchAttempted = false;

  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    _canSubmit = _hasRequiredFields;
    final initialWord = widget.initialItem?.word.trim() ?? '';
    if (initialWord.isNotEmpty && widget.lookupRepository != null) {
      _isLookingUp = true;
      unawaited(_runLookup(initialWord, notifyBeforeAwait: false));
    }
  }

  @override
  void dispose() {
    _lookupDebounce?.cancel();
    _wordController.dispose();
    _translationController.dispose();
    _contextController.dispose();
    super.dispose();
  }

  VocabLookupRepository? _resolveLookupRepository() {
    if (widget.lookupRepository case final repo?) {
      return repo;
    }
    try {
      return context.read<VocabLookupRepository>();
    } on Object {
      return null;
    }
  }

  bool get _hasRequiredFields =>
      _wordController.text.trim().isNotEmpty &&
      _translationController.text.trim().isNotEmpty;

  void _handleFieldChanged(
    BuildContext context,
    VocabLoaded? loaded, {
    bool forceRebuild = false,
  }) {
    if (loaded != null &&
        (loaded.wordError != null ||
            loaded.translationError != null ||
            loaded.formError != null)) {
      context.read<VocabCubit>().clearDraftErrors();
    }
    final nextCanSubmit = _hasRequiredFields;
    if (nextCanSubmit != _canSubmit || forceRebuild) {
      setState(() {
        _canSubmit = nextCanSubmit;
      });
    }
  }

  void _scheduleLookup(String rawWord) {
    _lookupDebounce?.cancel();
    final trimmed = rawWord.trim();
    if (trimmed.isEmpty) {
      _lookupGeneration++;
      if (_lookupResult != null || _isLookingUp || _onlineSearchAttempted) {
        setState(() {
          _lookupResult = null;
          _isLookingUp = false;
          _onlineSearchAttempted = false;
        });
      }
      return;
    }
    if (_resolveLookupRepository() == null) {
      return;
    }
    _lookupDebounce = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_runLookup(trimmed)),
    );
  }

  Future<void> _runLookup(
    String query, {
    bool includeOnline = false,
    bool notifyBeforeAwait = true,
  }) async {
    final repo = _resolveLookupRepository();
    if (repo == null) {
      return;
    }
    final generation = ++_lookupGeneration;
    if (notifyBeforeAwait && mounted) {
      setState(() {
        _isLookingUp = true;
        if (!includeOnline) {
          _onlineSearchAttempted = false;
        }
      });
    }
    final result = await repo.lookup(
      query: query,
      contextSentence: _contextController.text.trim(),
      includeOnline: includeOnline,
    );
    if (!mounted || generation != _lookupGeneration) {
      return;
    }
    setState(() {
      _isLookingUp = false;
      _lookupResult = result;
      if (includeOnline) {
        _onlineSearchAttempted = true;
      }
    });
  }

  void _handleToggleSuggestion(
    BuildContext context,
    String translation,
    VocabLoaded? loaded,
  ) {
    final nextText = VocabTranslationSuggestions.toggleTranslationSelection(
      _translationController.text,
      translation,
    );
    _translationController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    _handleFieldChanged(context, loaded, forceRebuild: true);
  }

  Future<void> _submit(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<VocabCubit>();
    final original = widget.initialItem;
    final saved = original == null
        ? await cubit.addWord(
            word: _wordController.text,
            translation: _translationController.text,
            contextSentence: _contextController.text,
            emptyWordMessage: l10n.vocabValidationWordEmpty,
            wordTooLongMessage: l10n.vocabValidationWordTooLong,
            emptyTranslationMessage: l10n.vocabValidationTranslationEmpty,
            translationTooLongMessage: l10n.vocabValidationTranslationTooLong,
          )
        : await cubit.editWord(
            original: original,
            word: _wordController.text,
            translation: _translationController.text,
            contextSentence: _contextController.text,
            emptyWordMessage: l10n.vocabValidationWordEmpty,
            wordTooLongMessage: l10n.vocabValidationWordTooLong,
            emptyTranslationMessage: l10n.vocabValidationTranslationEmpty,
            translationTooLongMessage: l10n.vocabValidationTranslationTooLong,
          );
    if (saved && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: BlocBuilder<VocabCubit, VocabState>(
          builder: (context, state) {
            final loaded = state is VocabLoaded ? state : null;
            final isSubmitting = loaded?.isSubmittingWord ?? false;
            final wordError = loaded?.wordError;
            final translationError = loaded?.translationError;
            final formError = loaded?.formError;

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEditing
                              ? l10n.vocabEditWordTitle
                              : l10n.vocabAddWordTitle,
                          style: AppTypography.h2,
                        ),
                      ),
                      const SizedBox(width: 12),
                      DarkUtilityIconButton(
                        icon: AppIcons.x,
                        size: 42,
                        tooltip: l10n.actionClose,
                        semanticsLabel: l10n.actionClose,
                        onPressed: () => Navigator.of(context).pop(false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  EditorialTextField(
                    controller: _wordController,
                    label: l10n.vocabWordLabel,
                    hintText: l10n.vocabWordHint,
                    errorText: wordError,
                    enabled: !isSubmitting,
                    textInputAction: TextInputAction.next,
                    onChanged: (value) {
                      _handleFieldChanged(context, loaded);
                      _scheduleLookup(value);
                    },
                  ),
                  if (_isLookingUp || _lookupResult != null) ...[
                    const SizedBox(height: 12),
                    VocabTranslationSuggestions(
                      result: _lookupResult,
                      isLoading: _isLookingUp,
                      currentTranslationText: _translationController.text,
                      onToggleTranslation: (value) =>
                          _handleToggleSuggestion(context, value, loaded),
                      canSearchMoreOnline:
                          !_onlineSearchAttempted &&
                          _lookupResult?.source == VocabLookupSource.offline,
                      onSearchMoreOnline: () => unawaited(
                        _runLookup(
                          _wordController.text.trim(),
                          includeOnline: true,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  EditorialTextField(
                    controller: _translationController,
                    label: l10n.vocabTranslationLabel,
                    hintText: l10n.vocabTranslationHint,
                    errorText: translationError,
                    enabled: !isSubmitting,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _handleFieldChanged(
                      context,
                      loaded,
                      forceRebuild: _lookupResult != null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  EditorialTextField(
                    controller: _contextController,
                    label: l10n.vocabContextLabel,
                    hintText: l10n.vocabContextPlaceholder,
                    enabled: !isSubmitting,
                    maxLines: 2,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _handleFieldChanged(context, loaded),
                    onSubmitted: (_) {
                      if (!isSubmitting && _hasRequiredFields) {
                        unawaited(_submit(context));
                      }
                    },
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: 12),
                    EditorialFormErrorNotice(message: formError),
                  ],
                  const SizedBox(height: 24),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: !isSubmitting && !_canSubmit
                        ? () {
                            if (_hasRequiredFields) {
                              unawaited(_submit(context));
                            }
                          }
                        : null,
                    child: PrimaryPillButton(
                      label: l10n.vocabSaveButton,
                      isLoading: isSubmitting,
                      margin: EdgeInsets.zero,
                      onPressed: isSubmitting || !_canSubmit
                          ? null
                          : () => unawaited(_submit(context)),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

final class const _WordPacksEntryCard({
  required final String title,
  required final String subtitle,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: title,
    child: Material(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(AppRadii.actionRow),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMattePill,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 40,
                  child: Icon(
                    AppIcons.stack,
                    size: 19,
                    color: SemanticCluster.amber.accent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.rowTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                AppIcons.arrowRight,
                size: 18,
                color: AppColors.inkArrow,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

final class const _VocabExportSheet({
  required final int itemCount,
  required final ValueChanged<VocabExportFormat> onExport,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.trackInactive,
                borderRadius: BorderRadius.circular(2),
              ),
              child: const SizedBox(width: 36, height: 4),
            ),
          ),
          const SizedBox(height: 18),
          Text(l10n.vocabExportSheetTitle, style: AppTypography.h2),
          const SizedBox(height: 6),
          Text(
            l10n.vocabExportSheetSubtitle(itemCount),
            style: AppTypography.subtitle,
          ),
          const SizedBox(height: 18),
          _VocabExportOptionTile(
            icon: AppIcons.article,
            accentColor: SemanticCluster.mint.accent,
            title: l10n.vocabExportCsvTitle,
            subtitle: l10n.vocabExportCsvSubtitle,
            onTap: () => onExport(VocabExportFormat.csv),
          ),
          const SizedBox(height: 10),
          _VocabExportOptionTile(
            icon: AppIcons.cards,
            accentColor: SemanticCluster.sky.accent,
            title: l10n.vocabExportAnkiTitle,
            subtitle: l10n.vocabExportAnkiSubtitle,
            onTap: () => onExport(VocabExportFormat.ankiTsv),
          ),
        ],
      ),
    );
  }
}

final class const _VocabExportOptionTile({
  required final IconData icon,
  required final Color accentColor,
  required final String title,
  required final String subtitle,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surfacePrimary,
    borderRadius: BorderRadius.circular(AppRadii.actionRow),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surfaceMattePill,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: 40,
                child: Icon(icon, size: 19, color: accentColor),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.rowTitle),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTypography.meta),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              AppIcons.arrowRight,
              size: 18,
              color: AppColors.inkArrow,
            ),
          ],
        ),
      ),
    ),
  );
}
