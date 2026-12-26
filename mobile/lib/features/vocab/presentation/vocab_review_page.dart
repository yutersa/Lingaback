import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/security/vocab_guide_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_state.dart';

Future<void> _showVocabReviewGuide(BuildContext context) =>
    QuickGuideDialog.show(
      context,
      title: context.l10n.vocabReviewGuideTitle,
      items: [
        QuickGuideItem(
          icon: AppIcons.eye,
          description: context.l10n.vocabReviewGuideTapBody,
        ),
        QuickGuideItem(
          icon: AppIcons.cards,
          description: context.l10n.vocabReviewGuideRateBody,
        ),
      ],
      actionLabel: context.l10n.vocabReviewGuideClose,
    );

final class const VocabReviewPage({
  final VocabGuideStore? guideStore,
  final SpeechSynthesizer? speechSynthesizer,
  super.key,
}) extends StatefulWidget {
  @override
  State<VocabReviewPage> createState() => _VocabReviewPageState();
}

final class _VocabReviewPageState() extends State<VocabReviewPage> {
  late final VocabGuideStore _guideStore =
      widget.guideStore ?? SecureVocabGuideStore();
  bool _hasCheckedGuide = false;
  bool _isGuideOpen = false;

  @override
  void initState() {
    super.initState();
    _scheduleAutoGuideIfNeeded(context.read<VocabReviewCubit>().state);
  }

