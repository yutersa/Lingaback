import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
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

final class _ReadingSessionPageState() extends State<ReadingSessionPage> {
  final Map<String, TextEditingController> _controllers = {};
  int _compactTabIndex = 0;
  String? _highlightedLocation;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String questionId, String initial) =>
      _controllers.putIfAbsent(
        questionId,
        () => TextEditingController(text: initial),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocListener<ReadingSessionCubit, ReadingSessionState>(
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
        builder: (context, state) {
          final title = switch (state) {
            ReadingSessionActive(:final session) => session.passage.title,
            ReadingSessionCompleted(:final session) => session.passage.title,
            _ => l10n.readingListTitle,
          };
          return Scaffold(
            backgroundColor: AppColors.canvas,
            appBar: AppBar(
              title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              actions: [
                if (state case ReadingSessionActive(:final remaining))
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.clock,
                          size: 16,
                          color: AppColors.inkSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          formatCountdown(remaining),
                          style: AppTypography.tabular(
                            AppTypography.bodyStrong,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            body: SafeArea(
              child: switch (state) {
                ReadingSessionLoading() => const Center(
                  child: CircularProgressIndicator(color: AppColors.inkPrimary),
                ),
                ReadingSessionError(:final failure) => Center(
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
                          l10n.readingErrorTitle,
                          style: AppTypography.sectionTitle,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          failure.uiMessageRu,
                          style: AppTypography.caption,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => unawaited(
                            context.read<ReadingSessionCubit>().load(
                              widget.passageId,
                            ),
                          ),
                          child: Text(l10n.actionRetry),
                        ),
                      ],
                    ),
                  ),
                ),
                final ReadingSessionActive active => _buildAdaptiveBody(
                  context,
                  passage: active.session.passage,
                  questionsChild: _ActiveQuestionsPane(
                    state: active,
                    controllerFor: _controllerFor,
                    onSubmit: () =>
                        unawaited(context.read<ReadingSessionCubit>().submit()),
                  ),
                ),
                final ReadingSessionCompleted completed => _buildAdaptiveBody(
                  context,
                  passage: completed.session.passage,
                  questionsChild: _CompletedReviewPane(
                    state: completed,
                    onJumpToLocation: (location) => setState(() {
                      _highlightedLocation = location;
                      _compactTabIndex = 0;
                    }),
                    onDone: () => context.pop(true),
                  ),
                ),
              },
            ),
          );
        },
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
      );
      if (constraints.maxWidth >= 840) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: passagePane),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.borderHairline,
            ),
            Expanded(flex: 5, child: questionsChild),
          ],
        );
      }

      final l10n = context.l10n;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment<int>(
                  value: 0,
                  icon: const Icon(AppIcons.article, size: 16),
                  label: Text(l10n.readingTabPassage),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: const Icon(AppIcons.bookOpen, size: 16),
                  label: Text(l10n.readingTabQuestions),
                ),
              ],
              selected: {_compactTabIndex},
              onSelectionChanged: (selection) => setState(() {
                _compactTabIndex = selection.first;
              }),
            ),
          ),
          const Divider(height: 1, color: AppColors.borderHairline),
          Expanded(child: _compactTabIndex == 0 ? passagePane : questionsChild),
        ],
      );
    },
  );
}

