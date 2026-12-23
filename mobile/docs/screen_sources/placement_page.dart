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
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';
import 'package:yazykoved_mobile/features/placement/presentation/placement_cubit.dart';
import 'package:yazykoved_mobile/features/placement/presentation/placement_state.dart';

final class const PlacementPage({
  final SpeechSynthesizer? speechSynthesizer,
  final SpeechRecognizer? speechRecognizer,
  final VoidCallback? onClearOpenPlacement,
  final ErrorBannerController? errorBannerController,
  super.key,
}) extends StatefulWidget {
  @override
  State<PlacementPage> createState() => _PlacementPageState();
}

final class _PlacementPageState() extends State<PlacementPage> {
  final TextEditingController _textController = TextEditingController();
  final List<int> _selectedWordIndices = [];
  final Map<String, String> _matchedPairs = {};

  String? _activeExerciseId;
  String? _selectedLeftKey;
  bool _hasPlayedAudio = false;
  bool _isListeningMic = false;
  bool _micUnavailable = false;
  bool _micRetryHint = false;

  @override
  void dispose() {
    _textController.dispose();
    _stopSpeechServices();
    super.dispose();
  }

  void _stopSpeechServices() {
    final synthesizer = widget.speechSynthesizer;
    if (synthesizer != null) {
      unawaited(synthesizer.stop());
    }
    final recognizer = widget.speechRecognizer;
    if (recognizer != null) {
      unawaited(recognizer.stop());
    }
  }

  void _syncForExercise(ExerciseDomainModel? exercise) {
    final nextId = exercise?.id;
    if (_activeExerciseId == nextId) {
      return;
    }
    _activeExerciseId = nextId;
    _stopSpeechServices();
    _textController.clear();
    _selectedWordIndices.clear();
    _matchedPairs.clear();
    _selectedLeftKey = null;
    _hasPlayedAudio = false;
    _isListeningMic = false;
    _micUnavailable = false;
    _micRetryHint = false;

    if (exercise != null && exercise.type == ExerciseType.listening) {
      final speakable = resolveSpeakableText(exercise);
      final synthesizer = widget.speechSynthesizer;
      if (speakable != null && synthesizer != null) {
        _hasPlayedAudio = true;
        unawaited(synthesizer.speak(speakable));
      }
    }
  }

