import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const ProfilePage({super.key}) extends StatefulWidget {
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

final class _ProfilePageState() extends State<ProfilePage> {
  bool _isDeleting = false;

  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<ProfileCubit>();
    final confirmed = await EditorialConfirmDialog.show(
      context: context,
      title: l10n.profileLogoutDialogTitle,
      body: l10n.profileLogoutDialogBody,
      confirmLabel: l10n.profileLogoutConfirm,
      cancelLabel: l10n.profileCancelAction,
    );
    if (confirmed == true && context.mounted) {
      await cubit.logout();
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<ProfileCubit>();
    final confirmed = await EditorialConfirmDialog.show(
      context: context,
      title: l10n.profileDeleteDialogTitle,
      body: l10n.profileDeleteDialogBody,
      confirmLabel: l10n.profileDeleteConfirm,
      cancelLabel: l10n.profileCancelAction,
    );
    if (confirmed == true && context.mounted) {
      setState(() => _isDeleting = true);
      await cubit.deleteAccount();
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) {
        final prevTick = previous is ProfileLoaded ? previous.bannerTick : 0;
        final currTick = current is ProfileLoaded ? current.bannerTick : 0;
        return currTick > prevTick;
      },
      listener: (context, state) {
        if (state case ProfileLoaded(:final bannerFailure?)) {
          ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
          context.read<ProfileCubit>().clearBannerFailure();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Stack(
          children: [
            BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) => switch (state) {
                ProfileLoading() => const EditorialLoadingState(
                  cluster: SemanticCluster.sky,
                ),
                ProfileError(:final failure) => _ProfileErrorView(
                  message: failure.uiMessageRu,
                  topClearance: topInset + 84,
                  onRetry: () => unawaited(context.read<ProfileCubit>().load()),
                ),
                final ProfileLoaded loaded => RefreshIndicator(
                  edgeOffset: topInset + 84,
                  onRefresh: () =>
                      context.read<ProfileCubit>().load(silent: true),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      0,
                      topInset + 84,
                      0,
                      124 + bottomInset,
                    ),
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: SyncStatusBanner(),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _ProfileIdentityCard(profile: loaded.profile),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _LevelAndStreakCard(
                          profile: loaded.profile,
                          onRetakePlacement: loaded.isPerformingAccountAction
                              ? null
                              : () async {
                                  final cubit = context.read<ProfileCubit>();
                                  await context.push(AppRoutes.placement);
                                  if (context.mounted) {
                                    unawaited(cubit.load(silent: true));
                                  }
                                },
                        ),
                      ),
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          context.l10n.profileSettingsSectionTitle,
                          style: AppTypography.h2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _SettingsSection(
                        profile: loaded.profile,
                        isBusy: loaded.isPerformingAccountAction,
                        interestsNoticeMessage: loaded.interestsNoticeFailure
                            ?.localizedMessage(
                              Localizations.maybeLocaleOf(context)
                                      ?.languageCode ??
                                  'ru',
                            ),
                        onOpenLedger: () =>
                            unawaited(context.push(AppRoutes.profileLedger)),
                        onSelectDailyGoal: (goal) => unawaited(
                          context.read<ProfileCubit>().selectDailyGoalXp(goal),
                        ),
                        onToggleInterest: (code) => unawaited(
                          context.read<ProfileCubit>().toggleInterest(code),
                        ),
                        onSelectSessionMode: (mode) => unawaited(
                          context.read<ProfileCubit>().selectSessionMode(mode),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          context.l10n.profileVoiceSectionTitle,
                          style: AppTypography.h2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _VoiceSection(
                        status: loaded.voiceStatus,
                        sizeBytes: loaded.voiceSizeBytes,
                        downloadProgress: loaded.voiceDownloadProgress,
                        wifiOnly: loaded.wifiOnlyVoiceDownload,
                        hasVoiceManager: loaded.hasVoiceManager,
                        isBusy: loaded.isPerformingAccountAction,
                        onDownload: () => unawaited(
                          context.read<ProfileCubit>().downloadVoice(),
                        ),
                        onDelete: () => unawaited(
                          context.read<ProfileCubit>().deleteVoice(),
                        ),
                        onToggleWifiOnly: (next) => unawaited(
                          context.read<ProfileCubit>().setWifiOnly(next),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          context.l10n.profileOfflineSectionTitle,
                          style: AppTypography.h2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _OfflinePackSection(
                        cachedExercises: loaded.cachedExerciseCount,
                        cachedPassages: loaded.cachedPassageCount,
                        status: loaded.offlinePackStatus,
                        hasOfflinePackPort: loaded.hasOfflinePackPort,
                        isBusy: loaded.isPerformingAccountAction,
                        onRefreshPack: () => unawaited(
                          context.read<ProfileCubit>().refreshOfflinePack(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ProfileToggleRow(
                        leadingIcon: AppIcons.bell,
                        title: context.l10n.profileNotificationsTitle,
                        subtitle: context.l10n.profileNotificationsSubtitle,
                        value: loaded.notificationsEnabled,
                        showDivider: false,
                        onChanged: loaded.isPerformingAccountAction
                            ? null
                            : (next) => unawaited(
                                context
                                    .read<ProfileCubit>()
                                    .setNotificationsEnabled(next),
                              ),
                      ),
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          context.l10n.profileAccountSectionTitle,
                          style: AppTypography.h2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _AccountActionsSection(
                        isBusy: loaded.isPerformingAccountAction,
                        isDeleting:
                            _isDeleting && loaded.isPerformingAccountAction,
                        onLogout: () => unawaited(_confirmLogout(context)),
                        onDelete: () =>
                            unawaited(_confirmDeleteAccount(context)),
                      ),
                    ],
                  ),
                ),
              },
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
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.l10n.profileTitle,
                            style: AppTypography.h1,
                          ),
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

final class const _ProfileIdentityCard({required final ProfileSnapshot profile})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = profile.user;
    return AmbientColorWashCard(
      cluster: SemanticCluster.sky,
      glowAlignment: const Alignment(-0.75, 0),
      child: Row(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 56,
              child: Center(
                child: Text(profile.initials, style: AppTypography.h2),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.h2,
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.profileDirectionLabel,
                  style: AppTypography.subtitle,
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.meta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class const _LevelAndStreakCard({
  required final ProfileSnapshot profile,
  required final VoidCallback? onRetakePlacement,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = profile.user;
    final levelCode = cefrToWire(user.currentLevel);
    final nextLevel = profile.nextCefrLevel;
    final progressLabel = nextLevel != null
        ? l10n.profileLevelBandProgress(cefrToWire(nextLevel))
        : l10n.profileLevelMaxReached;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.profileLevelSectionTitle,
                    style: AppTypography.rowTitle,
                  ),
                ),
                const SizedBox(width: 12),
                EditorialEyebrowPill(
                  label: levelCode,
                  cluster: SemanticCluster.sky,
                ),
              ],
            ),
            const SizedBox(height: 14),
            EditorialProgressBar(
              progress: profile.cefrBandProgress,
              cluster: SemanticCluster.sky,
            ),
            const SizedBox(height: 8),
            Text(progressLabel, style: AppTypography.meta),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: SecondaryGhostPillButton(
                label: l10n.profileRetakePlacement,
                onPressed: onRetakePlacement,
              ),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: StreakPillBadge(
                primaryText: l10n.learnStreakDays(user.currentStreak),
                secondaryText: l10n.profileCurrentStreakLabel,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ResourceStatusPill(
                  icon: AppIcons.trophy,
                  text: l10n.learnStreakDays(user.longestStreak),
                  secondaryText: l10n.profileLongestStreakLabel,
                  accentColor: SemanticCluster.amber.accent,
                  uppercase: true,
                ),
                ResourceStatusPill(
                  icon: AppIcons.snowflake,
                  text: l10n.profileFreezesValue(user.streakFreezes),
                  secondaryText: l10n.profileFreezesLabel,
                  accentColor: SemanticCluster.sky.accent,
                  uppercase: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class const _SettingsSection({
  required final ProfileSnapshot profile,
  required final bool isBusy,
  required final String? interestsNoticeMessage,
  required final VoidCallback onOpenLedger,
  required final ValueChanged<int> onSelectDailyGoal,
  required final ValueChanged<String> onToggleInterest,
  required final ValueChanged<UserSessionMode> onSelectSessionMode,
}) extends StatelessWidget {
  static const List<int> _goalOptions = <int>[30, 50, 100];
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

  String _sessionModeLabel(AppLocalizations l10n, UserSessionMode mode) =>
      switch (mode) {
        UserSessionMode.auto => l10n.profileSessionModeAuto,
        UserSessionMode.microLesson => l10n.profileSessionModeMicro,
        UserSessionMode.longReading => l10n.profileSessionModeReading,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = profile.user;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsListRow.navigation(
          leading: const EditorialResourceIcon.gem(size: 20),
          title: l10n.profileLedgerTitle,
          trailingText: formatNumber(user.gems),
          onTap: isBusy ? null : onOpenLedger,
        ),
        ValueListenableBuilder<bool>(
          valueListenable: AppHaptics.enabledListenable,
          builder: (context, hapticsEnabled, _) => SettingsListRow.toggle(
            leadingIcon: AppIcons.vibrate,
            title: l10n.profileHapticsTitle,
            value: hapticsEnabled,
            triggerHaptic: false,
            onChanged: isBusy
                ? null
                : (next) => unawaited(AppHaptics.setEnabled(next)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.profileDailyGoalTitle, style: AppTypography.rowTitle),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final goal in _goalOptions)
                    EditorialFilterChip(
                      label: l10n.profileDailyGoalOption(goal),
                      selected: user.dailyGoalXp == goal,
                      cluster: SemanticCluster.amber,
                      onTap: isBusy ? null : () => onSelectDailyGoal(goal),
                    ),
                ],
              ),
            ],
          ),
        ),
        const HairlineDivider(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.profileInterestsTitle, style: AppTypography.rowTitle),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final code in _interestCodes)
                    EditorialFilterChip(
                      label: _interestLabel(l10n, code),
                      selected: user.interests.contains(code),
                      cluster: SemanticCluster.mint,
                      onTap: isBusy ? null : () => onToggleInterest(code),
                    ),
                ],
              ),
              if (interestsNoticeMessage case final String notice) ...[
                const SizedBox(height: 10),
                EditorialFormErrorNotice(message: notice),
              ],
            ],
          ),
        ),
        const HairlineDivider(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.profileSessionModeTitle, style: AppTypography.rowTitle),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mode in UserSessionMode.values)
                    EditorialFilterChip(
                      label: _sessionModeLabel(l10n, mode),
                      selected: profile.preferredSessionMode == mode,
                      cluster: SemanticCluster.sky,
                      onTap: isBusy ? null : () => onSelectSessionMode(mode),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final class const _ProfileToggleRow({
  required final IconData leadingIcon,
  required final String title,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  final String? subtitle,
  final bool showDivider = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final callback = onChanged;
    final subtitleText = subtitle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          toggled: value,
          enabled: callback != null,
          label: title,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: callback == null
                  ? null
                  : () {
                      AppHaptics.toggle(isOn: !value);
                      callback(!value);
                    },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 62),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        leadingIcon,
                        size: 22,
                        color: AppColors.inkToggleIcon,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.rowTitle,
                            ),
                            if (subtitleText != null &&
                                subtitleText.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitleText,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.meta,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      EditorialToggleSwitch(
                        value: value,
                        onChanged: callback,
                        semanticsLabel: title,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showDivider) const HairlineDivider(),
      ],
    );
  }
}

