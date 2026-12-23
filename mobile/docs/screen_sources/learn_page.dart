import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_cubit.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_state.dart';

final class const LearnPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: Text(l10n.learnTitle)),
      body: BlocBuilder<LearnCubit, LearnState>(
        builder: (context, state) => switch (state) {
          LearnLoading() => const Center(
            child: CircularProgressIndicator(color: AppColors.inkPrimary),
          ),
          LearnError(:final failure) => _LearnErrorView(
            message: failure.uiMessageRu,
            onRetry: () => context.read<LearnCubit>().load(),
          ),
          LearnReady() => Builder(
            builder: (context) {
              final showLongReadingCard =
                  SessionModeAdvisor.shouldRecommendLongReading(
                    level: state.user.currentLevel,
                    preferredMode: state.preferredSessionMode,
                  );
              final interestPresets = [
                for (final preset in state.presets)
                  if (preset.sessionMode == PresetSessionMode.interestPreset)
                    preset,
              ];
              return RefreshIndicator(
                color: AppColors.inkPrimary,
                backgroundColor: AppColors.surfacePrimary,
                onRefresh: () => context.read<LearnCubit>().load(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _LearnStatusBar(state: state),
                    const SizedBox(height: 16),
                    _DailyLessonCard(
                      state: state,
                      onStartLesson: () => _handleStartLesson(context),
                      onRefillHearts: () => _handleRefillHearts(context),
                    ),
                    if (interestPresets.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _InterestPresetsStrip(
                        presets: interestPresets,
                        enabled: !state.isStartingLesson,
                        onSelectPreset: (preset) => _handleStartLesson(
                          context,
                          presetId: preset.id,
                          focusInterest: preset.interestCodes.isNotEmpty
                              ? preset.interestCodes.first
                              : null,
                        ),
                      ),
                    ],
                    if (showLongReadingCard) ...[
                      const SizedBox(height: 16),
                      _LongReadingCard(
                        onOpenReading: () => context.push(AppRoutes.reading),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      l10n.learnGrammarSectionTitle,
                      style: AppTypography.sectionTitle,
                    ),
                    const SizedBox(height: 12),
                    _GrammarTopicsCard(grammar: state.grammar),
                  ],
                ),
              );
            },
          ),
        },
      ),
    );
  }

  Future<void> _handleStartLesson(
    BuildContext context, {
    String? presetId,
    String? focusInterest,
  }) async {
    final cubit = context.read<LearnCubit>();
    final result = await cubit.startLesson(
      presetId: presetId,
      focusInterest: focusInterest,
    );
    if (!context.mounted) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        await context.push<bool>(AppRoutes.lessonPath(value));
        if (context.mounted) {
          await cubit.load(silent: true);
        }
      case Err(:final failure):
        ErrorBannerHost.maybeOf(context)?.presentForeground(failure);
    }
  }

  Future<void> _handleRefillHearts(BuildContext context) async {
    final result = await context.read<LearnCubit>().refillHearts();
    if (!context.mounted) {
      return;
    }
    if (result case Err(:final failure)) {
      ErrorBannerHost.maybeOf(context)?.presentForeground(failure);
    }
  }
}

