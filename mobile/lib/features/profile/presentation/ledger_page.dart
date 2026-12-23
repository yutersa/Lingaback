import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const LedgerPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return BlocListener<LedgerCubit, LedgerState>(
      listenWhen: (previous, current) {
        final prevTick = previous is LedgerLoaded ? previous.bannerTick : 0;
        final currTick = current is LedgerLoaded ? current.bannerTick : 0;
        return currTick > prevTick;
      },
      listener: (context, state) {
        if (state case LedgerLoaded(:final bannerFailure?)) {
          ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
          context.read<LedgerCubit>().clearBannerFailure();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Stack(
          children: [
            BlocBuilder<LedgerCubit, LedgerState>(
              builder: (context, state) => switch (state) {
                LedgerLoading() => const EditorialLoadingState(
                  cluster: SemanticCluster.sky,
                ),
                LedgerError(:final failure) => _LedgerErrorView(
                  message: failure.uiMessageRu,
                  topClearance: topInset + 136,
                  onRetry: () => unawaited(context.read<LedgerCubit>().load()),
                ),
                final LedgerLoaded loaded => RefreshIndicator(
                  edgeOffset: topInset + 136,
                  onRefresh: () =>
                      context.read<LedgerCubit>().load(silent: true),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(0, topInset + 136, 0, 100),
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: SyncStatusBanner(),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _BalanceSummaryCard(gems: loaded.currentGems),
                      ),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: disableAnimations
                            ? Duration.zero
                            : AppMotion.chipTransition,
                        child: loaded.entries.isEmpty
                            ? Padding(
                                key: const ValueKey<bool>(true),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AppColors.surfacePrimary,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.card,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Text(
                                      context.l10n.ledgerEmptyMessage,
                                      style: AppTypography.body.copyWith(
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : _LedgerEntriesList(
                                key: const ValueKey<bool>(false),
                                entries: loaded.entries,
                                nowUtc: loaded.nowUtc,
                              ),
                      ),
                      if (loaded.hasMore) ...[
                        const SizedBox(height: 20),
                        Center(
                          child: SecondaryGhostPillButton(
                            label: context.l10n.ledgerLoadMore,
                            isLoading: loaded.isLoadingMore,
                            onPressed: loaded.isLoadingMore
                                ? null
                                : () => unawaited(
                                    context.read<LedgerCubit>().loadMore(),
                                  ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              },
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: EditorialScrim(direction: ScrimDirection.bottom),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                    color: AppColors.canvas,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DarkUtilityIconButton(
                              icon: AppIcons.arrowLeft,
                              size: 42,
                              tooltip: context.l10n.readingBackTooltip,
                              semanticsLabel: context.l10n.readingBackTooltip,
                              onPressed: () => Navigator.of(context).maybePop(),
                            ),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                context.l10n.profileLedgerTitle,
                                maxLines: 1,
                                style: AppTypography.h1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const EditorialScrim(
                    direction: ScrimDirection.top,
                    height: 24,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _BalanceSummaryCard({required final int gems})
    extends StatefulWidget {
  @override
  State<_BalanceSummaryCard> createState() => _BalanceSummaryCardState();
}

final class _BalanceSummaryCardState() extends State<_BalanceSummaryCard> {
  int _previousGems = 0;

  @override
  void initState() {
    super.initState();
    _previousGems = widget.gems;
  }

  @override
  void didUpdateWidget(covariant _BalanceSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gems != widget.gems) {
      _previousGems = oldWidget.gems;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return AmbientColorWashCard(
      cluster: SemanticCluster.sky,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.ledgerBalanceLabel.toUpperCase(),
                  style: AppTypography.eyebrow.copyWith(
                    color: SemanticCluster.sky.accent,
                  ),
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: _previousGems, end: widget.gems),
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedGems, _) => Text(
                    context.l10n
                        .learnGemsCount(animatedGems)
                        .replaceFirst(
                          '$animatedGems',
                          formatNumber(animatedGems),
                        ),
                    style: AppTypography.tabular(AppTypography.h1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          const SemanticGlyph(
            cluster: SemanticCluster.sky,
            shape: SemanticGlyphShape.roundedHexagon,
            size: 56,
          ),
        ],
      ),
    );
  }
}

final class const _LedgerEntriesList({
  required final List<EconomyLedgerEntry> entries,
  required final DateTime nowUtc,
  super.key,
}) extends StatefulWidget {
  @override
  State<_LedgerEntriesList> createState() => _LedgerEntriesListState();
}

final class _LedgerEntriesListState() extends State<_LedgerEntriesList> {
  int _animatedFromIndex = 0;

  @override
  void initState() {
    super.initState();
    _animatedFromIndex = widget.entries.length;
  }

  @override
  void didUpdateWidget(covariant _LedgerEntriesList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldEntries = oldWidget.entries;
    final newEntries = widget.entries;
    if (newEntries.length > oldEntries.length &&
        (oldEntries.isEmpty ||
            (newEntries.isNotEmpty &&
                oldEntries.first.id == newEntries.first.id))) {
      _animatedFromIndex = oldEntries.length;
    } else if (newEntries.length != oldEntries.length ||
        (newEntries.isNotEmpty &&
            oldEntries.isNotEmpty &&
            oldEntries.first.id != newEntries.first.id)) {
      _animatedFromIndex = newEntries.length;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.entries.length; i++)
          _buildEntry(widget.entries[i], i, disableAnimations),
      ],
    );
  }

  Widget _buildEntry(
    EconomyLedgerEntry entry,
    int index,
    bool disableAnimations,
  ) {
    final row = _LedgerEntryItem(
      key: ValueKey<String>(entry.id),
      entry: entry,
      nowUtc: widget.nowUtc,
      showDivider: index < widget.entries.length - 1,
    );
    if (disableAnimations || index < _animatedFromIndex) {
      return row;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('fade_${entry.id}'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
      child: row,
    );
  }
}

final class const _LedgerEntryItem({
  required final EconomyLedgerEntry entry,
  required final DateTime nowUtc,
  required final bool showDivider,
  super.key,
}) extends StatelessWidget {
  String _formatSignedDelta(int value) {
    if (value > 0) {
      return '+${formatNumber(value)}';
    }
    if (value < 0) {
      return '\u2212${formatNumber(value.abs())}';
    }
    return formatNumber(0);
  }

  String _operationTitle(AppLocalizations l10n, EconomyOperationType type) =>
      switch (type) {
        EconomyOperationType.lessonReward => l10n.ledgerOpLessonReward,
        EconomyOperationType.questReward => l10n.ledgerOpQuestReward,
        EconomyOperationType.shopHeartRefill => l10n.ledgerOpShopHeartRefill,
        EconomyOperationType.shopStreakFreeze => l10n.ledgerOpShopStreakFreeze,
        EconomyOperationType.streakFreezeConsumed =>
          l10n.ledgerOpStreakFreezeConsumed,
        EconomyOperationType.crdtOfflineSync => l10n.ledgerOpOfflineSync,
        EconomyOperationType.adminAdjustment => l10n.ledgerOpAdminAdjustment,
      };

  String _formatEntryDate(AppLocalizations l10n) {
    final createdLocal = entry.createdAtUtc.toLocal();
    final nowLocal = nowUtc.toLocal();
    final createdDayUtc = DateTime.utc(
      createdLocal.year,
      createdLocal.month,
      createdLocal.day,
    );
    final nowDayUtc = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
    final dayLabel = formatRelativeDateRu(
      createdDayUtc,
      nowUtc: nowDayUtc,
      l10n: l10n,
    );
    final diffDays = createdDayUtc.difference(nowDayUtc).inDays;
    if (diffDays == 0 || diffDays == -1) {
      final hh = createdLocal.hour.toString().padLeft(2, '0');
      final mm = createdLocal.minute.toString().padLeft(2, '0');
      return l10n.ledgerDateWithTime(dayLabel, '$hh:$mm');
    }
    return dayLabel;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final gemsDelta = entry.gemsDelta;
    final xpDelta = entry.xpDelta;
    final freezeDelta = entry.streakFreezesDelta;
    final gemsText = _formatSignedDelta(gemsDelta);
    final gemsColor = gemsDelta > 0
        ? SemanticCluster.mint.accent
        : (gemsDelta == 0 ? AppColors.inkSecondary : AppColors.inkPrimary);
    final secondaryDeltas = <String>[
      if (xpDelta != 0) l10n.ledgerXpDelta(_formatSignedDelta(xpDelta)),
      if (freezeDelta != 0)
        l10n.ledgerFreezeDelta(_formatSignedDelta(freezeDelta)),
    ];

    return LedgerListRow(
      title: _operationTitle(l10n, entry.operationType),
      timestamp: _formatEntryDate(l10n),
      primaryDelta: gemsText,
      primaryDeltaColor: gemsColor,
      secondaryDeltas: secondaryDeltas,
      showDivider: showDivider,
    );
  }
}

final class const _LedgerErrorView({
  required final String message,
  required final double topClearance,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight =
            constraints.maxHeight - topClearance - bottomInset - 20;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, topClearance, 20, bottomInset + 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: availableHeight > 0 ? availableHeight : 0,
            ),
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfacePrimary,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.l10n.ledgerErrorTitle,
                        style: AppTypography.h2,
                      ),
                      const SizedBox(height: 8),
                      Text(message, style: AppTypography.subtitle),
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
          ),
        );
      },
    );
  }
}