  Future<void> _handleExitRequested(
    BuildContext context,
    PlacementState state,
  ) async {
    final needsConfirmation =
        state is PlacementQuestionActive || state is PlacementLoading;
    if (needsConfirmation) {
      final l10n = context.l10n;
      final shouldLeave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surfacePrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.borderHairline),
          ),
          title: Text(
            l10n.placementExitDialogTitle,
            style: AppTypography.sectionTitle,
          ),
          content: Text(
            l10n.placementExitDialogBody,
            style: AppTypography.body,
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.placementExitStay),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.placementExitLeave),
            ),
          ],
        ),
      );
      if (shouldLeave != true || !context.mounted) {
        return;
      }
    }
    _exitToLearn(context);
  }

  void _exitToLearn(BuildContext context) {
    _stopSpeechServices();
    widget.onClearOpenPlacement?.call();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.learn);
    }
  }

  Future<void> _playAudio(String speakable) async {
    final synthesizer = widget.speechSynthesizer;
    if (synthesizer == null) {
      return;
    }
    setState(() {
      _hasPlayedAudio = true;
    });
    await synthesizer.speak(speakable);
  }

  Future<void> _toggleMic(BuildContext context) async {
    final recognizer = widget.speechRecognizer;
    if (recognizer == null) {
      setState(() {
        _micUnavailable = true;
        _micRetryHint = false;
      });
      return;
    }
    if (_isListeningMic) {
      setState(() {
        _isListeningMic = false;
      });
      await recognizer.stop();
      return;
    }

    final available = await recognizer.isAvailable();
    if (!mounted) {
      return;
    }
    if (!available) {
      setState(() {
        _micUnavailable = true;
        _micRetryHint = false;
      });
      return;
    }

    setState(() {
      _isListeningMic = true;
      _micUnavailable = false;
      _micRetryHint = false;
    });

    final capture = await recognizer.listen();
    if (!mounted) {
      return;
    }

    final transcript = capture.transcript.trim();
    if (capture.isSilentOrNoise || transcript.isEmpty) {
      setState(() {
        _isListeningMic = false;
        _micRetryHint = true;
      });
      return;
    }

    _textController.value = TextEditingValue(
      text: transcript,
      selection: TextSelection.collapsed(offset: transcript.length),
    );
    setState(() {
      _isListeningMic = false;
      _micRetryHint = false;
    });
    if (context.mounted) {
      context.read<PlacementCubit>().updateAnswer(transcript);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<PlacementCubit, PlacementState>(
      listenWhen: (previous, current) =>
          previous.bannerFailure != current.bannerFailure &&
          current.bannerFailure != null,
      listener: (context, state) {
        final failure = state.bannerFailure;
        if (failure == null) {
          return;
        }
        final bannerController =
            widget.errorBannerController ?? ErrorBannerHost.maybeOf(context);
        bannerController?.presentForeground(failure);
        context.read<PlacementCubit>().clearBannerFailure();
      },
      builder: (context, state) {
        if (state case final PlacementQuestionActive active) {
          _syncForExercise(active.exercise);
        } else {
          _syncForExercise(null);
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) {
              return;
            }
            unawaited(_handleExitRequested(context, state));
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: Text(
                l10n.placementTitle,
                style: AppTypography.sectionTitle,
              ),
              actions: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: IconButton(
                    tooltip: l10n.placementCloseTooltip,
                    onPressed: () =>
                        unawaited(_handleExitRequested(context, state)),
                    icon: const Icon(
                      AppIcons.x,
                      size: 22,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
            body: switch (state) {
              PlacementIntro() => _IntroView(
                onStart: () =>
                    unawaited(context.read<PlacementCubit>().startTest()),
                onSkip: () => _exitToLearn(context),
              ),
              PlacementLoading() => const Center(
                child: CircularProgressIndicator(color: AppColors.inkPrimary),
              ),
              PlacementError(:final failure) => _ErrorView(
                message: failure.uiMessageRu,
                onRetry: () =>
                    unawaited(context.read<PlacementCubit>().startTest()),
                onSkip: () => _exitToLearn(context),
              ),
              PlacementCompleted(:final session) => _CompletedView(
                session: session,
                onFinish: () => _exitToLearn(context),
              ),
              final PlacementQuestionActive active => _buildActiveQuestionView(
                context,
                active,
              ),
            },
          ),
        );
      },
    );
  }

  Widget _buildActiveQuestionView(
    BuildContext context,
    PlacementQuestionActive state,
  ) {
    final l10n = context.l10n;
    final session = state.session;
    final exercise = state.exercise;
    final currentQuestion = (session.questionsCompleted + 1).clamp(
      1,
      session.totalQuestions,
    );
    final inlineError = switch (state.validationError) {
      PlacementAnswerValidationError.empty =>
        l10n.placementValidationAnswerEmpty,
      PlacementAnswerValidationError.tooLong =>
        l10n.placementValidationAnswerTooLong,
      null => state.serverValidationMessage,
    };

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _ProgressHeader(
              current: currentQuestion,
              total: session.totalQuestions,
              label: l10n.placementProgressLabel(
                currentQuestion,
                session.totalQuestions,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _exerciseTypeLabel(context, exercise.type),
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.accentCrimson,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (exercise.topic.trim().isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    exercise.topic,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: AppTypography.caption,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            exercise.question,
                            style: AppTypography.headline,
                          ),
                          if (exercise.sentence case final String sentence
                              when sentence.trim().isNotEmpty &&
                                  sentence.trim() !=
                                      exercise.question.trim()) ...[
                            const SizedBox(height: 8),
                            Text(
                              sentence,
                              style: AppTypography.bodyStrong.copyWith(
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _buildExerciseInput(context, state, exercise),
                        ],
                      ),
                    ),
                  ),
                  if (inlineError != null) ...[
                    const SizedBox(height: 12),
                    InlineFieldError(message: inlineError),
                  ],
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              border: Border(top: BorderSide(color: AppColors.borderHairline)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: FilledButton(
                onPressed: state.isSubmitting
                    ? null
                    : () => unawaited(
                        context.read<PlacementCubit>().submitAnswer(),
                      ),
                child: state.isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surfacePrimary,
                        ),
                      )
                    : Text(l10n.placementSubmitAnswer),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseInput(
    BuildContext context,
    PlacementQuestionActive state,
    ExerciseDomainModel exercise,
  ) {
    final options = exercise.options ?? const <String>[];
    final wordPool = exercise.shuffledWords ?? options;
    final pairs = exercise.pairs ?? const <String, String>{};

    return switch (exercise.type) {
      ExerciseType.multipleChoice =>
        options.isNotEmpty
            ? _OptionListInput(
                options: options,
                selectedAnswer: state.currentAnswer,
                enabled: !state.isSubmitting,
                onSelect: (option) =>
                    context.read<PlacementCubit>().updateAnswer(option),
              )
            : _TextAnswerField(
                controller: _textController,
                enabled: !state.isSubmitting,
                hintText: context.l10n.placementAnswerInputHint,
                onChanged: (value) =>
                    context.read<PlacementCubit>().updateAnswer(value),
              ),
      ExerciseType.wordOrder =>
        wordPool.isNotEmpty
            ? _WordOrderInput(
                words: wordPool,
                selectedIndices: _selectedWordIndices,
                enabled: !state.isSubmitting,
                onToggleIndex: (index) =>
                    _handleWordChipTap(context, wordPool, index),
              )
            : _TextAnswerField(
                controller: _textController,
                enabled: !state.isSubmitting,
                hintText: context.l10n.placementAnswerInputHint,
                onChanged: (value) =>
                    context.read<PlacementCubit>().updateAnswer(value),
              ),
      ExerciseType.matchingPairs =>
        pairs.isNotEmpty
            ? _MatchingPairsInput(
                pairs: pairs,
                matchedPairs: _matchedPairs,
                selectedLeftKey: _selectedLeftKey,
                enabled: !state.isSubmitting,
                onSelectLeft: (leftKey) => setState(() {
                  if (_matchedPairs.containsKey(leftKey)) {
                    _matchedPairs.remove(leftKey);
                    _selectedLeftKey = null;
                    context.read<PlacementCubit>().updateAnswer(
                      _matchedPairs.length == pairs.length
                          ? encodeMatchingPairs(_matchedPairs, pairs.keys)
                          : '',
                    );
                  } else {
                    _selectedLeftKey = _selectedLeftKey == leftKey
                        ? null
                        : leftKey;
                  }
                }),
                onSelectRight: (rightValue) {
                  final leftKey = _selectedLeftKey;
                  if (leftKey == null) {
                    return;
                  }
                  setState(() {
                    _matchedPairs.removeWhere((_, val) => val == rightValue);
                    _matchedPairs[leftKey] = rightValue;
                    _selectedLeftKey = null;
                  });
                  context.read<PlacementCubit>().updateAnswer(
                    _matchedPairs.length == pairs.length
                        ? encodeMatchingPairs(_matchedPairs, pairs.keys)
                        : '',
                  );
                },
              )
            : options.isNotEmpty
            ? _OptionListInput(
                options: options,
                selectedAnswer: state.currentAnswer,
                enabled: !state.isSubmitting,
                onSelect: (option) =>
                    context.read<PlacementCubit>().updateAnswer(option),
              )
            : _TextAnswerField(
                controller: _textController,
                enabled: !state.isSubmitting,
                hintText: context.l10n.placementAnswerInputHint,
                onChanged: (value) =>
                    context.read<PlacementCubit>().updateAnswer(value),
              ),
      ExerciseType.fillBlank => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TextAnswerField(
            controller: _textController,
            enabled: !state.isSubmitting,
            hintText: context.l10n.placementAnswerInputHint,
            onChanged: (value) =>
                context.read<PlacementCubit>().updateAnswer(value),
          ),
          if (options.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in options)
                  FilterChip(
                    showCheckmark: false,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    selected: state.currentAnswer.trim() == option,
                    label: Text(
                      option,
                      style: AppTypography.bodyStrong.copyWith(
                        color: state.currentAnswer.trim() == option
                            ? AppColors.surfacePrimary
                            : AppColors.inkPrimary,
                      ),
                    ),
                    onSelected: state.isSubmitting
                        ? null
                        : (_) {
                            _textController.value = TextEditingValue(
                              text: option,
                              selection: TextSelection.collapsed(
                                offset: option.length,
                              ),
                            );
                            context.read<PlacementCubit>().updateAnswer(option);
                          },
                  ),
              ],
            ),
          ],
        ],
      ),
      ExerciseType.translation => _TextAnswerField(
        controller: _textController,
        enabled: !state.isSubmitting,
        hintText: context.l10n.placementAnswerInputHint,
        onChanged: (value) =>
            context.read<PlacementCubit>().updateAnswer(value),
      ),
      ExerciseType.listening => _buildListeningInput(
        context,
        state,
        exercise,
        options,
      ),
      ExerciseType.speaking => _buildSpeakingInput(context, state),
    };
  }

  Widget _buildListeningInput(
    BuildContext context,
    PlacementQuestionActive state,
    ExerciseDomainModel exercise,
    List<String> options,
  ) {
    final l10n = context.l10n;
    final speakable = resolveSpeakableText(exercise);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (speakable != null) ...[
          OutlinedButton.icon(
            onPressed: state.isSubmitting
                ? null
                : () => unawaited(_playAudio(speakable)),
            icon: const Icon(AppIcons.speakerHigh, size: 20),
            label: Text(
              _hasPlayedAudio
                  ? l10n.placementReplayAudio
                  : l10n.placementPlayAudio,
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (options.isNotEmpty)
          _OptionListInput(
            options: options,
            selectedAnswer: state.currentAnswer,
            enabled: !state.isSubmitting,
            onSelect: (option) =>
                context.read<PlacementCubit>().updateAnswer(option),
          )
        else
          _TextAnswerField(
            controller: _textController,
            enabled: !state.isSubmitting,
            hintText: l10n.placementAnswerInputHint,
            onChanged: (value) =>
                context.read<PlacementCubit>().updateAnswer(value),
          ),
      ],
    );
  }

  Widget _buildSpeakingInput(
    BuildContext context,
    PlacementQuestionActive state,
  ) {
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: state.isSubmitting
              ? null
              : () => unawaited(_toggleMic(context)),
          icon: Icon(
            _isListeningMic
                ? AppIcons.stop
                : _micUnavailable
                ? AppIcons.microphoneSlash
                : AppIcons.microphone,
            size: 20,
            color: _isListeningMic
                ? AppColors.accentCrimson
                : AppColors.inkPrimary,
          ),
          label: Text(
            _isListeningMic ? l10n.placementMicStop : l10n.placementMicListen,
          ),
        ),
        if (_isListeningMic) ...[
          const SizedBox(height: 8),
          Text(
            l10n.placementMicListeningStatus,
            style: AppTypography.caption.copyWith(
              color: AppColors.accentCrimson,
            ),
          ),
        ] else if (_micUnavailable) ...[
          const SizedBox(height: 8),
          Text(
            l10n.placementMicUnavailableStatus,
            style: AppTypography.caption,
          ),
        ] else if (_micRetryHint) ...[
          const SizedBox(height: 8),
          Text(
            l10n.placementMicRetryHint,
            style: AppTypography.caption.copyWith(color: AppColors.warning),
          ),
        ],
        const SizedBox(height: 12),
        _TextAnswerField(
          controller: _textController,
          enabled: !state.isSubmitting,
          hintText: l10n.placementSpeakingFallbackHint,
          onChanged: (value) =>
              context.read<PlacementCubit>().updateAnswer(value),
        ),
      ],
    );
  }

  void _handleWordChipTap(BuildContext context, List<String> words, int index) {
    setState(() {
      if (_selectedWordIndices.contains(index)) {
        _selectedWordIndices.remove(index);
      } else {
        _selectedWordIndices.add(index);
      }
    });
    final phrase = [for (final i in _selectedWordIndices) words[i]].join(' ');
    context.read<PlacementCubit>().updateAnswer(phrase);
  }

  static String _exerciseTypeLabel(BuildContext context, ExerciseType type) {
    final l10n = context.l10n;
    return switch (type) {
      ExerciseType.multipleChoice => l10n.exerciseTypeMultipleChoice,
      ExerciseType.wordOrder => l10n.exerciseTypeWordOrder,
      ExerciseType.matchingPairs => l10n.exerciseTypeMatchingPairs,
      ExerciseType.fillBlank => l10n.exerciseTypeFillBlank,
      ExerciseType.listening => l10n.exerciseTypeListening,
      ExerciseType.translation => l10n.exerciseTypeTranslation,
      ExerciseType.speaking => l10n.exerciseTypeSpeaking,
    };
  }
}

