import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_state.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const ReadingListPage({super.key}) extends StatelessWidget {
  static const List<String> _interestCodes = <String>[
    'daily',
    'travel',
    'business',
    'culture',
    'science',
  ];

  String _interestLabel(AppLocalizations l10n, String code) => switch (code) {
    'daily' => l10n.authInterestDaily,
    'travel' => l10n.authInterestTravel,
    'business' => l10n.authInterestBusiness,
    'culture' => l10n.authInterestCulture,
    'science' => l10n.authInterestScience,
    _ => code,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocListener<ReadingListCubit, ReadingListState>(
      listenWhen: (previous, current) {
        final prevTick = previous is ReadingListReady ? previous.bannerTick : 0;
        final currTick = current is ReadingListReady ? current.bannerTick : 0;
        return currTick > prevTick;
      },
      listener: (context, state) {
        if (state case ReadingListReady(:final bannerFailure?)) {
          ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
          context.read<ReadingListCubit>().clearBannerFailure();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: Text(l10n.readingListTitle)),
        body: SafeArea(
          child: BlocBuilder<ReadingListCubit, ReadingListState>(
            builder: (context, state) => switch (state) {
              ReadingListLoading() => const Center(
                child: CircularProgressIndicator(color: AppColors.inkPrimary),
              ),
              ReadingListError(:final failure) => _ReadingErrorView(
                title: l10n.readingListErrorTitle,
                message: failure.uiMessageRu,
                onRetry: () =>
                    unawaited(context.read<ReadingListCubit>().load()),
              ),
              final ReadingListReady ready => RefreshIndicator(
                color: AppColors.inkPrimary,
                backgroundColor: AppColors.surfacePrimary,
                onRefresh: () => context.read<ReadingListCubit>().load(
                  interest: ready.selectedInterest,
                  silent: true,
                ),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(
                              l10n.readingFilterAll,
                              style: AppTypography.caption.copyWith(
                                fontWeight: FontWeight.w600,
                                color: ready.selectedInterest == null
                                    ? AppColors.surfacePrimary
                                    : AppColors.inkPrimary,
                              ),
                            ),
                            selected: ready.selectedInterest == null,
                            showCheckmark: false,
                            selectedColor: AppColors.inkPrimary,
                            backgroundColor: AppColors.surfaceSecondary,
                            onSelected: (_) => unawaited(
                              context.read<ReadingListCubit>().load(),
                            ),
                          ),
                          for (final code in _interestCodes) ...[
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(
                                _interestLabel(l10n, code),
                                style: AppTypography.caption.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: ready.selectedInterest == code
                                      ? AppColors.surfacePrimary
                                      : AppColors.inkPrimary,
                                ),
                              ),
                              selected: ready.selectedInterest == code,
                              showCheckmark: false,
                              selectedColor: AppColors.inkPrimary,
                              backgroundColor: AppColors.surfaceSecondary,
                              onSelected: (_) => unawaited(
                                context.read<ReadingListCubit>().load(
                                  interest: code,
                                  silent: true,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (ready.passages.isEmpty)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.surfacePrimary,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderHairline),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            l10n.readingListEmpty,
                            style: AppTypography.body.copyWith(
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < ready.passages.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _ReadingPassageCard(
                          passage: ready.passages[i],
                          interestLabel: _interestLabel(
                            l10n,
                            ready.passages[i].primaryInterest,
                          ),
                          onStart: () => unawaited(
                            context.push(
                              AppRoutes.readingSessionPath(
                                ready.passages[i].id,
                              ),
                            ),
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}

final class const _ReadingPassageCard({
  required final ReadingPassageSummary passage,
  required final String interestLabel,
  required final VoidCallback onStart,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      cefrToWire(passage.cefrLevel),
                      style: AppTypography.micro.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  interestLabel,
                  style: AppTypography.micro.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(passage.title, style: AppTypography.sectionTitle),
            if (passage.subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                passage.subtitle,
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              l10n.readingPassageMeta(
                passage.estimatedMinutes,
                passage.wordCount,
                passage.questionCount,
              ),
              style: AppTypography.tabular(AppTypography.caption),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onStart,
              child: Text(l10n.readingStartButton),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _ReadingErrorView({
  required final String title,
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.warningCircle, size: 40, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppTypography.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: AppTypography.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onRetry,
            child: Text(context.l10n.actionRetry),
          ),
        ],
      ),
    ),
  );
}
