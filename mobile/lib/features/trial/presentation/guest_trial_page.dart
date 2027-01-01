import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';
import 'package:yazykoved_mobile/features/trial/presentation/guest_trial_cubit.dart';
import 'package:yazykoved_mobile/features/trial/presentation/guest_trial_state.dart';

final class const GuestTrialPage({
  required final SpeechSynthesizer speechSynthesizer,
  required final VoidCallback onSaveProgress,
  required final VoidCallback onExit,
  final GuestTrialStore? trialStore,
  final List<GuestTrialExercise>? exercises,
  super.key,
}) extends StatefulWidget {
  @override
  State<GuestTrialPage> createState() => _GuestTrialPageState();
}

final class _GuestTrialPageState() extends State<GuestTrialPage> {
  late final GuestTrialCubit _cubit = GuestTrialCubit(
    trialStore: widget.trialStore,
    exercises: widget.exercises,
  );
  final TextEditingController _listeningController = TextEditingController();

  @override
  void dispose() {
    unawaited(_stopSpeech());
    _listeningController.dispose();
    unawaited(_cubit.close());
    super.dispose();
  }

  Future<void> _stopSpeech() async {
    try {
      await widget.speechSynthesizer.stop();
    } on Exception {
      return;
    }
  }

  Future<void> _speak(String text, {double rate = 1.0}) async {
    AppHaptics.lightTap();
    try {
      await widget.speechSynthesizer.speak(text, rate: rate);
    } on Exception {
      return;
    }
  }

  void _handleExit() {
    unawaited(_stopSpeech());
    widget.onExit();
  }

  void _handleSaveProgress() {
    unawaited(_stopSpeech());
    widget.onSaveProgress();
  }

  void _handleStateChange(BuildContext context, GuestTrialState state) {
    switch (state) {
      case GuestTrialInProgress():
        final feedback = state.feedback;
        if (feedback != null) {
          switch (feedback.kind) {
            case GuestTrialFeedbackKind.correct:
              AppHaptics.success();
            case GuestTrialFeedbackKind.typoAccepted:
              AppHaptics.lightTap();
            case GuestTrialFeedbackKind.incorrect:
              AppHaptics.error();
          }
        } else if (state.wrongPairLeft != null) {
          AppHaptics.error();
        }
        if (state.typedAnswer.isEmpty && _listeningController.text.isNotEmpty) {
          _listeningController.clear();
        }
      case GuestTrialCompleted():
        AppHaptics.celebration();
        unawaited(_stopSpeech());
    }
  }

  void _handleTextSubmitted(GuestTrialInProgress state) {
    if (state.canSubmit) {
      _cubit.submitAnswer();
    }
  }

  void _handleContinue() {
    unawaited(_stopSpeech());
    unawaited(_cubit.continueToNext());
  }

  @override
  Widget build(BuildContext context) => BlocProvider<GuestTrialCubit>.value(
    value: _cubit,
    child: BlocConsumer<GuestTrialCubit, GuestTrialState>(
      listener: _handleStateChange,
      builder: (context, state) => Scaffold(
        backgroundColor: AppColors.canvas,
        body: switch (state) {
          final GuestTrialInProgress progressState => _buildInProgressView(
            context,
            progressState,
          ),
          final GuestTrialCompleted completedState => _buildCompletedView(
            context,
            completedState,
          ),
        },
      ),
    ),
  );