final class const _IntroView({
  required final VoidCallback onStart,
  required final VoidCallback onSkip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfacePrimary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          AppIcons.graduationCap,
                          size: 28,
                          color: AppColors.accentCrimson,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.placementIntroTitle,
                      style: AppTypography.headline,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.placementSubtitle,
                      style: AppTypography.bodyStrong.copyWith(
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.placementIntroBody, style: AppTypography.body),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onStart,
              child: Text(l10n.placementStartButton),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onSkip,
              child: Text(l10n.placementSkipButton),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _ErrorView({
  required final String message,
  required final VoidCallback onRetry,
  required final VoidCallback onSkip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfacePrimary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      AppIcons.warningCircle,
                      size: 28,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.placementErrorTitle,
                      style: AppTypography.sectionTitle,
                    ),
                    const SizedBox(height: 8),
                    Text(message, style: AppTypography.body),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(AppIcons.arrowCounterClockwise, size: 18),
              label: Text(l10n.actionRetry),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onSkip,
              child: Text(l10n.placementSkipButton),
            ),
          ],
        ),
      ),
    );
  }
}

final class const _CompletedView({
  required final PlacementSession session,
  required final VoidCallback onFinish,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfacePrimary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.successTint,
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          AppIcons.checkCircle,
                          size: 28,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.placementCompletedTitle,
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _cefrTitle(context, session.estimatedCefrLevel),
                      style: AppTypography.display,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _cefrDescription(context, session.estimatedCefrLevel),
                      style: AppTypography.body,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),
                    Text(
                      l10n.placementCompletedCountSummary(
                        session.questionsCompleted,
                        session.totalQuestions,
                      ),
                      style: AppTypography.tabular(AppTypography.bodyStrong),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.placementCompletedSubtitle,
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onFinish,
              child: Text(l10n.placementGoToLearn),
            ),
          ],
        ),
      ),
    );
  }

  static String _cefrTitle(BuildContext context, CefrLevel level) {
    final l10n = context.l10n;
    return switch (level) {
      CefrLevel.a1 => l10n.placementCefrA1Title,
      CefrLevel.a2 => l10n.placementCefrA2Title,
      CefrLevel.b1 => l10n.placementCefrB1Title,
      CefrLevel.b2 => l10n.placementCefrB2Title,
      CefrLevel.c1 => l10n.placementCefrC1Title,
      CefrLevel.c2 => l10n.placementCefrC2Title,
    };
  }

  static String _cefrDescription(BuildContext context, CefrLevel level) {
    final l10n = context.l10n;
    return switch (level) {
      CefrLevel.a1 => l10n.placementCefrA1Description,
      CefrLevel.a2 => l10n.placementCefrA2Description,
      CefrLevel.b1 => l10n.placementCefrB1Description,
      CefrLevel.b2 => l10n.placementCefrB2Description,
      CefrLevel.c1 => l10n.placementCefrC1Description,
      CefrLevel.c2 => l10n.placementCefrC2Description,
    };
  }
}

