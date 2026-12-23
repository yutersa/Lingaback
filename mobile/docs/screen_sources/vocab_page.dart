import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_state.dart';

final class const VocabPage({super.key}) extends StatelessWidget {
  Future<void> _openAddWordSheet(BuildContext context) async {
    final cubit = context.read<VocabCubit>()..clearDraftErrors();
    final added = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surfacePrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => BlocProvider<VocabCubit>.value(
        value: cubit,
        child: const _AddWordSheet(),
      ),
    );
    if (added == true && context.mounted) {
      cubit.clearDraftErrors();
    }
  }

  Future<void> _openReview(BuildContext context) async {
    final cubit = context.read<VocabCubit>();
    await context.push(AppRoutes.vocabReview);
    if (context.mounted) {
      unawaited(cubit.load(silent: true));
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<VocabCubit, VocabState>(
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
      appBar: AppBar(
        title: Text(context.l10n.vocabTitle),
        actions: [
          BlocBuilder<VocabCubit, VocabState>(
            builder: (context, state) => SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                tooltip: context.l10n.vocabAddWordTooltip,
                onPressed: state is VocabLoaded
                    ? () => unawaited(_openAddWordSheet(context))
                    : null,
                icon: const Icon(AppIcons.plus, size: 22),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<VocabCubit, VocabState>(
          builder: (context, state) => switch (state) {
            VocabLoading() => const Center(child: CircularProgressIndicator()),
            VocabError(:final failure) => _VocabErrorView(
              message: failure.uiMessageRu,
              onRetry: () => unawaited(context.read<VocabCubit>().load()),
            ),
            final VocabLoaded loaded => RefreshIndicator(
              onRefresh: () => context.read<VocabCubit>().load(silent: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  const SyncStatusBanner(),
                  _VocabFilterBar(
                    selected: loaded.selectedFilter,
                    onSelected: (filter) =>
                        context.read<VocabCubit>().selectFilter(filter),
                  ),
                  if (loaded.dueCount > 0) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: () => unawaited(_openReview(context)),
                        child: Text(
                          context.l10n.vocabReviewNowCta(loaded.dueCount),
                          style: AppTypography.tabular(
                            AppTypography.bodyStrong.copyWith(
                              color: AppColors.surfacePrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (loaded.visibleItems.isEmpty)
                    _VocabEmptyCard(filter: loaded.selectedFilter)
                  else
                    _VocabListCard(
                      items: loaded.visibleItems,
                      nowUtc: loaded.nowUtc,
                    ),
                ],
              ),
            ),
          },
        ),
      ),
    ),
  );
}

final class const _VocabFilterBar({
  required final VocabFilter selected,
  required final ValueChanged<VocabFilter> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final options = <(VocabFilter, String)>[
      (VocabFilter.due, l10n.vocabFilterDue),
      (VocabFilter.all, l10n.vocabFilterAll),
      (VocabFilter.hard, l10n.vocabFilterHard),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final (filter, label) in options)
              Expanded(
                child: _FilterSegmentButton(
                  label: label,
                  isSelected: selected == filter,
                  onTap: () => onSelected(filter),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final class const _FilterSegmentButton({
  required final String label,
  required final bool isSelected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    child: Material(
      color: isSelected ? AppColors.inkPrimary : AppColors.surfaceSecondary,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? AppColors.surfacePrimary
                      : AppColors.inkSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final class const _VocabListCard({
  required final List<VocabItemDomainModel> items,
  required final DateTime nowUtc,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.borderHairline),
    ),
    child: Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _VocabItemRow(item: items[i], nowUtc: nowUtc),
          if (i < items.length - 1)
            const Divider(
              height: 1,
              thickness: 1,
              indent: 16,
              endIndent: 16,
              color: AppColors.borderHairline,
            ),
        ],
      ],
    ),
  );
}

final class const _VocabItemRow({
  required final VocabItemDomainModel item,
  required final DateTime nowUtc,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = resolveVocabMemoryStatus(item);
    final (statusLabel, statusColor) = switch (status) {
      VocabMemoryStatus.hard => (l10n.vocabStatusHard, AppColors.warning),
      VocabMemoryStatus.fresh => (l10n.vocabStatusNew, AppColors.inkSecondary),
      VocabMemoryStatus.mastered => (
        l10n.vocabStatusMastered,
        AppColors.success,
      ),
      VocabMemoryStatus.learning => (
        l10n.vocabStatusLearning,
        AppColors.inkPrimary,
      ),
    };
    final nextReviewText = formatRelativeDateRu(
      item.nextReviewDateUtc ?? nowUtc,
      nowUtc: nowUtc,
      l10n: l10n,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.word, style: AppTypography.bodyStrong),
                const SizedBox(height: 2),
                Text(
                  item.translation,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                statusLabel,
                style: AppTypography.micro.copyWith(color: statusColor),
              ),
              const SizedBox(height: 4),
              Text(
                nextReviewText,
                style: AppTypography.tabular(
                  AppTypography.caption.copyWith(color: AppColors.inkSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class const _VocabEmptyCard({required final VocabFilter filter})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (filter) {
      VocabFilter.due => l10n.vocabEmptyDue,
      VocabFilter.all => l10n.vocabEmptyAll,
      VocabFilter.hard => l10n.vocabEmptyHard,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          message,
          style: AppTypography.body.copyWith(color: AppColors.inkSecondary),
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
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderHairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.vocabErrorTitle,
                style: AppTypography.sectionTitle,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: AppTypography.body.copyWith(
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: onRetry,
                  child: Text(context.l10n.actionRetry),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

final class const _AddWordSheet() extends StatefulWidget {
  @override
  State<_AddWordSheet> createState() => _AddWordSheetState();
}

final class _AddWordSheetState() extends State<_AddWordSheet> {
  final TextEditingController _wordController = TextEditingController();
  final TextEditingController _translationController = TextEditingController();

  @override
  void dispose() {
    _wordController.dispose();
    _translationController.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<VocabCubit>();
    final saved = await cubit.addWord(
      word: _wordController.text,
      translation: _translationController.text,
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
        padding: EdgeInsets.fromLTRB(16, 20, 16, 20 + bottomInset),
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
                          l10n.vocabAddWordTitle,
                          style: AppTypography.headline,
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          tooltip: l10n.actionClose,
                          onPressed: () => Navigator.of(context).pop(false),
                          icon: const Icon(AppIcons.x, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.vocabWordLabel, style: AppTypography.bodyStrong),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _wordController,
                    enabled: !isSubmitting,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(hintText: l10n.vocabWordHint),
                  ),
                  if (wordError != null) ...[
                    const SizedBox(height: 6),
                    InlineFieldError(message: wordError),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    l10n.vocabTranslationLabel,
                    style: AppTypography.bodyStrong,
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _translationController,
                    enabled: !isSubmitting,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => unawaited(_submit(context)),
                    decoration: InputDecoration(
                      hintText: l10n.vocabTranslationHint,
                    ),
                  ),
                  if (translationError != null) ...[
                    const SizedBox(height: 6),
                    InlineFieldError(message: translationError),
                  ],
                  if (formError != null) ...[
                    const SizedBox(height: 10),
                    InlineFieldError(message: formError),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: isSubmitting
                          ? null
                          : () => unawaited(_submit(context)),
                      child: Text(l10n.vocabSaveButton),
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
