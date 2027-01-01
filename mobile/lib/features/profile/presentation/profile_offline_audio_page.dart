import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/profile_state.dart';

final class const ProfileOfflineAudioPage({super.key}) extends StatelessWidget {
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
                ProfileError(:final failure) => _OfflineAudioErrorView(
                  message: failure.uiMessageRu,
                  topClearance: topInset + 136,
                  onRetry: () => unawaited(context.read<ProfileCubit>().load()),
                ),
                final ProfileLoaded loaded => ListView(
                  padding: EdgeInsets.fromLTRB(
                    0,
                    topInset + 136,
                    0,
                    bottomInset + 64,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        context.l10n.profileVoiceSectionTitle,
                        style: AppTypography.h2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _VoiceModelSection(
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
                    const SizedBox(height: 32),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        context.l10n.profileOfflineSectionTitle,
                        style: AppTypography.h2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _OfflineExercisesSection(
                      cachedExercises: loaded.cachedExerciseCount,
                      cachedPassages: loaded.cachedPassageCount,
                      status: loaded.offlinePackStatus,
                      hasOfflinePackPort: loaded.hasOfflinePackPort,
                      isBusy: loaded.isPerformingAccountAction,
                      onRefreshPack: () => unawaited(
                        context.read<ProfileCubit>().refreshOfflinePack(),
                      ),
                    ),
                  ],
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
                                context.l10n.profileOfflineAudioTitle,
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

final class const _VoiceModelSection({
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
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfacePrimary,
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          AppIcons.waveform,
                          size: 22,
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
                    const SizedBox(height: 14),
                    EditorialProgressBar(
                      progress: downloadProgress,
                      cluster: SemanticCluster.sky,
                    ),
                  ],
                  const SizedBox(height: 16),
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
          ),
        ),
        const SizedBox(height: 12),
        SettingsListRow.toggle(
          leadingIcon: AppIcons.wifiHigh,
          title: l10n.profileVoiceWifiOnlyTitle,
          value: wifiOnly,
          showDivider: false,
          onChanged: isBusy ? null : onToggleWifiOnly,
        ),
        const HairlineDivider(),
      ],
    );
  }
}

final class const _OfflineExercisesSection({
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      AppIcons.downloadSimple,
                      size: 22,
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
                const SizedBox(height: 10),
                Text(
                  l10n.profileOfflinePackUpdating,
                  style: AppTypography.meta,
                ),
              ] else if (status == ProfileOfflinePackStatus.updated) ...[
                const SizedBox(height: 10),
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
              const SizedBox(height: 16),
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
      ),
    );
  }
}

final class const _OfflineAudioErrorView({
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
