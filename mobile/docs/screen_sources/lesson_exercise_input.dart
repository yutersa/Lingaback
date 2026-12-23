import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_cubit.dart';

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
  super.key,
}) extends StatefulWidget {
  @override
  State<LessonExerciseInput> createState() => _LessonExerciseInputState();
}

final class _LessonExerciseInputState() extends State<LessonExerciseInput> {
  final TextEditingController _textController = TextEditingController();
  final List<int> _selectedWordIndices = <int>[];
  final Map<String, String> _matchedPairs = <String, String>{};
  List<String> _rightColumnValues = const <String>[];
  String? _selectedLeftPair;
  String? _selectedRightPair;
  bool? _micAvailable;
  bool _isListeningMic = false;
  bool _isPlayingAudio = false;

  @override
  void initState() {
    super.initState();
    _syncExerciseState(resetCollections: true);
  }

  @override
  void didUpdateWidget(covariant LessonExerciseInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      if (_isPlayingAudio) {
        _isPlayingAudio = false;
        unawaited(widget.speechSynthesizer.stop());
      }
      if (_isListeningMic) {
        _isListeningMic = false;
        unawaited(widget.speechRecognizer.stop());
      }
      _syncExerciseState(resetCollections: true);
    } else if (_textController.text != widget.currentAnswer) {
      _textController.value = TextEditingValue(
        text: widget.currentAnswer,
        selection: TextSelection.collapsed(offset: widget.currentAnswer.length),
      );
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
    _matchedPairs.clear();
    _selectedLeftPair = null;
    _selectedRightPair = null;
    _rightColumnValues = _buildRightColumnValues(widget.exercise.pairs);
    _micAvailable = null;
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
    if (_isPlayingAudio) {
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
                multiSelect: exercise.selectionMode == 'multiple',
                isEnabled: widget.isEnabled,
                onSelected: widget.onAnswerChanged,
              )
            : _TextAnswerField(
                controller: _textController,
                isEnabled: widget.isEnabled,
                hintText: context.l10n.lessonAnswerInputHint,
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
          isEnabled: widget.isEnabled,
          onSelected: widget.onAnswerChanged,
        );
      }
      return _TextAnswerField(
        controller: _textController,
        isEnabled: widget.isEnabled,
        hintText: context.l10n.lessonAnswerInputHint,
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
                style: AppTypography.caption,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.lessonMatchingPairsProgress(
                _matchedPairs.length,
                pairs.length,
              ),
              style: AppTypography.tabular(AppTypography.caption),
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
      return _TextAnswerField(
        controller: _textController,
        isEnabled: widget.isEnabled,
        hintText: context.l10n.lessonAnswerInputHint,
        onChanged: widget.onAnswerChanged,
      );
    }

    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.lessonWordOrderHint,
                style: AppTypography.caption,
              ),
            ),
            if (_selectedWordIndices.isNotEmpty && widget.isEnabled)
              TextButton.icon(
                onPressed: () {
                  setState(_selectedWordIndices.clear);
                  widget.onAnswerChanged('');
                },
                icon: const Icon(AppIcons.arrowCounterClockwise, size: 16),
                label: Text(l10n.lessonWordOrderClear),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfacePrimary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: _selectedWordIndices.isEmpty
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.lessonWordOrderHint,
                    style: AppTypography.body.copyWith(
                      color: AppColors.inkTertiary,
                    ),
                  ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final index in _selectedWordIndices)
                      _WordBankChip(
                        label: wordPool[index],
                        isSelectedInTray: true,
                        isEnabled: widget.isEnabled,
                        onTap: () {
                          setState(() {
                            _selectedWordIndices.remove(index);
                          });
                          widget.onAnswerChanged(
                            _selectedWordIndices
                                .map((i) => wordPool[i])
                                .join(' '),
                          );
                        },
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < wordPool.length; i++)
              _WordBankChip(
                label: wordPool[i],
                isSelectedInTray: false,
                isUsed: _selectedWordIndices.contains(i),
                isEnabled: widget.isEnabled,
                onTap: () {
                  setState(() {
                    _selectedWordIndices.add(i);
                  });
                  widget.onAnswerChanged(
                    _selectedWordIndices.map((idx) => wordPool[idx]).join(' '),
                  );
                },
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sentence != null && sentence.isNotEmpty) ...[
          _PromptSurfaceCard(text: sentence),
          const SizedBox(height: 16),
        ],
        _TextAnswerField(
          controller: _textController,
          isEnabled: widget.isEnabled,
          hintText: l10n.lessonFillBlankHint,
          onChanged: widget.onAnswerChanged,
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
                  selected: widget.currentAnswer == option,
                  label: Text(
                    option,
                    style: AppTypography.bodyStrong.copyWith(
                      color: widget.currentAnswer == option
                          ? AppColors.surfacePrimary
                          : AppColors.inkPrimary,
                    ),
                  ),
                  onSelected: widget.isEnabled
                      ? (_) {
                          _textController.value = TextEditingValue(
                            text: option,
                            selection: TextSelection.collapsed(
                              offset: option.length,
                            ),
                          );
                          widget.onAnswerChanged(option);
                        }
                      : null,
                ),
            ],
          ),
        ],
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
    final loweredQuestion = exercise.question.toLowerCase();
    final isDictation =
        options.isEmpty ||
        loweredQuestion.startsWith('type') ||
        loweredQuestion.contains('dictat') ||
        loweredQuestion.contains('введ') ||
        loweredQuestion.contains('напиш');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _playListeningAudio(speakableText, rate: 1.0),
                icon: const Icon(AppIcons.speakerHigh, size: 20),
                label: Text(l10n.lessonPlayAudioNormal),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _playListeningAudio(speakableText, rate: 0.6),
                icon: const Icon(AppIcons.speakerHigh, size: 20),
                label: Text(l10n.lessonPlayAudioSlow),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (isDictation)
          _TextAnswerField(
            controller: _textController,
            isEnabled: widget.isEnabled,
            hintText: l10n.lessonAnswerInputHint,
            onChanged: widget.onAnswerChanged,
          )
        else
          _OptionListInput(
            options: options,
            selectedOption: widget.currentAnswer,
            isEnabled: widget.isEnabled,
            onSelected: widget.onAnswerChanged,
          ),
      ],
    );
  }

  String _resolveListeningText(ExerciseDomainModel exercise) =>
      resolveSpeakableText(exercise) ?? exercise.question;

  Future<void> _playListeningAudio(String text, {required double rate}) async {
    _isPlayingAudio = true;
    await widget.speechSynthesizer.speak(text, rate: rate);
    if (mounted) {
      _isPlayingAudio = false;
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
          _PromptSurfaceCard(text: sentence),
          const SizedBox(height: 16),
        ],
        _TextAnswerField(
          controller: _textController,
          isEnabled: widget.isEnabled,
          hintText: context.l10n.lessonAnswerInputHint,
          maxLines: 3,
          onChanged: widget.onAnswerChanged,
        ),
      ],
    );
  }

  Widget _buildSpeaking(BuildContext context, ExerciseDomainModel exercise) {
    final l10n = context.l10n;
    final targetPhrase = LessonCubit.resolveExpectedSpeechPhrase(exercise);
    final micAvailable = _micAvailable ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (targetPhrase.isNotEmpty) ...[
          _PromptSurfaceCard(text: targetPhrase),
          const SizedBox(height: 16),
        ],
        if (widget.isSilenceForgivenessActive) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warningTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warning),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    AppIcons.warningCircle,
                    size: 18,
                    color: AppColors.warning,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.lessonSilenceRetryHint,
                    style: AppTypography.body.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (micAvailable)
          OutlinedButton.icon(
            onPressed: widget.isEnabled
                ? (_isListeningMic ? _stopSpeechCapture : _startSpeechCapture)
                : null,
            icon: Icon(
              _isListeningMic ? AppIcons.stop : AppIcons.microphone,
              size: 20,
              color: _isListeningMic
                  ? AppColors.accentCrimson
                  : AppColors.inkPrimary,
            ),
            label: Text(
              _isListeningMic ? l10n.lessonMicStop : l10n.lessonMicRecord,
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Row(
              children: [
                const Icon(
                  AppIcons.microphoneSlash,
                  size: 18,
                  color: AppColors.inkSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.lessonMicUnavailableStatus,
                    style: AppTypography.caption,
                  ),
                ),
              ],
            ),
          ),
        if (_isListeningMic) ...[
          const SizedBox(height: 8),
          Text(
            l10n.lessonMicListeningStatus,
            style: AppTypography.caption.copyWith(
              color: AppColors.accentCrimson,
            ),
          ),
        ],
        if (kDebugMode) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: widget.isEnabled
                ? () => widget.onPronunciationCaptured(
                    widget.speechRecognizer.simulateSilence(),
                  )
                : null,
            child: Text(l10n.lessonDebugSilenceButton),
          ),
        ],
        const SizedBox(height: 16),
        Text(l10n.lessonSpeakingFallbackHint, style: AppTypography.caption),
        const SizedBox(height: 8),
        _TextAnswerField(
          controller: _textController,
          isEnabled: widget.isEnabled,
          hintText: l10n.lessonAnswerInputHint,
          onChanged: widget.onAnswerChanged,
        ),
      ],
    );
  }

  Future<void> _startSpeechCapture() async {
    if (_isListeningMic || !widget.isEnabled) {
      return;
    }
    setState(() {
      _isListeningMic = true;
    });
    final capture = await widget.speechRecognizer.listen();
    if (!mounted) {
      return;
    }
    setState(() {
      _isListeningMic = false;
    });
    if (widget.isEnabled) {
      await widget.onPronunciationCaptured(capture);
    }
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

final class const _PromptSurfaceCard({required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.borderHairline),
    ),
    child: Text(text, style: AppTypography.sectionTitle),
  );
}

