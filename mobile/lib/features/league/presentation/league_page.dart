import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_router.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_cubit.dart';
import 'package:yazykoved_mobile/features/league/presentation/league_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const LeaguePage({super.key}) extends StatefulWidget {
  @override
  State<LeaguePage> createState() => _LeaguePageState();
}

final class _LeaguePageState()
    extends State<LeaguePage>
    with WidgetsBindingObserver {
  bool _isTabActive = true;
  bool _isAppResumed = true;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _isAppResumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isTabActive = ShellTabScope.isTabActive(context, 2);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed != resumed) {
      setState(() {
        _isAppResumed = resumed;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isTickerActive = _isTabActive && _isAppResumed;

    return BlocListener<LeagueCubit, LeagueState>(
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
        backgroundColor: AppColors.canvas,
        body: BlocBuilder<LeagueCubit, LeagueState>(
          builder: (context, state) => Stack(
            children: [
              switch (state) {
                LeagueLoading() => const EditorialLoadingState(),
                LeagueError(:final failure) => _LeagueErrorView(
                  message: failure.uiMessageRu,
                  topClearance: topInset + 116,
                  onRetry: () => unawaited(context.read<LeagueCubit>().load()),
                ),
                final LeagueLoaded loaded => RefreshIndicator(
                  edgeOffset: topInset + 116,
                  onRefresh: () =>
                      context.read<LeagueCubit>().load(silent: true),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      topInset + 116,
                      20,
                      100 + bottomInset,
                    ),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SyncStatusBanner(),
                          _SectionTitle(
                            title: context.l10n.leagueQuestsSectionTitle,
                          ),
                          const SizedBox(height: 12),
                          _QuestsSection(
                            quests: loaded.dashboard.quests,
                            claimingQuestId: loaded.claimingQuestId,
                            onClaimQuest: (questId) => unawaited(
                              context.read<LeagueCubit>().claimQuest(questId),
                            ),
                          ),
                          const SizedBox(height: 28),
                          _SectionTitle(
                            title: context.l10n.leagueShopSectionTitle,
                          ),
                          const SizedBox(height: 12),
                          _ShopSection(
                            balance: loaded.dashboard.balance,
                            isPurchasingHearts: loaded.isPurchasingHearts,
                            isPurchasingFreeze: loaded.isPurchasingFreeze,
                            onBuyHearts: () => unawaited(
                              context.read<LeagueCubit>().purchaseHearts(),
                            ),
                            onBuyFreeze: () => unawaited(
                              context
                                  .read<LeagueCubit>()
                                  .purchaseStreakFreeze(),
                            ),
                          ),
                          const SizedBox(height: 28),
                          _SectionTitle(title: context.l10n.leagueSectionTitle),
                          const SizedBox(height: 12),
                          _LeagueStandingsSection(
                            standings: loaded.dashboard.standings,
                            leagueUnavailable:
                                loaded.dashboard.leagueUnavailable,
                            currentUserId: loaded.dashboard.currentUserId,
                            nowUtc: loaded.nowUtc,
                            isActive: isTickerActive,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              },
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ColoredBox(
                      color: AppColors.canvas,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: EditorialRotatingSubtitleHeadline(
                                  staticLine: context.l10n.leagueTitle,
                                  rotatingLines: [
                                    context.l10n.leagueRotatingLine1,
                                    context.l10n.leagueRotatingLine2,
                                    context.l10n.leagueRotatingLine3,
                                  ],
                                  baseStyle: AppTypography.h1,
                                  period:
                                      state is LeagueLoaded && isTickerActive
                                      ? const Duration(seconds: 4)
                                      : null,
                                  textAlign: TextAlign.start,
                                ),
                              ),
                              if (state case final LeagueLoaded loaded) ...[
                                const SizedBox(width: 12),
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: ResourceStatusPill(
                                    leading: const EditorialResourceIcon.gem(
                                      size: 16,
                                    ),
                                    text: formatNumber(
                                      loaded.dashboard.balance.gems,
                                    ),
                                    accentColor: SemanticCluster.sky.accent,
                                    onTap: () => unawaited(
                                      context.push(AppRoutes.profileLedger),
                                    ),
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}

final class const _SectionTitle({required final String title})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(title, style: AppTypography.h2);
}

final class const _QuestsSection({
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
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            l10n.leagueQuestsEmpty,
            style: AppTypography.body.copyWith(color: AppColors.inkSecondary),
          ),
        ),
      );
    }

    String? firstClaimableQuestId;
    for (final quest in quests) {
      if (quest.isCompleted && !quest.rewardClaimed) {
        firstClaimableQuestId = quest.id;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < quests.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _QuestCard(
            quest: quests[i],
            isPrimaryClaim: quests[i].id == firstClaimableQuestId,
            isClaiming: claimingQuestId == quests[i].id,
            isAnyClaiming: claimingQuestId != null,
            onClaim: () => onClaimQuest(quests[i].id),
          ),
        ],
      ],
    );
  }
}

final class const _QuestCard({
  required final LeagueQuestItem quest,
  required final bool isPrimaryClaim,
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
    final isClaimable = quest.isCompleted && !quest.rewardClaimed;

    final Widget trailingStatus = AnimatedSwitcher(
      duration: AppMotion.chipTransition,
      child: quest.rewardClaimed
          ? DecoratedBox(
              key: ValueKey<String>('claimed_${quest.id}'),
              decoration: ShapeDecoration(
                color: SemanticCluster.mint.chipFill,
                shape: const StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.check,
                      size: 14,
                      color: SemanticCluster.mint.accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.questClaimedBadge,
                      style: AppTypography.meta.copyWith(
                        fontWeight: FontWeight.w600,
                        color: SemanticCluster.mint.accent,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : isClaimable
          ? (isPrimaryClaim
                ? InlinePillButton(
                    key: ValueKey<String>('claim_${quest.id}'),
                    label: l10n.leagueQuestClaimButton(quest.rewardGems),
                    isLoading: isClaiming,
                    onPressed: isAnyClaiming ? null : onClaim,
                  )
                : SecondaryGhostPillButton(
                    key: ValueKey<String>('claim_${quest.id}'),
                    label: l10n.leagueQuestClaimButton(quest.rewardGems),
                    isLoading: isClaiming,
                    onPressed: isAnyClaiming ? null : onClaim,
                  ))
          : DecoratedBox(
              key: ValueKey<String>('reward_${quest.id}'),
              decoration: ShapeDecoration(
                color: SemanticCluster.mint.chipFill,
                shape: const StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EditorialResourceIcon.gem(
                      size: 15,
                      cluster: SemanticCluster.mint,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '+${quest.rewardGems}',
                      style: AppTypography.tabular(AppTypography.meta).copyWith(
                        fontWeight: FontWeight.w600,
                        color: SemanticCluster.mint.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppTypography.rowTitle)),
            const SizedBox(width: 12),
            trailingStatus,
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: EditorialProgressBar(
                progress: quest.progress,
                cluster: SemanticCluster.mint,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              l10n.questProgressCount(quest.currentAmount, quest.targetAmount),
              style: AppTypography.tabular(AppTypography.meta),
            ),
          ],
        ),
      ],
    );

    if (isClaimable) {
      return AmbientColorWashCard(
        cluster: SemanticCluster.mint,
        borderRadius: AppRadii.card,
        child: content,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Padding(padding: const EdgeInsets.all(20), child: content),
    );
  }
}

final class const _ShopSection({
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
    final heartsDisabledLabel = balance.isPremium
        ? l10n.learnHeartsUnlimited
        : (heartsFull ? l10n.leagueShopHeartsFull : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShopItemCard(
          cluster: SemanticCluster.coral,
          glyphShape: SemanticGlyphShape.flower,
          title: l10n.leagueShopHeartsTitle,
          subtitle: l10n.leagueShopHeartsSubtitle,
          priceText: formatNumber(100),
          disabledLabel: heartsDisabledLabel,
          isLoading: isPurchasingHearts,
          onPressed: heartsFull || isPurchasingHearts ? null : onBuyHearts,
        ),
        const SizedBox(height: 10),
        _ShopItemCard(
          cluster: SemanticCluster.sky,
          glyphShape: SemanticGlyphShape.roundedHexagon,
          title: l10n.leagueShopFreezeTitle,
          subtitle: l10n.leagueShopFreezeSubtitle(balance.streakFreezes),
          priceText: formatNumber(200),
          disabledLabel: freezesFull ? l10n.leagueShopFreezeMax : null,
          isLoading: isPurchasingFreeze,
          onPressed: freezesFull || isPurchasingFreeze ? null : onBuyFreeze,
        ),
      ],
    );
  }
}

final class const _ShopItemCard({
  required final SemanticCluster cluster,
  required final SemanticGlyphShape glyphShape,
  required final String title,
  required final String subtitle,
  required final String priceText,
  required final bool isLoading,
  required final VoidCallback? onPressed,
  final String? disabledLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final resolvedDisabledLabel = disabledLabel;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SemanticGlyph(cluster: cluster, shape: glyphShape, size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.rowTitle),
                      const SizedBox(height: 4),
                      Text(subtitle, style: AppTypography.meta),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (resolvedDisabledLabel != null)
                  EditorialPricePillButton(
                    label: resolvedDisabledLabel,
                    onPressed: null,
                  )
                else
                  EditorialPricePillButton(
                    label: priceText,
                    leading: const EditorialResourceIcon.gem(size: 16),
                    isLoading: isLoading,
                    onPressed: onPressed,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class const _LeagueStandingsSection({
  required final LeagueStandingsSnapshot? standings,
  required final bool leagueUnavailable,
  required final String? currentUserId,
  required final DateTime nowUtc,
  final bool isActive = true,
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
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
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

    final rows = <Widget>[];
    LeagueZone? lastZone;
    for (var i = 0; i < current.participants.length; i++) {
      final participant = current.participants[i];
      if (participant.zone != lastZone) {
        lastZone = participant.zone;
        rows.add(_ZoneHeader(zone: participant.zone, isFirst: i == 0));
      }
      rows.add(
        _ParticipantRow(
          participant: participant,
          isCurrentUser:
              currentUserId != null && participant.userId == currentUserId,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.cardLarge),
          child: AmbientColorWashCard(
            cluster: SemanticCluster.amber,
            glowAlignment: const Alignment(-0.7, 0.0),
            padding: EdgeInsets.zero,
            child: Stack(
              children: [
                Positioned.fill(
                  child: _AmbientReactionSilhouettes(isActive: isActive),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: 0.36,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(AppRadii.card),
                          ),
                          child: TickerMode(
                            enabled:
                                isActive &&
                                TickerMode.valuesOf(context).enabled,
                            child: const FloatingCelebrationGlyphs(
                              cluster: SemanticCluster.amber,
                              shape: SemanticGlyphShape.crown,
                              count: 8,
                              fullScreen: true,
                              repeat: true,
                              maxOpacity: 0.24,
                              maxGlyphSize: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const SemanticGlyph(
                        cluster: SemanticCluster.amber,
                        shape: SemanticGlyphShape.crown,
                        size: 52,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tierTitle(l10n, current.tier),
                              style: AppTypography.h2,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _cycleCountdown(l10n, current.cycleEndsAtUtc),
                              style: AppTypography.tabular(AppTypography.meta),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfacePrimary,
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

final class const _ZoneHeader({
  required final LeagueZone zone,
  required final bool isFirst,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, accentColor) = switch (zone) {
      LeagueZone.promotion => (
        l10n.leagueZonePromotion,
        SemanticCluster.mint.accent,
      ),
      LeagueZone.safe => (l10n.leagueZoneSafe, AppColors.inkSecondary),
      LeagueZone.relegation => (
        l10n.leagueZoneRelegation,
        SemanticCluster.coral.accent,
      ),
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(10, isFirst ? 6 : 16, 10, 6),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.eyebrow.copyWith(color: accentColor),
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
      LeagueZone.promotion => SemanticCluster.mint.accent,
      LeagueZone.safe => AppColors.inkSecondary,
      LeagueZone.relegation => SemanticCluster.coral.accent,
    };
    final formattedXp = formatNumber(participant.weeklyXp);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isCurrentUser ? AppColors.surfaceElevated : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.actionRow),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 40),
              child: Text(
                '${participant.rank}',
                maxLines: 1,
                softWrap: false,
                style: AppTypography.tabular(
                  AppTypography.rowTitle.copyWith(color: zoneColor),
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
                    ? AppTypography.rowTitle
                    : AppTypography.body,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              context.l10n.leagueXpValue(formattedXp),
              style: AppTypography.tabular(
                isCurrentUser ? AppTypography.rowTitle : AppTypography.meta,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _ReactionOrbSpec({
  required final double rightInset,
  required final double size,
  required final IconData icon,
  required final SemanticCluster cluster,
  required final double phase,
  required final double swayX,
  required final double peakOpacity,
  required final double? staticTop,
});

final class const _SupportBubbleSpec({
  required final double rightInset,
  required final int labelIndex,
  required final double phase,
  required final double swayX,
  required final double peakOpacity,
  required final double? staticTop,
});

final class const _AmbientReactionSilhouettes({final bool isActive = true})
    extends StatefulWidget {
  @override
  State<_AmbientReactionSilhouettes> createState() =>
      _AmbientReactionSilhouettesState();
}

final class _AmbientReactionSilhouettesState()
    extends State<_AmbientReactionSilhouettes>
    with SingleTickerProviderStateMixin {
  static const Duration _cycleDuration = Duration(seconds: 12);

  static const List<_ReactionOrbSpec> _orbSpecs = [
    _ReactionOrbSpec(
      rightInset: 90,
      size: 48,
      icon: AppIcons.trophy,
      cluster: SemanticCluster.amber,
      phase: 0.12,
      swayX: 4,
      peakOpacity: 0.28,
      staticTop: 22,
    ),
    _ReactionOrbSpec(
      rightInset: 14,
      size: 50,
      icon: AppIcons.diamond,
      cluster: SemanticCluster.sky,
      phase: 0.46,
      swayX: 5,
      peakOpacity: 0.24,
      staticTop: 20,
    ),
    _ReactionOrbSpec(
      rightInset: 50,
      size: 52,
      icon: AppIcons.check,
      cluster: SemanticCluster.mint,
      phase: 0.79,
      swayX: 4,
      peakOpacity: 0.24,
      staticTop: null,
    ),
  ];

  static const List<_SupportBubbleSpec> _bubbleSpecs = [
    _SupportBubbleSpec(
      rightInset: 12,
      labelIndex: 0,
      phase: 0.05,
      swayX: 5,
      peakOpacity: 0.30,
      staticTop: 10,
    ),
    _SupportBubbleSpec(
      rightInset: 20,
      labelIndex: 1,
      phase: 0.38,
      swayX: 4,
      peakOpacity: 0.26,
      staticTop: 56,
    ),
    _SupportBubbleSpec(
      rightInset: 14,
      labelIndex: 2,
      phase: 0.72,
      swayX: 5,
      peakOpacity: 0.28,
      staticTop: null,
    ),
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _cycleDuration,
  );
  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _AmbientReactionSilhouettes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (_disableAnimations || !widget.isActive) {
      _controller.stop();
      return;
    }
    if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildLayer({
    required double height,
    required double raw,
    required bool staticMode,
    required List<String> bubbleLabels,
  }) => Stack(
    children: [
      for (final spec in _orbSpecs)
        _buildOrb(spec: spec, height: height, raw: raw, staticMode: staticMode),
      for (final spec in _bubbleSpecs)
        _buildBubble(
          spec: spec,
          label: bubbleLabels[spec.labelIndex],
          height: height,
          raw: raw,
          staticMode: staticMode,
        ),
    ],
  );

  Widget _buildOrb({
    required _ReactionOrbSpec spec,
    required double height,
    required double raw,
    required bool staticMode,
  }) {
    const minTop = 4.0;
    final maxTop = math.max(minTop, height - spec.size - 4.0);
    final progress = (raw + spec.phase) % 1.0;
    final y = staticMode
        ? (spec.staticTop ?? minTop).clamp(minTop, maxTop)
        : maxTop - (progress * (maxTop - minTop));
    final dx = staticMode ? 0.0 : math.sin(progress * 2 * math.pi) * spec.swayX;
    final opacity = staticMode
        ? (spec.staticTop != null ? spec.peakOpacity * 0.85 : 0.0)
        : spec.peakOpacity * math.sin(progress * math.pi);

    return Positioned(
      right: spec.rightInset,
      top: 0,
      child: Transform.translate(
        offset: Offset(dx, y),
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: SizedBox.square(
            dimension: spec.size,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: spec.cluster.chipFill,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  spec.icon,
                  size: spec.size * 0.42,
                  color: spec.cluster.accent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBubble({
    required _SupportBubbleSpec spec,
    required String label,
    required double height,
    required double raw,
    required bool staticMode,
  }) {
    const minTop = 6.0;
    final maxTop = math.max(minTop, height - 32.0);
    final progress = (raw + spec.phase) % 1.0;
    final y = staticMode
        ? (spec.staticTop ?? minTop).clamp(minTop, maxTop)
        : maxTop - (progress * (maxTop - minTop));
    final dx = staticMode ? 0.0 : math.sin(progress * 2 * math.pi) * spec.swayX;
    final opacity = staticMode
        ? (spec.staticTop != null ? spec.peakOpacity * 0.9 : 0.0)
        : spec.peakOpacity * math.sin(progress * math.pi);

    return Positioned(
      right: spec.rightInset,
      top: 0,
      child: Transform.translate(
        offset: Offset(dx, y),
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: AppColors.surfaceElevated.withValues(alpha: 0.85),
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                style: AppTypography.meta.copyWith(
                  fontSize: 14,
                  height: 1.2,
                  color: AppColors.inkBodySoft,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bubbleLabels = <String>[
      l10n.leagueAmbientBubble1,
      l10n.leagueAmbientBubble2,
      l10n.leagueAmbientBubble3,
    ];

    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : 92.0;

            if (_disableAnimations) {
              return _buildLayer(
                height: height,
                raw: 0,
                staticMode: true,
                bubbleLabels: bubbleLabels,
              );
            }

            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _buildLayer(
                height: height,
                raw: _controller.value,
                staticMode: false,
                bubbleLabels: bubbleLabels,
              ),
            );
          },
        ),
      ),
    );
  }
}

final class const _LeagueErrorView({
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
                        context.l10n.leagueErrorTitle,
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