  void _scheduleAutoGuideIfNeeded(VocabReviewState state) {
    if (state is! VocabReviewActive || _hasCheckedGuide || _isGuideOpen) {
      return;
    }
    _hasCheckedGuide = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isGuideOpen) {
        return;
      }
      unawaited(_openGuideIfUnseen());
    });
  }

  Future<void> _openGuideIfUnseen() async {
    final seen = await _guideStore.hasSeenGuide();
    if (seen || !mounted || _isGuideOpen) {
      return;
    }
    if (context.read<VocabReviewCubit>().state is! VocabReviewActive) {
      return;
    }
    await _openGuideDialog();
  }

  Future<void> _openGuideDialog() async {
    if (_isGuideOpen || !mounted) {
      return;
    }
    _isGuideOpen = true;
    try {
      await _showVocabReviewGuide(context);
    } finally {
      _isGuideOpen = false;
      unawaited(_guideStore.markGuideSeen());
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<VocabReviewCubit, VocabReviewState>(
    listenWhen: (previous, current) {
      final prevTick = previous is VocabReviewActive ? previous.bannerTick : 0;
      final currTick = current is VocabReviewActive ? current.bannerTick : 0;
      final enteredActive =
          current is VocabReviewActive && previous is! VocabReviewActive;
      final enteredCompleted =
          current is VocabReviewCompleted && previous is! VocabReviewCompleted;
      final restoredHeart =
          (current is VocabReviewActive &&
              current.heartRestoredInSession &&
              !(previous is VocabReviewActive &&
                  previous.heartRestoredInSession)) ||
          (current is VocabReviewCompleted &&
              current.heartRestoredInSession &&
              !(previous is VocabReviewActive &&
                  previous.heartRestoredInSession));
      return currTick > prevTick ||
          enteredActive ||
          enteredCompleted ||
          restoredHeart;
    },
    listener: (context, state) {
      if (state is VocabReviewCompleted ||
          (state is VocabReviewActive && state.heartRestoredInSession)) {
        AppHaptics.celebration();
      }
      _scheduleAutoGuideIfNeeded(state);
      if (state case VocabReviewActive(:final bannerFailure?)) {
        ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
        context.read<VocabReviewCubit>().clearBannerFailure();
      }
    },
    child: Scaffold(
      backgroundColor: AppColors.canvas,
      body: BlocBuilder<VocabReviewCubit, VocabReviewState>(
        builder: (context, state) => Stack(
          fit: StackFit.expand,
          children: [
            if (state is VocabReviewCompleted)
              const Positioned.fill(
                child: IgnorePointer(
                  child: FloatingCelebrationGlyphs(
                    cluster: SemanticCluster.mint,
                    shape: SemanticGlyphShape.roundedHexagon,
                    fullScreen: true,
                  ),
                ),
              ),
            SafeArea(
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.center,
                  children: [...previousChildren, ?currentChild],
                ),
                child: switch (state) {
                  VocabReviewLoading() => const EditorialLoadingState(
                    key: ValueKey<String>('loading'),
                    cluster: SemanticCluster.mint,
                    shape: SemanticGlyphShape.roundedHexagon,
                  ),
                  VocabReviewError(:final failure) => _ReviewErrorView(
                    key: const ValueKey<String>('error'),
                    message: failure.uiMessageRu,
                    onRetry: () =>
                        unawaited(context.read<VocabReviewCubit>().load()),
                    onClose: () => context.pop(),
                  ),
                  VocabReviewEmpty() => _ReviewEmptyView(
                    key: const ValueKey<String>('empty'),
                    onClose: () => context.pop(),
                  ),
                  final VocabReviewActive active => _ReviewActiveView(
                    key: const ValueKey<String>('active'),
                    state: active,
                    speechSynthesizer: widget.speechSynthesizer,
                    onOpenGuide: () => unawaited(_openGuideDialog()),
                  ),
                  final VocabReviewCompleted completed => _ReviewCompletedView(
                    key: const ValueKey<String>('completed'),
                    completed: completed,
                    onFinish: () => context.pop(),
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

final class const _ReviewActiveView({
  required final VocabReviewActive state,
  required final VoidCallback onOpenGuide,
  final SpeechSynthesizer? speechSynthesizer,
  super.key,
}) extends StatefulWidget {
  @override
  State<_ReviewActiveView> createState() => _ReviewActiveViewState();
}

final class _ReviewActiveViewState() extends State<_ReviewActiveView> {
  static const List<EditorialPalette> _palettes = <EditorialPalette>[
    EditorialPalette.pineForest,
    EditorialPalette.nightBlue,
    EditorialPalette.deepTeal,
    EditorialPalette.plumBerry,
    EditorialPalette.darkOlive,
  ];

  int _lastExitDirection = -1;

  void _stopAudio() {
    final synth = widget.speechSynthesizer;
    if (synth != null) {
      unawaited(synth.stop());
    }
  }

  @override
  void didUpdateWidget(covariant _ReviewActiveView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.currentItem.id != widget.state.currentItem.id) {
      _stopAudio();
    }
  }

  @override
  void dispose() {
    _stopAudio();
    super.dispose();
  }

  void _rate(VocabReviewRating rating, int direction) {
    _stopAudio();
    switch (rating) {
      case VocabReviewRating.again:
        AppHaptics.error();
      case VocabReviewRating.hard:
        AppHaptics.lightTap();
      case VocabReviewRating.good:
      case VocabReviewRating.easy:
        AppHaptics.success();
    }
    _lastExitDirection = direction;
    unawaited(context.read<VocabReviewCubit>().rateCurrent(rating));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VocabReviewCubit>();
    final state = widget.state;
    final item = state.currentItem;
    final progress = (state.currentIndex + 1) / state.totalCount;
    final palette = _palettes[state.currentIndex % _palettes.length];
    final canSwipe = state.isTranslationRevealed && !state.isSubmitting;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final synth = widget.speechSynthesizer;
    final cardKey = ValueKey<String>('${state.currentIndex}_${item.id}');
    final heartsCount = state.latestHearts;
    final showHeartProgress =
        !state.heartRestoredInSession &&
        state.practiceReviewsToday > 0 &&
        state.practiceReviewsToday < state.practiceHeartTarget &&
        (heartsCount == null || heartsCount < 5);
    final showRewardPills = state.sessionXpEarned > 0 || showHeartProgress;
    final int? suggestedIndex = switch (state.suggestedRating) {
      VocabReviewRating.again => 0,
      VocabReviewRating.hard => 1,
      VocabReviewRating.good => 2,
      VocabReviewRating.easy => 3,
      null => null,
    };

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    DarkUtilityIconButton(
                      icon: AppIcons.x,
                      size: 42,
                      tooltip: l10n.vocabReviewCloseTooltip,
                      semanticsLabel: l10n.vocabReviewCloseTooltip,
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.vocabReviewTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTypography.rowTitle,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.vocabReviewProgress(
                              state.currentIndex + 1,
                              state.totalCount,
                            ),
                            textAlign: TextAlign.center,
                            style: AppTypography.tabular(AppTypography.meta),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    DarkUtilityIconButton(
                      icon: AppIcons.question,
                      size: 42,
                      tooltip: l10n.vocabReviewHelpTooltip,
                      semanticsLabel: l10n.vocabReviewHelpTooltip,
                      onPressed: widget.onOpenGuide,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                EditorialProgressBar(
                  progress: progress.clamp(0.0, 1.0),
                  cluster: SemanticCluster.mint,
                ),
                const SizedBox(height: 12),
                const SyncStatusBanner(),
                if (state.heartRestoredInSession) ...[
                  _VocabRewardBanner(
                    icon: AppIcons.heartFill,
                    cluster: SemanticCluster.mint,
                    message: l10n.vocabReviewHeartRestored,
                  ),
                  const SizedBox(height: 10),
                ],
                if (showRewardPills) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (state.sessionXpEarned > 0)
                        ResourceStatusPill(
                          icon: AppIcons.lightningFill,
                          text: l10n.vocabReviewXpEarned(state.sessionXpEarned),
                          accentColor: SemanticCluster.amber.accent,
                        ),
                      if (showHeartProgress)
                        ResourceStatusPill(
                          icon: AppIcons.heart,
                          text: l10n.vocabReviewHeartProgress(
                            state.practiceReviewsToday,
                            state.practiceHeartTarget,
                          ),
                          accentColor: SemanticCluster.coral.accent,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                if (state.showRequeuedNotice) ...[
                  _VocabRewardBanner(
                    icon: AppIcons.arrowCounterClockwise,
                    cluster: SemanticCluster.amber,
                    message: l10n.vocabReviewRequeuedNotice,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: AnimatedSwitcher(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final isIncoming = child.key == cardKey;
                  final beginOffset = isIncoming
                      ? const Offset(0.18, 0)
                      : _lastExitDirection > 0
                      ? const Offset(0.24, 0)
                      : const Offset(-0.24, 0);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: beginOffset,
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: SizedBox.expand(
                  key: cardKey,
                  child: EditorialFlashcard(
                    word: item.word,
                    revealLabel: l10n.vocabReviewShowTranslation,
                    revealed: state.isTranslationRevealed,
                    onTapReveal: cubit.revealTranslation,
                    onSpeak: synth != null
                        ? () => unawaited(synth.speak(item.word))
                        : null,
                    speakTooltip: l10n.vocabSpeakTooltip,
                    onSwipeLeft: canSwipe
                        ? () => _rate(VocabReviewRating.again, -1)
                        : null,
                    onSwipeRight: canSwipe
                        ? () => _rate(VocabReviewRating.good, 1)
                        : null,
                    translation: item.translation,
                    contextSentence: item.contextSentence,
                    palette: palette,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AnimatedSize(
              duration: AppMotion.modalFade,
              curve: Curves.easeOutCubic,
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: AppMotion.modalFade,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: state.isTranslationRevealed
                    ? Padding(
                        key: const ValueKey<bool>(true),
                        padding: const EdgeInsets.only(top: 16),
                        child: SrsRatingPillBar(
                          againLabel: l10n.vocabReviewRateAgain,
                          hardLabel: l10n.vocabReviewRateHard,
                          goodLabel: l10n.vocabReviewRateGood,
                          easyLabel: l10n.vocabReviewRateEasy,
                          highlightedIndex: suggestedIndex,
                          suggestedBadgeLabel: l10n.vocabReviewSuggestedBadge,
                          onAgain: state.isSubmitting
                              ? null
                              : () => _rate(VocabReviewRating.again, -1),
                          onHard: state.isSubmitting
                              ? null
                              : () => _rate(VocabReviewRating.hard, -1),
                          onGood: state.isSubmitting
                              ? null
                              : () => _rate(VocabReviewRating.good, 1),
                          onEasy: state.isSubmitting
                              ? null
                              : () => _rate(VocabReviewRating.easy, 1),
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey<bool>(false)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class const _VocabRewardBanner({
  required final IconData icon,
  required final SemanticCluster cluster,
  required final String message,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: cluster.chipFill,
      borderRadius: BorderRadius.circular(AppRadii.actionRow),
      border: Border.all(color: cluster.accent.withValues(alpha: 0.4)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: cluster.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.meta.copyWith(
                color: AppColors.inkPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

final class const _ReviewCompletedView({
  required final VocabReviewCompleted completed,
  required final VoidCallback onFinish,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final heartsCount = completed.latestHearts;
    final showHeartProgress =
        !completed.heartRestoredInSession &&
        completed.practiceReviewsToday > 0 &&
        completed.practiceReviewsToday < completed.practiceHeartTarget &&
        (heartsCount == null || heartsCount < 5);

    return EditorialSlideEntrance(
      beginOffset: const Offset(0.18, 0),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: DailyProgressRing(
                  progress: 1,
                  centerIcon: AppIcons.check,
                  onCenterTap: null,
                  centerSemanticsLabel: l10n.vocabReviewCompletedTitle,
                  cluster: SemanticCluster.mint,
                  diameter: 180,
                  centerActive: true,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                l10n.vocabReviewCompletedTitle,
                textAlign: TextAlign.center,
                style: AppTypography.h1,
              ),
              const SizedBox(height: 10),
              Text(
                l10n.vocabReviewCompletedSummary(completed.reviewedCount),
                textAlign: TextAlign.center,
                style: AppTypography.tabular(AppTypography.subtitle),
              ),
              if (completed.sessionXpEarned > 0 || showHeartProgress) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (completed.sessionXpEarned > 0)
                      ResourceStatusPill(
                        icon: AppIcons.lightningFill,
                        text: l10n.vocabReviewXpEarned(
                          completed.sessionXpEarned,
                        ),
                        accentColor: SemanticCluster.amber.accent,
                      ),
                    if (showHeartProgress)
                      ResourceStatusPill(
                        icon: AppIcons.heart,
                        text: l10n.vocabReviewHeartProgress(
                          completed.practiceReviewsToday,
                          completed.practiceHeartTarget,
                        ),
                        accentColor: SemanticCluster.coral.accent,
                      ),
                  ],
                ),
              ],
              if (completed.heartRestoredInSession) ...[
                const SizedBox(height: 16),
                _VocabRewardBanner(
                  icon: AppIcons.heartFill,
                  cluster: SemanticCluster.mint,
                  message: l10n.vocabReviewHeartRestored,
                ),
              ],
              const SizedBox(height: 32),
              PrimaryPillButton(
                label: l10n.vocabReviewBackToVocab,
                margin: EdgeInsets.zero,
                onPressed: onFinish,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class const _ReviewEmptyView({
  required final VoidCallback onClose,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: AmbientColorWashCard(
          cluster: SemanticCluster.mint,
          glowAlignment: const Alignment(0, -0.6),
          borderRadius: AppRadii.card,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: SemanticGlyph(
                  cluster: SemanticCluster.mint,
                  shape: SemanticGlyphShape.roundedHexagon,
                  size: 56,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.vocabReviewEmptyTitle,
                textAlign: TextAlign.center,
                style: AppTypography.h2,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.vocabReviewEmptyBody,
                textAlign: TextAlign.center,
                style: AppTypography.subtitle,
              ),
              const SizedBox(height: 24),
              PrimaryPillButton(
                label: l10n.vocabReviewBackToVocab,
                margin: EdgeInsets.zero,
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class const _ReviewErrorView({
  required final String message,
  required final VoidCallback onRetry,
  required final VoidCallback onClose,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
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
              const Center(
                child: SemanticGlyph(
                  cluster: SemanticCluster.coral,
                  shape: SemanticGlyphShape.zigzag,
                  size: 56,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.vocabErrorTitle,
                textAlign: TextAlign.center,
                style: AppTypography.h2,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.subtitle,
              ),
              const SizedBox(height: 24),
              PrimaryPillButton(
                label: context.l10n.actionRetry,
                margin: EdgeInsets.zero,
                onPressed: onRetry,
              ),
              const SizedBox(height: 10),
              Center(
                child: SecondaryGhostPillButton(
                  label: context.l10n.vocabReviewBackToVocab,
                  onPressed: onClose,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
