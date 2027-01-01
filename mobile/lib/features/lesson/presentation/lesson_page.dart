import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/feedback/domain/content_feedback_models.dart';
import 'package:yazykoved_mobile/features/feedback/presentation/content_report_sheet.dart';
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

final class _LessonPageState()
    extends State<LessonPage>
    with WidgetsBindingObserver {
  int? _lastExerciseIndex;
  String? _lastLessonId;
  LessonSessionStatus? _lastSessionStatus;
  Type? _lastStateType;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<LessonCubit>();
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        cubit.pauseActiveTimer();
      case AppLifecycleState.resumed:
        cubit.resumeActiveTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(widget.speechSynthesizer.stop());
    unawaited(widget.speechRecognizer.stop());
    super.dispose();
  }

  void _handleStateTransition(LessonViewState state) {
    final previousStatus = _lastSessionStatus;
    final previousType = _lastStateType;
    _lastStateType = state.runtimeType;

    if (state case final LessonActive active) {
      final status = active.session.status;
      if (status != previousStatus) {
        if (status == LessonSessionStatus.feedbackGood) {
          AppHaptics.success();
        } else if (status == LessonSessionStatus.feedbackBad) {
          AppHaptics.error();
        }
      }
      _lastSessionStatus = status;
      if (_lastExerciseIndex != null &&
          (_lastExerciseIndex != active.session.currentIndex ||
              _lastLessonId != active.session.id)) {
        unawaited(widget.speechSynthesizer.stop());
        unawaited(widget.speechRecognizer.stop());
      }
      _lastExerciseIndex = active.session.currentIndex;
      _lastLessonId = active.session.id;
    } else {
      _lastSessionStatus = null;
      if (state is LessonCompleted && previousType != LessonCompleted) {
        AppHaptics.celebration();
      } else if (state is LessonGameOver && previousType != LessonGameOver) {
        AppHaptics.error();
      }
      if (_lastExerciseIndex != null) {
        unawaited(widget.speechSynthesizer.stop());
        unawaited(widget.speechRecognizer.stop());
        _lastExerciseIndex = null;
      }
    }
  }

  Future<void> _confirmAndExit() async {
    final current = context.read<LessonCubit>().state;
    if (current is LessonLoading ||
        current is LessonCompleted ||
        current is LessonLoadError ||
        current is LessonGameOver) {
      _exitLesson();
      return;
    }

    final l10n = context.l10n;
    final shouldLeave = await EditorialConfirmDialog.show(
      context: context,
      title: l10n.lessonExitDialogTitle,
      body: l10n.lessonExitDialogBody,
      confirmLabel: l10n.lessonExitLeave,
      cancelLabel: l10n.lessonExitStay,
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
      builder: (context, state) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: switch (state) {
          LessonLoading() => _LessonLoadingView(
            key: const ValueKey<String>('lesson-loading'),
            onClose: _confirmAndExit,
          ),
          LessonLoadError(:final failure) => _LessonErrorView(
            key: const ValueKey<String>('lesson-error'),
            message: failure.uiMessageRu,
            onClose: _exitLesson,
            onRetry: () => context.read<LessonCubit>().retry(),
          ),
          final LessonActive active => _LessonActiveView(
            key: const ValueKey<String>('lesson-active'),
            state: active,
            speechSynthesizer: widget.speechSynthesizer,
            speechRecognizer: widget.speechRecognizer,
            onClose: _confirmAndExit,
          ),
          final LessonGameOver gameOver => _LessonGameOverView(
            key: const ValueKey<String>('lesson-game-over'),
            state: gameOver,
            onClose: _exitLesson,
          ),
          final LessonCompleted completed => _LessonCompletedView(
            key: const ValueKey<String>('lesson-completed'),
            session: completed.session,
            currentStreak: completed.currentStreak,
            weeklyActivity: completed.weeklyActivity,
            onContinue: _exitLesson,
          ),
        },
      ),
    ),
  );
}