final class const _VoiceSection({
  required final ProfileVoiceStatus status,
  required final int sizeBytes,
  required final double downloadProgress,
  required final bool wifiOnly,
  required final bool hasVoiceManager,
  required final bool isBusy,
  required final VoidCallback onDownload,
  required final VoidCallback onDelete,
  required final ValueChanged<bool> onToggleWifiOnly,
}) extends StatelessWidget {
  String _formatSizeMb(BuildContext context) {
    final mb = sizeBytes / (1024 * 1024);
    final langCode = Localizations.maybeLocaleOf(context)?.languageCode ?? 'ru';
    if (langCode == 'ru') {
      return formatDecimal(mb);
    }
    return mb.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final percent = (downloadProgress * 100).round().clamp(0, 100);
    final statusLabel = switch (status) {
      ProfileVoiceStatus.ready => l10n.profileVoiceStatusReady(
        _formatSizeMb(context),
      ),
      ProfileVoiceStatus.downloading => l10n.profileVoiceStatusDownloading(
        percent,
      ),
      ProfileVoiceStatus.missing => l10n.profileVoiceStatusMissing,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      AppIcons.speakerHigh,
                      size: 20,
                      color: status == ProfileVoiceStatus.ready
                          ? SemanticCluster.mint.accent
                          : AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      statusLabel,
                      style: AppTypography.tabular(AppTypography.subtitle)
                          .copyWith(
                            color: status == ProfileVoiceStatus.ready
                                ? AppColors.inkBodySoft
                                : AppColors.inkSecondary,
                          ),
                    ),
                  ),
                ],
              ),
              if (status == ProfileVoiceStatus.downloading) ...[
                const SizedBox(height: 12),
                EditorialProgressBar(
                  progress: downloadProgress,
                  cluster: SemanticCluster.sky,
                ),
              ],
              const SizedBox(height: 14),
              switch (status) {
                ProfileVoiceStatus.missing => InlinePillButton(
                  label: l10n.profileVoiceDownloadAction,
                  onPressed: isBusy || !hasVoiceManager ? null : onDownload,
                ),
                ProfileVoiceStatus.downloading => SecondaryGhostPillButton(
                  label: l10n.profileVoiceStatusDownloading(percent),
                  isLoading: true,
                  onPressed: null,
                ),
                ProfileVoiceStatus.ready => SecondaryGhostPillButton(
                  label: l10n.profileVoiceDeleteAction,
                  onPressed: isBusy || !hasVoiceManager ? null : onDelete,
                ),
              },
            ],
          ),
        ),
        const HairlineDivider(),
        _ProfileToggleRow(
          leadingIcon: AppIcons.globe,
          title: l10n.profileVoiceWifiOnlyTitle,
          value: wifiOnly,
          onChanged: isBusy ? null : onToggleWifiOnly,
        ),
      ],
    );
  }
}