final class const _TextAnswerField({
  required final TextEditingController controller,
  required final bool isEnabled,
  required final String hintText,
  required final ValueChanged<String> onChanged,
  final int maxLines = 1,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: isEnabled,
    maxLines: maxLines,
    maxLength: 500,
    style: AppTypography.body,
    decoration: InputDecoration(hintText: hintText, counterText: ''),
    onChanged: onChanged,
  );
}

final class const _OptionListInput({
  required final List<String> options,
  required final String selectedOption,
  final bool multiSelect = false,
  required final bool isEnabled,
  required final ValueChanged<String> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selectedSet = multiSelect
        ? {
            for (final part in selectedOption.split(','))
              if (part.trim().isNotEmpty) part.trim(),
          }
        : <String>{selectedOption};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _OptionTile(
            label: options[i],
            isSelected: selectedSet.contains(options[i]),
            isEnabled: isEnabled,
            onTap: () {
              if (!multiSelect) {
                onSelected(options[i]);
                return;
              }
              final next = Set<String>.of(selectedSet);
              if (!next.add(options[i])) {
                next.remove(options[i]);
              }
              onSelected(
                [
                  for (final opt in options)
                    if (next.contains(opt)) opt,
                ].join(', '),
              );
            },
          ),
        ],
      ],
    );
  }
}