final class const _LessonLoadingView({
  required final VoidCallback onClose,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: DarkUtilityIconButton(
                  icon: AppIcons.x,
                  size: 42,
                  tooltip: l10n.lessonCloseTooltip,
                  semanticsLabel: l10n.lessonCloseTooltip,
                  onPressed: onClose,
                ),
              ),
            ),
            const Expanded(
              child: EditorialLoadingState(cluster: SemanticCluster.coral),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _LessonErrorView({
  required final String message,
  required final VoidCallback onClose,
  required final VoidCallback onRetry,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: DarkUtilityIconButton(
                  icon: AppIcons.x,
                  size: 42,
                  tooltip: l10n.lessonCloseTooltip,
                  semanticsLabel: l10n.lessonCloseTooltip,
                  onPressed: onClose,
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SemanticGlyph(
                              cluster: SemanticCluster.coral,
                              shape: SemanticGlyphShape.zigzag,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              l10n.lessonErrorTitle,
                              style: AppTypography.h2,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              message,
                              style: AppTypography.subtitle,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            PrimaryPillButton(
                              label: l10n.actionRetry,
                              margin: EdgeInsets.zero,
                              onPressed: onRetry,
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
      ),
    );
  }
}

final class const _LessonActiveView({
  required final LessonActive state,
  required final SpeechSynthesizer speechSynthesizer,
  required final SpeechRecognizer speechRecognizer,
  required final VoidCallback onClose,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<LessonCubit>();
    final session = state.session;
    final exercise = session.currentExercise;
    final cluster = exercise == null
        ? SemanticCluster.coral
        : clusterForExerciseType(exercise.type);
    final totalSteps = session.exercises.isEmpty ? 7 : session.exercises.length;
    final isInputEnabled =
        state.evaluation == null &&
        session.status == LessonSessionStatus.inProgress &&
        !state.isSubmitting;
    final showFeedbackBar =
        state.evaluation != null ||
        session.status == LessonSessionStatus.feedbackGood ||
        session.status == LessonSessionStatus.feedbackBad;
    final isTextEntryExercise =
        exercise != null &&
        (exercise.type == ExerciseType.translation ||
            exercise.type == ExerciseType.speaking ||
            (exercise.type == ExerciseType.fillBlank &&
                (exercise.options ?? const <String>[]).isEmpty) ||
            isListeningDictationExercise(exercise));
    final showKeyboardAccessory =
        isTextEntryExercise &&
        isInputEnabled &&
        MediaQuery.viewInsetsOf(context).bottom > 0;
    final canSubmit =
        state.currentAnswer.trim().isNotEmpty && !state.isSubmitting;
    Future<void> handleSubmit() async {
      final failure = await cubit.submitTextAnswer();
      if (failure != null && context.mounted) {
        ErrorBannerHost.maybeOf(context)?.presentForeground(failure);
      }
    }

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
              cluster: cluster,
              onClose: onClose,
              onReport: exercise == null
                  ? null
                  : () {
                      AppHaptics.lightTap();
                      unawaited(
                        ContentReportSheet.show(
                          context,
                          contentKind: ContentReportKind.exercise,
                          contentId: exercise.id,
                        ),
                      );
                    },
            ),
            if (session.isOffline)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: _LessonOfflineBanner(label: l10n.lessonOfflineBanner),
              ),
            Expanded(
              child: Stack(
                children: [
                  if (exercise != null)
                    Positioned.fill(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          20,
                          20,
                          showFeedbackBar
                              ? 248
                              : (showKeyboardAccessory ? 24 : 104),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          layoutBuilder: (currentChild, previousChildren) =>
                              Stack(
                                alignment: Alignment.topCenter,
                                children: [...previousChildren, ?currentChild],
                              ),
                          transitionBuilder: (child, animation) {
                            final curved = CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            );
                            return FadeTransition(
                              opacity: curved,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.08, 0),
                                  end: Offset.zero,
                                ).animate(curved),
                                child: child,
                              ),
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey<String>(exercise.id),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _exerciseTypeLabel(
                                    l10n,
                                    exercise.type,
                                  ).toUpperCase(),
                                  style: AppTypography.eyebrow.copyWith(
                                    color: cluster.accent,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (!(exercise.type == ExerciseType.fillBlank &&
                                    (exercise.sentence?.trim().isEmpty ??
                                        true))) ...[
                                  Text(switch (exercise.type) {
                                    ExerciseType.speaking =>
                                      resolveSpeakingHeading(
                                        exercise,
                                        defaultReadAloudHeading:
                                            l10n.lessonReadAloudHeading,
                                      ),
                                    ExerciseType.wordOrder =>
                                      resolveWordOrderHeading(
                                        exercise,
                                        defaultArrangeWordsHeading:
                                            l10n.lessonArrangeWordsHeading,
                                      ),
                                    _ => exercise.question,
                                  }, style: AppTypography.h2),
                                  const SizedBox(height: 20),
                                ] else
                                  const SizedBox(height: 4),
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
                                  onSkipExerciseType: () async {
                                    unawaited(speechSynthesizer.stop());
                                    unawaited(speechRecognizer.stop());
                                    final failure = await cubit
                                        .skipCurrentExerciseType();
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
                      ),
                    ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: EditorialScrim(
                      direction: ScrimDirection.top,
                      height: 24,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: EditorialScrim(
                      direction: ScrimDirection.bottom,
                      height: showFeedbackBar
                          ? 248
                          : (showKeyboardAccessory ? 24 : 104),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: AnimatedSwitcher(
                      duration: AppMotion.modalFade,
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.bottomCenter,
                        children: [...previousChildren, ?currentChild],
                      ),
                      transitionBuilder: (child, animation) {
                        final curved = CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        );
                        return FadeTransition(
                          opacity: curved,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ).animate(curved),
                            child: child,
                          ),
                        );
                      },
                      child: showFeedbackBar
                          ? _LessonFeedbackBar(
                              key: const ValueKey<String>('feedback'),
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
                          : (showKeyboardAccessory
                                ? const SizedBox.shrink(
                                    key: ValueKey<String>('submit-hidden'),
                                  )
                                : _LessonSubmitBar(
                                    key: const ValueKey<String>('submit'),
                                    canSubmit: canSubmit,
                                    isSubmitting: state.isSubmitting,
                                    onSubmit: handleSubmit,
                                  )),
                    ),
                  ),
                ],
              ),
            ),
            if (showKeyboardAccessory)
              _KeyboardAccessoryBar(
                canSubmit: canSubmit,
                isSubmitting: state.isSubmitting,
                onDismiss: () => FocusManager.instance.primaryFocus?.unfocus(),
                onSubmit: () => unawaited(handleSubmit()),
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

final class const _LessonOfflineBanner({required final String label})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: SemanticCluster.amber.chipFill,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.wifiSlash,
              size: 14,
              color: SemanticCluster.amber.accent,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: AppTypography.meta.copyWith(
                  color: AppColors.inkBodySoft,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

final class const _LessonTopBar({
  required final int currentIndex,
  required final int totalSteps,
  required final int remainingHearts,
  required final int comboStreak,
  required final SemanticCluster cluster,
  required final VoidCallback onClose,
  final VoidCallback? onReport,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final clampedTotal = totalSteps < 1 ? 1 : totalSteps;
    final clampedCurrent = currentIndex.clamp(0, clampedTotal - 1);
    final comboCount = '$comboStreak';
    final comboPrefix = l10n
        .lessonComboBadge(comboStreak)
        .replaceAll(comboCount, '')
        .trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        children: [
          DarkUtilityIconButton(
            icon: AppIcons.x,
            size: 42,
            tooltip: l10n.lessonCloseTooltip,
            semanticsLabel: l10n.lessonCloseTooltip,
            onPressed: onClose,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              label: l10n.lessonProgressLabel(clampedCurrent + 1, clampedTotal),
              child: EditorialProgressBar(
                progress: (clampedCurrent + 1) / clampedTotal,
                cluster: cluster,
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (comboStreak >= 2) ...[
            StreakPillBadge(
              primaryText: comboCount,
              secondaryText: comboPrefix,
            ),
            const SizedBox(width: 8),
          ],
          ResourceStatusPill(
            leading: EditorialResourceIcon.heart(
              size: 16,
              depleted: remainingHearts == 0,
            ),
            text: '$remainingHearts',
            accentColor: remainingHearts <= 1
                ? SemanticCluster.coral.accent
                : null,
          ),
          if (onReport case final reportCallback?) ...[
            const SizedBox(width: 8),
            DarkUtilityIconButton(
              icon: AppIcons.flag,
              size: 38,
              tooltip: l10n.reportContentTooltip,
              semanticsLabel: l10n.reportContentTooltip,
              onPressed: reportCallback,
            ),
          ],
        ],
      ),
    );
  }
}

final class const _LessonSubmitBar({
  required final bool canSubmit,
  required final bool isSubmitting,
  required final VoidCallback onSubmit,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: PrimaryPillButton(
        label: context.l10n.lessonCheckAnswer,
        isLoading: isSubmitting,
        onPressed: canSubmit ? onSubmit : null,
      ),
    ),
  );
}

final class const _LessonFeedbackBar({
  required final LessonEvaluationSnapshot? evaluation,
  required final LessonSessionStatus sessionStatus,
  required final bool isSubmitting,
  required final VoidCallback onAdvance,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bool isCorrect;
    final bool isTypo;
    final String title;
    final String? subtitle;
    final int? xpAwarded;

    if (evaluation case final eval?) {
      if (eval.isCorrect && !eval.isTypoAccepted) {
        isCorrect = true;
        isTypo = false;
        title = l10n.lessonFeedbackCorrect;
        final resolved = _localizedEvaluationSubtitle(context, eval);
        subtitle = resolved == title ? null : resolved;
        xpAwarded = eval.xpAwarded;
      } else if (eval.isCorrect && eval.isTypoAccepted) {
        isCorrect = true;
        isTypo = true;
        title = l10n.lessonFeedbackCorrect;
        final matched = eval.matchedAnswer?.trim() ?? '';
        final resolved = eval.messageKey != null
            ? _localizedEvaluationSubtitle(context, eval)
            : null;
        subtitle = resolved != null && resolved != title
            ? resolved
            : (matched.isNotEmpty
                  ? l10n.lessonFeedbackTypoDetail(matched)
                  : l10n.lessonTypoAcceptedHint);
        xpAwarded = eval.xpAwarded;
      } else {
        isCorrect = false;
        isTypo = false;
        title = l10n.lessonFeedbackWrong;
        subtitle = _localizedEvaluationSubtitle(context, eval);
        xpAwarded = null;
      }
    } else if (sessionStatus == LessonSessionStatus.feedbackGood) {
      isCorrect = true;
      isTypo = false;
      title = l10n.lessonFeedbackCorrect;
      subtitle = null;
      xpAwarded = null;
    } else {
      isCorrect = false;
      isTypo = false;
      title = l10n.lessonFeedbackWrong;
      subtitle = null;
      xpAwarded = null;
    }

    final cluster = isTypo
        ? SemanticCluster.amber
        : (isCorrect ? SemanticCluster.mint : SemanticCluster.coral);
    final rawExplanation = evaluation?.explanation?.trim() ?? '';
    final explanation = rawExplanation.isNotEmpty ? rawExplanation : null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: AmbientColorWashCard(
          cluster: cluster,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.h2.copyWith(color: cluster.accent),
                    ),
                  ),
                  if (xpAwarded != null && xpAwarded > 0) ...[
                    const SizedBox(width: 12),
                    Text(
                      l10n.lessonXpAwarded(xpAwarded).toUpperCase(),
                      style: AppTypography.tabular(AppTypography.eyebrow)
                          .copyWith(color: cluster.accent),
                    ),
                  ],
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: AppTypography.body.copyWith(color: AppColors.inkSkip),
                ),
              ],
              if (explanation != null) ...[
                const SizedBox(height: 10),
                const SizedBox(
                  height: 1,
                  child: ColoredBox(color: AppColors.borderGhost),
                ),
                const SizedBox(height: 8),
                Text(
                  explanation,
                  style: AppTypography.body.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              PrimaryPillButton(
                label: l10n.lessonNextButton,
                isLoading: isSubmitting,
                margin: EdgeInsets.zero,
                onPressed: isSubmitting ? null : onAdvance,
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
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<LessonCubit>();
    final isBusy = state.isRefilling || state.isResuming;
    final freezeRemaining = state.freezeRemaining;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: DarkUtilityIconButton(
                  icon: AppIcons.x,
                  size: 42,
                  tooltip: l10n.lessonCloseTooltip,
                  semanticsLabel: l10n.lessonCloseTooltip,
                  onPressed: onClose,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: AmbientColorWashCard(
                    cluster: SemanticCluster.coral,
                    glowAlignment: const Alignment(0, -0.65),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: SemanticGlyph(
                            cluster: SemanticCluster.coral,
                            shape: SemanticGlyphShape.concaveSail,
                            size: 72,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          l10n.lessonGameOverTitle,
                          style: AppTypography.h1,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.lessonGameOverBody,
                          style: AppTypography.subtitle,
                          textAlign: TextAlign.center,
                        ),
                        if (state.session.freezeExpiresAtUtc != null &&
                            !state.canContinueFree &&
                            freezeRemaining != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            l10n.lessonGameOverCountdown(
                              formatCountdown(freezeRemaining),
                            ),
                            style: AppTypography.tabular(AppTypography.meta)
                                .copyWith(color: AppColors.inkSecondary),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 24),
                        PrimaryPillButton(
                          label: l10n.lessonGameOverRefillButton,
                          isLoading: state.isRefilling,
                          margin: EdgeInsets.zero,
                          onPressed: isBusy
                              ? null
                              : () async {
                                  final failure = await cubit.refillHearts();
                                  if (failure != null && context.mounted) {
                                    ErrorBannerHost.maybeOf(context)
                                        ?.presentForeground(failure);
                                  }
                                },
                        ),
                        if (state.canContinueFree) ...[
                          const SizedBox(height: 12),
                          Center(
                            child: SecondaryGhostPillButton(
                              label: l10n.lessonGameOverContinueFree,
                              isLoading: state.isResuming,
                              onPressed: isBusy
                                  ? null
                                  : () async {
                                      final failure = await cubit.advanceNext();
                                      if (failure != null && context.mounted) {
                                        ErrorBannerHost.maybeOf(context)
                                            ?.presentForeground(failure);
                                      }
                                    },
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Center(
                          child: SecondaryGhostPillButton(
                            label: l10n.lessonBackToLearn,
                            onPressed: onClose,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _LessonCompletedView({
  required final LessonSessionSnapshot session,
  required final VoidCallback onContinue,
  final int currentStreak = 0,
  final List<bool> weeklyActivity = const [],
  super.key,
}) extends StatelessWidget {
  List<WeeklyTrackerDay> _buildWeeklyDays(AppLocalizations l10n) {
    final labels = [
      l10n.weekDayMon,
      l10n.weekDayTue,
      l10n.weekDayWed,
      l10n.weekDayThu,
      l10n.weekDayFri,
      l10n.weekDaySat,
      l10n.weekDaySun,
    ];
    const shapes = [
      SemanticGlyphShape.flower,
      SemanticGlyphShape.chevronStar,
      SemanticGlyphShape.concaveSail,
      SemanticGlyphShape.roundedHexagon,
      SemanticGlyphShape.butterfly,
      SemanticGlyphShape.squircle,
      SemanticGlyphShape.crown,
    ];
    final todayIndex = DateTime.now().weekday - 1;

    return [
      for (var index = 0; index < labels.length; index++)
        if (index > todayIndex)
          WeeklyTrackerDay(
            label: labels[index],
            status: WeeklySlotStatus.future,
          )
        else if (index == todayIndex)
          WeeklyTrackerDay(
            label: labels[index],
            status:
                (weeklyActivity[index] ||
                    session.status == LessonSessionStatus.completed)
                ? WeeklySlotStatus.filled
                : WeeklySlotStatus.todayEmpty,
            isToday: true,
            cluster: SemanticCluster.amber,
            glyphShape: shapes[index],
          )
        else
          WeeklyTrackerDay(
            label: labels[index],
            status: weeklyActivity[index]
                ? WeeklySlotStatus.filled
                : WeeklySlotStatus.pastEmpty,
            cluster: SemanticCluster.mint,
            glyphShape: shapes[index],
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accuracyPercent = (session.accuracyRatio * 100).round().clamp(0, 100);
    final showWeeklyTracker = weeklyActivity.length == 7;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: FloatingCelebrationGlyphs(
                cluster: SemanticCluster.mint,
                shape: SemanticGlyphShape.chevronStar,
                fullScreen: true,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final ringDiameter = (constraints.maxHeight * 0.30).clamp(
                        160.0,
                        220.0,
                      );
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 112),
                            child: EditorialSlideEntrance(
                              beginOffset: const Offset(0.08, 0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (showWeeklyTracker) ...[
                                    StickyWeeklyTracker(
                                      days: _buildWeeklyDays(l10n),
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                  Center(
                                    child: DailyProgressRing(
                                      progress: session.accuracyRatio,
                                      cluster: SemanticCluster.mint,
                                      centerIcon: AppIcons.check,
                                      onCenterTap: onContinue,
                                      centerSemanticsLabel:
                                          l10n.lessonContinueButton,
                                      diameter: ringDiameter,
                                      strokeWidth: ringDiameter >= 200
                                          ? 28
                                          : 24,
                                    ),
                                  ),
                                  if (currentStreak > 0) ...[
                                    const SizedBox(height: 20),
                                    Center(
                                      child: StreakPillBadge(
                                        primaryText: '$currentStreak',
                                        secondaryText: l10n
                                            .learnStreakDaysSuffix(
                                              currentStreak,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                  ] else
                                    const SizedBox(height: 28),
                                  Text(
                                    l10n.lessonCompletedTitle,
                                    style: AppTypography.h1,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    l10n.lessonCompletedSubtitle,
                                    style: AppTypography.subtitle,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 32),
                                  Row(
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
                                      Expanded(
                                        child: _CompletedMetricColumn(
                                          value: l10n.lessonCompletedGemsValue(
                                            session.completionGemReward,
                                          ),
                                          label: l10n.lessonCompletedGemsLabel,
                                          valueColor:
                                              SemanticCluster.sky.accent,
                                        ),
                                      ),
                                      Expanded(
                                        child: _CompletedMetricColumn(
                                          value: l10n
                                              .lessonCompletedAccuracyValue(
                                                accuracyPercent,
                                              ),
                                          label:
                                              l10n.lessonCompletedAccuracyLabel,
                                          valueColor:
                                              SemanticCluster.mint.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: EditorialScrim(
                    direction: ScrimDirection.top,
                    height: 24,
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: EditorialScrim(
                    direction: ScrimDirection.bottom,
                    height: 104,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: PrimaryPillButton(
                        label: l10n.lessonContinueButton,
                        onPressed: onContinue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class const _KeyboardAccessoryBar({
  required final bool canSubmit,
  required final bool isSubmitting,
  required final VoidCallback onDismiss,
  required final VoidCallback onSubmit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ColoredBox(
      color: AppColors.canvas,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            DarkUtilityIconButton(
              icon: AppIcons.caretDown,
              tooltip: l10n.readingDoneButton,
              semanticsLabel: l10n.readingDoneButton,
              onPressed: onDismiss,
            ),
            CircularActionButton(
              icon: AppIcons.arrowRight,
              size: 50,
              isLoading: isSubmitting,
              semanticsLabel: l10n.lessonCheckAnswer,
              onPressed: canSubmit ? onSubmit : null,
            ),
          ],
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
          style: AppTypography.tabular(AppTypography.h2)
              .copyWith(color: valueColor),
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        label.toUpperCase(),
        style: AppTypography.eyebrow.copyWith(color: AppColors.inkSecondary),
        textAlign: TextAlign.center,
      ),
    ],
  );
}