  Widget _buildInProgressView(
    BuildContext context,
    GuestTrialInProgress state,
  ) {
    final l10n = context.l10n;
    final isRussian = Localizations.localeOf(context).languageCode == 'ru';
    final exercise = state.currentExercise;
    final cluster = _clusterForKind(exercise.kind);
    final progressCluster =
        state.feedback?.kind == GuestTrialFeedbackKind.correct
        ? SemanticCluster.mint
        : SemanticCluster.amber;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                DarkUtilityIconButton(
                  icon: AppIcons.x,
                  size: 42,
                  semanticsLabel: l10n.lessonCloseTooltip,
                  tooltip: l10n.lessonCloseTooltip,
                  onPressed: _handleExit,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: EditorialProgressBar(
                    progress: state.progress,
                    cluster: progressCluster,
                  ),
                ),
                const SizedBox(width: 12),
                ResourceStatusPill(
                  text: '${state.hearts}/${state.maxHearts}',
                  leading: EditorialResourceIcon.heart(
                    size: 15,
                    depleted: state.hearts == 0,
                  ),
                  accentColor: state.hearts > 0
                      ? AppColors.inkPrimary
                      : SemanticCluster.coral.accent,
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: EditorialSlideEntrance(
                key: ValueKey<String>(exercise.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.trialBadgeLabel.toUpperCase(),
                          style: AppTypography.eyebrow.copyWith(
                            color: cluster.accent,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          l10n.trialStepCounter(
                            state.currentIndex + 1,
                            state.totalExercises,
                          ),
                          style: AppTypography.tabular(AppTypography.meta),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    switch (exercise.kind) {
                      GuestTrialExerciseKind.multipleChoice =>
                        _buildMultipleChoice(
                          context,
                          state,
                          exercise,
                          isRussian: isRussian,
                        ),
                      GuestTrialExerciseKind.fillBlank => _buildFillBlank(
                        context,
                        state,
                        exercise,
                        isRussian: isRussian,
                      ),
                      GuestTrialExerciseKind.wordOrder => _buildWordOrder(
                        context,
                        state,
                        exercise,
                        isRussian: isRussian,
                      ),
                      GuestTrialExerciseKind.matchingPairs =>
                        _buildMatchingPairs(
                          context,
                          state,
                          exercise,
                          isRussian: isRussian,
                        ),
                      GuestTrialExerciseKind.listening => _buildListening(
                        context,
                        state,
                        exercise,
                        isRussian: isRussian,
                      ),
                    },
                  ],
                ),
              ),
            ),
          ),
          _buildBottomSection(context, state, isRussian: isRussian),
        ],
      ),
    );
  }

  Widget _buildMultipleChoice(
    BuildContext context,
    GuestTrialInProgress state,
    GuestTrialExercise exercise, {
    required bool isRussian,
  }) {
    final prompt = isRussian ? exercise.promptRu : exercise.promptEn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(prompt, style: AppTypography.h1),
        const SizedBox(height: 28),
        for (var i = 0; i < exercise.options.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _TrialChoiceTile(
            label: exercise.options[i],
            selected: state.selectedOption == exercise.options[i],
            evaluation: _evaluateOption(
              option: exercise.options[i],
              state: state,
              exercise: exercise,
            ),
            onTap: state.isAwaitingContinue
                ? null
                : () => _cubit.selectOption(exercise.options[i]),
          ),
        ],
      ],
    );
  }

  Widget _buildFillBlank(
    BuildContext context,
    GuestTrialInProgress state,
    GuestTrialExercise exercise, {
    required bool isRussian,
  }) {
    final l10n = context.l10n;
    final rawPrompt = isRussian ? exercise.promptRu : exercise.promptEn;
    final lines = rawPrompt.split('\n');
    final blankLineIndex = lines.indexWhere((line) => line.contains('___'));
    final leadLines = blankLineIndex > 0
        ? lines.sublist(0, blankLineIndex).join('\n')
        : null;
    final sentenceLine = blankLineIndex >= 0
        ? lines[blankLineIndex]
        : rawPrompt;
    final parts = sentenceLine.split('___');
    final beforeBlank = parts.isNotEmpty ? parts.first : sentenceLine;
    final afterBlank = parts.length > 1 ? parts.sublist(1).join('___') : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leadLines != null && leadLines.isNotEmpty) ...[
          Text(leadLines, style: AppTypography.subtitle),
          const SizedBox(height: 12),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfacePrimary,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Text.rich(
                TextSpan(
                  style: AppTypography.h2,
                  children: [
                    TextSpan(text: beforeBlank),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: _FillBlankSlot(
                        value: state.selectedOption,
                        feedback: state.feedback,
                      ),
                    ),
                    TextSpan(text: afterBlank),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.lessonFillBlankHint, style: AppTypography.meta),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in exercise.options)
              _FillBlankOptionPill(
                label: option,
                selected: state.selectedOption == option,
                evaluation: _evaluateOption(
                  option: option,
                  state: state,
                  exercise: exercise,
                ),
                onTap: state.isAwaitingContinue
                    ? null
                    : () => _cubit.selectOption(option),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildWordOrder(
    BuildContext context,
    GuestTrialInProgress state,
    GuestTrialExercise exercise, {
    required bool isRussian,
  }) {
    final l10n = context.l10n;
    final prompt = isRussian ? exercise.promptRu : exercise.promptEn;
    final selectedSet = state.selectedWordIndices.toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.lessonArrangeWordsHeading, style: AppTypography.subtitle),
        const SizedBox(height: 10),
        Text(prompt, style: AppTypography.h1),
        const SizedBox(height: 24),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfacePrimary,
            borderRadius: BorderRadius.circular(AppRadii.actionRow),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 92),
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: state.selectedWordIndices.isEmpty
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.lessonWordOrderHint,
                          style: AppTypography.caption,
                        ),
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (
                            var pos = 0;
                            pos < state.selectedWordIndices.length;
                            pos++
                          )
                            _WordTokenChip(
                              label: exercise
                                  .options[state.selectedWordIndices[pos]],
                              placed: true,
                              onTap: state.isAwaitingContinue
                                  ? null
                                  : () => _cubit.removeAssembledWordAt(pos),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ),
        if (state.selectedWordIndices.isNotEmpty &&
            !state.isAwaitingContinue) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.lightTap();
                _cubit.clearWordOrder();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AppIcons.arrowCounterClockwise,
                      size: 14,
                      color: AppColors.inkSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.lessonWordOrderClear,
                      style: AppTypography.meta.copyWith(
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var index = 0; index < exercise.options.length; index++)
              _WordTokenChip(
                label: exercise.options[index],
                placed: false,
                usedInTray: selectedSet.contains(index),
                onTap: state.isAwaitingContinue || selectedSet.contains(index)
                    ? null
                    : () => _cubit.toggleWordIndex(index),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildMatchingPairs(
    BuildContext context,
    GuestTrialInProgress state,
    GuestTrialExercise exercise, {
    required bool isRussian,
  }) {
    final l10n = context.l10n;
    final prompt = isRussian ? exercise.promptRu : exercise.promptEn;
    final leftItems = exercise.matchingPairs.keys.toList(growable: false);
    final rightItems = _orderedRightItems(exercise.matchingPairs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(prompt, style: AppTypography.h2),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.lessonMatchingPairsHint,
                style: AppTypography.meta,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.lessonMatchingPairsProgress(
                state.matchedPairs.length,
                exercise.matchingPairs.length,
              ),
              style: AppTypography.tabular(AppTypography.meta)
                  .copyWith(color: AppColors.inkPrimary),
            ),
          ],
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < leftItems.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MatchingPairTile(
                    label: leftItems[i],
                    visualState: _pairTileState(
                      isMatched: state.matchedPairs.containsKey(leftItems[i]),
                      isSelected: state.selectedLeftPair == leftItems[i],
                      isWrong: state.wrongPairLeft == leftItems[i],
                    ),
                    onTap:
                        state.isAwaitingContinue ||
                            state.matchedPairs.containsKey(leftItems[i])
                        ? null
                        : () => _cubit.selectLeftPair(leftItems[i]),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MatchingPairTile(
                    label: rightItems[i],
                    visualState: _pairTileState(
                      isMatched: state.matchedPairs.containsValue(
                        rightItems[i],
                      ),
                      isSelected: state.selectedRightPair == rightItems[i],
                      isWrong: state.wrongPairRight == rightItems[i],
                    ),
                    onTap:
                        state.isAwaitingContinue ||
                            state.matchedPairs.containsValue(rightItems[i])
                        ? null
                        : () => _cubit.selectRightPair(rightItems[i]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildListening(
    BuildContext context,
    GuestTrialInProgress state,
    GuestTrialExercise exercise, {
    required bool isRussian,
  }) {
    final l10n = context.l10n;
    final prompt = isRussian ? exercise.promptRu : exercise.promptEn;
    final audioText = exercise.audioText ?? exercise.correctAnswer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(prompt, style: AppTypography.h2),
        const SizedBox(height: 20),
        if (!state.cantListenMode) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfacePrimary,
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _AudioActionPill(
                          icon: AppIcons.speakerHigh,
                          label: l10n.lessonPlayAudioNormal,
                          accent: SemanticCluster.sky.accent,
                          onTap: () => unawaited(_speak(audioText)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _AudioActionPill(
                        icon: AppIcons.waveform,
                        label: l10n.lessonPlayAudioSlowSpeed,
                        semanticsLabel: l10n.lessonPlayAudioSlow,
                        accent: AppColors.inkPrimary,
                        onTap: () => unawaited(_speak(audioText, rate: 0.6)),
                      ),
                    ],
                  ),
                  if (state.showAudioText) ...[
                    const SizedBox(height: 14),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMattePill,
                        borderRadius: BorderRadius.circular(AppRadii.actionRow),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Text(audioText, style: AppTypography.rowTitle),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _SubtleTextAction(
                        icon: state.showAudioText
                            ? AppIcons.eyeSlash
                            : AppIcons.eye,
                        label: l10n.lessonShowAudioText,
                        onTap: () {
                          AppHaptics.lightTap();
                          _cubit.toggleShowAudioText();
                        },
                      ),
                      if (!state.isAwaitingContinue &&
                          exercise.options.isNotEmpty)
                        _SubtleTextAction(
                          icon: AppIcons.microphoneSlash,
                          label: l10n.lessonCantListenNow,
                          onTap: () {
                            AppHaptics.lightTap();
                            unawaited(_stopSpeech());
                            _cubit.enableCantListenMode();
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          EditorialTextField(
            controller: _listeningController,
            hintText: l10n.lessonAnswerInputHint,
            enabled: !state.isAwaitingContinue,
            textInputAction: TextInputAction.done,
            cluster: SemanticCluster.sky,
            onChanged: _cubit.updateTypedAnswer,
            onSubmitted: (_) => _handleTextSubmitted(state),
          ),
        ] else ...[
          for (var i = 0; i < exercise.options.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _TrialChoiceTile(
              label: exercise.options[i],
              selected: state.selectedOption == exercise.options[i],
              evaluation: _evaluateOption(
                option: exercise.options[i],
                state: state,
                exercise: exercise,
              ),
              onTap: state.isAwaitingContinue
                  ? null
                  : () => _cubit.selectOption(exercise.options[i]),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildBottomSection(
    BuildContext context,
    GuestTrialInProgress state, {
    required bool isRussian,
  }) {
    final l10n = context.l10n;
    final feedback = state.feedback;
    if (feedback == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 20),
        child: PrimaryPillButton(
          label: l10n.trialCheckAction,
          onPressed: state.canSubmit ? _cubit.submitAnswer : null,
        ),
      );
    }

    final (
      Color surfaceColor,
      Color accentColor,
      IconData icon,
      String title,
    ) = switch (feedback.kind) {
      GuestTrialFeedbackKind.correct => (
        AppColors.successTint,
        AppColors.success,
        AppIcons.checkCircle,
        l10n.trialCorrectTitle,
      ),
      GuestTrialFeedbackKind.typoAccepted => (
        AppColors.warningTint,
        AppColors.warning,
        AppIcons.checkCircle,
        l10n.trialTypoTitle,
      ),
      GuestTrialFeedbackKind.incorrect => (
        AppColors.dangerTint,
        AppColors.danger,
        AppIcons.warningCircle,
        l10n.trialIncorrectTitle,
      ),
    };
    final explanation = isRussian
        ? feedback.explanationRu
        : feedback.explanationEn;
    final showCorrectLine =
        feedback.kind != GuestTrialFeedbackKind.correct &&
        state.currentExercise.kind != GuestTrialExerciseKind.matchingPairs;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.modal),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.sectionTitle.copyWith(
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            if (showCorrectLine) ...[
              const SizedBox(height: 8),
              Text(
                l10n.trialCorrectAnswerLabel(feedback.correctAnswer),
                style: AppTypography.bodyStrong,
              ),
            ],
            const SizedBox(height: 6),
            Text(
              explanation,
              style: AppTypography.body.copyWith(color: AppColors.inkBodySoft),
            ),
            const SizedBox(height: 16),
            PrimaryPillButton(
              label: l10n.trialContinueAction,
              margin: EdgeInsets.zero,
              onPressed: _handleContinue,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedView(BuildContext context, GuestTrialCompleted state) {
    final l10n = context.l10n;
    return Stack(
      children: [
        const Positioned.fill(
          child: FloatingCelebrationGlyphs(
            cluster: SemanticCluster.mint,
            shape: SemanticGlyphShape.chevronStar,
            fullScreen: true,
            count: 20,
            maxOpacity: 0.28,
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DarkUtilityIconButton(
                    icon: AppIcons.x,
                    size: 42,
                    semanticsLabel: l10n.lessonCloseTooltip,
                    tooltip: l10n.lessonCloseTooltip,
                    onPressed: _handleExit,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DailyProgressRing(
                          progress: state.result.accuracyRatio.clamp(0.18, 1.0),
                          centerIcon: AppIcons.check,
                          onCenterTap: null,
                          centerActive: true,
                          centerSemanticsLabel: l10n.trialCompletedTitle,
                          cluster: SemanticCluster.mint,
                          diameter: 164,
                          strokeWidth: 20,
                        ),
                        const SizedBox(height: 28),
                        Text(
                          l10n.trialCompletedTitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.h1,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.trialCompletedSubtitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle,
                        ),
                        const SizedBox(height: 28),
                        Row(
                          children: [
                            Expanded(
                              child: _TrialKpiPill(
                                value: '${state.accuracyPercent}%',
                                label: l10n.trialAccuracyMetric,
                                accent: SemanticCluster.mint.accent,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _TrialKpiPill(
                                value: state.result.estimatedCefr,
                                label: l10n.trialEstimatedLevelMetric,
                                accent: SemanticCluster.amber.accent,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _TrialKpiPill(
                                value: l10n.lessonXpAwarded(
                                  state.result.xpEarned,
                                ),
                                label: l10n.trialXpMetric,
                                accent: SemanticCluster.sky.accent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PrimaryPillButton(
                      label: l10n.trialSaveProgressCta,
                      onPressed: _handleSaveProgress,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _handleExit,
                      child: Text(
                        l10n.trialBackToAuthAction,
                        style: AppTypography.link.copyWith(
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static SemanticCluster _clusterForKind(GuestTrialExerciseKind kind) =>
      switch (kind) {
        GuestTrialExerciseKind.multipleChoice => SemanticCluster.amber,
        GuestTrialExerciseKind.fillBlank => SemanticCluster.coral,
        GuestTrialExerciseKind.wordOrder => SemanticCluster.mint,
        GuestTrialExerciseKind.matchingPairs => SemanticCluster.amber,
        GuestTrialExerciseKind.listening => SemanticCluster.sky,
      };

  static _OptionEvalState _evaluateOption({
    required String option,
    required GuestTrialInProgress state,
    required GuestTrialExercise exercise,
  }) {
    final feedback = state.feedback;
    if (feedback == null) {
      return _OptionEvalState.none;
    }
    final isCorrectOption =
        option.trim().toLowerCase() ==
        exercise.correctAnswer.trim().toLowerCase();
    if (isCorrectOption) {
      return _OptionEvalState.correct;
    }
    if (state.selectedOption == option &&
        feedback.kind == GuestTrialFeedbackKind.incorrect) {
      return _OptionEvalState.incorrect;
    }
    return _OptionEvalState.none;
  }

  static _PairVisualState _pairTileState({
    required bool isMatched,
    required bool isSelected,
    required bool isWrong,
  }) {
    if (isMatched) {
      return _PairVisualState.matched;
    }
    if (isWrong) {
      return _PairVisualState.wrong;
    }
    if (isSelected) {
      return _PairVisualState.selected;
    }
    return _PairVisualState.idle;
  }

  static List<String> _orderedRightItems(Map<String, String> pairs) {
    final values = pairs.values.toList(growable: false);
    if (values.length < 2) {
      return values;
    }
    final shift = values.length ~/ 2;
    return List<String>.generate(
      values.length,
      (index) => values[(index + shift) % values.length],
      growable: false,
    );
  }
}

enum _OptionEvalState() {
  none,
  correct,
  incorrect,
}

enum _PairVisualState() {
  idle,
  selected,
  matched,
  wrong,
}

final class const _TrialChoiceTile({
  required final String label,
  required final bool selected,
  required final _OptionEvalState evaluation,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tapCallback = onTap;
    final (Color fill, Color ink) = switch (evaluation) {
      _OptionEvalState.correct => (AppColors.successTint, AppColors.success),
      _OptionEvalState.incorrect => (AppColors.dangerTint, AppColors.danger),
      _OptionEvalState.none =>
        selected
            ? (AppColors.surfaceSelectedMono, AppColors.inkOnPureWhite)
            : (AppColors.surfaceMattePill, AppColors.inkPrimary),
    };

    return Semantics(
      button: true,
      selected: selected,
      enabled: tapCallback != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        child: AnimatedContainer(
          duration: AppMotion.chipTransition,
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppRadii.actionRow),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.rowTitle.copyWith(color: ink),
                ),
              ),
              if (evaluation == _OptionEvalState.correct)
                const Icon(AppIcons.check, size: 18, color: AppColors.success)
              else if (evaluation == _OptionEvalState.incorrect)
                const Icon(AppIcons.x, size: 18, color: AppColors.danger),
            ],
          ),
        ),
      ),
    );
  }
}

final class const _FillBlankSlot({
  required final String? value,
  required final GuestTrialFeedback? feedback,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final chosen = value;
    final currentFeedback = feedback;
    final (Color fill, Color ink) = switch (currentFeedback?.kind) {
      GuestTrialFeedbackKind.correct => (
        AppColors.successTint,
        AppColors.success,
      ),
      GuestTrialFeedbackKind.typoAccepted => (
        AppColors.warningTint,
        AppColors.warning,
      ),
      GuestTrialFeedbackKind.incorrect => (
        AppColors.dangerTint,
        AppColors.danger,
      ),
      null =>
        chosen != null
            ? (AppColors.surfaceSelectedMono, AppColors.inkOnPureWhite)
            : (AppColors.surfaceMattePill, AppColors.inkSecondary),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: AnimatedContainer(
        duration: AppMotion.chipTransition,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        constraints: const BoxConstraints(minWidth: 58),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          chosen ?? '···',
          textAlign: TextAlign.center,
          style: AppTypography.h2SemiBold.copyWith(fontSize: 20, color: ink),
        ),
      ),
    );
  }
}

final class const _FillBlankOptionPill({
  required final String label,
  required final bool selected,
  required final _OptionEvalState evaluation,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tapCallback = onTap;
    final (Color fill, Color ink) = switch (evaluation) {
      _OptionEvalState.correct => (AppColors.successTint, AppColors.success),
      _OptionEvalState.incorrect => (AppColors.dangerTint, AppColors.danger),
      _OptionEvalState.none =>
        selected
            ? (AppColors.surfaceSelectedMono, AppColors.inkOnPureWhite)
            : (AppColors.surfaceMattePill, AppColors.inkPrimary),
    };

    return Semantics(
      button: true,
      selected: selected,
      enabled: tapCallback != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        child: AnimatedContainer(
          duration: AppMotion.chipTransition,
          constraints: const BoxConstraints(minWidth: 88, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: ShapeDecoration(
            color: fill,
            shape: const StadiumBorder(),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.rowTitle.copyWith(color: ink),
          ),
        ),
      ),
    );
  }
}

final class const _WordTokenChip({
  required final String label,
  required final bool placed,
  final bool usedInTray = false,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tapCallback = onTap;
    final fill = usedInTray
        ? AppColors.surfacePrimary
        : placed
        ? AppColors.surfaceSelectedMono
        : AppColors.surfaceMattePill;
    final ink = placed ? AppColors.inkOnPureWhite : AppColors.inkPrimary;

    return Semantics(
      button: !usedInTray,
      enabled: tapCallback != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        child: AnimatedContainer(
          duration: AppMotion.chipTransition,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: ShapeDecoration(
            color: fill,
            shape: const StadiumBorder(),
          ),
          child: Opacity(
            opacity: usedInTray ? 0 : 1,
            child: Text(
              label,
              style: AppTypography.rowTitle.copyWith(color: ink),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _MatchingPairTile({
  required final String label,
  required final _PairVisualState visualState,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tapCallback = onTap;
    final (Color fill, Color ink) = switch (visualState) {
      _PairVisualState.idle => (
        AppColors.surfaceMattePill,
        AppColors.inkPrimary,
      ),
      _PairVisualState.selected => (
        AppColors.surfaceSelectedMono,
        AppColors.inkOnPureWhite,
      ),
      _PairVisualState.matched => (AppColors.successTint, AppColors.success),
      _PairVisualState.wrong => (AppColors.dangerTint, AppColors.danger),
    };

    return Semantics(
      button: true,
      selected: visualState == _PairVisualState.selected,
      enabled: tapCallback != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        child: AnimatedContainer(
          duration: AppMotion.chipTransition,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppRadii.actionRow),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyStrong.copyWith(color: ink),
                ),
              ),
              if (visualState == _PairVisualState.matched) ...[
                const SizedBox(width: 6),
                const Icon(AppIcons.check, size: 14, color: AppColors.success),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

final class const _AudioActionPill({
  required final IconData icon,
  required final String label,
  required final Color accent,
  required final VoidCallback onTap,
  final String? semanticsLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticsLabel ?? label,
    child: Material(
      color: AppColors.surfaceMattePill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong,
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

final class const _SubtleTextAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.inkSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.meta.copyWith(color: AppColors.inkSecondary),
            ),
          ],
        ),
      ),
    ),
  );
}

final class const _TrialKpiPill({
  required final String value,
  required final String label,
  required final Color accent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(AppRadii.actionRow),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tabular(AppTypography.sectionTitle)
                .copyWith(color: accent),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.meta,
          ),
        ],
      ),
    ),
  );
}