final class const _ProgressHeader({
  required final int current,
  required final int total,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ratio = total > 0 ? (current / total).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppTypography.tabular(AppTypography.caption)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: AppColors.surfaceSecondary,
            color: AppColors.accentCrimson,
          ),
        ),
      ],
    );
  }
}

final class const _TextAnswerField({
  required final TextEditingController controller,
  required final bool enabled,
  required final String hintText,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    maxLength: 500,
    maxLines: 3,
    minLines: 1,
    textInputAction: TextInputAction.done,
    onChanged: onChanged,
    decoration: InputDecoration(
      hintText: hintText,
      counterStyle: AppTypography.tabular(AppTypography.micro),
    ),
  );
}

final class const _OptionListInput({
  required final List<String> options,
  required final String selectedAnswer,
  required final bool enabled,
  required final ValueChanged<String> onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < options.length; index++) ...[
        if (index > 0) const SizedBox(height: 8),
        _OptionRow(
          label: options[index],
          selected: selectedAnswer == options[index],
          enabled: enabled,
          onTap: () => onSelect(options[index]),
        ),
      ],
    ],
  );
}

final class const _OptionRow({
  required final String label,
  required final bool selected,
  required final bool enabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.surfaceSecondary : AppColors.surfacePrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.inkPrimary : AppColors.borderHairline,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: selected
                        ? AppTypography.bodyStrong
                        : AppTypography.body,
                  ),
                ),
                if (selected)
                  const Icon(
                    AppIcons.check,
                    size: 18,
                    color: AppColors.inkPrimary,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

final class const _WordOrderInput({
  required final List<String> words,
  required final List<int> selectedIndices,
  required final bool enabled,
  required final ValueChanged<int> onToggleIndex,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selectedSet = selectedIndices.toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: selectedIndices.isEmpty
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.placementWordOrderSelectedHint,
                        style: AppTypography.caption,
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final idx in selectedIndices)
                          FilterChip(
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            selected: true,
                            label: Text(
                              words[idx],
                              style: AppTypography.bodyStrong.copyWith(
                                color: AppColors.surfacePrimary,
                              ),
                            ),
                            onSelected: enabled
                                ? (_) => onToggleIndex(idx)
                                : null,
                          ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var idx = 0; idx < words.length; idx++)
              if (!selectedSet.contains(idx))
                FilterChip(
                  showCheckmark: false,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  label: Text(words[idx], style: AppTypography.bodyStrong),
                  onSelected: enabled ? (_) => onToggleIndex(idx) : null,
                ),
          ],
        ),
      ],
    );
  }
}