final class const _OptionTile({
  required final String label,
  required final bool isSelected,
  required final bool isEnabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    color: isSelected ? AppColors.surfaceSecondary : AppColors.surfacePrimary,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: isSelected ? AppColors.inkPrimary : AppColors.borderHairline,
        width: isSelected ? 1.5 : 1,
      ),
    ),
    child: InkWell(
      onTap: isEnabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: isSelected
                      ? AppTypography.bodyStrong
                      : AppTypography.body,
                ),
              ),
              if (isSelected)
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
  );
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
    final Color borderColor;
    final Color textColor;
    if (isMatched) {
      bgColor = AppColors.successTint;
      borderColor = AppColors.success;
      textColor = AppColors.success;
    } else if (isSelected) {
      bgColor = AppColors.surfaceSecondary;
      borderColor = AppColors.inkPrimary;
      textColor = AppColors.inkPrimary;
    } else {
      bgColor = AppColors.surfacePrimary;
      borderColor = AppColors.borderHairline;
      textColor = AppColors.inkPrimary;
    }

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: isSelected ? 1.5 : 1),
      ),
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.bodyStrong.copyWith(color: textColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _WordBankChip({
  required final String label,
  required final bool isSelectedInTray,
  required final bool isEnabled,
  required final VoidCallback onTap,
  final bool isUsed = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final activeTap = isEnabled && !isUsed;
    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    if (isUsed) {
      bgColor = AppColors.surfaceSecondary;
      borderColor = AppColors.borderHairline;
      textColor = AppColors.inkTertiary;
    } else if (isSelectedInTray) {
      bgColor = AppColors.surfaceSecondary;
      borderColor = AppColors.inkPrimary;
      textColor = AppColors.inkPrimary;
    } else {
      bgColor = AppColors.surfacePrimary;
      borderColor = AppColors.borderHairline;
      textColor = AppColors.inkPrimary;
    }

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: activeTap ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTypography.bodyStrong.copyWith(color: textColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
