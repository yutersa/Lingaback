import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_cubit.dart';

SemanticCluster clusterForExerciseType(ExerciseType type) => switch (type) {
  ExerciseType.multipleChoice => SemanticCluster.coral,
  ExerciseType.translation => SemanticCluster.amber,
  ExerciseType.listening ||
  ExerciseType.speaking ||
  ExerciseType.matchingPairs => SemanticCluster.mint,
  ExerciseType.wordOrder || ExerciseType.fillBlank => SemanticCluster.sky,
};

bool isListeningDictationExercise(ExerciseDomainModel exercise) {
  if (exercise.type != ExerciseType.listening) {
    return false;
  }
  final options = exercise.options ?? const <String>[];
  final loweredQuestion = exercise.question.toLowerCase();
  return options.isEmpty ||
      loweredQuestion.startsWith('type') ||
      loweredQuestion.contains('dictat') ||
      loweredQuestion.contains('введ') ||
      loweredQuestion.contains('напиш');
}

final class const LessonExerciseInput({
  required final ExerciseDomainModel exercise,
  required final String currentAnswer,
  required final bool isEnabled,
  required final bool isSilenceForgivenessActive,
  required final SpeechSynthesizer speechSynthesizer,
  required final SpeechRecognizer speechRecognizer,
  required final ValueChanged<String> onAnswerChanged,
  required final Future<void> Function(SpeechCaptureResult capture)
  onPronunciationCaptured,
  final Future<void> Function()? onSkipExerciseType,
  super.key,
}) extends StatefulWidget {
  @override
  State<LessonExerciseInput> createState() => _LessonExerciseInputState();
}

final class _LessonExerciseInputState() extends State<LessonExerciseInput> {
  final TextEditingController _textController = TextEditingController();
  final List<int> _selectedWordIndices = <int>[];
  final Set<int> _selectedMultiIndices = <int>{};
  final Map<String, String> _matchedPairs = <String, String>{};
  List<String> _rightColumnValues = const <String>[];
  String? _selectedLeftPair;
  String? _selectedRightPair;
  bool? _micAvailable;
  bool _isListeningMic = false;
  bool _micPermissionDenied = false;
  bool _micPermissionPermanentlyDenied = false;
  TtsEngineKind? _playingEngine;
  TtsEngineKind _lastSelectedEngine = TtsEngineKind.system;
  double? _playingRate;
  double? _neuralDownloadProgress;
  String? _ttsErrorMessage;
  bool _isAudioTextRevealed = false;
  int _playGeneration = 0;

  @override
  void initState() {
    super.initState();
    _syncExerciseState(resetCollections: true);
  }