final class const _PassagePane({
  required final ReadingPassage passage,
  final String? highlightedLocation,
}) extends StatelessWidget {
  bool _isParagraphHighlighted(ReadingParagraph paragraph) {
    final marker = highlightedLocation?.trim().toLowerCase();
    if (marker == null || marker.isEmpty) {
      return false;
    }
    return marker.contains(paragraph.id.toLowerCase()) ||
        paragraph.text.toLowerCase().contains(marker);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
    children: [
      Text(passage.title, style: AppTypography.headline),
      if (passage.subtitle.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(
          passage.subtitle,
          style: AppTypography.caption.copyWith(color: AppColors.inkSecondary),
        ),
      ],
      const SizedBox(height: 16),
      for (final paragraph in passage.paragraphs) ...[
        DecoratedBox(
          decoration: BoxDecoration(
            color: _isParagraphHighlighted(paragraph)
                ? AppColors.gemsTint
                : AppColors.surfacePrimary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isParagraphHighlighted(paragraph)
                  ? AppColors.gems
                  : AppColors.borderHairline,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paragraph.id,
                  style: AppTypography.micro.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(paragraph.text, style: AppTypography.body),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surfacePrimary,
            border: Border(top: BorderSide(color: AppColors.borderHairline)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: FilledButton(
              onPressed: state.isSubmitting ? null : onSubmit,
              child: state.isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.surfacePrimary,
                      ),
                    )
                  : Text(l10n.readingSubmitButton),
            ),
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
            Text(group.instruction, style: AppTypography.bodyStrong),
            if (group.contextTitle case final title?) ...[
              const SizedBox(height: 10),
              Text(title, style: AppTypography.sectionTitle),
            ],
            if (group.contextText case final ctx?) ...[
              const SizedBox(height: 6),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(ctx, style: AppTypography.caption),
                ),
              ),
            ],
            if (group.hasWordBank && group.options.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final option in group.options)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.borderHairline),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(option, style: AppTypography.caption),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            for (var i = 0; i < group.questions.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.borderHairline),
                const SizedBox(height: 12),
              ],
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
          style: AppTypography.bodyStrong,
        ),
        const SizedBox(height: 8),
        if (!useOptions)
          TextField(
            controller: controllerFor(
              question.id,
              selectedAnswers.isNotEmpty ? selectedAnswers.first : '',
            ),
            enabled: enabled,
            decoration: InputDecoration(
              hintText: answerHint,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (value) => cubit.setTextAnswer(question.id, value),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in effectiveOptions)
                if (isMultiple)
                  FilterChip(
                    label: Text(
                      option,
                      style: AppTypography.caption.copyWith(
                        color: selectedAnswers.contains(option)
                            ? AppColors.surfacePrimary
                            : AppColors.inkPrimary,
                      ),
                    ),
                    selected: selectedAnswers.contains(option),
                    showCheckmark: false,
                    selectedColor: AppColors.inkPrimary,
                    backgroundColor: AppColors.surfaceSecondary,
                    onSelected: enabled
                        ? (_) => cubit.toggleMultiOption(question.id, option)
                        : null,
                  )
                else
                  ChoiceChip(
                    label: Text(
                      option,
                      style: AppTypography.caption.copyWith(
                        color: selectedAnswers.contains(option)
                            ? AppColors.surfacePrimary
                            : AppColors.inkPrimary,
                      ),
                    ),
                    selected: selectedAnswers.contains(option),
                    showCheckmark: false,
                    selectedColor: AppColors.inkPrimary,
                    backgroundColor: AppColors.surfaceSecondary,
                    onSelected: enabled
                        ? (_) => cubit.selectSingleOption(question.id, option)
                        : null,
                  ),
            ],
          ),
      ],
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        DecoratedBox(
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
                Text(l10n.readingSubmittedTitle, style: AppTypography.headline),
                const SizedBox(height: 6),
                Text(
                  l10n.readingScoreSummary(
                    session.correctCount,
                    session.totalQuestions,
                  ),
                  style: AppTypography.tabular(AppTypography.sectionTitle),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.readingRewardsSummary(
                    session.xpEarned,
                    session.gemsAwarded,
                  ),
                  style: AppTypography.tabular(
                    AppTypography.caption.copyWith(color: AppColors.gems),
                  ),
                ),
              ],
            ),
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
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 8),
        FilledButton(onPressed: onDone, child: Text(l10n.readingDoneButton)),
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
    final isCorrect = evaluation?.isCorrect ?? false;
    final correctText = evaluation?.correctAnswer ?? '';
    final explanation = evaluation?.explanation;
    final location = evaluation?.locationInText;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isCorrect ? AppColors.successTint : AppColors.dangerTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCorrect ? AppColors.success : AppColors.danger,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isCorrect ? AppIcons.checkCircle : AppIcons.warningCircle,
                  size: 18,
                  color: isCorrect ? AppColors.success : AppColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${question.questionNumber}. ${question.text}',
                    style: AppTypography.bodyStrong,
                  ),
                ),
              ],
            ),
            if (correctText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l10n.readingCorrectAnswerLabel(correctText),
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (explanation != null) ...[
              const SizedBox(height: 6),
              Text(
                '${l10n.readingExplanationLabel}: $explanation',
                style: AppTypography.caption,
              ),
            ],
            if (location != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  label: Text(
                    l10n.readingLocationLabel(location),
                    style: AppTypography.micro,
                  ),
                  onPressed: () => onJumpToLocation(location),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
