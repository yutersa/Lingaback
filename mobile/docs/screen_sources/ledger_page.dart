import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/ledger_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const LedgerPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocListener<LedgerCubit, LedgerState>(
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
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: context.l10n.actionClose,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(AppIcons.arrowLeft, size: 22),
          ),
        ),
        title: Text(context.l10n.profileLedgerTitle),
      ),
      body: SafeArea(
        child: BlocBuilder<LedgerCubit, LedgerState>(
          builder: (context, state) => switch (state) {
            LedgerLoading() => const Center(child: CircularProgressIndicator()),
            LedgerError(:final failure) => _LedgerErrorView(
              message: failure.uiMessageRu,
              onRetry: () => unawaited(context.read<LedgerCubit>().load()),
            ),
            final LedgerLoaded loaded => RefreshIndicator(
              onRefresh: () => context.read<LedgerCubit>().load(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  const SyncStatusBanner(),
                  _BalanceSummaryCard(gems: loaded.currentGems),
                  const SizedBox(height: 16),
                  if (loaded.entries.isEmpty)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfacePrimary,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderHairline),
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
                    )
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfacePrimary,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderHairline),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < loaded.entries.length; i++) ...[
                            _LedgerEntryRow(
                              entry: loaded.entries[i],
                              nowUtc: loaded.nowUtc,
                            ),
                            if (i < loaded.entries.length - 1)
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
                    ),
                  if (loaded.hasMore) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: loaded.isLoadingMore
                            ? null
                            : () => unawaited(
                                context.read<LedgerCubit>().loadMore(),
                              ),
                        child: loaded.isLoadingMore
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(context.l10n.ledgerLoadMore),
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

final class const _BalanceSummaryCard({required final int gems})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.borderHairline),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.gemsTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Padding(
              padding: EdgeInsets.all(10),
              child: Icon(
                AppIcons.diamondFill,
                size: 22,
                color: AppColors.gems,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.ledgerBalanceLabel,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.learnGemsCount(gems),
                  style: AppTypography.tabular(AppTypography.sectionTitle),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

final class const _LedgerEntryRow({
  required final EconomyLedgerEntry entry,
  required final DateTime nowUtc,
}) extends StatelessWidget {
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
    final gemsSign = gemsDelta > 0 ? '+' : '';
    final gemsText = '$gemsSign${formatNumber(gemsDelta)}';
    final gemsColor = gemsDelta >= 0 ? AppColors.success : AppColors.danger;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _operationTitle(l10n, entry.operationType),
                  style: AppTypography.bodyStrong,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatEntryDate(l10n),
                  style: AppTypography.tabular(
                    AppTypography.caption.copyWith(
                      color: AppColors.inkSecondary,
                    ),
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
                gemsText,
                style: AppTypography.tabular(
                  AppTypography.bodyStrong.copyWith(color: gemsColor),
                ),
              ),
              if (xpDelta != 0) ...[
                const SizedBox(height: 2),
                Text(
                  l10n.ledgerXpDelta(xpDelta > 0 ? '+$xpDelta' : '$xpDelta'),
                  style: AppTypography.tabular(
                    AppTypography.micro.copyWith(color: AppColors.inkSecondary),
                  ),
                ),
              ],
              if (freezeDelta != 0) ...[
                const SizedBox(height: 2),
                Text(
                  l10n.ledgerFreezeDelta(
                    freezeDelta > 0 ? '+$freezeDelta' : '$freezeDelta',
                  ),
                  style: AppTypography.tabular(
                    AppTypography.micro.copyWith(color: AppColors.gems),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

final class const _LedgerErrorView({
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
                context.l10n.ledgerErrorTitle,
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