  @override
  void didUpdateWidget(covariant LessonExerciseInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      if (_playingRate != null || _playingEngine != null) {
        _playingRate = null;
        _playingEngine = null;
        unawaited(widget.speechSynthesizer.stop());
      }
      if (_isListeningMic) {
        _isListeningMic = false;
        unawaited(widget.speechRecognizer.stop());
      }
      _syncExerciseState(resetCollections: true);
    } else {
      if (widget.currentAnswer.isEmpty && _selectedMultiIndices.isNotEmpty) {
        _selectedMultiIndices.clear();
      }
      if (_textController.text != widget.currentAnswer) {
        _textController.value = TextEditingValue(
          text: widget.currentAnswer,
          selection: TextSelection.collapsed(
            offset: widget.currentAnswer.length,
          ),
        );
      }
    }
  }

  void _syncExerciseState({required bool resetCollections}) {
    _textController.value = TextEditingValue(
      text: widget.currentAnswer,
      selection: TextSelection.collapsed(offset: widget.currentAnswer.length),
    );
    if (!resetCollections) {
      return;
    }
    _selectedWordIndices.clear();
    _selectedMultiIndices.clear();
    _matchedPairs.clear();
    _selectedLeftPair = null;
    _selectedRightPair = null;
    _rightColumnValues = _buildRightColumnValues(widget.exercise.pairs);
    _micAvailable = null;
    _micPermissionDenied = false;
    _micPermissionPermanentlyDenied = false;
    _playingEngine = null;
    _playingRate = null;
    _neuralDownloadProgress = null;
    _ttsErrorMessage = null;
    _isAudioTextRevealed = false;
    if (widget.exercise.type == ExerciseType.speaking) {
      unawaited(_checkMicAvailability());
    }
  }

  List<String> _buildRightColumnValues(Map<String, String>? pairs) {
    if (pairs == null || pairs.isEmpty) {
      return const <String>[];
    }
    return List<String>.unmodifiable(pairs.values);
  }

  Future<void> _checkMicAvailability() async {
    final available = await widget.speechRecognizer.isAvailable();
    if (!mounted || widget.exercise.type != ExerciseType.speaking) {
      return;
    }
    setState(() {
      _micAvailable = available;
    });
  }

  @override
  void dispose() {
    if (_playingRate != null) {
      unawaited(widget.speechSynthesizer.stop());
    }
    if (_isListeningMic) {
      unawaited(widget.speechRecognizer.stop());
    }
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final options = exercise.options ?? const <String>[];

    return switch (exercise.type) {
      ExerciseType.matchingPairs => _buildMatchingPairs(context, exercise),
      ExerciseType.multipleChoice =>
        options.isNotEmpty
            ? _OptionListInput(
                options: options,
                selectedOption: widget.currentAnswer,
                cluster: SemanticCluster.coral,
                multiSelect: exercise.selectionMode == 'multiple',
                selectedIndices: _selectedMultiIndices,
                isEnabled: widget.isEnabled,
                onSelected: widget.onAnswerChanged,
                onMultiToggle: (index) => _onMultiOptionToggle(index, options),
              )
            : BorderlessAuraTextField(
                controller: _textController,
                enabled: widget.isEnabled,
                hintText: context.l10n.lessonAnswerInputHint,
                cluster: SemanticCluster.coral,
                backgroundGlyph: SemanticGlyphShape.softPlus,
                animateFlip: true,
                onChanged: widget.onAnswerChanged,
              ),
      ExerciseType.wordOrder => _buildWordOrder(context, exercise),
      ExerciseType.fillBlank => _buildFillBlank(context, exercise, options),
      ExerciseType.listening => _buildListening(context, exercise, options),
      ExerciseType.translation => _buildTranslation(context, exercise),
      ExerciseType.speaking => _buildSpeaking(context, exercise),
    };
  }

  Widget _buildMatchingPairs(
    BuildContext context,
    ExerciseDomainModel exercise,
  ) {
    final pairs = exercise.pairs;
    final options = exercise.options ?? const <String>[];
    if (pairs == null || pairs.isEmpty) {
      if (options.isNotEmpty) {
        return _OptionListInput(
          options: options,
          selectedOption: widget.currentAnswer,
          cluster: SemanticCluster.mint,
          isEnabled: widget.isEnabled,
          onSelected: widget.onAnswerChanged,
        );
      }
      return BorderlessAuraTextField(
        controller: _textController,
        enabled: widget.isEnabled,
        hintText: context.l10n.lessonAnswerInputHint,
        cluster: SemanticCluster.mint,
        backgroundGlyph: SemanticGlyphShape.roundedHexagon,
        animateFlip: true,
        onChanged: widget.onAnswerChanged,
      );
    }

    final l10n = context.l10n;
    final leftKeys = pairs.keys.toList();
    final matchedRightValues = _matchedPairs.values.toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                _matchedPairs.length,
                pairs.length,
              ),
              style: AppTypography.tabular(AppTypography.meta),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < leftKeys.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _PairTile(
                      label: leftKeys[i],
                      isMatched: _matchedPairs.containsKey(leftKeys[i]),
                      isSelected: _selectedLeftPair == leftKeys[i],
                      isEnabled: widget.isEnabled,
                      onTap: () => _onLeftPairTap(leftKeys[i], pairs),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < _rightColumnValues.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _PairTile(
                      label: _rightColumnValues[i],
                      isMatched: matchedRightValues.contains(
                        _rightColumnValues[i],
                      ),
                      isSelected: _selectedRightPair == _rightColumnValues[i],
                      isEnabled: widget.isEnabled,
                      onTap: () =>
                          _onRightPairTap(_rightColumnValues[i], pairs),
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

  void _onLeftPairTap(String leftKey, Map<String, String> pairs) {
    if (!widget.isEnabled) {
      return;
    }
    setState(() {
      if (_matchedPairs.containsKey(leftKey)) {
        _matchedPairs.remove(leftKey);
        _selectedLeftPair = null;
        _selectedRightPair = null;
      } else if (_selectedRightPair case final rightValue?) {
        _matchedPairs[leftKey] = rightValue;
        _selectedLeftPair = null;
        _selectedRightPair = null;
      } else {
        _selectedLeftPair = _selectedLeftPair == leftKey ? null : leftKey;
      }
    });
    _emitMatchingPairsAnswer(pairs);
  }

  void _onRightPairTap(String rightValue, Map<String, String> pairs) {
    if (!widget.isEnabled) {
      return;
    }
    setState(() {
      final existingKey = _matchedPairs.entries
          .where((entry) => entry.value == rightValue)
          .map((entry) => entry.key)
          .firstOrNull;
      if (existingKey != null) {
        _matchedPairs.remove(existingKey);
        _selectedLeftPair = null;
        _selectedRightPair = null;
      } else if (_selectedLeftPair case final leftKey?) {
        _matchedPairs[leftKey] = rightValue;
        _selectedLeftPair = null;
        _selectedRightPair = null;
      } else {
        _selectedRightPair = _selectedRightPair == rightValue
            ? null
            : rightValue;
      }
    });
    _emitMatchingPairsAnswer(pairs);
  }

  void _emitMatchingPairsAnswer(Map<String, String> pairs) {
    if (_matchedPairs.length == pairs.length) {
      widget.onAnswerChanged(encodeMatchingPairs(_matchedPairs, pairs.keys));
    } else {
      widget.onAnswerChanged('');
    }
  }

  Widget _buildWordOrder(BuildContext context, ExerciseDomainModel exercise) {
    final wordPool =
        exercise.shuffledWords ?? exercise.options ?? const <String>[];
    if (wordPool.isEmpty) {
      return BorderlessAuraTextField(
        controller: _textController,
        enabled: widget.isEnabled,
        hintText: context.l10n.lessonAnswerInputHint,
        cluster: SemanticCluster.sky,
        backgroundGlyph: SemanticGlyphShape.chevronStar,
        animateFlip: true,
        onChanged: widget.onAnswerChanged,
      );
    }

    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.lessonWordOrderHint,
                  style: AppTypography.meta,
                ),
              ),
              if (_selectedWordIndices.isNotEmpty && widget.isEnabled) ...[
                const SizedBox(width: 8),
                SkipPillButton(
                  label: l10n.lessonWordOrderClear,
                  onPressed: () {
                    setState(_selectedWordIndices.clear);
                    widget.onAnswerChanged('');
                  },
                ),
              ],
            ],
          ),
        ),
        AnimatedSize(
          duration: AppMotion.chipTransition,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _selectedWordIndices.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfacePrimary,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final index in _selectedWordIndices)
                            EditorialFilterChip(
                              label: wordPool[index],
                              selected: true,
                              cluster: SemanticCluster.sky,
                              onTap: widget.isEnabled
                                  ? () {
                                      setState(() {
                                        _selectedWordIndices.remove(index);
                                      });
                                      widget.onAnswerChanged(
                                        _selectedWordIndices
                                            .map((i) => wordPool[i])
                                            .join(' '),
                                      );
                                    }
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < wordPool.length; i++)
              Opacity(
                opacity: _selectedWordIndices.contains(i) ? 0.35 : 1,
                child: EditorialFilterChip(
                  label: wordPool[i],
                  selected: false,
                  cluster: SemanticCluster.sky,
                  onTap: widget.isEnabled && !_selectedWordIndices.contains(i)
                      ? () {
                          setState(() {
                            _selectedWordIndices.add(i);
                          });
                          widget.onAnswerChanged(
                            _selectedWordIndices
                                .map((idx) => wordPool[idx])
                                .join(' '),
                          );
                        }
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFillBlank(
    BuildContext context,
    ExerciseDomainModel exercise,
    List<String> options,
  ) {
    final l10n = context.l10n;
    final sentence = exercise.sentence?.trim();
    final promptText = (sentence != null && sentence.isNotEmpty)
        ? sentence
        : exercise.question.trim();
    final hasOptions = options.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (promptText.isNotEmpty) ...[
          AmbientColorWashCard(
            cluster: SemanticCluster.sky,
            borderRadius: AppRadii.card,
            child: FillBlankPromptText(
              text: promptText,
              filledAnswer: widget.currentAnswer,
              cluster: SemanticCluster.sky,
              onClearAnswer:
                  widget.isEnabled && widget.currentAnswer.trim().isNotEmpty
                  ? () {
                      _textController.clear();
                      widget.onAnswerChanged('');
                    }
                  : null,
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (hasOptions)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                Builder(
                  builder: (context) {
                    final isSelected = widget.currentAnswer.trim() == option;
                    return AnimatedOpacity(
                      duration: AppMotion.chipTransition,
                      opacity: isSelected ? 0.42 : 1.0,
                      child: EditorialFilterChip(
                        label: option,
                        selected: isSelected,
                        cluster: SemanticCluster.sky,
                        onTap: widget.isEnabled
                            ? () {
                                final nextAnswer = isSelected ? '' : option;
                                _textController.value = TextEditingValue(
                                  text: nextAnswer,
                                  selection: TextSelection.collapsed(
                                    offset: nextAnswer.length,
                                  ),
                                );
                                widget.onAnswerChanged(nextAnswer);
                              }
                            : null,
                      ),
                    );
                  },
                ),
            ],
          )
        else
          BorderlessAuraTextField(
            controller: _textController,
            enabled: widget.isEnabled,
            hintText: l10n.lessonFillBlankHint,
            cluster: SemanticCluster.sky,
            backgroundGlyph: SemanticGlyphShape.chevronStar,
            animateFlip: true,
            onChanged: widget.onAnswerChanged,
          ),
      ],
    );
  }

  Widget _buildListening(
    BuildContext context,
    ExerciseDomainModel exercise,
    List<String> options,
  ) {
    final l10n = context.l10n;
    final speakableText = _resolveListeningText(exercise);
    final isDictation = isListeningDictationExercise(exercise);
    final isTranslationListening = isListeningTranslationExercise(exercise);
    final synth = widget.speechSynthesizer;
    final systemLabel = synth is MultiEngineSpeechSynthesizer
        ? synth.describeEngine(TtsEngineKind.system)
        : l10n.ttsModelSystemShort;
    final neuralLabel = synth is MultiEngineSpeechSynthesizer
        ? synth.describeEngine(TtsEngineKind.neural)
        : l10n.ttsModelNeuralShort;
    final downloadProgress = _neuralDownloadProgress;
    final ttsError = _ttsErrorMessage;
    final skipCallback = widget.onSkipExerciseType;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmbientColorWashCard(
          cluster: SemanticCluster.mint,
          borderRadius: AppRadii.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _AudioActionButton(
                      icon: AppIcons.speakerHigh,
                      label: systemLabel,
                      cluster: SemanticCluster.mint,
                      isActive:
                          _playingEngine == TtsEngineKind.system &&
                          _playingRate == 1.0,
                      onPressed: () => unawaited(
                        _playListeningAudio(
                          speakableText,
                          engine: TtsEngineKind.system,
                          rate: 1.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AudioActionButton(
                      icon: AppIcons.speakerHigh,
                      label: neuralLabel,
                      cluster: SemanticCluster.sky,
                      isActive:
                          _playingEngine == TtsEngineKind.neural &&
                          _playingRate == 1.0,
                      onPressed: () => unawaited(
                        _playListeningAudio(
                          speakableText,
                          engine: TtsEngineKind.neural,
                          rate: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (downloadProgress != null) ...[
                const SizedBox(height: 10),
                Text(
                  l10n.ttsModelDownloading((downloadProgress * 100).round()),
                  textAlign: TextAlign.center,
                  style: AppTypography.meta.copyWith(
                    color: SemanticCluster.sky.accent,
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
                const SizedBox(height: 12),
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
                    child: Text(speakableText, style: AppTypography.body),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  _AudioActionButton(
                    label: l10n.lessonPlayAudioSlow,
                    cluster: SemanticCluster.mint,
                    isActive: _playingRate == 0.6,
                    isSecondary: true,
                    onPressed: () => unawaited(
                      _playListeningAudio(
                        speakableText,
                        engine: _lastSelectedEngine,
                        rate: 0.6,
                      ),
                    ),
                  ),
                  if (isTranslationListening && !_isAudioTextRevealed)
                    SecondaryGhostPillButton(
                      label: l10n.lessonShowAudioText,
                      onPressed: () => setState(() {
                        _isAudioTextRevealed = true;
                      }),
                    )
                  else if (!isTranslationListening && skipCallback != null)
                    SecondaryGhostPillButton(
                      label: l10n.lessonCantListenNow,
                      onPressed: widget.isEnabled
                          ? () => unawaited(skipCallback())
                          : null,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (isDictation)
          BorderlessAuraTextField(
            controller: _textController,
            enabled: widget.isEnabled,
            hintText: l10n.lessonAnswerInputHint,
            cluster: SemanticCluster.mint,
            backgroundGlyph: SemanticGlyphShape.cloud,
            animateFlip: true,
            onChanged: widget.onAnswerChanged,
          )
        else
          _OptionListInput(
            options: options,
            selectedOption: widget.currentAnswer,
            cluster: SemanticCluster.mint,
            isEnabled: widget.isEnabled,
            onSelected: widget.onAnswerChanged,
          ),
      ],
    );
  }

  String _resolveListeningText(ExerciseDomainModel exercise) =>
      resolveSpeakableText(exercise) ?? exercise.question;

  Future<void> _playListeningAudio(
    String text, {
    required TtsEngineKind engine,
    required double rate,
  }) async {
    final generation = ++_playGeneration;
    if (_playingRate != null || _playingEngine != null) {
      await widget.speechSynthesizer.stop();
      if (!mounted || generation != _playGeneration) {
        return;
      }
    }
    if (mounted) {
      setState(() {
        _lastSelectedEngine = engine;
        _playingEngine = engine;
        _playingRate = rate;
        _ttsErrorMessage = null;
        if (engine != TtsEngineKind.neural) {
          _neuralDownloadProgress = null;
        }
      });
    }
    try {
      final synth = widget.speechSynthesizer;
      if (synth is MultiEngineSpeechSynthesizer) {
        await synth.speakWithEngine(
          text,
          engine: engine,
          rate: rate,
          onDownloadProgress: engine == TtsEngineKind.neural
              ? (progress) {
                  if (!mounted || generation != _playGeneration) {
                    return;
                  }
                  setState(() {
                    _neuralDownloadProgress = progress >= 1.0 ? null : progress;
                  });
                }
              : null,
        );
      } else {
        await synth.speak(text, rate: rate);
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
    } finally {
      if (mounted && generation == _playGeneration) {
        setState(() {
          _playingRate = null;
          _playingEngine = null;
          _neuralDownloadProgress = null;
        });
      }
    }
  }

  Widget _buildTranslation(BuildContext context, ExerciseDomainModel exercise) {
    final sentence = exercise.sentence?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sentence != null &&
            sentence.isNotEmpty &&
            sentence != exercise.question) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfacePrimary,
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(sentence, style: AppTypography.h2),
            ),
          ),
          const SizedBox(height: 16),
        ],
        BorderlessAuraTextField(
          controller: _textController,
          enabled: widget.isEnabled,
          hintText: context.l10n.lessonAnswerInputHint,
          backgroundGlyph: SemanticGlyphShape.squircle,
          animateFlip: true,
          onChanged: widget.onAnswerChanged,
        ),
      ],
    );
  }

  Widget _buildSpeaking(BuildContext context, ExerciseDomainModel exercise) {
    final l10n = context.l10n;
    final targetPhrase = LessonCubit.resolveExpectedSpeechPhrase(exercise);
    final micAvailable = _micAvailable ?? true;
    final micAction = widget.isEnabled
        ? (_isListeningMic ? _stopSpeechCapture : _startSpeechCapture)
        : null;
    final micLabel = _isListeningMic
        ? l10n.lessonMicStop
        : l10n.lessonMicRecord;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (targetPhrase.isNotEmpty) ...[
          _PromptSurfaceCard(text: targetPhrase, cluster: SemanticCluster.mint),
          const SizedBox(height: 16),
        ],
        if (_micPermissionDenied) ...[
          AmbientColorWashCard(
            cluster: SemanticCluster.amber,
            borderRadius: AppRadii.actionRow,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        AppIcons.warningCircle,
                        size: 18,
                        color: SemanticCluster.amber.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _micPermissionPermanentlyDenied
                            ? l10n.lessonMicPermissionPermanentlyDeniedHint
                            : l10n.lessonMicPermissionDeniedHint,
                        style: AppTypography.body.copyWith(
                          color: SemanticCluster.amber.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_micPermissionPermanentlyDenied) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SecondaryGhostPillButton(
                      label: l10n.lessonMicOpenSettingsButton,
                      onPressed: () => unawaited(
                        HybridSpeechRecognizer.openPermissionSettings(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (widget.isSilenceForgivenessActive) ...[
          AmbientColorWashCard(
            cluster: SemanticCluster.amber,
            borderRadius: AppRadii.actionRow,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    AppIcons.warningCircle,
                    size: 18,
                    color: SemanticCluster.amber.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.lessonSilenceRetryHint,
                    style: AppTypography.body.copyWith(
                      color: SemanticCluster.amber.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (micAvailable)
          _AudioActionButton(
            icon: _isListeningMic ? AppIcons.stop : AppIcons.microphone,
            label: micLabel,
            cluster: SemanticCluster.coral,
            isActive: _isListeningMic,
            onPressed: micAction,
          )
        else
          AmbientColorWashCard(
            cluster: SemanticCluster.amber,
            borderRadius: AppRadii.actionRow,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  AppIcons.warningCircle,
                  size: 18,
                  color: SemanticCluster.amber.accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.lessonMicUnavailableStatus,
                    style: AppTypography.body.copyWith(
                      color: SemanticCluster.amber.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_isListeningMic) ...[
          const SizedBox(height: 8),
          Text(
            l10n.lessonMicListeningStatus,
            textAlign: TextAlign.center,
            style: AppTypography.meta.copyWith(
              color: SemanticCluster.coral.accent,
            ),
          ),
        ],
        if (kDebugMode) ...[
          const SizedBox(height: 10),
          Center(
            child: SecondaryGhostPillButton(
              label: l10n.lessonDebugSilenceButton,
              onPressed: widget.isEnabled
                  ? () => widget.onPronunciationCaptured(
                      widget.speechRecognizer.simulateSilence(),
                    )
                  : null,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(l10n.lessonSpeakingFallbackHint, style: AppTypography.meta),
        const SizedBox(height: 8),
        BorderlessAuraTextField(
          controller: _textController,
          enabled: widget.isEnabled,
          hintText: l10n.lessonAnswerInputHint,
          cluster: SemanticCluster.mint,
          backgroundGlyph: SemanticGlyphShape.flower,
          animateFlip: true,
          onChanged: widget.onAnswerChanged,
        ),
        if (widget.onSkipExerciseType case final skipCallback?) ...[
          const SizedBox(height: 14),
          Center(
            child: SecondaryGhostPillButton(
              label: l10n.lessonCantSpeakNow,
              onPressed: widget.isEnabled
                  ? () => unawaited(skipCallback())
                  : null,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _startSpeechCapture() async {
    if (_isListeningMic || !widget.isEnabled) {
      return;
    }
    setState(() {
      _isListeningMic = true;
      _micPermissionDenied = false;
      _micPermissionPermanentlyDenied = false;
    });
    final capture = await widget.speechRecognizer.listen();
    if (!mounted) {
      return;
    }
    setState(() {
      _isListeningMic = false;
      _micPermissionDenied = capture.isPermissionDenied;
      _micPermissionPermanentlyDenied = capture.isPermissionPermanentlyDenied;
    });
    if (capture.isPermissionDenied) {
      return;
    }
    if (widget.isEnabled) {
      await widget.onPronunciationCaptured(capture);
    }
  }

  void _onMultiOptionToggle(int index, List<String> options) {
    if (!widget.isEnabled) {
      return;
    }
    setState(() {
      if (!_selectedMultiIndices.add(index)) {
        _selectedMultiIndices.remove(index);
      }
    });
    widget.onAnswerChanged(
      [
        for (var i = 0; i < options.length; i++)
          if (_selectedMultiIndices.contains(i)) options[i],
      ].join(', '),
    );
  }

  Future<void> _stopSpeechCapture() async {
    await widget.speechRecognizer.stop();
    if (!mounted) {
      return;
    }
    setState(() {
      _isListeningMic = false;
    });
  }
}

final class const _AudioActionButton({
  required final String label,
  required final SemanticCluster cluster,
  required final bool isActive,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool isSecondary = false,
}) extends StatefulWidget {
  @override
  State<_AudioActionButton> createState() => _AudioActionButtonState();
}

final class _AudioActionButtonState()
    extends State<_AudioActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _disableAnimations = false;

  void _syncAnimation() {
    if (widget.isActive && !_disableAnimations) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _AudioActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncAnimation();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final icon = widget.icon;
    final foreground = widget.isActive
        ? widget.cluster.accent
        : (enabled ? AppColors.inkPrimary : AppColors.inkTertiary);
    final background = widget.isActive
        ? widget.cluster.chipFill
        : (widget.isSecondary
              ? Colors.transparent
              : AppColors.surfaceAmbientButton);
    final side = widget.isActive
        ? BorderSide(color: widget.cluster.accent, width: 1.5)
        : (widget.isSecondary
              ? const BorderSide(color: AppColors.borderGhost)
              : BorderSide.none);

    final button = Semantics(
      button: true,
      enabled: enabled,
      toggled: widget.isActive,
      label: widget.label,
      child: SizedBox(
        width: widget.isSecondary ? null : double.infinity,
        height: widget.isSecondary ? 44 : 56,
        child: Material(
          color: background,
          shape: StadiumBorder(side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: widget.onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.isSecondary ? 20 : 24,
              ),
              child: Row(
                mainAxisSize: widget.isSecondary
                    ? MainAxisSize.min
                    : MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: foreground),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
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

    if (!widget.isActive || _disableAnimations) {
      return button;
    }

    return AnimatedBuilder(
      animation: _pulseController,
      child: button,
      builder: (context, child) {
        final scale =
            1.0 + (0.025 * Curves.easeInOut.transform(_pulseController.value));
        return Transform.scale(scale: scale, child: child);
      },
    );
  }
}

final class const _PromptSurfaceCard({
  required final String text,
  required final SemanticCluster cluster,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: AmbientColorWashCard(
      cluster: cluster,
      borderRadius: AppRadii.card,
      child: Text(text, style: AppTypography.h2),
    ),
  );
}

final class const _OptionListInput({
  required final List<String> options,
  required final String selectedOption,
  required final SemanticCluster cluster,
  required final bool isEnabled,
  required final ValueChanged<String> onSelected,
  final bool multiSelect = false,
  final Set<int> selectedIndices = const <int>{},
  final ValueChanged<int>? onMultiToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (multiSelect) {
      final toggle = onMultiToggle;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < options.length; i++)
            EditorialFilterChip(
              label: options[i],
              selected: selectedIndices.contains(i),
              cluster: cluster,
              onTap: isEnabled && toggle != null ? () => toggle(i) : null,
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          EditorialChoiceRow(
            label: options[i],
            selected: selectedOption == options[i],
            onTap: isEnabled ? () => onSelected(options[i]) : null,
          ),
        ],
      ],
    );
  }
}

final class const _PairTile({
  required final String label,
  required final bool isMatched,
  required final bool isSelected,
  required final bool isEnabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color textColor;
    final Color borderColor;
    if (isMatched) {
      bgColor = SemanticCluster.mint.chipFill;
      textColor = SemanticCluster.mint.accent;
      borderColor = Colors.transparent;
    } else if (isSelected) {
      bgColor = SemanticCluster.sky.chipFill;
      textColor = SemanticCluster.sky.accent;
      borderColor = SemanticCluster.sky.accent;
    } else {
      bgColor = AppColors.surfaceSecondary;
      textColor = AppColors.inkPrimary;
      borderColor = AppColors.borderChip;
    }

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: isEnabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isEnabled ? onTap : null,
        child: AnimatedContainer(
          duration: AppMotion.chipTransition,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppRadii.actionRow),
            border: Border.all(color: borderColor),
          ),
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.rowTitle.copyWith(color: textColor),
            ),
          ),
        ),
      ),
    );
  }
}
