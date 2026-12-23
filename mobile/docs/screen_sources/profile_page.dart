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
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const ProfilePage({super.key}) extends StatelessWidget {
  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<ProfileCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfacePrimary,
        title: Text(l10n.profileLogoutDialogTitle),
        content: Text(l10n.profileLogoutDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.profileCancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.profileLogoutConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.logout();
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<ProfileCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfacePrimary,
        title: Text(l10n.profileDeleteDialogTitle),
        content: Text(l10n.profileDeleteDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.profileCancelAction),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.inkOnLight,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.profileDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.deleteAccount();
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<ProfileCubit, ProfileState>(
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
          appBar: AppBar(title: Text(context.l10n.profileTitle)),
          body: SafeArea(
            child: BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) => switch (state) {
                ProfileLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                ProfileError(:final failure) => _ProfileErrorView(
                  message: failure.uiMessageRu,
                  onRetry: () => unawaited(context.read<ProfileCubit>().load()),
                ),
                final ProfileLoaded loaded => RefreshIndicator(
                  onRefresh: () =>
                      context.read<ProfileCubit>().load(silent: true),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      const SyncStatusBanner(),
                      _ProfileIdentityCard(profile: loaded.profile),
                      const SizedBox(height: 16),
                      _LevelAndStreakCard(
                        profile: loaded.profile,
                        onRetakePlacement: () async {
                          final cubit = context.read<ProfileCubit>();
                          await context.push(AppRoutes.placement);
                          if (context.mounted) {
                            unawaited(cubit.load(silent: true));
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      Text(
                        context.l10n.profileSettingsSectionTitle,
                        style: AppTypography.sectionTitle,
                      ),
                      const SizedBox(height: 8),
                      _SettingsCard(
                        profile: loaded.profile,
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
                      const SizedBox(height: 24),
                      Text(
                        context.l10n.profileAccountSectionTitle,
                        style: AppTypography.sectionTitle,
                      ),
                      const SizedBox(height: 8),
                      _AccountActionsCard(
                        isBusy: loaded.isPerformingAccountAction,
                        onLogout: () => unawaited(_confirmLogout(context)),
                        onDelete: () =>
                            unawaited(_confirmDeleteAccount(context)),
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

final class const _ProfileIdentityCard({required final ProfileSnapshot profile})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = profile.user;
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
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: SizedBox(
                width: 56,
                height: 56,
                child: Center(
                  child: Text(profile.initials, style: AppTypography.headline),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.displayName, style: AppTypography.sectionTitle),
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.profileDirectionLabel,
                    style: AppTypography.micro.copyWith(
                      color: AppColors.inkSecondary,
                    ),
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

final class const _LevelAndStreakCard({
  required final ProfileSnapshot profile,
  required final VoidCallback onRetakePlacement,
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
                Text(
                  l10n.profileLevelSectionTitle,
                  style: AppTypography.bodyStrong,
                ),
                const Spacer(),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderHairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      levelCode,
                      style: AppTypography.tabular(AppTypography.bodyStrong),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: profile.cefrBandProgress,
                minHeight: 8,
                backgroundColor: AppColors.surfaceSecondary,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.inkPrimary,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              progressLabel,
              style: AppTypography.caption.copyWith(
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: onRetakePlacement,
                child: Text(l10n.profileRetakePlacement),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.borderHairline),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StreakMetric(
                    icon: AppIcons.fireFill,
                    iconColor: AppColors.warning,
                    label: l10n.profileCurrentStreakLabel,
                    value: l10n.learnStreakDays(user.currentStreak),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StreakMetric(
                    icon: AppIcons.fireFill,
                    iconColor: AppColors.inkSecondary,
                    label: l10n.profileLongestStreakLabel,
                    value: l10n.learnStreakDays(user.longestStreak),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StreakMetric(
                    icon: AppIcons.snowflakeFill,
                    iconColor: AppColors.gems,
                    label: l10n.profileFreezesLabel,
                    value: l10n.profileFreezesValue(user.streakFreezes),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class const _StreakMetric({
  required final IconData icon,
  required final Color iconColor,
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabular(AppTypography.bodyStrong),
            ),
          ),
        ],
      ),
      const SizedBox(height: 2),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.micro.copyWith(color: AppColors.inkSecondary),
      ),
    ],
  );
}

final class const _SettingsCard({
  required final ProfileSnapshot profile,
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

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onOpenLedger,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.diamondFill,
                      size: 20,
                      color: AppColors.gems,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.profileLedgerTitle,
                        style: AppTypography.bodyStrong,
                      ),
                    ),
                    Text(
                      formatNumber(user.gems),
                      style: AppTypography.tabular(
                        AppTypography.bodyStrong.copyWith(
                          color: AppColors.gems,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      AppIcons.caretRight,
                      size: 16,
                      color: AppColors.inkSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.borderHairline,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.profileDailyGoalTitle,
                  style: AppTypography.bodyStrong,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final goal in _goalOptions)
                      ChoiceChip(
                        label: Text(
                          l10n.profileDailyGoalOption(goal),
                          style: AppTypography.tabular(
                            AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              color: user.dailyGoalXp == goal
                                  ? AppColors.surfacePrimary
                                  : AppColors.inkPrimary,
                            ),
                          ),
                        ),
                        selected: user.dailyGoalXp == goal,
                        showCheckmark: false,
                        selectedColor: AppColors.inkPrimary,
                        backgroundColor: AppColors.surfaceSecondary,
                        onSelected: (_) => onSelectDailyGoal(goal),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.borderHairline,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.profileInterestsTitle,
                  style: AppTypography.bodyStrong,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final code in _interestCodes)
                      FilterChip(
                        label: Text(
                          _interestLabel(l10n, code),
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: user.interests.contains(code)
                                ? AppColors.surfacePrimary
                                : AppColors.inkPrimary,
                          ),
                        ),
                        selected: user.interests.contains(code),
                        showCheckmark: false,
                        selectedColor: AppColors.inkPrimary,
                        backgroundColor: AppColors.surfaceSecondary,
                        onSelected: (_) => onToggleInterest(code),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.borderHairline,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.profileSessionModeTitle,
                  style: AppTypography.bodyStrong,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mode in UserSessionMode.values)
                      ChoiceChip(
                        label: Text(
                          _sessionModeLabel(l10n, mode),
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: profile.preferredSessionMode == mode
                                ? AppColors.surfacePrimary
                                : AppColors.inkPrimary,
                          ),
                        ),
                        selected: profile.preferredSessionMode == mode,
                        showCheckmark: false,
                        selectedColor: AppColors.inkPrimary,
                        backgroundColor: AppColors.surfaceSecondary,
                        onSelected: (_) => onSelectSessionMode(mode),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class const _AccountActionsCard({
  required final bool isBusy,
  required final VoidCallback onLogout,
  required final VoidCallback onDelete,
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
      child: Column(
        children: [
          InkWell(
            onTap: isBusy ? null : onLogout,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.signOut,
                      size: 20,
                      color: AppColors.inkPrimary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.profileLogoutAction,
                        style: AppTypography.bodyStrong,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.borderHairline,
          ),
          InkWell(
            onTap: isBusy ? null : onDelete,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(16),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.trash,
                      size: 20,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.profileDeleteAction,
                        style: AppTypography.bodyStrong.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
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
                context.l10n.profileErrorTitle,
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