final class const _MatchingPairsInput({
  required final Map<String, String> pairs,
  required final Map<String, String> matchedPairs,
  required final String? selectedLeftKey,
  required final bool enabled,
  required final ValueChanged<String> onSelectLeft,
  required final ValueChanged<String> onSelectRight,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final leftKeys = pairs.keys.toList(growable: false);
    final rightValues = pairs.values.toList(growable: false);
    final matchedValues = matchedPairs.values.toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.placementMatchingPairsHint,
          style: AppTypography.caption,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < leftKeys.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _PairButton(
                      label: leftKeys[i],
                      isSelected: selectedLeftKey == leftKeys[i],
                      isMatched: matchedPairs.containsKey(leftKeys[i]),
                      enabled: enabled,
                      onTap: () => onSelectLeft(leftKeys[i]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < rightValues.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _PairButton(
                      label: rightValues[i],
                      isSelected: false,
                      isMatched: matchedValues.contains(rightValues[i]),
                      enabled: enabled,
                      onTap: () => onSelectRight(rightValues[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

final class const _PairButton({
  required final String label,
  required final bool isSelected,
  required final bool isMatched,
  required final bool enabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final background = isMatched
        ? AppColors.successTint
        : isSelected
        ? AppColors.surfaceSecondary
        : AppColors.surfacePrimary;
    final borderColor = isMatched
        ? AppColors.success
        : isSelected
        ? AppColors.inkPrimary
        : AppColors.borderHairline;

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: isSelected ? 1.5 : 1),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.bodyStrong,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
