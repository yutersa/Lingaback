import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_state.dart';

final class const VocabReviewPage({super.key}) extends StatelessWidget {
  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<VocabReviewCubit, VocabReviewState>(
    listenWhen: (previous, current) {
      final prevTick = previous is VocabReviewActive ? previous.bannerTick : 0;
      final currTick = current is VocabReviewActive ? current.bannerTick : 0;
      return currTick > prevTick;
    },
    listener: (context, state) {
      if (state case VocabReviewActive(:final bannerFailure?)) {
        ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
        context.read<VocabReviewCubit>().clearBannerFailure();
      }
    },
    child: Scaffold(
      body: SafeArea(
        child: BlocBuilder<VocabReviewCubit, VocabReviewState>(
          builder: (context, state) => switch (state) {
            VocabReviewLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            VocabReviewError(:final failure) => _ReviewErrorView(
              message: failure.uiMessageRu,
              onRetry: () => unawaited(context.read<VocabReviewCubit>().load()),
              onClose: () => context.pop(),
            ),
            VocabReviewEmpty() => _ReviewEmptyView(
              onClose: () => context.pop(),
            ),
            final VocabReviewActive active => _ReviewActiveView(state: active),
            final VocabReviewCompleted completed => _ReviewCompletedView(
              reviewedCount: completed.reviewedCount,
              onFinish: () => context.pop(),
            ),
          },
        ),
      ),
    ),
  );
}

final class const _ReviewActiveView({required final VocabReviewActive state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = state.currentItem;
    final progress = (state.currentIndex + 1) / state.totalCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  tooltip: l10n.vocabReviewCloseTooltip,
                  onPressed: () => context.pop(),
                  icon: const Icon(AppIcons.x, size: 22),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.surfaceSecondary,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.inkPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.vocabReviewProgress(
                  state.currentIndex + 1,
                  state.totalCount,
                ),
                style: AppTypography.tabular(
                  AppTypography.caption.copyWith(color: AppColors.inkSecondary),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SyncStatusBanner(),
                Text(
                  l10n.vocabReviewTitle,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfacePrimary,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderHairline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            item.word,
                            textAlign: TextAlign.center,
                            style: AppTypography.display,
                          ),
                          const SizedBox(height: 20),
                          if (!state.isTranslationRevealed)
                            Center(
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  onPressed: () => context
                                      .read<VocabReviewCubit>()
                                      .revealTranslation(),
                                  child: Text(l10n.vocabReviewShowTranslation),
                                ),
                              ),
                            )
                          else ...[
                            const Divider(
                              height: 1,
                              color: AppColors.borderHairline,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              item.translation,
                              textAlign: TextAlign.center,
                              style: AppTypography.sectionTitle,
                            ),
                            if (item.contextSentence case final sentence?)
                              if (sentence.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  sentence,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        if (state.isTranslationRevealed)
          _RatingBar(
            isSubmitting: state.isSubmitting,
            onRate: (rating) =>
                unawaited(context.read<VocabReviewCubit>().rateCurrent(rating)),
          ),
      ],
    );
  }
}

final class const _RatingBar({
  required final bool isSubmitting,
  required final ValueChanged<VocabReviewRating> onRate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ratings = <(VocabReviewRating, String, Color)>[
      (VocabReviewRating.again, l10n.vocabReviewRateAgain, AppColors.danger),
      (VocabReviewRating.hard, l10n.vocabReviewRateHard, AppColors.warning),
      (VocabReviewRating.good, l10n.vocabReviewRateGood, AppColors.inkPrimary),
      (VocabReviewRating.easy, l10n.vocabReviewRateEasy, AppColors.success),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfacePrimary,
        border: Border(top: BorderSide(color: AppColors.borderHairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Row(
          children: [
            for (var i = 0; i < ratings.length; i++) ...[
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ratings[i].$3,
                      foregroundColor: AppColors.inkOnLight,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isSubmitting
                        ? null
                        : () => onRate(ratings[i].$1),
                    child: Text(
                      ratings[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkOnLight,
                      ),
                    ),
                  ),
                ),
              ),
              if (i < ratings.length - 1) const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

final class const _ReviewCompletedView({
  required final int reviewedCount,
  required final VoidCallback onFinish,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfacePrimary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  AppIcons.checkCircle,
                  size: 48,
                  color: AppColors.success,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.vocabReviewCompletedTitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.headline,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.vocabReviewCompletedSummary(reviewedCount),
                  textAlign: TextAlign.center,
                  style: AppTypography.tabular(
                    AppTypography.body.copyWith(color: AppColors.inkSecondary),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: onFinish,
                    child: Text(l10n.vocabReviewBackToVocab),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class const _ReviewEmptyView({required final VoidCallback onClose})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfacePrimary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  AppIcons.checkCircle,
                  size: 48,
                  color: AppColors.success,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.vocabReviewEmptyTitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.headline,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.vocabReviewEmptyBody,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: onClose,
                    child: Text(l10n.vocabReviewBackToVocab),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class const _ReviewErrorView({
  required final String message,
  required final VoidCallback onRetry,
  required final VoidCallback onClose,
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
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: onClose,
                  child: Text(context.l10n.vocabReviewBackToVocab),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