final class const _OfflinePackSection({
  required final int cachedExercises,
  required final int cachedPassages,
  required final ProfileOfflinePackStatus status,
  required final bool hasOfflinePackPort,
  required final bool isBusy,
  required final VoidCallback onRefreshPack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isUpdating = status == ProfileOfflinePackStatus.updating;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      AppIcons.arrowsClockwise,
                      size: 20,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.profileOfflinePackSummary(
                        cachedExercises,
                        cachedPassages,
                      ),
                      style: AppTypography.tabular(AppTypography.subtitle)
                          .copyWith(color: AppColors.inkBodySoft),
                    ),
                  ),
                ],
              ),
              if (isUpdating) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.profileOfflinePackUpdating,
                  style: AppTypography.meta,
                ),
              ] else if (status == ProfileOfflinePackStatus.updated) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      AppIcons.checkCircle,
                      size: 16,
                      color: SemanticCluster.mint.accent,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.profileOfflinePackUpdated,
                        style: AppTypography.meta.copyWith(
                          color: SemanticCluster.mint.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              SecondaryGhostPillButton(
                label: l10n.profileOfflinePackRefresh,
                isLoading: isUpdating,
                onPressed: isBusy || isUpdating || !hasOfflinePackPort
                    ? null
                    : onRefreshPack,
              ),
            ],
          ),
        ),
        const HairlineDivider(),
      ],
    );
  }
}

