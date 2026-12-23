import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_state.dart';

final class const ReadingSessionPage({
  required final String passageId,
  super.key,
}) extends StatefulWidget {
  @override
  State<ReadingSessionPage> createState() => _ReadingSessionPageState();
}

final class _ReadingSessionPageState()
    extends State<ReadingSessionPage>
    with WidgetsBindingObserver {
  final Map<String, TextEditingController> _controllers = {};
  int _compactTabIndex = 0;
  String? _highlightedLocation;
  int _highlightPulseNonce = 0;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<ReadingSessionCubit>();
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        unawaited(cubit.pauseSession());
      case AppLifecycleState.resumed:
        cubit.resumeSession();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _handleBack() async {
    if (_isExiting) {
      return;
    }
    _isExiting = true;
    await context.read<ReadingSessionCubit>().pauseSession();
    if (!mounted) {
      return;
    }
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(AppRoutes.reading);
    }
  }

  TextEditingController _controllerFor(String questionId, String initial) =>
      _controllers.putIfAbsent(
        questionId,
        () => TextEditingController(text: initial),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_handleBack());
        }
      },
      child: BlocListener<ReadingSessionCubit, ReadingSessionState>(
        listenWhen: (previous, current) {
          final prevTick = previous is ReadingSessionActive
              ? previous.bannerTick
              : 0;
          final currTick = current is ReadingSessionActive
              ? current.bannerTick
              : 0;
          return currTick > prevTick;
        },
        listener: (context, state) {
          if (state case ReadingSessionActive(:final bannerFailure?)) {
            ErrorBannerHost.maybeOf(context)?.presentForeground(bannerFailure);
            context.read<ReadingSessionCubit>().clearBannerFailure();
          }
        },
        child: BlocBuilder<ReadingSessionCubit, ReadingSessionState>(
          builder: (context, state) => Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                    color: AppColors.canvas,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                      child: Row(
                        children: [
                          DarkUtilityIconButton(
                            icon: AppIcons.arrowLeft,
                            size: 42,
                            tooltip: l10n.readingBackTooltip,
                            semanticsLabel: l10n.readingBackTooltip,
                            onPressed: () => unawaited(_handleBack()),
                          ),
                          const Spacer(),
                          if (state case final ReadingSessionActive active) ...[
                            SizedBox(
                              height: 34,
                              child: DecoratedBox(
                                decoration: const ShapeDecoration(
                                  color: AppColors.surfacePrimary,
                                  shape: StadiumBorder(
                                    side: BorderSide(
                                      color: AppColors.borderStreak,
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Center(
                                    widthFactor: 1,
                                    child: Text(
                                      l10n.readingAnsweredCount(
                                        active.answeredCount,
                                        active.totalQuestionCount,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          AppTypography.tabular(
                                            AppTypography.meta,
                                          ).copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.inkPrimary,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ResourceStatusPill(
                              icon: AppIcons.clock,
                              text: formatCountdown(active.remaining),
                              accentColor:
                                  active.remaining <= const Duration(minutes: 2)
                                  ? SemanticCluster.coral.accent
                                  : null,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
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
                        ReadingSessionLoading() => const EditorialLoadingState(
                          key: ValueKey<String>('loading'),
                          cluster: SemanticCluster.sky,
                          shape: SemanticGlyphShape.roundedHexagon,
                        ),
                        ReadingSessionError(:final failure) => Center(
                          key: const ValueKey<String>('error'),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.surfacePrimary,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.card,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SemanticGlyph(
                                      cluster: SemanticCluster.coral,
                                      shape: SemanticGlyphShape.concaveSail,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      l10n.readingErrorTitle,
                                      style: AppTypography.h2,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      failure.uiMessageRu,
                                      style: AppTypography.subtitle,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 20),
                                    PrimaryPillButton(
                                      label: l10n.actionRetry,
                                      margin: EdgeInsets.zero,
                                      onPressed: () => unawaited(
                                        context
                                            .read<ReadingSessionCubit>()
                                            .load(widget.passageId),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        final ReadingSessionActive active => KeyedSubtree(
                          key: const ValueKey<String>('active'),
                          child: _buildAdaptiveBody(
                            context,
                            passage: active.session.passage,
                            questionsChild: _ActiveQuestionsPane(
                              state: active,
                              controllerFor: _controllerFor,
                              onSubmit: () => unawaited(
                                context.read<ReadingSessionCubit>().submit(),
                              ),
                            ),
                          ),
                        ),
                        final ReadingSessionCompleted completed => KeyedSubtree(
                          key: const ValueKey<String>('completed'),
                          child: _buildAdaptiveBody(
                            context,
                            passage: completed.session.passage,
                            questionsChild: _CompletedReviewPane(
                              state: completed,
                              onJumpToLocation: (location) => setState(() {
                                _highlightedLocation = location;
                                _highlightPulseNonce++;
                                _compactTabIndex = 0;
                              }),
                              onDone: () {
                                if (context.canPop()) {
                                  context.pop(true);
                                } else {
                                  context.go(AppRoutes.reading);
                                }
                              },
                            ),
                          ),
                        ),
                      },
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

  Widget _buildAdaptiveBody(
    BuildContext context, {
    required ReadingPassage passage,
    required Widget questionsChild,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final passagePane = _PassagePane(
        passage: passage,
        highlightedLocation: _highlightedLocation,
        highlightPulseNonce: _highlightPulseNonce,
      );
      if (constraints.maxWidth >= 840) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: passagePane),
            const SizedBox(width: 16),
            Expanded(flex: 5, child: questionsChild),
          ],
        );
      }

      final l10n = context.l10n;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UnderlineTabBar(
            tabs: [l10n.readingTabPassage, l10n.readingTabQuestions],
            selectedIndex: _compactTabIndex,
            onChanged: (index) => setState(() {
              _compactTabIndex = index;
            }),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.chipTransition,
              child: _compactTabIndex == 0
                  ? KeyedSubtree(
                      key: const ValueKey<int>(0),
                      child: passagePane,
                    )
                  : KeyedSubtree(
                      key: const ValueKey<int>(1),
                      child: questionsChild,
                    ),
            ),
          ),
        ],
      );
    },
  );
}

final class const _PassagePane({
  required final ReadingPassage passage,
  required final int highlightPulseNonce,
  final String? highlightedLocation,
}) extends StatefulWidget {
  @override
  State<_PassagePane> createState() => _PassagePaneState();
}

final class _PassagePaneState() extends State<_PassagePane> {
  static final RegExp _anyParagraphRefPattern = RegExp(
    r'(?:^|[^\p{L}\p{N}])'
    r'(?:paragraph|para\.?|абзац[аеу]?|абз\.?|¶)\s*'
    r'[\p{L}\p{N}]+',
    unicode: true,
    caseSensitive: false,
  );

  final Map<String, GlobalKey> _paragraphKeys = {};

  @override
  void initState() {
    super.initState();
    _scheduleScrollToHighlighted();
  }

  @override
  void didUpdateWidget(covariant _PassagePane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlightedLocation != oldWidget.highlightedLocation ||
        widget.highlightPulseNonce != oldWidget.highlightPulseNonce) {
      _scheduleScrollToHighlighted();
    }
  }

  GlobalKey _keyFor(String paragraphId) =>
      _paragraphKeys.putIfAbsent(paragraphId, GlobalKey.new);

  bool _isParagraphHighlighted(ReadingParagraph paragraph) {
    final marker = widget.highlightedLocation?.trim();
    if (marker == null || marker.isEmpty) {
      return false;
    }
    final normalizedMarker = marker.toLowerCase();
    final normalizedId = paragraph.id.trim().toLowerCase();
    if (normalizedId.isNotEmpty) {
      if (normalizedMarker == normalizedId) {
        return true;
      }
      final escapedId = RegExp.escape(normalizedId);
      final refPattern = RegExp(
        r'(?:^|[^\p{L}\p{N}])'
        r'(?:paragraph|para\.?|абзац[аеу]?|абз\.?|¶)\s*'
        '$escapedId'
        r'(?=$|[^\p{L}\p{N}])',
        unicode: true,
        caseSensitive: false,
      );
      if (refPattern.hasMatch(marker)) {
        return true;
      }
    }
    if (normalizedMarker.length <= 2 ||
        _anyParagraphRefPattern.hasMatch(marker)) {
      return false;
    }
    return paragraph.text.toLowerCase().contains(normalizedMarker);
  }

  void _scheduleScrollToHighlighted() {
    final marker = widget.highlightedLocation?.trim();
    if (marker == null || marker.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      for (final paragraph in widget.passage.paragraphs) {
        if (!_isParagraphHighlighted(paragraph)) {
          continue;
        }
        final targetContext = _paragraphKeys[paragraph.id]?.currentContext;
        if (targetContext != null && targetContext.mounted) {
          Scrollable.ensureVisible(
            targetContext,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: 0.15,
          );
        }
        break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final passage = widget.passage;
    return Stack(
      children: [
        ListView(
          key: const PageStorageKey<String>('reading_passage_scroll'),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 112),
          children: [
            Text(passage.title, style: AppTypography.h1),
            if (passage.subtitle.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(passage.subtitle, style: AppTypography.subtitle),
            ],
            const SizedBox(height: 24),
            for (var i = 0; i < passage.paragraphs.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              _buildParagraph(passage.paragraphs[i]),
            ],
          ],
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: EditorialScrim(direction: ScrimDirection.top, height: 24),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: EditorialScrim(direction: ScrimDirection.bottom),
        ),
      ],
    );
  }

  Widget _buildParagraph(ReadingParagraph paragraph) {
    final highlighted = _isParagraphHighlighted(paragraph);
    final content = Text(
      paragraph.text,
      style: AppTypography.body.copyWith(height: 1.55),
    );

    return KeyedSubtree(
      key: _keyFor(paragraph.id),
      child: highlighted
          ? TweenAnimationBuilder<double>(
              key: ValueKey<String>(
                'pulse-${paragraph.id}-${widget.highlightedLocation}-${widget.highlightPulseNonce}',
              ),
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) {
                final pulse = 1 - (2 * t - 1).abs();
                return DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.actionRow),
                    border: Border.all(
                      color: SemanticCluster.sky.accent.withValues(
                        alpha: 0.18 + pulse * 0.55,
                      ),
                    ),
                  ),
                  child: child,
                );
              },
              child: AmbientColorWashCard(
                cluster: SemanticCluster.sky,
                borderRadius: AppRadii.actionRow,
                padding: const EdgeInsets.all(16),
                child: content,
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: content,
            ),
    );
  }
}

final class const _ActiveQuestionsPane({
  required final ReadingSessionActive state,
  required final TextEditingController Function(
    String questionId,
    String initial,
  )
  controllerFor,
  required final VoidCallback onSubmit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final groups = state.session.passage.groups;
    return Stack(
      children: [
        ListView(
          key: const PageStorageKey<String>('reading_questions_scroll'),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 128),
          children: [
            for (var i = 0; i < groups.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              _ReadingGroupCard(
                group: groups[i],
                answersByQuestionId: state.answersByQuestionId,
                enabled: !state.isSubmitting,
                controllerFor: controllerFor,
              ),
            ],
          ],
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: EditorialScrim(direction: ScrimDirection.top, height: 24),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EditorialScrim(
                direction: ScrimDirection.bottom,
                height: 56,
              ),
              ColoredBox(
                color: AppColors.canvas,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: PrimaryPillButton(
                      label: l10n.readingSubmitButton,
                      isLoading: state.isSubmitting,
                      onPressed: state.isSubmitting ? null : onSubmit,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final class const _ReadingGroupCard({
  required final ReadingQuestionGroup group,
  required final Map<String, List<String>> answersByQuestionId,
  required final bool enabled,
  required final TextEditingController Function(
    String questionId,
    String initial,
  )
  controllerFor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final instruction = group.instruction.trim();
    final hasInstruction = instruction.isNotEmpty;
    final hasHeader =
        hasInstruction ||
        group.contextTitle != null ||
        group.contextText != null;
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
            if (hasInstruction)
              Text(instruction, style: AppTypography.subtitle),
            if (group.contextTitle case final title?) ...[
              if (hasInstruction) const SizedBox(height: 12),
              Text(title, style: AppTypography.h2),
            ],
            if (group.contextText case final ctx?) ...[
              if (hasInstruction || group.contextTitle != null)
                const SizedBox(height: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(AppRadii.actionRow),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    ctx,
                    style: AppTypography.meta.copyWith(
                      color: AppColors.inkBodySoft,
                    ),
                  ),
                ),
              ),
            ],
            if (hasHeader) const SizedBox(height: 16),
            for (var i = 0; i < group.questions.length; i++) ...[
              if (i > 0) const SizedBox(height: 20),
              _ReadingQuestionInput(
                group: group,
                question: group.questions[i],
                selectedAnswers:
                    answersByQuestionId[group.questions[i].id] ?? const [],
                enabled: enabled,
                controllerFor: controllerFor,
                answerHint: l10n.readingAnswerHint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final class const _ReadingQuestionInput({
  required final ReadingQuestionGroup group,
  required final ReadingQuestion question,
  required final List<String> selectedAnswers,
  required final bool enabled,
  required final TextEditingController Function(
    String questionId,
    String initial,
  )
  controllerFor,
  required final String answerHint,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final effectiveOptions = question.options ?? group.options;
    final useOptions =
        effectiveOptions.isNotEmpty &&
        (question.options != null ||
            group.hasWordBank ||
            group.questionType.contains('matching') ||
            group.questionType.contains('true_false') ||
            group.questionType.contains('yes_no') ||
            group.questionType.contains('multiple_choice'));
    final isMultiple = group.selectionMode == 'multiple';
    final cubit = context.read<ReadingSessionCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${question.questionNumber}. ${question.text}',
          style: AppTypography.rowTitle,
        ),
        const SizedBox(height: 10),
        if (!useOptions)
          EditorialTextField(
            controller: controllerFor(
              question.id,
              selectedAnswers.isNotEmpty ? selectedAnswers.first : '',
            ),
            hintText: answerHint,
            enabled: enabled,
            cluster: SemanticCluster.sky,
            onChanged: (value) => cubit.setTextAnswer(question.id, value),
          )
        else if (effectiveOptions.any((option) => option.length > 24))
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < effectiveOptions.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _ReadingOptionTile(
                  label: effectiveOptions[i],
                  selected: selectedAnswers.contains(effectiveOptions[i]),
                  onTap: enabled
                      ? () => isMultiple
                            ? cubit.toggleMultiOption(
                                question.id,
                                effectiveOptions[i],
                              )
                            : cubit.selectSingleOption(
                                question.id,
                                effectiveOptions[i],
                              )
                      : null,
                ),
              ],
            ],
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in effectiveOptions)
                EditorialFilterChip(
                  label: option,
                  selected: selectedAnswers.contains(option),
                  cluster: SemanticCluster.sky,
                  onTap: enabled
                      ? () => isMultiple
                            ? cubit.toggleMultiOption(question.id, option)
                            : cubit.selectSingleOption(question.id, option)
                      : null,
                ),
            ],
          ),
      ],
    );
  }
}

final class const _ReadingOptionTile({
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const cluster = SemanticCluster.sky;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.actionRow),
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.chipTransition,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? cluster.chipFill : AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(AppRadii.actionRow),
              border: Border.all(
                color: selected ? cluster.accent : AppColors.borderChip,
              ),
            ),
            child: Text(
              label,
              softWrap: true,
              style: AppTypography.body.copyWith(
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? cluster.accent : AppColors.inkBodySoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _CompletedReviewPane({
  required final ReadingSessionCompleted state,
  required final ValueChanged<String> onJumpToLocation,
  required final VoidCallback onDone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = state.session;
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: FloatingCelebrationGlyphs(
              cluster: SemanticCluster.mint,
              shape: SemanticGlyphShape.roundedHexagon,
              fullScreen: true,
            ),
          ),
        ),
        EditorialSlideEntrance(
          beginOffset: const Offset(0.12, 0),
          child: ListView(
            key: const PageStorageKey<String>('reading_review_scroll'),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 128),
            children: [
              AmbientColorWashCard(
                cluster: SemanticCluster.mint,
                child: Column(
                  children: [
                    DailyProgressRing(
                      progress: session.accuracyRatio,
                      centerIcon: AppIcons.check,
                      onCenterTap: null,
                      centerSemanticsLabel: l10n.readingDoneButton,
                      cluster: SemanticCluster.mint,
                      diameter: 140,
                      strokeWidth: 18,
                      centerActive: true,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.readingSubmittedTitle,
                      style: AppTypography.h1,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.readingScoreSummary(
                        session.correctCount,
                        session.totalQuestions,
                      ),
                      style: AppTypography.tabular(AppTypography.h2),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.readingRewardsSummary(
                        session.xpEarned,
                        session.gemsAwarded,
                      ),
                      style: AppTypography.tabular(
                        AppTypography.subtitle.copyWith(
                          color: SemanticCluster.mint.accent,
                        ),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final group in session.passage.groups)
                for (final question in group.questions) ...[
                  _EvaluationCard(
                    question: question,
                    evaluation: state.evaluationsByQuestionId[question.id],
                    onJumpToLocation: onJumpToLocation,
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: EditorialScrim(direction: ScrimDirection.top, height: 24),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EditorialScrim(
                direction: ScrimDirection.bottom,
                height: 56,
              ),
              ColoredBox(
                color: AppColors.canvas,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: PrimaryPillButton(
                      label: l10n.readingDoneButton,
                      onPressed: onDone,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final class const _EvaluationCard({
  required final ReadingQuestion question,
  required final ReadingAnswerEvaluation? evaluation,
  required final ValueChanged<String> onJumpToLocation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final evaluationSnapshot = evaluation;
    final isCorrect = evaluationSnapshot?.isCorrect ?? false;
    final correctText = evaluationSnapshot?.correctAnswer ?? '';
    final explanation = evaluationSnapshot?.explanation;
    final location = evaluationSnapshot?.locationInText;
    final cluster = isCorrect ? SemanticCluster.mint : SemanticCluster.coral;

    return AmbientColorWashCard(
      cluster: cluster,
      borderRadius: AppRadii.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isCorrect ? AppIcons.checkCircle : AppIcons.warningCircle,
                size: 20,
                color: cluster.accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${question.questionNumber}. ${question.text}',
                  style: AppTypography.rowTitle,
                ),
              ),
            ],
          ),
          if (correctText.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.readingCorrectAnswerLabel(correctText),
              style: AppTypography.meta.copyWith(
                color: AppColors.inkBodySoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (explanation != null) ...[
            const SizedBox(height: 6),
            Text(
              '${l10n.readingExplanationLabel}: $explanation',
              style: AppTypography.meta,
            ),
          ],
          if (location != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: SecondaryGhostPillButton(
                label: l10n.readingLocationLabel(location),
                onPressed: () => onJumpToLocation(location),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
