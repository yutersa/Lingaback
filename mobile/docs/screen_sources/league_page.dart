import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_cubit.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const LeaguePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocListener<LeagueCubit, LeagueState>(
    listenWhen: (previous, current) {
      final prevTick = previous is LeagueLoaded ? previous.bannerTick : 0;
      final currTick = current is LeagueLoaded ? current.bannerTick : 0;
      return currTick > prevTick;
    },
    listener: (context, state) {
      if (state case LeagueLoaded(:final bannerFailure?)) {
        ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
        context.read<LeagueCubit>().clearBannerFailure();
      }
    },
    child: Scaffold(
      appBar: AppBar(title: Text(context.l10n.leagueTitle)),
      body: SafeArea(
        child: BlocBuilder<LeagueCubit, LeagueState>(
          builder: (context, state) => switch (state) {
            LeagueLoading() => const Center(child: CircularProgressIndicator()),
            LeagueError(:final failure) => _LeagueErrorView(
              message: failure.uiMessageRu,
              onRetry: () => unawaited(context.read<LeagueCubit>().load()),
            ),
            final LeagueLoaded loaded => RefreshIndicator(
              onRefresh: () => context.read<LeagueCubit>().load(silent: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  const SyncStatusBanner(),
                  _SectionTitle(title: context.l10n.leagueQuestsSectionTitle),
                  const SizedBox(height: 8),
                  _QuestsCard(
                    quests: loaded.dashboard.quests,
                    claimingQuestId: loaded.claimingQuestId,
                    onClaimQuest: (questId) => unawaited(
                      context.read<LeagueCubit>().claimQuest(questId),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle(
                    title: context.l10n.leagueShopSectionTitle,
                    trailing: _GemsChip(gems: loaded.dashboard.balance.gems),
                  ),
                  const SizedBox(height: 8),
                  _ShopCard(
                    balance: loaded.dashboard.balance,
                    isPurchasingHearts: loaded.isPurchasingHearts,
                    isPurchasingFreeze: loaded.isPurchasingFreeze,
                    onBuyHearts: () =>
                        unawaited(context.read<LeagueCubit>().purchaseHearts()),
                    onBuyFreeze: () => unawaited(
                      context.read<LeagueCubit>().purchaseStreakFreeze(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle(title: context.l10n.leagueSectionTitle),
                  const SizedBox(height: 8),
                  _LeagueStandingsCard(
                    standings: loaded.dashboard.standings,
                    leagueUnavailable: loaded.dashboard.leagueUnavailable,
                    currentUserId: loaded.dashboard.currentUserId,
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

final class const _SectionTitle({
  required final String title,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: AppTypography.sectionTitle)),
      ?trailing,
    ],
  );
}

final class const _GemsChip({required final int gems}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.gemsTint,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.borderHairline),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.diamondFill, size: 15, color: AppColors.gems),
          const SizedBox(width: 6),
          Text(
            formatNumber(gems),
            style: AppTypography.tabular(
              AppTypography.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.gems,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

final class const _QuestsCard({
  required final List<LeagueQuestItem> quests,
  required final String? claimingQuestId,
  required final ValueChanged<String> onClaimQuest,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (quests.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderHairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l10n.leagueQuestsEmpty,
            style: AppTypography.body.copyWith(color: AppColors.inkSecondary),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        children: [
          for (var i = 0; i < quests.length; i++) ...[
            _QuestRow(
              quest: quests[i],
              isClaiming: claimingQuestId == quests[i].id,
              isAnyClaiming: claimingQuestId != null,
              onClaim: () => onClaimQuest(quests[i].id),
            ),
            if (i < quests.length - 1)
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
}

final class const _QuestRow({
  required final LeagueQuestItem quest,
  required final bool isClaiming,
  required final bool isAnyClaiming,
  required final VoidCallback onClaim,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = switch (quest.actionType) {
      QuestActionType.earnXp => l10n.questEarnXp(quest.targetAmount),
      QuestActionType.completeLessons => l10n.questCompleteLessons(
        quest.targetAmount,
      ),
      QuestActionType.perfectAnswers => l10n.questPerfectAnswers(
        quest.targetAmount,
      ),
      QuestActionType.speakWords => l10n.questSpeakWords(quest.targetAmount),
    };

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTypography.bodyStrong)),
              const SizedBox(width: 12),
              if (quest.rewardClaimed)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.successTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.checkCircle,
                          size: 14,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.questClaimedBadge,
                          style: AppTypography.micro.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (quest.isCompleted)
                FilledButton(
                  onPressed: isAnyClaiming ? null : onClaim,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: isClaiming
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.surfacePrimary,
                          ),
                        )
                      : Text(l10n.leagueQuestClaimButton(quest.rewardGems)),
                )
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.gemsTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.diamondFill,
                          size: 13,
                          color: AppColors.gems,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '+${quest.rewardGems}',
                          style: AppTypography.tabular(
                            AppTypography.micro.copyWith(color: AppColors.gems),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: quest.progress,
                    minHeight: 6,
                    backgroundColor: AppColors.surfaceSecondary,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      quest.isCompleted
                          ? AppColors.success
                          : AppColors.inkPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.questProgressCount(
                  quest.currentAmount,
                  quest.targetAmount,
                ),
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

final class const _ShopCard({
  required final LeagueBalanceSnapshot balance,
  required final bool isPurchasingHearts,
  required final bool isPurchasingFreeze,
  required final VoidCallback onBuyHearts,
  required final VoidCallback onBuyFreeze,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final heartsFull = balance.isPremium || balance.hearts >= 5;
    final freezesFull = balance.streakFreezes >= 2;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        children: [
          _ShopItemRow(
            icon: AppIcons.heartFill,
            iconColor: AppColors.accentCrimson,
            iconBackground: AppColors.dangerTint,
            title: l10n.leagueShopHeartsTitle,
            subtitle: l10n.leagueShopHeartsSubtitle,
            priceText: '100',
            disabledLabel: balance.isPremium
                ? l10n.learnHeartsUnlimited
                : (heartsFull ? l10n.leagueShopHeartsFull : null),
            isLoading: isPurchasingHearts,
            onPressed: heartsFull || isPurchasingHearts ? null : onBuyHearts,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.borderHairline,
          ),
          _ShopItemRow(
            icon: AppIcons.snowflakeFill,
            iconColor: AppColors.gems,
            iconBackground: AppColors.gemsTint,
            title: l10n.leagueShopFreezeTitle,
            subtitle: l10n.leagueShopFreezeSubtitle(balance.streakFreezes),
            priceText: '200',
            disabledLabel: freezesFull ? l10n.leagueShopFreezeMax : null,
            isLoading: isPurchasingFreeze,
            onPressed: freezesFull || isPurchasingFreeze ? null : onBuyFreeze,
          ),
        ],
      ),
    );
  }
}

final class const _ShopItemRow({
  required final IconData icon,
  required final Color iconColor,
  required final Color iconBackground,
  required final String title,
  required final String subtitle,
  required final String priceText,
  final String? disabledLabel,
  required final bool isLoading,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, size: 22, color: iconColor),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.bodyStrong),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (disabledLabel case final String resolvedDisabledLabel)
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Text(
                resolvedDisabledLabel,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSecondary,
                ),
              ),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 84),
            child: FilledButton(
              onPressed: onPressed,
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.surfacePrimary,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          priceText,
                          style: AppTypography.tabular(
                            AppTypography.bodyStrong.copyWith(
                              color: AppColors.surfacePrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          AppIcons.diamondFill,
                          size: 16,
                          color: AppColors.surfacePrimary,
                        ),
                      ],
                    ),
            ),
          ),
      ],
    ),
  );
}

final class const _LeagueStandingsCard({
  required final LeagueStandingsSnapshot? standings,
  required final bool leagueUnavailable,
  required final String? currentUserId,
  required final DateTime nowUtc,
}) extends StatelessWidget {
  String _tierTitle(AppLocalizations l10n, ContractLeagueTier tier) =>
      switch (tier) {
        ContractLeagueTier.bronze => l10n.leagueTierBronze,
        ContractLeagueTier.silver => l10n.leagueTierSilver,
        ContractLeagueTier.gold => l10n.leagueTierGold,
        ContractLeagueTier.sapphire => l10n.leagueTierSapphire,
        ContractLeagueTier.ruby => l10n.leagueTierRuby,
        ContractLeagueTier.emerald => l10n.leagueTierEmerald,
        ContractLeagueTier.amethyst => l10n.leagueTierAmethyst,
        ContractLeagueTier.pearl => l10n.leagueTierPearl,
        ContractLeagueTier.obsidian => l10n.leagueTierObsidian,
        ContractLeagueTier.diamond => l10n.leagueTierDiamond,
      };

  String _cycleCountdown(AppLocalizations l10n, DateTime cycleEndsAtUtc) {
    final diff = cycleEndsAtUtc.difference(nowUtc);
    if (diff.isNegative || diff.inMinutes <= 0) {
      return l10n.leagueEndedLabel;
    }
    if (diff.inDays >= 1) {
      return l10n.leagueEndsInDaysHours(diff.inDays, diff.inHours % 24);
    }
    return l10n.leagueEndsInHoursMinutes(diff.inHours, diff.inMinutes % 60);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = standings;
    if (leagueUnavailable || current == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderHairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                AppIcons.trophy,
                size: 22,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.leagueUnavailableMessage,
                  style: AppTypography.body.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final rows = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Row(
          children: [
            const Icon(AppIcons.trophyFill, size: 20, color: AppColors.warning),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _tierTitle(l10n, current.tier),
                style: AppTypography.sectionTitle,
              ),
            ),
            Text(
              _cycleCountdown(l10n, current.cycleEndsAtUtc),
              style: AppTypography.tabular(
                AppTypography.caption.copyWith(color: AppColors.inkSecondary),
              ),
            ),
          ],
        ),
      ),
    ];

    LeagueZone? lastZone;
    for (var i = 0; i < current.participants.length; i++) {
      final participant = current.participants[i];
      if (participant.zone != lastZone) {
        lastZone = participant.zone;
        rows.add(_ZoneHeader(zone: participant.zone));
      }
      rows.add(
        _ParticipantRow(
          participant: participant,
          isCurrentUser:
              currentUserId != null && participant.userId == currentUserId,
        ),
      );
      if (i < current.participants.length - 1 &&
          current.participants[i + 1].zone == participant.zone) {
        rows.add(
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.borderHairline,
          ),
        );
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    );
  }
}

final class const _ZoneHeader({required final LeagueZone zone})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, accentColor, backgroundColor) = switch (zone) {
      LeagueZone.promotion => (
        l10n.leagueZonePromotion,
        AppColors.success,
        AppColors.successTint,
      ),
      LeagueZone.safe => (
        l10n.leagueZoneSafe,
        AppColors.inkSecondary,
        AppColors.surfaceSecondary,
      ),
      LeagueZone.relegation => (
        l10n.leagueZoneRelegation,
        AppColors.danger,
        AppColors.dangerTint,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: const Border.symmetric(
          horizontal: BorderSide(color: AppColors.borderHairline),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Text(
          label,
          style: AppTypography.micro.copyWith(color: accentColor),
        ),
      ),
    );
  }
}

final class const _ParticipantRow({
  required final LeagueParticipant participant,
  required final bool isCurrentUser,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final zoneColor = switch (participant.zone) {
      LeagueZone.promotion => AppColors.success,
      LeagueZone.safe => AppColors.inkSecondary,
      LeagueZone.relegation => AppColors.danger,
    };
    final formattedXp = formatNumber(participant.weeklyXp);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppColors.surfaceSecondary
            : AppColors.surfacePrimary,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '${participant.rank}',
                style: AppTypography.tabular(
                  AppTypography.bodyStrong.copyWith(color: zoneColor),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                participant.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: isCurrentUser
                    ? AppTypography.bodyStrong
                    : AppTypography.body,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              context.l10n.leagueXpValue(formattedXp),
              style: AppTypography.tabular(
                isCurrentUser
                    ? AppTypography.bodyStrong
                    : AppTypography.caption.copyWith(
                        color: AppColors.inkSecondary,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _LeagueErrorView({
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
                context.l10n.leagueErrorTitle,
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