final class const _AccountActionsSection({
  required final bool isBusy,
  required final bool isDeleting,
  required final VoidCallback onLogout,
  required final VoidCallback onDelete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final logoutEnabled = !isBusy;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            enabled: logoutEnabled,
            label: l10n.profileLogoutAction,
            child: Material(
              color: AppColors.surfaceMattePill,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.actionRow),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.actionRow),
                onTap: logoutEnabled
                    ? () {
                        AppHaptics.lightTap();
                        onLogout();
                      }
                    : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 54),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppIcons.signOut,
                          size: 19,
                          color: logoutEnabled
                              ? AppColors.inkSecondary
                              : AppColors.inkTertiary,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            l10n.profileLogoutAction,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.rowTitle.copyWith(
                              color: logoutEnabled
                                  ? AppColors.inkPrimary
                                  : AppColors.inkTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Semantics(
              button: true,
              enabled: !isBusy,
              label: l10n.profileDeleteAction,
              child: Material(
                type: MaterialType.transparency,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: isBusy
                      ? null
                      : () {
                          AppHaptics.lightTap();
                          onDelete();
                        },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: isDeleting
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.inkSecondary,
                            ),
                          )
                        : Text(
                            l10n.profileDeleteAction,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.meta.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: isBusy
                                  ? AppColors.inkTertiary
                                  : AppColors.inkSecondary,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                l10n.profileDeleteDisclaimer,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkTertiary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class const _ProfileErrorView({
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
                        context.l10n.profileErrorTitle,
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
