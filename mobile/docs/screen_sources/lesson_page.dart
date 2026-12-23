import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_cubit.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_state.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/widgets/lesson_exercise_input.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const LessonPage({
  required final SpeechSynthesizer speechSynthesizer,
  required final SpeechRecognizer speechRecognizer,
  super.key,
}) extends StatefulWidget {
  @override
  State<LessonPage> createState() => _LessonPageState();
}

final class _LessonPageState() extends State<LessonPage> {
  int? _lastExerciseIndex;
  String? _lastLessonId;

  @override
  void dispose() {
    unawaited(widget.speechSynthesizer.stop());
    unawaited(widget.speechRecognizer.stop());
    super.dispose();
  }

  void _handleStateTransition(LessonViewState state) {
    if (state case final LessonActive active) {
      if (_lastExerciseIndex != null &&
          (_lastExerciseIndex != active.session.currentIndex ||
              _lastLessonId != active.session.id)) {
        unawaited(widget.speechSynthesizer.stop());
        unawaited(widget.speechRecognizer.stop());
      }
      _lastExerciseIndex = active.session.currentIndex;
      _lastLessonId = active.session.id;
    } else if (_lastExerciseIndex != null) {
      unawaited(widget.speechSynthesizer.stop());
      unawaited(widget.speechRecognizer.stop());
      _lastExerciseIndex = null;
    }
  }

  Future<void> _confirmAndExit() async {
    final current = context.read<LessonCubit>().state;
    if (current is LessonCompleted || current is LessonLoadError) {
      _exitLesson();
      return;
    }

    final l10n = context.l10n;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfacePrimary,
        surfaceTintColor: AppColors.surfacePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderHairline),
        ),
        title: Text(l10n.lessonExitDialogTitle, style: AppTypography.headline),
        content: Text(l10n.lessonExitDialogBody, style: AppTypography.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.lessonExitStay),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.lessonExitLeave),
          ),
        ],
      ),
    );
    if (shouldLeave == true && mounted) {
      _exitLesson();
    }
  }

  void _exitLesson() {
    unawaited(widget.speechSynthesizer.stop());
    unawaited(widget.speechRecognizer.stop());
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(AppRoutes.learn);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) {
        unawaited(_confirmAndExit());
      }
    },
    child: BlocConsumer<LessonCubit, LessonViewState>(
      listener: (context, state) => _handleStateTransition(state),
      builder: (context, state) => switch (state) {
        LessonLoading() => _LessonLoadingView(onClose: _confirmAndExit),
        LessonLoadError(:final failure) => _LessonErrorView(
          message: failure.uiMessageRu,
          onClose: _exitLesson,
          onRetry: () => context.read<LessonCubit>().retry(),
        ),
        final LessonActive active => _LessonActiveView(
          state: active,
          speechSynthesizer: widget.speechSynthesizer,
          speechRecognizer: widget.speechRecognizer,
          onClose: _confirmAndExit,
        ),
        final LessonGameOver gameOver => _LessonGameOverView(
          state: gameOver,
          onClose: _exitLesson,
        ),
        final LessonCompleted completed => _LessonCompletedView(
          session: completed.session,
          onContinue: _exitLesson,
        ),
      },
    ),
  );
}

final class const _LessonLoadingView({required final VoidCallback onClose})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.canvas,
    appBar: AppBar(
      leading: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          tooltip: context.l10n.lessonCloseTooltip,
          onPressed: onClose,
          icon: const Icon(AppIcons.x, size: 22),
        ),
      ),
    ),
    body: const Center(child: CircularProgressIndicator()),
  );
}

