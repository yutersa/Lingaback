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

final class _PlacementPageState()
    extends State<PlacementPage>
    with WidgetsBindingObserver {
  final TextEditingController _textController = TextEditingController();
  final List<int> _selectedWordIndices = [];
  final Map<String, String> _matchedPairs = {};

  String? _activeExerciseId;
  String? _selectedLeftKey;
  bool _hasPlayedAudio = false;
  double? _playingRate;
  double? _neuralDownloadProgress;
  String? _ttsErrorMessage;
  bool _isAudioTextRevealed = false;
  int _playGeneration = 0;
  bool _isListeningMic = false;
  bool _micUnavailable = false;
  bool _micRetryHint = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<PlacementCubit>();
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        cubit.pauseQuestionTimer();
      case AppLifecycleState.resumed:
        cubit.resumeQuestionTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
    _playingRate = null;
    _neuralDownloadProgress = null;
    _ttsErrorMessage = null;
    _isAudioTextRevealed = false;
    _playGeneration += 1;
    _isListeningMic = false;
    _micUnavailable = false;
    _micRetryHint = false;

    if (exercise != null && exercise.type == ExerciseType.listening) {
      final speakable = resolveSpeakableText(exercise);
      final synthesizer = widget.speechSynthesizer;
      if (speakable != null && synthesizer != null) {
        _hasPlayedAudio = true;
        final scheduledId = nextId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _activeExerciseId != scheduledId) {
            return;
          }
          unawaited(_playAudio(speakable));
        });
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
      final shouldLeave = await EditorialConfirmDialog.show(
        context: context,
        title: l10n.placementExitDialogTitle,
        body: l10n.placementExitDialogBody,
        confirmLabel: l10n.placementExitLeave,
        cancelLabel: l10n.placementExitStay,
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

  Future<void> _playAudio(
    String speakable, {
    double rate = 1.0,
  }) async {
    final synthesizer = widget.speechSynthesizer;
    if (synthesizer == null) {
      return;
    }
    final generation = ++_playGeneration;
    AppHaptics.lightTap();
    if (_playingRate != null) {
      await synthesizer.stop();
      if (!mounted || generation != _playGeneration) {
        return;
      }
    }
    setState(() {
      _hasPlayedAudio = true;
      _playingRate = rate;
      _ttsErrorMessage = null;
    });
    try {
      if (synthesizer is MultiEngineSpeechSynthesizer) {
        await synthesizer.speakWithEngine(
          speakable,
          engine: TtsEngineKind.neural,
          rate: rate,
          onDownloadProgress: (progress) {
            if (!mounted || generation != _playGeneration) {
              return;
            }
            setState(() {
              _neuralDownloadProgress = progress >= 1.0 ? null : progress;
            });
          },
        );
      } else {
        await synthesizer.speak(speakable, rate: rate);
      }
    } on TtsEngineException {
      if (mounted && generation == _playGeneration) {
        setState(() {
          _neuralDownloadProgress = null;
          _ttsErrorMessage = context.l10n.ttsModelUnavailable;
        });
      }
    } on Exception {
      if (mounted && generation == _playGeneration) {
        setState(() {
          _neuralDownloadProgress = null;
          _ttsErrorMessage = context.l10n.ttsModelUnavailable;
        });
      }
    } catch (_) {
      if (mounted && generation == _playGeneration) {
        setState(() {
          _neuralDownloadProgress = null;
          _ttsErrorMessage = context.l10n.ttsModelUnavailable;
        });
      }
    } finally {
      if (mounted && generation == _playGeneration) {
        setState(() {
          _playingRate = null;
          _neuralDownloadProgress = null;
        });
      }
    }
  }

  Future<void> _confirmAndSkipExerciseType(
    BuildContext context,
    ExerciseType type,
  ) async {
    _stopSpeechServices();
    final l10n = context.l10n;
    final confirmed = await EditorialConfirmDialog.show(
      context: context,
      title: l10n.placementSkipTypeDialogTitle,
      body: type == ExerciseType.speaking
          ? l10n.placementSkipTypeSpeakingBody
          : l10n.placementSkipTypeListeningBody,
      cancelLabel: l10n.placementSkipTypeCancel,
      confirmLabel: l10n.placementSkipTypeConfirm,
      confirmDelaySeconds: 3,
      delayedConfirmLabelBuilder: l10n.placementSkipTypeConfirmCountdown,
    );
    if (confirmed == true && context.mounted) {
      unawaited(context.read<PlacementCubit>().skipCurrentExerciseType());
    }
  }

  void _handleTextSubmitted(BuildContext context, String value) {
    final currentState = context.read<PlacementCubit>().state;
    if (currentState case final PlacementQuestionActive active
        when !active.isSubmitting && value.trim().isNotEmpty) {
      if (active.currentAnswer != value) {
        context.read<PlacementCubit>().updateAnswer(value);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      unawaited(context.read<PlacementCubit>().submitAnswer());
    }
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
      AppHaptics.lightTap();
      setState(() {
        _isListeningMic = false;
      });
      await recognizer.stop();
      return;
    }

    AppHaptics.mediumImpact();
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
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PlacementCubit, PlacementState>(
    listenWhen: (previous, current) =>
        (previous.bannerFailure != current.bannerFailure &&
            current.bannerFailure != null) ||
        previous.runtimeType != current.runtimeType,
    listener: (context, state) {
      if (state is PlacementCompleted) {
        AppHaptics.celebration();
      }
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

      final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            return;
          }
          unawaited(_handleExitRequested(context, state));
        },
        child: Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: switch (state) {
                PlacementIntro() => KeyedSubtree(
                  key: const ValueKey<String>('placement-intro'),
                  child: _IntroView(
                    onStart: () =>
                        unawaited(context.read<PlacementCubit>().startTest()),
                    onSkip: () => _exitToLearn(context),
                  ),
                ),
                PlacementLoading() => const KeyedSubtree(
                  key: ValueKey<String>('placement-loading'),
                  child: EditorialLoadingState(cluster: SemanticCluster.coral),
                ),
                PlacementError(:final failure) => KeyedSubtree(
                  key: const ValueKey<String>('placement-error'),
                  child: _ErrorView(
                    message: failure.uiMessageRu,
                    onRetry: () =>
                        unawaited(context.read<PlacementCubit>().startTest()),
                    onSkip: () => _exitToLearn(context),
                  ),
                ),
                PlacementCompleted(:final session) => KeyedSubtree(
                  key: const ValueKey<String>('placement-completed'),
                  child: _CompletedView(
                    session: session,
                    onFinish: () => _exitToLearn(context),
                  ),
                ),
                final PlacementQuestionActive active => KeyedSubtree(
                  key: const ValueKey<String>('placement-active'),
                  child: _buildActiveQuestionView(
                    context,
                    active,
                    isKeyboardOpen: isKeyboardOpen,
                  ),
                ),
              },
            ),
          ),
        ),
      );
    },
  );

  Widget _buildActiveQuestionView(
    BuildContext context,
    PlacementQuestionActive state, {
    required bool isKeyboardOpen,
  }) {
    final l10n = context.l10n;
    final session = state.session;
    final exercise = state.exercise;
    final cluster = _clusterForExercise(exercise.type);
    final glyphShape = _glyphForExercise(exercise.type);
    final currentQuestion = (session.questionsCompleted + 1).clamp(
      1,
      session.totalQuestions,
    );
    final ratio = session.totalQuestions > 0
        ? (currentQuestion / session.totalQuestions).clamp(0.0, 1.0)
        : 0.0;
    final canSubmit =
        !state.isSubmitting && state.currentAnswer.trim().isNotEmpty;
    final showKeyboardAccessory =
        isKeyboardOpen && _isTextEntryExercise(exercise);
    final speakableForAccessory = exercise.type == ExerciseType.listening
        ? resolveSpeakableText(exercise)
        : null;
    final inlineError = switch (state.validationError) {
      PlacementAnswerValidationError.empty =>
        l10n.placementValidationAnswerEmpty,
      PlacementAnswerValidationError.tooLong =>
        l10n.placementValidationAnswerTooLong,
      null => state.serverValidationMessage,
    };

    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              72,
              20,
              showKeyboardAccessory ? 76 : 108,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.06, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey<String>(exercise.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AmbientColorWashCard(
                    cluster: cluster,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _exerciseTypeLabel(
                            context,
                            exercise.type,
                          ).toUpperCase(),
                          style: AppTypography.eyebrow.copyWith(
                            color: cluster.accent,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (exercise.type == ExerciseType.fillBlank &&
                            FillBlankPromptText.containsBlank(
                              exercise.question,
                            ))
                          FillBlankPromptText(
                            text: exercise.question,
                            filledAnswer: state.currentAnswer,
                            cluster: cluster,
                            onClearAnswer:
                                !state.isSubmitting &&
                                    state.currentAnswer.trim().isNotEmpty
                                ? () {
                                    _textController.clear();
                                    context.read<PlacementCubit>().updateAnswer(
                                      '',
                                    );
                                  }
                                : null,
                          )
                        else
                          Text(
                            switch (exercise.type) {
                              ExerciseType.speaking => resolveSpeakingHeading(
                                exercise,
                                defaultReadAloudHeading:
                                    l10n.lessonReadAloudHeading,
                              ),
                              ExerciseType.wordOrder => resolveWordOrderHeading(
                                exercise,
                                defaultArrangeWordsHeading:
                                    l10n.lessonArrangeWordsHeading,
                              ),
                              _ => exercise.question,
                            },
                            style: AppTypography.h2,
                          ),
                        if (exercise.sentence case final String sentence
                            when sentence.trim().isNotEmpty &&
                                sentence.trim() != exercise.question.trim() &&
                                !(exercise.type == ExerciseType.speaking &&
                                    exercise.question.toLowerCase().contains(
                                      sentence.trim().toLowerCase(),
                                    ))) ...[
                          const SizedBox(height: 10),
                          if (exercise.type == ExerciseType.fillBlank &&
                              FillBlankPromptText.containsBlank(sentence))
                            FillBlankPromptText(
                              text: sentence,
                              filledAnswer: state.currentAnswer,
                              cluster: cluster,
                              style: AppTypography.subtitle,
                              onClearAnswer:
                                  !state.isSubmitting &&
                                      state.currentAnswer.trim().isNotEmpty
                                  ? () {
                                      _textController.clear();
                                      context
                                          .read<PlacementCubit>()
                                          .updateAnswer('');
                                    }
                                  : null,
                            )
                          else
                            Text(sentence, style: AppTypography.subtitle),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildExerciseInput(
                    context,
                    state,
                    exercise,
                    cluster,
                    glyphShape,
                  ),
                  if (inlineError != null) ...[
                    const SizedBox(height: 14),
                    EditorialFormErrorNotice(message: inlineError),
                  ],
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Stack(
            children: [
              const EditorialScrim(direction: ScrimDirection.top, height: 80),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Row(
                  children: [
                    DarkUtilityIconButton(
                      icon: AppIcons.x,
                      size: 42,
                      tooltip: l10n.placementCloseTooltip,
                      semanticsLabel: l10n.placementCloseTooltip,
                      onPressed: () =>
                          unawaited(_handleExitRequested(context, state)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: EditorialProgressBar(
                        progress: ratio,
                        cluster: cluster,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      l10n
                          .placementProgressLabel(
                            currentQuestion,
                            session.totalQuestions,
                          )
                          .toUpperCase(),
                      style: AppTypography.tabular(AppTypography.eyebrow),
                    ),
                    const SizedBox(width: 8),
                    SemanticGlyph(
                      cluster: cluster,
                      shape: glyphShape,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: showKeyboardAccessory
              ? _KeyboardAccessoryBar(
                  doneLabel: l10n.readingDoneButton,
                  submitLabel: l10n.placementSubmitAnswer,
                  isSubmitting: state.isSubmitting,
                  secondaryIcon: exercise.type == ExerciseType.speaking
                      ? (_isListeningMic
                            ? AppIcons.stop
                            : _micUnavailable
                            ? AppIcons.microphoneSlash
                            : AppIcons.microphone)
                      : speakableForAccessory != null
                      ? AppIcons.speakerHigh
                      : null,
                  secondaryLabel: exercise.type == ExerciseType.speaking
                      ? (_isListeningMic
                            ? l10n.placementMicStop
                            : l10n.placementMicListen)
                      : speakableForAccessory != null
                      ? (_hasPlayedAudio
                            ? l10n.placementReplayAudio
                            : l10n.placementPlayAudio)
                      : null,
                  secondaryActive:
                      (exercise.type == ExerciseType.speaking &&
                          _isListeningMic) ||
                      (speakableForAccessory != null && _playingRate != null),
                  onSecondaryPressed: exercise.type == ExerciseType.speaking
                      ? (state.isSubmitting
                            ? null
                            : () => unawaited(_toggleMic(context)))
                      : speakableForAccessory != null
                      ? (state.isSubmitting
                            ? null
                            : () =>
                                  unawaited(_playAudio(speakableForAccessory)))
                      : null,
                  onDismiss: () =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  onSubmit: canSubmit
                      ? () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          unawaited(
                            context.read<PlacementCubit>().submitAnswer(),
                          );
                        }
                      : null,
                )
              : Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    const EditorialScrim(
                      direction: ScrimDirection.bottom,
                      height: 100,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: PrimaryPillButton(
                        label: l10n.placementSubmitAnswer,
                        isLoading: state.isSubmitting,
                        onPressed: canSubmit
                            ? () => unawaited(
                                context.read<PlacementCubit>().submitAnswer(),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildExerciseInput(
    BuildContext context,
    PlacementQuestionActive state,
    ExerciseDomainModel exercise,
    SemanticCluster cluster,
    SemanticGlyphShape glyphShape,
  ) {
    final l10n = context.l10n;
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
            : EditorialTextField(
                controller: _textController,
                enabled: !state.isSubmitting,
                hintText: l10n.placementAnswerInputHint,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                cluster: cluster,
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
            : EditorialTextField(
                controller: _textController,
                enabled: !state.isSubmitting,
                hintText: l10n.placementAnswerInputHint,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                cluster: SemanticCluster.sky,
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
                onSelectLeft: (leftKey) {
                  AppHaptics.selection();
                  setState(() {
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
                  });
                },
                onSelectRight: (rightValue) {
                  final leftKey = _selectedLeftKey;
                  if (leftKey == null) {
                    return;
                  }
                  final isCorrect = pairs[leftKey] == rightValue;
                  if (isCorrect) {
                    AppHaptics.success();
                  } else {
                    AppHaptics.error();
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
            : EditorialTextField(
                controller: _textController,
                enabled: !state.isSubmitting,
                hintText: l10n.placementAnswerInputHint,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                cluster: SemanticCluster.mint,
                onChanged: (value) =>
                    context.read<PlacementCubit>().updateAnswer(value),
              ),
      ExerciseType.fillBlank =>
        options.isNotEmpty
            ? Wrap(
                spacing: 8,
                runSpacing: 10,
                children: [
                  for (final option in options)
                    Builder(
                      builder: (context) {
                        final isSelected = state.currentAnswer.trim() == option;
                        return AnimatedOpacity(
                          duration: AppMotion.chipTransition,
                          opacity: isSelected ? 0.42 : 1.0,
                          child: EditorialFilterChip(
                            label: option,
                            selected: isSelected,
                            cluster: SemanticCluster.sky,
                            onTap: state.isSubmitting
                                ? null
                                : () {
                                    final nextAnswer = isSelected ? '' : option;
                                    _textController.value = TextEditingValue(
                                      text: nextAnswer,
                                      selection: TextSelection.collapsed(
                                        offset: nextAnswer.length,
                                      ),
                                    );
                                    context.read<PlacementCubit>().updateAnswer(
                                      nextAnswer,
                                    );
                                  },
                          ),
                        );
                      },
                    ),
                ],
              )
            : EditorialTextField(
                controller: _textController,
                enabled: !state.isSubmitting,
                hintText: l10n.placementAnswerInputHint,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                cluster: SemanticCluster.sky,
                onChanged: (value) =>
                    context.read<PlacementCubit>().updateAnswer(value),
              ),
      ExerciseType.translation => BorderlessAuraTextField(
        controller: _textController,
        enabled: !state.isSubmitting,
        hintText: l10n.placementAnswerInputHint,
        textInputAction: TextInputAction.done,
        backgroundGlyph: glyphShape,
        animateFlip: true,
        onChanged: (value) =>
            context.read<PlacementCubit>().updateAnswer(value),
        onSubmitted: (value) => _handleTextSubmitted(context, value),
      ),
      ExerciseType.listening => _buildListeningInput(
        context,
        state,
        exercise,
        options,
        glyphShape,
      ),
      ExerciseType.speaking => _buildSpeakingInput(context, state, glyphShape),
    };
  }

  Widget _buildListeningInput(
    BuildContext context,
    PlacementQuestionActive state,
    ExerciseDomainModel exercise,
    List<String> options,
    SemanticGlyphShape glyphShape,
  ) {
    final l10n = context.l10n;
    final speakable = resolveSpeakableText(exercise);
    final isTranslationListening = isListeningTranslationExercise(exercise);
    final downloadProgress = _neuralDownloadProgress;
    final ttsError = _ttsErrorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (speakable != null) ...[
          AmbientColorWashCard(
            cluster: SemanticCluster.mint,
            borderRadius: AppRadii.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TtsEnginePillButton(
                  icon: AppIcons.speakerHigh,
                  label: l10n.placementPlayAudio,
                  cluster: SemanticCluster.mint,
                  isActive: _playingRate == 1.0,
                  onPressed: state.isSubmitting
                      ? null
                      : () => unawaited(_playAudio(speakable)),
                ),
                const SizedBox(height: 10),
                _PlacementSlowSpeedBar(
                  label: l10n.lessonPlayAudioSlow,
                  speedLabel: l10n.lessonPlayAudioSlowSpeed,
                  cluster: SemanticCluster.mint,
                  isActive: _playingRate == 0.6,
                  onPressed: state.isSubmitting
                      ? null
                      : () => unawaited(_playAudio(speakable, rate: 0.6)),
                ),
                if (downloadProgress != null) ...[
                  const SizedBox(height: 10),
                  EditorialProgressBar(
                    progress: downloadProgress,
                    cluster: SemanticCluster.mint,
                    height: 3.5,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.ttsModelDownloading((downloadProgress * 100).round()),
                    textAlign: TextAlign.center,
                    style: AppTypography.tabular(AppTypography.meta).copyWith(
                      color: SemanticCluster.mint.accent,
                    ),
                  ),
                ],
                if (ttsError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    ttsError,
                    textAlign: TextAlign.center,
                    style: AppTypography.meta.copyWith(
                      color: SemanticCluster.amber.accent,
                    ),
                  ),
                ],
                if (_isAudioTextRevealed) ...[
                  const SizedBox(height: 10),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfacePrimary,
                      borderRadius: BorderRadius.circular(AppRadii.actionRow),
                      border: Border.all(color: AppColors.borderHairline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Text(speakable, style: AppTypography.body),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isTranslationListening && !_isAudioTextRevealed) ...[
            const SizedBox(height: 10),
            Center(
              child: SecondaryGhostPillButton(
                label: l10n.lessonShowAudioText,
                onPressed: state.isSubmitting
                    ? null
                    : () => setState(() {
                        _isAudioTextRevealed = true;
                      }),
              ),
            ),
          ] else if (!isTranslationListening) ...[
            const SizedBox(height: 10),
            Center(
              child: SecondaryGhostPillButton(
                label: l10n.lessonCantListenNow,
                onPressed: state.isSubmitting
                    ? null
                    : () => unawaited(
                        _confirmAndSkipExerciseType(
                          context,
                          ExerciseType.listening,
                        ),
                      ),
              ),
            ),
          ],
          const SizedBox(height: 16),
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
          BorderlessAuraTextField(
            controller: _textController,
            enabled: !state.isSubmitting,
            hintText: l10n.placementAnswerInputHint,
            textInputAction: TextInputAction.done,
            cluster: SemanticCluster.mint,
            backgroundGlyph: glyphShape,
            animateFlip: true,
            onChanged: (value) =>
                context.read<PlacementCubit>().updateAnswer(value),
            onSubmitted: (value) => _handleTextSubmitted(context, value),
          ),
      ],
    );
  }

  Widget _buildSpeakingInput(
    BuildContext context,
    PlacementQuestionActive state,
    SemanticGlyphShape glyphShape,
  ) {
    final l10n = context.l10n;
    final micLabel = _isListeningMic
        ? l10n.placementMicStop
        : l10n.placementMicListen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _ActivePulseHalo(
              active: _isListeningMic,
              color: SemanticCluster.coral.accent,
              child: DarkUtilityIconButton(
                icon: _isListeningMic
                    ? AppIcons.stop
                    : _micUnavailable
                    ? AppIcons.microphoneSlash
                    : AppIcons.microphone,
                size: 56,
                outlined: _isListeningMic,
                semanticsLabel: micLabel,
                onPressed: state.isSubmitting
                    ? null
                    : () => unawaited(_toggleMic(context)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: state.isSubmitting
                      ? null
                      : () => unawaited(_toggleMic(context)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      micLabel,
                      style: AppTypography.rowTitle.copyWith(
                        color: state.isSubmitting
                            ? AppColors.inkTertiary
                            : AppColors.inkPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_isListeningMic) ...[
          const SizedBox(height: 10),
          Text(
            l10n.placementMicListeningStatus,
            style: AppTypography.meta.copyWith(
              color: SemanticCluster.coral.accent,
            ),
          ),
        ] else if (_micUnavailable) ...[
          const SizedBox(height: 10),
          Text(l10n.placementMicUnavailableStatus, style: AppTypography.meta),
        ] else if (_micRetryHint) ...[
          const SizedBox(height: 10),
          Text(
            l10n.placementMicRetryHint,
            style: AppTypography.meta.copyWith(
              color: SemanticCluster.amber.accent,
            ),
          ),
        ],
        const SizedBox(height: 14),
        BorderlessAuraTextField(
          controller: _textController,
          enabled: !state.isSubmitting,
          hintText: l10n.placementSpeakingFallbackHint,
          textInputAction: TextInputAction.done,
          cluster: SemanticCluster.mint,
          backgroundGlyph: glyphShape,
          animateFlip: true,
          onChanged: (value) =>
              context.read<PlacementCubit>().updateAnswer(value),
          onSubmitted: (value) => _handleTextSubmitted(context, value),
        ),
        const SizedBox(height: 14),
        Center(
          child: SecondaryGhostPillButton(
            label: l10n.lessonCantSpeakNow,
            onPressed: state.isSubmitting
                ? null
                : () => unawaited(
                    _confirmAndSkipExerciseType(context, ExerciseType.speaking),
                  ),
          ),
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

  static bool _isTextEntryExercise(ExerciseDomainModel exercise) {
    final options = exercise.options ?? const <String>[];
    final wordPool = exercise.shuffledWords ?? options;
    final pairs = exercise.pairs ?? const <String, String>{};
    return switch (exercise.type) {
      ExerciseType.translation || ExerciseType.speaking => true,
      ExerciseType.fillBlank ||
      ExerciseType.listening ||
      ExerciseType.multipleChoice => options.isEmpty,
      ExerciseType.wordOrder => wordPool.isEmpty,
      ExerciseType.matchingPairs => pairs.isEmpty && options.isEmpty,
    };
  }

  static SemanticCluster _clusterForExercise(ExerciseType type) =>
      switch (type) {
        ExerciseType.multipleChoice => SemanticCluster.coral,
        ExerciseType.translation => SemanticCluster.amber,
        ExerciseType.listening ||
        ExerciseType.speaking ||
        ExerciseType.matchingPairs => SemanticCluster.mint,
        ExerciseType.wordOrder || ExerciseType.fillBlank => SemanticCluster.sky,
      };

  static SemanticGlyphShape _glyphForExercise(ExerciseType type) =>
      switch (type) {
        ExerciseType.multipleChoice => SemanticGlyphShape.chevronStar,
        ExerciseType.translation => SemanticGlyphShape.concaveSail,
        ExerciseType.listening => SemanticGlyphShape.cloud,
        ExerciseType.speaking => SemanticGlyphShape.flower,
        ExerciseType.matchingPairs => SemanticGlyphShape.roundedHexagon,
        ExerciseType.wordOrder => SemanticGlyphShape.softPlus,
        ExerciseType.fillBlank => SemanticGlyphShape.squircle,
      };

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
    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 72, 20, 108),
            child: AmbientColorWashCard(
              cluster: SemanticCluster.coral,
              glowAlignment: const Alignment(-0.7, -0.5),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SemanticGlyph(
                    cluster: SemanticCluster.coral,
                    shape: SemanticGlyphShape.chevronStar,
                    size: 88,
                  ),
                  const SizedBox(height: 24),
                  Text(l10n.placementTitle, style: AppTypography.h1),
                  const SizedBox(height: 12),
                  Text(l10n.placementSubtitle, style: AppTypography.subtitle),
                  const SizedBox(height: 10),
                  Text(l10n.placementIntroBody, style: AppTypography.subtitle),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Stack(
            children: [
              const EditorialScrim(direction: ScrimDirection.top, height: 80),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SkipPillButton(
                    label: l10n.placementSkipButton,
                    onPressed: onSkip,
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              const EditorialScrim(
                direction: ScrimDirection.bottom,
                height: 100,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PrimaryPillButton(
                  useIntroGradient: true,
                  label: l10n.placementStartButton,
                  onPressed: onStart,
                ),
              ),
            ],
          ),
        ),
      ],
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
    return Stack(
      children: [
        Positioned.fill(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 72, 20, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AmbientColorWashCard(
                    cluster: SemanticCluster.coral,
                    glowAlignment: const Alignment(-0.7, -0.5),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SemanticGlyph(
                          cluster: SemanticCluster.coral,
                          shape: SemanticGlyphShape.zigzag,
                          size: 56,
                        ),
                        const SizedBox(height: 16),
                        Text(l10n.placementErrorTitle, style: AppTypography.h2),
                        const SizedBox(height: 8),
                        Text(message, style: AppTypography.subtitle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryPillButton(
                    label: l10n.actionRetry,
                    margin: EdgeInsets.zero,
                    onPressed: onRetry,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: SecondaryGhostPillButton(
                      label: l10n.placementSkipButton,
                      onPressed: onSkip,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: EditorialScrim(direction: ScrimDirection.top),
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
}

final class const _CompletedView({
  required final PlacementSession session,
  required final VoidCallback onFinish,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: FloatingCelebrationGlyphs(
              cluster: SemanticCluster.amber,
              shape: SemanticGlyphShape.crown,
              fullScreen: true,
            ),
          ),
        ),
        Positioned.fill(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 72, 20, 112),
              child: EditorialSlideEntrance(
                beginOffset: const Offset(0.06, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.placementCompletedTitle.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: AppTypography.eyebrow.copyWith(
                        color: SemanticCluster.amber.accent,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _cefrTitle(context, session.estimatedCefrLevel),
                      textAlign: TextAlign.center,
                      style: AppTypography.h1,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _cefrDescription(context, session.estimatedCefrLevel),
                      textAlign: TextAlign.center,
                      style: AppTypography.subtitle,
                    ),
                    const SizedBox(height: 28),
                    DailyProgressRing(
                      progress: 1,
                      centerIcon: AppIcons.check,
                      onCenterTap: null,
                      centerActive: true,
                      centerSemanticsLabel: l10n.placementCompletedTitle,
                    ),
                    const SizedBox(height: 28),
                    Text(
                      l10n.placementCompletedCountSummary(
                        session.questionsCompleted,
                        session.totalQuestions,
                      ),
                      textAlign: TextAlign.center,
                      style: AppTypography.tabular(
                        AppTypography.subtitle,
                      ).copyWith(color: AppColors.inkSkip),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.placementCompletedSubtitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.subtitle,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: EditorialScrim(direction: ScrimDirection.top, height: 80),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              const EditorialScrim(
                direction: ScrimDirection.bottom,
                height: 100,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PrimaryPillButton(
                  label: l10n.placementGoToLearn,
                  onPressed: onFinish,
                ),
              ),
            ],
          ),
        ),
      ],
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

final class const _OptionListInput({
  required final List<String> options,
  required final String selectedAnswer,
  required final bool enabled,
  required final ValueChanged<String> onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final useCircleGrid =
        options.length >= 2 &&
        options.length <= 4 &&
        options.every((o) => !o.trim().contains(' ') && o.trim().length <= 14);

    if (useCircleGrid) {
      const spacing = 10.0;
      return LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 320.0;
          final screenWidth = MediaQuery.sizeOf(context).width;
          final targetDiameter = (screenWidth * 0.43).clamp(120.0, 184.0);
          final maxTwoColumn = (availableWidth - spacing) / 2;
          final diameter = maxTwoColumn > 0 && targetDiameter > maxTwoColumn
              ? maxTwoColumn
              : targetDiameter;
          return Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final option in options)
                  MonochromeChoiceCircle(
                    label: option,
                    selected: selectedAnswer == option,
                    diameter: diameter,
                    onTap: enabled ? () => onSelect(option) : null,
                  ),
              ],
            ),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < options.length; index++) ...[
          if (index > 0) const SizedBox(height: 10),
          EditorialChoiceRow(
            label: options[index],
            selected: selectedAnswer == options[index],
            onTap: enabled ? () => onSelect(options[index]) : null,
          ),
        ],
      ],
    );
  }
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
            color: AppColors.surfacePrimary,
            borderRadius: BorderRadius.circular(AppRadii.actionRow),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: selectedIndices.isEmpty
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.placementWordOrderSelectedHint,
                        style: AppTypography.meta,
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final idx in selectedIndices)
                          EditorialFilterChip(
                            label: words[idx],
                            selected: true,
                            cluster: SemanticCluster.sky,
                            onTap: enabled ? () => onToggleIndex(idx) : null,
                          ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: [
            for (var idx = 0; idx < words.length; idx++)
              if (!selectedSet.contains(idx))
                EditorialFilterChip(
                  label: words[idx],
                  selected: false,
                  cluster: SemanticCluster.sky,
                  onTap: enabled ? () => onToggleIndex(idx) : null,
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
    final rowCount = leftKeys.length > rightValues.length
        ? leftKeys.length
        : rightValues.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.placementMatchingPairsHint,
          style: AppTypography.meta,
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < rowCount; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: i < leftKeys.length
                      ? _PairButton(
                          label: leftKeys[i],
                          isSelected: selectedLeftKey == leftKeys[i],
                          isMatched: matchedPairs.containsKey(leftKeys[i]),
                          enabled: enabled,
                          onTap: () => onSelectLeft(leftKeys[i]),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: i < rightValues.length
                      ? _PairButton(
                          label: rightValues[i],
                          isSelected: false,
                          isMatched: matchedValues.contains(rightValues[i]),
                          enabled: enabled,
                          onTap: () => onSelectRight(rightValues[i]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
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
    final background = isSelected
        ? AppColors.surfaceSelectedMono
        : isMatched
        ? SemanticCluster.mint.chipFill
        : AppColors.surfacePrimary;
    final textColor = isSelected
        ? AppColors.inkOnPureWhite
        : isMatched
        ? SemanticCluster.mint.accent
        : AppColors.inkPrimary;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: label,
      child: AnimatedContainer(
        duration: AppMotion.chipTransition,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadii.actionRow),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.actionRow),
            onTap: enabled ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Center(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.rowTitle.copyWith(color: textColor),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _ActivePulseHalo({
  required final bool active,
  required final Color color,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_ActivePulseHalo> createState() => _ActivePulseHaloState();
}

final class _ActivePulseHaloState()
    extends State<_ActivePulseHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncPlayback();
  }

  @override
  void didUpdateWidget(_ActivePulseHalo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncPlayback();
    }
  }

  void _syncPlayback() {
    if (!widget.active || _disableAnimations) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return widget.child;
    }
    if (_disableAnimations) {
      return DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.color.withValues(alpha: 0.45),
            width: 1.5,
          ),
        ),
        child: Padding(padding: const EdgeInsets.all(3), child: widget.child),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOutSine.transform(_controller.value);
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Transform.scale(
                  scale: 1.04 + 0.14 * t,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.color.withValues(
                          alpha: (0.45 - 0.30 * t).clamp(0.0, 1.0),
                        ),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (child != null)
              Transform.scale(scale: 1.0 + 0.03 * t, child: child),
          ],
        );
      },
      child: widget.child,
    );
  }
}

final class const _TtsEnginePillButton({
  required final IconData icon,
  required final String label,
  required final SemanticCluster cluster,
  required final bool isActive,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = isActive
        ? cluster.accent
        : (enabled ? AppColors.inkPrimary : AppColors.inkTertiary);
    final background = isActive
        ? cluster.chipFill
        : AppColors.surfaceAmbientButton;
    final side = isActive
        ? BorderSide(color: cluster.accent, width: 1.5)
        : BorderSide.none;

    return Semantics(
      button: true,
      enabled: enabled,
      toggled: isActive,
      label: label,
      child: SizedBox(
        height: 50,
        child: Material(
          color: background,
          shape: StadiumBorder(side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w500,
                        color: foreground,
                      ),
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
}

final class const _PlacementSlowSpeedBar({
  required final String label,
  required final String speedLabel,
  required final SemanticCluster cluster,
  required final bool isActive,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = isActive
        ? cluster.accent
        : (enabled ? AppColors.inkBodySoft : AppColors.inkTertiary);
    final secondaryColor = isActive
        ? cluster.accent
        : (enabled ? AppColors.inkSecondary : AppColors.inkTertiary);
    final background = isActive ? cluster.chipFill : AppColors.surfacePrimary;
    final side = isActive
        ? BorderSide(color: cluster.accent, width: 1.5)
        : const BorderSide(color: AppColors.borderHairline);

    return Semantics(
      button: true,
      enabled: enabled,
      toggled: isActive,
      label: '$label $speedLabel',
      child: SizedBox(
        width: double.infinity,
        height: 40,
        child: Material(
          color: background,
          shape: StadiumBorder(side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.clock,
                      size: 15,
                      color: isActive
                          ? cluster.accent
                          : (enabled
                                ? AppColors.inkSecondary
                                : AppColors.inkTertiary),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.meta.copyWith(
                          fontWeight: FontWeight.w500,
                          color: foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      speedLabel,
                      style: AppTypography.tabular(AppTypography.caption)
                          .copyWith(color: secondaryColor),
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

final class const _KeyboardAccessoryBar({
  required final String doneLabel,
  required final String submitLabel,
  required final bool isSubmitting,
  required final VoidCallback onDismiss,
  required final VoidCallback? onSubmit,
  final IconData? secondaryIcon,
  final String? secondaryLabel,
  final bool secondaryActive = false,
  final VoidCallback? onSecondaryPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final icon = secondaryIcon;
    final label = secondaryLabel;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        const EditorialScrim(direction: ScrimDirection.bottom, height: 72),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              DarkUtilityIconButton(
                icon: AppIcons.caretDown,
                tooltip: doneLabel,
                semanticsLabel: doneLabel,
                onPressed: onDismiss,
              ),
              if (icon != null && label != null) ...[
                const SizedBox(width: 10),
                DarkUtilityIconButton(
                  icon: icon,
                  outlined: secondaryActive,
                  tooltip: label,
                  semanticsLabel: label,
                  onPressed: onSecondaryPressed,
                ),
              ],
              const Spacer(),
              CircularActionButton(
                icon: AppIcons.arrowRight,
                size: 48,
                isLoading: isSubmitting,
                semanticsLabel: submitLabel,
                onPressed: onSubmit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
