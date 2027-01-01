import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_list_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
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
    'technology' => l10n.authInterestTechnology,
    _ => code,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topInset = MediaQuery.paddingOf(context).top;
    final topBarOffset = topInset + 74;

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
        body: NightCatalogBackground(
          child: Stack(
            children: [
              Positioned.fill(
                child: BlocBuilder<ReadingListCubit, ReadingListState>(
                  builder: (context, state) => AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      fit: StackFit.expand,
                      alignment: Alignment.center,
                      children: [...previousChildren, ?currentChild],
                    ),
                    child: switch (state) {
                      ReadingListLoading() => Padding(
                        key: const ValueKey<String>('loading'),
                        padding: EdgeInsets.only(top: topBarOffset),
                        child: const EditorialLoadingState(
                          cluster: SemanticCluster.sky,
                          shape: SemanticGlyphShape.roundedHexagon,
                        ),
                      ),
                      ReadingListError(:final failure) => _ReadingErrorView(
                        key: const ValueKey<String>('error'),
                        title: l10n.readingListErrorTitle,
                        message: failure.uiMessageRu,
                        topPadding: topBarOffset,
                        onRetry: () =>
                            unawaited(context.read<ReadingListCubit>().load()),
                      ),
                      final ReadingListReady ready => RefreshIndicator(
                        key: const ValueKey<String>('ready'),
                        edgeOffset: topBarOffset,
                        color: AppColors.inkPrimary,
                        backgroundColor: AppColors.surfacePrimary,
                        onRefresh: () => context.read<ReadingListCubit>().load(
                          interest: ready.selectedInterest,
                          silent: true,
                        ),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(0, topBarOffset, 0, 84),
                          children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20),
                              child: SyncStatusBanner(),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                              child: _CustomImportActionCard(
                                title: l10n.readingCustomImportCardTitle,
                                subtitle: l10n.readingCustomImportCardSubtitle,
                                onTap: () {
                                  AppHaptics.lightTap();
                                  unawaited(
                                    context.push(AppRoutes.readingCustom),
                                  );
                                },
                              ),
                            ),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Row(
                                children: [
                                  EditorialFilterChip(
                                    label: l10n.readingFilterAll,
                                    selected: ready.selectedInterest == null,
                                    cluster: SemanticCluster.sky,
                                    onTap: () => unawaited(
                                      context.read<ReadingListCubit>().load(
                                        silent: true,
                                      ),
                                    ),
                                  ),
                                  for (final code in _interestCodes) ...[
                                    const SizedBox(width: 8),
                                    EditorialFilterChip(
                                      label: _interestLabel(l10n, code),
                                      selected: ready.selectedInterest == code,
                                      cluster: SemanticCluster.sky,
                                      onTap: () => unawaited(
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
                            const SizedBox(height: 20),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: AnimatedSwitcher(
                                duration: AppMotion.chipTransition,
                                child: ready.passages.isEmpty
                                    ? _ReadingEmptyCard(
                                        key: ValueKey<String>(
                                          'empty-${ready.selectedInterest ?? 'all'}',
                                        ),
                                        message: l10n.readingListEmpty,
                                      )
                                    : _buildPassagesColumn(
                                        context,
                                        l10n,
                                        ready,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    },
                  ),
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
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: EditorialScrim(direction: ScrimDirection.bottom),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Row(
                      children: [
                        DarkUtilityIconButton(
                          icon: AppIcons.arrowLeft,
                          size: 42,
                          tooltip: l10n.readingBackTooltip,
                          semanticsLabel: l10n.readingBackTooltip,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            l10n.readingListTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.h1,
                          ),
                        ),
                        const SizedBox(width: 12),
                        DarkUtilityIconButton(
                          icon: AppIcons.notePencil,
                          size: 42,
                          tooltip: l10n.readingCustomImportCardTitle,
                          semanticsLabel: l10n.readingCustomImportCardTitle,
                          onPressed: () {
                            AppHaptics.lightTap();
                            unawaited(context.push(AppRoutes.readingCustom));
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPassagesColumn(
    BuildContext context,
    AppLocalizations l10n,
    ReadingListReady ready,
  ) {
    final firstActiveIndex = ready.passages.indexWhere(
      (passage) => passage.localStatus != ReadingPassageLocalStatus.completed,
    );
    return Column(
      key: ValueKey<String>('list-${ready.selectedInterest ?? 'all'}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < ready.passages.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _ReadingPassageCard(
            passage: ready.passages[i],
            isPrimaryCta: i == firstActiveIndex,
            interestLabel: _interestLabel(
              l10n,
              ready.passages[i].primaryInterest,
            ),
            onStart: () => unawaited(
              _openPassage(
                context,
                passageId: ready.passages[i].id,
                selectedInterest: ready.selectedInterest,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openPassage(
    BuildContext context, {
    required String passageId,
    required String? selectedInterest,
  }) async {
    await context.push(AppRoutes.readingSessionPath(passageId));
    if (context.mounted) {
      await context.read<ReadingListCubit>().load(
        interest: selectedInterest,
        silent: true,
      );
    }
  }
}

final class const _ReadingPassageCard({
  required final ReadingPassageSummary passage,
  required final bool isPrimaryCta,
  required final String interestLabel,
  required final VoidCallback onStart,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accuracy = passage.localLastAccuracyRatio ?? 0.0;
    final ctaLabel = switch (passage.localStatus) {
      ReadingPassageLocalStatus.inProgress => l10n.readingContinueButton,
      ReadingPassageLocalStatus.completed => l10n.readingRetryButton,
      ReadingPassageLocalStatus.notStarted => l10n.readingStartButton,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      child: AmbientColorWashCard(
        cluster: SemanticCluster.sky,
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onStart,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      EditorialEyebrowPill(
                        label: cefrToWire(passage.cefrLevel),
                        cluster: SemanticCluster.sky,
                      ),
                      EditorialEyebrowPill(
                        label: interestLabel,
                        uppercase: true,
                      ),
                      if (passage.isOfflineAvailable)
                        EditorialEyebrowPill(
                          label: l10n.readingOfflineBadge,
                          cluster: SemanticCluster.mint,
                          borderColor: SemanticCluster.mint.accent.withValues(
                            alpha: 0.45,
                          ),
                        ),
                      if (passage.localStatus ==
                          ReadingPassageLocalStatus.inProgress)
                        EditorialEyebrowPill(
                          label: l10n.readingStatusInProgress,
                          cluster: SemanticCluster.amber,
                          uppercase: true,
                        )
                      else if (passage.localStatus ==
                          ReadingPassageLocalStatus.completed)
                        EditorialEyebrowPill(
                          label: l10n.readingStatusCompleted(
                            (accuracy * 100).round(),
                          ),
                          cluster: SemanticCluster.mint,
                          uppercase: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(passage.title, style: AppTypography.h2),
                  if (passage.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(passage.subtitle, style: AppTypography.subtitle),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    l10n.readingPassageMeta(
                      passage.estimatedMinutes,
                      passage.wordCount,
                      passage.questionCount,
                    ),
                    style: AppTypography.tabular(AppTypography.meta),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerRight,
                    child: isPrimaryCta
                        ? InlinePillButton(
                            label: ctaLabel,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            onPressed: onStart,
                          )
                        : SecondaryGhostPillButton(
                            label: ctaLabel,
                            onPressed: onStart,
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

final class const _ReadingEmptyCard({required final String message, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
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
            cluster: SemanticCluster.sky,
            shape: SemanticGlyphShape.cloud,
            size: 44,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: AppTypography.subtitle,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

final class const _ReadingErrorView({
  required final String title,
  required final String message,
  required final double topPadding,
  required final VoidCallback onRetry,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, topPadding, 20, 24),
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
                shape: SemanticGlyphShape.concaveSail,
              ),
              const SizedBox(height: 16),
              Text(title, style: AppTypography.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                message,
                style: AppTypography.subtitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              PrimaryPillButton(
                label: context.l10n.actionRetry,
                margin: EdgeInsets.zero,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

final class const _CustomImportActionCard({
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
                    AppIcons.notePencil,
                    size: 19,
                    color: SemanticCluster.sky.accent,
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