final class const _LessonErrorView({
  required final String message,
  required final VoidCallback onClose,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: l10n.lessonCloseTooltip,
            onPressed: onClose,
            icon: const Icon(AppIcons.x, size: 22),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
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
                const SizedBox(height: 16),
                Text(
                  l10n.lessonErrorTitle,
                  style: AppTypography.headline,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: AppTypography.body.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onRetry,
                    child: Text(l10n.actionRetry),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class const _LessonActiveView({
  required final LessonActive state,
  required final SpeechSynthesizer speechSynthesizer,
  required final SpeechRecognizer speechRecognizer,
  required final VoidCallback onClose,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<LessonCubit>();
    final session = state.session;
    final exercise = session.currentExercise;
    final totalSteps = session.exercises.isEmpty ? 7 : session.exercises.length;
    final isInputEnabled =
        state.evaluation == null &&
        session.status == LessonSessionStatus.inProgress &&
        !state.isSubmitting;
    final showFeedbackBar =
        state.evaluation != null ||
        session.status == LessonSessionStatus.feedbackGood ||
        session.status == LessonSessionStatus.feedbackBad;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LessonTopBar(
              currentIndex: session.currentIndex,
              totalSteps: totalSteps,
              remainingHearts: session.remainingHearts,
              comboStreak: session.comboStreak,
              onClose: onClose,
            ),
            Expanded(
              child: exercise == null
                  ? const SizedBox.shrink()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _exerciseTypeLabel(l10n, exercise.type),
                            style: AppTypography.caption,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            exercise.question,
                            style: AppTypography.headline,
                          ),
                          const SizedBox(height: 20),
                          LessonExerciseInput(
                            key: ValueKey(exercise.id),
                            exercise: exercise,
                            currentAnswer: state.currentAnswer,
                            isEnabled: isInputEnabled,
                            isSilenceForgivenessActive:
                                state.isSilenceForgivenessActive,
                            speechSynthesizer: speechSynthesizer,
                            speechRecognizer: speechRecognizer,
                            onAnswerChanged: cubit.updateAnswer,
                            onPronunciationCaptured: (capture) async {
                              final failure = await cubit
                                  .submitPronunciationCapture(capture);
                              if (failure != null && context.mounted) {
                                ErrorBannerHost.maybeOf(context)
                                    ?.presentForeground(failure);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
            ),
            if (showFeedbackBar)
              _LessonFeedbackBar(
                evaluation: state.evaluation,
                sessionStatus: session.status,
                isSubmitting: state.isSubmitting,
                onAdvance: () async {
                  final failure = await cubit.advanceNext();
                  if (failure != null && context.mounted) {
                    ErrorBannerHost.maybeOf(context)
                        ?.presentForeground(failure);
                  }
                },
              )
            else
              _LessonSubmitBar(
                canSubmit:
                    state.currentAnswer.trim().isNotEmpty &&
                    !state.isSubmitting,
                isSubmitting: state.isSubmitting,
                onSubmit: () async {
                  final failure = await cubit.submitTextAnswer();
                  if (failure != null && context.mounted) {
                    ErrorBannerHost.maybeOf(context)
                        ?.presentForeground(failure);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  String _exerciseTypeLabel(AppLocalizations l10n, ExerciseType type) =>
      switch (type) {
        ExerciseType.matchingPairs => l10n.exerciseTypeMatchingPairs,
        ExerciseType.multipleChoice => l10n.exerciseTypeMultipleChoice,
        ExerciseType.wordOrder => l10n.exerciseTypeWordOrder,
        ExerciseType.fillBlank => l10n.exerciseTypeFillBlank,
        ExerciseType.listening => l10n.exerciseTypeListening,
        ExerciseType.translation => l10n.exerciseTypeTranslation,
        ExerciseType.speaking => l10n.exerciseTypeSpeaking,
      };
}

final class const _LessonTopBar({
  required final int currentIndex,
  required final int totalSteps,
  required final int remainingHearts,
  required final int comboStreak,
  required final VoidCallback onClose,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final clampedTotal = totalSteps < 1 ? 1 : totalSteps;
    final clampedCurrent = currentIndex.clamp(0, clampedTotal - 1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              tooltip: l10n.lessonCloseTooltip,
              onPressed: onClose,
              icon: const Icon(
                AppIcons.x,
                size: 22,
                color: AppColors.inkPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              label: l10n.lessonProgressLabel(clampedCurrent + 1, clampedTotal),
              child: Row(
                children: [
                  for (var i = 0; i < clampedTotal; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: i < clampedCurrent
                              ? AppColors.success
                              : (i == clampedCurrent
                                    ? AppColors.inkPrimary
                                    : AppColors.surfaceSecondary),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (comboStreak >= 2) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.warningTint,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.warning),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    AppIcons.fireFill,
                    size: 14,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.lessonComboBadge(comboStreak),
                    style: AppTypography.tabular(AppTypography.micro)
                        .copyWith(color: AppColors.warning),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surfacePrimary,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  AppIcons.heartFill,
                  size: 16,
                  color: AppColors.accentCrimson,
                ),
                const SizedBox(width: 4),
                Text(
                  '$remainingHearts',
                  style: AppTypography.tabular(AppTypography.bodyStrong)
                      .copyWith(color: AppColors.accentCrimson),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class const _LessonSubmitBar({
  required final bool canSubmit,
  required final bool isSubmitting,
  required final VoidCallback onSubmit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surfacePrimary,
      border: Border(top: BorderSide(color: AppColors.borderHairline)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: canSubmit ? onSubmit : null,
          child: isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surfacePrimary,
                  ),
                )
              : Text(context.l10n.lessonCheckAnswer),
        ),
      ),
    ),
  );
}

final class const _LessonFeedbackBar({
  required final LessonEvaluationSnapshot? evaluation,
  required final LessonSessionStatus sessionStatus,
  required final bool isSubmitting,
  required final VoidCallback onAdvance,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final Color bgColor;
    final Color accentColor;
    final IconData iconData;
    final String title;
    final String? subtitle;
    final int? xpAwarded;

    if (evaluation case final eval?) {
      if (eval.isCorrect && !eval.isTypoAccepted) {
        bgColor = AppColors.successTint;
        accentColor = AppColors.success;
        iconData = AppIcons.checkCircle;
        title = l10n.lessonFeedbackCorrect;
        subtitle = _localizedEvaluationSubtitle(context, eval);
        xpAwarded = eval.xpAwarded;
      } else if (eval.isCorrect && eval.isTypoAccepted) {
        bgColor = AppColors.warningTint;
        accentColor = AppColors.warning;
        iconData = AppIcons.warningCircle;
        title = l10n.lessonTypoAcceptedHint;
        subtitle = _localizedEvaluationSubtitle(context, eval);
        xpAwarded = eval.xpAwarded;
      } else {
        bgColor = AppColors.dangerTint;
        accentColor = AppColors.danger;
        iconData = AppIcons.warningCircle;
        title = l10n.lessonFeedbackWrong;
        subtitle = _localizedEvaluationSubtitle(context, eval);
        xpAwarded = null;
      }
    } else if (sessionStatus == LessonSessionStatus.feedbackGood) {
      bgColor = AppColors.successTint;
      accentColor = AppColors.success;
      iconData = AppIcons.checkCircle;
      title = l10n.lessonFeedbackCorrect;
      subtitle = null;
      xpAwarded = null;
    } else {
      bgColor = AppColors.dangerTint;
      accentColor = AppColors.danger;
      iconData = AppIcons.warningCircle;
      title = l10n.lessonFeedbackWrong;
      subtitle = null;
      xpAwarded = null;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: accentColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(iconData, size: 22, color: accentColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.bodyStrong.copyWith(
                        color: accentColor,
                      ),
                    ),
                  ),
                  if (xpAwarded != null && xpAwarded > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      l10n.lessonXpAwarded(xpAwarded),
                      style: AppTypography.tabular(AppTypography.bodyStrong)
                          .copyWith(color: accentColor),
                    ),
                  ],
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: AppTypography.body.copyWith(
                    color: AppColors.inkPrimary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: AppColors.inkOnLight,
                ),
                onPressed: isSubmitting ? null : onAdvance,
                child: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.inkOnLight,
                        ),
                      )
                    : Text(l10n.lessonNextButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String? _localizedEvaluationSubtitle(
    BuildContext context,
    LessonEvaluationSnapshot eval,
  ) {
    final l10n = context.l10n;
    final matched = eval.matchedAnswer?.trim() ?? '';
    final expected = eval.expectedAnswer?.trim() ?? '';
    final fallback = eval.feedback.trim().isEmpty ? null : eval.feedback;
    switch (eval.messageKey) {
      case 'lesson.feedback.correct':
        return l10n.lessonFeedbackCorrect;
      case 'lesson.feedback.correct_typo':
        return matched.isNotEmpty
            ? l10n.lessonFeedbackTypoDetail(matched)
            : l10n.lessonTypoAcceptedHint;
      case 'lesson.feedback.incorrect':
        return expected.isNotEmpty
            ? l10n.lessonFeedbackExpectedAnswer(expected)
            : fallback;
      case 'lesson.feedback.pronunciation_accepted':
        return l10n.lessonFeedbackPronunciationAccepted;
      case 'lesson.feedback.pronunciation_below_threshold':
        return expected.isNotEmpty
            ? l10n.lessonFeedbackPronunciationBelow(expected)
            : fallback;
      default:
        return fallback;
    }
  }
}

final class const _LessonGameOverView({
  required final LessonGameOver state,
  required final VoidCallback onClose,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<LessonCubit>();
    final isBusy = state.isRefilling || state.isResuming;
    final freezeRemaining = state.freezeRemaining;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: l10n.lessonCloseTooltip,
            onPressed: onClose,
            icon: const Icon(AppIcons.x, size: 22),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfacePrimary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: Icon(
                      AppIcons.heartFill,
                      size: 40,
                      color: AppColors.accentCrimson,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.lessonGameOverTitle,
                    style: AppTypography.headline,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.lessonGameOverBody,
                    style: AppTypography.body.copyWith(
                      color: AppColors.inkSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (state.session.freezeExpiresAtUtc != null &&
                      !state.canContinueFree &&
                      freezeRemaining != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.lessonGameOverCountdown(
                        formatCountdown(freezeRemaining),
                      ),
                      style: AppTypography.tabular(AppTypography.bodyStrong)
                          .copyWith(color: AppColors.inkSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: isBusy
                        ? null
                        : () async {
                            final failure = await cubit.refillHearts();
                            if (failure != null && context.mounted) {
                              ErrorBannerHost.maybeOf(context)
                                  ?.presentForeground(failure);
                            }
                          },
                    child: state.isRefilling
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surfacePrimary,
                            ),
                          )
                        : Text(l10n.lessonGameOverRefillButton),
                  ),
                  if (state.canContinueFree) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: isBusy
                          ? null
                          : () async {
                              final failure = await cubit.advanceNext();
                              if (failure != null && context.mounted) {
                                ErrorBannerHost.maybeOf(context)
                                    ?.presentForeground(failure);
                              }
                            },
                      child: Text(l10n.lessonGameOverContinueFree),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: onClose,
                    child: Text(l10n.lessonBackToLearn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _LessonCompletedView({
  required final LessonSessionSnapshot session,
  required final VoidCallback onContinue,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accuracyPercent = (session.accuracyRatio * 100).round().clamp(0, 100);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: Icon(
                        AppIcons.graduationCap,
                        size: 48,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.lessonCompletedTitle,
                      style: AppTypography.display,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.lessonCompletedSubtitle,
                      style: AppTypography.body.copyWith(
                        color: AppColors.inkSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfacePrimary,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderHairline),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _CompletedMetricColumn(
                              value: l10n.lessonCompletedXpValue(
                                session.xpEarned,
                              ),
                              label: l10n.lessonCompletedXpLabel,
                              valueColor: AppColors.inkPrimary,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 44,
                            color: AppColors.borderHairline,
                          ),
                          Expanded(
                            child: _CompletedMetricColumn(
                              value: l10n.lessonCompletedGemsValue(
                                session.completionGemReward,
                              ),
                              label: l10n.lessonCompletedGemsLabel,
                              valueColor: AppColors.gems,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 44,
                            color: AppColors.borderHairline,
                          ),
                          Expanded(
                            child: _CompletedMetricColumn(
                              value: l10n.lessonCompletedAccuracyValue(
                                accuracyPercent,
                              ),
                              label: l10n.lessonCompletedAccuracyLabel,
                              valueColor: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: onContinue,
                      child: Text(l10n.lessonContinueButton),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _CompletedMetricColumn({
  required final String value,
  required final String label,
  required final Color valueColor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: AppTypography.tabular(AppTypography.headline)
              .copyWith(color: valueColor),
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 4),
      Text(label, style: AppTypography.caption, textAlign: TextAlign.center),
    ],
  );
}