final class const _LearnStatusBar({required final LearnReady state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = state.user;
    final remaining = state.nextHeartRemaining;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      user.currentLevel.name.toUpperCase(),
                      style: AppTypography.bodyStrong,
                    ),
                  ),
                ),
                Semantics(
                  label: l10n.learnStreakDays(user.currentStreak),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        AppIcons.fireFill,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatNumber(user.currentStreak),
                        style: AppTypography.tabular(AppTypography.bodyStrong),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AppIcons.heartFill,
                      size: 18,
                      color: AppColors.accentCrimson,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      user.isPremium
                          ? l10n.learnHeartsUnlimited
                          : l10n.learnHeartsValue(user.hearts, 5),
                      style: AppTypography.tabular(AppTypography.bodyStrong),
                    ),
                  ],
                ),
                Semantics(
                  label: l10n.learnGemsCount(user.gems),
                  button: true,
                  child: Tooltip(
                    message: l10n.learnGemsLedgerTooltip,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => context.push(AppRoutes.profileLedger),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  AppIcons.sketchLogoFill,
                                  size: 18,
                                  color: AppColors.gems,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  formatNumber(user.gems),
                                  style: AppTypography.tabular(
                                    AppTypography.bodyStrong,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (!user.isPremium && user.hearts < 5 && remaining != null) ...[
              const SizedBox(height: 6),
              Text(
                l10n.countdownMinutes(formatCountdown(remaining)),
                style: AppTypography.tabular(AppTypography.caption),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              l10n.learnDailyGoalLabel(user.dailyXpEarned, user.dailyGoalXp),
              style: AppTypography.tabular(AppTypography.caption),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _DailyLessonCard({
  required final LearnReady state,
  required final VoidCallback onStartLesson,
  required final VoidCallback onRefillHearts,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasHearts = state.user.isPremium || state.user.hearts > 0;
    final remaining = state.nextHeartRemaining;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: hasHearts
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.lessonTitle, style: AppTypography.headline),
                  const SizedBox(height: 4),
                  Text(l10n.lessonSubtitle, style: AppTypography.caption),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: state.isStartingLesson ? null : onStartLesson,
                    child: state.isStartingLesson
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surfacePrimary,
                            ),
                          )
                        : Text(l10n.learnStartLesson),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.learnHeartsEmptyTitle,
                    style: AppTypography.headline,
                  ),
                  if (!state.user.isPremium && remaining != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      l10n.learnHeartsEmptyCountdown(
                        formatCountdown(remaining),
                      ),
                      style: AppTypography.tabular(AppTypography.caption),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: state.isRefillingHearts ? null : onRefillHearts,
                    child: state.isRefillingHearts
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surfacePrimary,
                            ),
                          )
                        : Text(l10n.learnRefillHeartsButton),
                  ),
                ],
              ),
      ),
    );
  }
}

final class const _InterestPresetsStrip({
  required final List<SessionPreset> presets,
  required final bool enabled,
  required final void Function(SessionPreset preset) onSelectPreset,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final useEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.learnPresetsSectionTitle, style: AppTypography.sectionTitle),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < presets.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _PresetChipCard(
                  preset: presets[i],
                  title: useEnglish ? presets[i].titleEn : presets[i].titleRu,
                  enabled: enabled,
                  onTap: () => onSelectPreset(presets[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

final class const _PresetChipCard({
  required final SessionPreset preset,
  required final String title,
  required final bool enabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final highlighted = preset.isRecommended;
    return Material(
      color: highlighted
          ? AppColors.surfaceSecondary
          : AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: highlighted
                  ? AppColors.inkPrimary
                  : AppColors.borderHairline,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.bodyStrong),
                const SizedBox(height: 2),
                Text(
                  l10n.learnPresetDurationMinutes(preset.targetDurationMinutes),
                  style: AppTypography.micro,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class const _LongReadingCard({required final VoidCallback onOpenReading})
    extends StatelessWidget {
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
            Text(
              l10n.learnLongReadingCardTitle,
              style: AppTypography.sectionTitle,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.learnLongReadingCardSubtitle,
              style: AppTypography.caption,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onOpenReading,
              child: Text(l10n.learnLongReadingCardButton),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _GrammarTopicsCard({
  required final GrammarGraphSnapshot grammar,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nodes = grammar.nodes;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: nodes.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.learnGrammarEmpty, style: AppTypography.caption),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < nodes.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _GrammarTopicRow(
                    node: nodes[i],
                    weakTopicTitle: grammar.resolveFirstWeakTitle(nodes[i]),
                  ),
                ],
              ],
            ),
    );
  }
}

final class const _GrammarTopicRow({
  required final GrammarNode node,
  required final String? weakTopicTitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final percent = (node.mastery * 100).round();
    final progressColor = node.mastery >= 0.75
        ? AppColors.success
        : AppColors.inkPrimary;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(node.title, style: AppTypography.bodyStrong),
              ),
              const SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    node.cefrLevel.name.toUpperCase(),
                    style: AppTypography.micro,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: AppTypography.tabular(
                  AppTypography.caption.copyWith(
                    color: AppColors.inkPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: node.mastery.clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: AppColors.surfaceSecondary,
              color: progressColor,
            ),
          ),
          if (weakTopicTitle case final title?) ...[
            const SizedBox(height: 8),
            Text(
              l10n.learnRefreshTopicHint(title),
              style: AppTypography.caption.copyWith(color: AppColors.warning),
            ),
          ],
        ],
      ),
    );
  }
}

final class const _LearnErrorView({
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              AppIcons.warningCircle,
              size: 40,
              color: AppColors.danger,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.learnErrorTitle,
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
            FilledButton(onPressed: onRetry, child: Text(l10n.actionRetry)),
          ],
        ),
      ),
    );
  }
}
