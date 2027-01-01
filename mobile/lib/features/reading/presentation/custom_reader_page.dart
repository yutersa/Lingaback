import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/reading/domain/custom_reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_text_utils.dart';
import 'package:yazykoved_mobile/features/reading/presentation/custom_reader_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/custom_reader_state.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/widgets/vocab_translation_suggestions.dart';

final class const CustomReaderPage({
  final SpeechSynthesizer? speechSynthesizer,
  final VocabRepository? vocabRepository,
  final VocabLookupRepository? vocabLookupRepository,
  final UuidV7? uuidV7,
  super.key,
}) extends StatefulWidget {
  @override
  State<CustomReaderPage> createState() => _CustomReaderPageState();
}

final class _CustomReaderPageState() extends State<CustomReaderPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();

  SpeechSynthesizer? _activeSpeechSynthesizer;
  int? _playingParagraphIndex;
  int _audioGeneration = 0;
  bool _isSlowSpeed = false;
  String? _savedWordNotice;
  Timer? _savedNoticeTimer;

  SpeechSynthesizer? _resolveSpeechSynthesizer() {
    if (widget.speechSynthesizer case final synth?) {
      return synth;
    }
    try {
      return context.read<SpeechSynthesizer>();
    } on Object {
      return null;
    }
  }

  VocabRepository? _resolveVocabRepository() {
    if (widget.vocabRepository case final repo?) {
      return repo;
    }
    try {
      return context.read<VocabRepository>();
    } on Object {
      return null;
    }
  }

  VocabLookupRepository? _resolveVocabLookupRepository() {
    if (widget.vocabLookupRepository case final repo?) {
      return repo;
    }
    try {
      return context.read<VocabLookupRepository>();
    } on Object {
      return null;
    }
  }

  UuidV7 _resolveUuidV7() {
    if (widget.uuidV7 case final generator?) {
      return generator;
    }
    try {
      return context.read<UuidV7>();
    } on Object {
      return UuidV7();
    }
  }

  @override
  void dispose() {
    _savedNoticeTimer?.cancel();
    _stopParagraphAudio(updateState: false);
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _stopParagraphAudio({bool updateState = true}) {
    _audioGeneration++;
    final synth = _activeSpeechSynthesizer ?? widget.speechSynthesizer;
    if (synth != null) {
      unawaited(synth.stop());
    }
    if (updateState && _playingParagraphIndex != null && mounted) {
      setState(() {
        _playingParagraphIndex = null;
      });
    } else {
      _playingParagraphIndex = null;
    }
  }

  Future<void> _speakWithPreferredEngine(
    SpeechSynthesizer synth,
    String text, {
    double rate = 1.0,
  }) async {
    if (synth case final MultiEngineSpeechSynthesizer multi) {
      var neuralReady = false;
      try {
        neuralReady = await multi.isNeuralModelReady();
      } on Object {
        neuralReady = false;
      }
      if (neuralReady) {
        try {
          await multi.speakWithEngine(
            text,
            engine: TtsEngineKind.neural,
            rate: rate,
          );
          return;
        } on Object {
          try {
            await multi.speakWithEngine(
              text,
              engine: TtsEngineKind.system,
              rate: rate,
            );
            return;
          } on Object {
            await Future<void>.value();
          }
        }
      }
    }
    try {
      await synth.speak(text, rate: rate);
    } on Object {
      await Future<void>.value();
    }
  }

  Future<void> _toggleParagraphAudio(int index, String paragraphText) async {
    final synth = _resolveSpeechSynthesizer();
    if (synth == null) {
      return;
    }
    _activeSpeechSynthesizer = synth;
    if (_playingParagraphIndex == index) {
      _stopParagraphAudio();
      return;
    }
    final generation = ++_audioGeneration;
    setState(() {
      _playingParagraphIndex = index;
    });
    await synth.stop();
    if (!mounted || generation != _audioGeneration) {
      return;
    }
    await _speakWithPreferredEngine(
      synth,
      paragraphText,
      rate: _isSlowSpeed ? 0.6 : 1.0,
    );
    if (mounted &&
        generation == _audioGeneration &&
        _playingParagraphIndex == index) {
      setState(() {
        _playingParagraphIndex = null;
      });
    }
  }

  void _toggleSlowSpeed() {
    AppHaptics.selection();
    setState(() {
      _isSlowSpeed = !_isSlowSpeed;
    });
  }

  void _showSavedWordNotice(String word) {
    _savedNoticeTimer?.cancel();
    setState(() {
      _savedWordNotice = context.l10n.readingWordSavedNotice(word);
    });
    _savedNoticeTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _savedWordNotice = null;
      });
    });
  }

  Future<void> _handlePaste() async {
    AppHaptics.lightTap();
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final pasted = data?.text;
      if (!mounted || pasted == null || pasted.isEmpty) {
        return;
      }
      _bodyController.value = TextEditingValue(
        text: pasted,
        selection: TextSelection.collapsed(offset: pasted.length),
      );
      context.read<CustomReaderCubit>().clearEmptyTextError();
    } on Object {
      return;
    }
  }

  void _handleClear() {
    AppHaptics.lightTap();
    _titleController.clear();
    _bodyController.clear();
    context.read<CustomReaderCubit>().startNewDraft();
  }

  Future<void> _handleOpenText() async {
    final cubit = context.read<CustomReaderCubit>();
    final opened = await cubit.openText(
      title: _titleController.text,
      bodyText: _bodyController.text,
    );
    if (!mounted) {
      return;
    }
    if (opened) {
      AppHaptics.success();
    } else {
      AppHaptics.error();
    }
  }

  void _handleOpenDocument(CustomReadingDocument doc) {
    AppHaptics.lightTap();
    _stopParagraphAudio();
    _titleController.text = doc.title;
    _bodyController.text = doc.bodyText;
    context.read<CustomReaderCubit>().openDocument(doc);
  }

  void _handleEnterEditMode(CustomReadingDocument doc) {
    AppHaptics.lightTap();
    _stopParagraphAudio();
    _titleController.text = doc.title;
    _bodyController.text = doc.bodyText;
    context.read<CustomReaderCubit>().enterEditMode();
  }

  Future<void> _handleDeleteDocument(String id) async {
    AppHaptics.lightTap();
    final cubit = context.read<CustomReaderCubit>();
    if (cubit.state.activeDocument?.id == id) {
      _stopParagraphAudio();
      _titleController.clear();
      _bodyController.clear();
    }
    await cubit.deleteDocument(id);
  }

  Future<void> _handleTapWord(String word, String contextSentence) async {
    final vocabRepo = _resolveVocabRepository();
    if (vocabRepo == null) {
      return;
    }
    AppHaptics.selection();
    final synth = _resolveSpeechSynthesizer();
    final lookupRepo = _resolveVocabLookupRepository();
    final uuidV7 = _resolveUuidV7();
    final savedWord = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      barrierColor: AppColors.scrimBarrier,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.modal),
        ),
      ),
      builder: (_) => _CustomTapToSaveWordSheet(
        initialWord: word,
        initialContextSentence: contextSentence,
        speechSynthesizer: synth,
        vocabRepository: vocabRepo,
        vocabLookupRepository: lookupRepo,
        uuidV7: uuidV7,
        onSpeakWord: synth == null
            ? null
            : (spoken) => unawaited(_speakWithPreferredEngine(synth, spoken)),
      ),
    );
    if (savedWord != null && savedWord.isNotEmpty && mounted) {
      AppHaptics.success();
      _showSavedWordNotice(savedWord);
    }
  }

  void _handleBack(CustomReaderState state) {
    _stopParagraphAudio();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    try {
      context.go(AppRoutes.reading);
    } on Object {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasSpeech = _resolveSpeechSynthesizer() != null;

    return BlocBuilder<CustomReaderCubit, CustomReaderState>(
      builder: (context, state) {
        final activeDoc = state.activeDocument;
        final inReaderMode = !state.isEditing && activeDoc != null;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Row(
                    children: [
                      DarkUtilityIconButton(
                        icon: AppIcons.arrowLeft,
                        size: 42,
                        tooltip: l10n.readingBackTooltip,
                        semanticsLabel: l10n.readingBackTooltip,
                        onPressed: () => _handleBack(state),
                      ),
                      const Spacer(),
                      if (inReaderMode) ...[
                        if (hasSpeech) ...[
                          _SpeedTogglePill(
                            label: l10n.lessonPlayAudioSlowSpeed,
                            active: _isSlowSpeed,
                            onTap: _toggleSlowSpeed,
                          ),
                          const SizedBox(width: 8),
                        ],
                        DarkUtilityIconButton(
                          icon: AppIcons.notePencil,
                          size: 42,
                          tooltip: l10n.readingCustomEditButton,
                          semanticsLabel: l10n.readingCustomEditButton,
                          onPressed: () => _handleEnterEditMode(activeDoc),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_savedWordNotice case final notice?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: _InlineSavedBanner(
                      message: notice,
                      closeLabel: l10n.actionClose,
                      onDismiss: () {
                        _savedNoticeTimer?.cancel();
                        setState(() {
                          _savedWordNotice = null;
                        });
                      },
                    ),
                  ),
                Expanded(
                  child: state.isLoading
                      ? const EditorialLoadingState(
                          cluster: SemanticCluster.sky,
                          shape: SemanticGlyphShape.roundedHexagon,
                        )
                      : inReaderMode
                      ? _buildReaderBody(
                          context,
                          document: activeDoc,
                          hasSpeech: hasSpeech,
                        )
                      : _buildEditorBody(context, state),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEditorBody(BuildContext context, CustomReaderState state) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(l10n.readingCustomPageTitle, style: AppTypography.h1),
        const SizedBox(height: 8),
        Text(
          l10n.readingCustomImportCardSubtitle,
          style: AppTypography.subtitle,
        ),
        const SizedBox(height: 20),
        EditorialTextField(
          controller: _titleController,
          hintText: l10n.readingCustomTitleHint,
          textInputAction: TextInputAction.next,
          cluster: SemanticCluster.sky,
        ),
        const SizedBox(height: 12),
        EditorialTextField(
          controller: _bodyController,
          hintText: l10n.readingCustomBodyHint,
          errorText: state.showEmptyTextError
              ? l10n.readingCustomEmptyTextError
              : null,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          cluster: SemanticCluster.sky,
          onChanged: (_) =>
              context.read<CustomReaderCubit>().clearEmptyTextError(),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _MatteActionPill(
              icon: AppIcons.clipboardText,
              label: l10n.readingCustomPasteButton,
              onPressed: () => unawaited(_handlePaste()),
            ),
            const SizedBox(width: 10),
            _MatteActionPill(
              icon: AppIcons.x,
              label: l10n.readingCustomClearButton,
              onPressed: _handleClear,
            ),
          ],
        ),
        const SizedBox(height: 18),
        PrimaryPillButton(
          label: l10n.readingCustomStartReadingButton,
          margin: EdgeInsets.zero,
          onPressed: () => unawaited(_handleOpenText()),
        ),
        if (state.recentDocuments.isNotEmpty) ...[
          const SizedBox(height: 30),
          Text(l10n.readingCustomRecentTitle, style: AppTypography.h2),
          const SizedBox(height: 14),
          for (var i = 0; i < state.recentDocuments.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _RecentDocumentCard(
              document: state.recentDocuments[i],
              onTap: () => _handleOpenDocument(state.recentDocuments[i]),
              onDelete: () =>
                  unawaited(_handleDeleteDocument(state.recentDocuments[i].id)),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildReaderBody(
    BuildContext context, {
    required CustomReadingDocument document,
    required bool hasSpeech,
  }) {
    final l10n = context.l10n;
    final resolvedTitle = document.title.trim().isEmpty
        ? l10n.readingCustomUntitled
        : document.title.trim();
    final paragraphs = document.paragraphs;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        Text(resolvedTitle, style: AppTypography.h1),
        const SizedBox(height: 8),
        Text(
          l10n.readingCustomWordCount(document.wordCount),
          style: AppTypography.tabular(AppTypography.meta),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                AppIcons.textAa,
                size: 14,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l10n.readingTapWordHint, style: AppTypography.meta),
            ),
          ],
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < paragraphs.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _CustomParagraphCard(
            text: paragraphs[i],
            isPlaying: _playingParagraphIndex == i,
            showAudioButton: hasSpeech,
            onToggleAudio: hasSpeech
                ? () => unawaited(_toggleParagraphAudio(i, paragraphs[i]))
                : null,
            onTapWord: (word, sentence) =>
                unawaited(_handleTapWord(word, sentence)),
          ),
        ],
      ],
    );
  }
}

final class const _MatteActionPill({
  required final IconData icon,
  required final String label,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: AppColors.surfaceMattePill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: AppColors.inkPrimary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: AppTypography.link.copyWith(
                    color: AppColors.inkPrimary,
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

final class const _SpeedTogglePill({
  required final String label,
  required final bool active,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: active,
    label: label,
    child: Material(
      color: active ? SemanticCluster.sky.chipFill : AppColors.surfaceMattePill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTypography.tabular(AppTypography.meta).copyWith(
                  fontWeight: FontWeight.w600,
                  color: active
                      ? SemanticCluster.sky.accent
                      : AppColors.inkPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final class const _InlineSavedBanner({
  required final String message,
  required final String closeLabel,
  required final VoidCallback onDismiss,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(AppRadii.actionRow),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          Icon(
            AppIcons.checkCircle,
            size: 18,
            color: SemanticCluster.mint.accent,
          ),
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
          DarkUtilityIconButton(
            icon: AppIcons.x,
            size: 32,
            tooltip: closeLabel,
            semanticsLabel: closeLabel,
            onPressed: onDismiss,
          ),
        ],
      ),
    ),
  );
}

final class const _RecentDocumentCard({
  required final CustomReadingDocument document,
  required final VoidCallback onTap,
  required final VoidCallback onDelete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final resolvedTitle = document.title.trim().isEmpty
        ? l10n.readingCustomUntitled
        : document.title.trim();
    final preview = document.paragraphs.isEmpty
        ? ''
        : document.paragraphs.first;

    return Material(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      resolvedTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h2.copyWith(fontSize: 19),
                    ),
                    if (preview.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      l10n.readingCustomWordCount(document.wordCount),
                      style: AppTypography.tabular(AppTypography.meta),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              DarkUtilityIconButton(
                icon: AppIcons.trash,
                size: 38,
                outlined: true,
                tooltip: l10n.readingCustomDeleteAction,
                semanticsLabel: l10n.readingCustomDeleteAction,
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class const _CustomParagraphCard({
  required final String text,
  required final bool isPlaying,
  required final bool showAudioButton,
  required final VoidCallback? onToggleAudio,
  required final void Function(String word, String contextSentence) onTapWord,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bodyStyle = AppTypography.body.copyWith(height: 1.55);
    final interactiveText = _CustomInteractiveParagraphText(
      text: text,
      style: bodyStyle,
      onTapWord: onTapWord,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        child: showAudioButton
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: interactiveText),
                  const SizedBox(width: 10),
                  DarkUtilityIconButton(
                    icon: isPlaying ? AppIcons.stop : AppIcons.speakerHigh,
                    size: 36,
                    outlined: !isPlaying,
                    tooltip: isPlaying
                        ? l10n.readingStopAudio
                        : l10n.readingPlayParagraph,
                    semanticsLabel: isPlaying
                        ? l10n.readingStopAudio
                        : l10n.readingPlayParagraph,
                    onPressed: onToggleAudio,
                  ),
                ],
              )
            : interactiveText,
      ),
    );
  }
}

final class const _CustomInteractiveParagraphText({
  required final String text,
  required final TextStyle style,
  required final void Function(String word, String contextSentence) onTapWord,
}) extends StatefulWidget {
  @override
  State<_CustomInteractiveParagraphText> createState() =>
      _CustomInteractiveParagraphTextState();
}

final class _CustomInteractiveParagraphTextState()
    extends State<_CustomInteractiveParagraphText> {
  List<ReadingTextToken> _tokens = const <ReadingTextToken>[];
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  @override
  void initState() {
    super.initState();
    _rebuildTokens();
  }

  @override
  void didUpdateWidget(covariant _CustomInteractiveParagraphText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.onTapWord != widget.onTapWord) {
      _rebuildTokens();
    }
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  void _rebuildTokens() {
    _disposeRecognizers();
    _tokens = tokenizeReadingParagraph(widget.text);
    for (final token in _tokens) {
      if (!token.isWord) {
        continue;
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          final sentence = extractContextSentence(
            widget.text,
            token.start,
            token.end,
          );
          widget.onTapWord(token.text, sentence);
        };
      _recognizers.add(recognizer);
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var recognizerIndex = 0;
    final spans = <InlineSpan>[];
    for (final token in _tokens) {
      if (token.isWord && recognizerIndex < _recognizers.length) {
        spans.add(
          TextSpan(
            text: token.text,
            recognizer: _recognizers[recognizerIndex++],
          ),
        );
      } else {
        spans.add(TextSpan(text: token.text));
      }
    }
    return Text.rich(TextSpan(style: widget.style, children: spans));
  }
}

final class const _CustomTapToSaveWordSheet({
  required final String initialWord,
  required final String initialContextSentence,
  required final VocabRepository vocabRepository,
  required final UuidV7 uuidV7,
  final SpeechSynthesizer? speechSynthesizer,
  final VocabLookupRepository? vocabLookupRepository,
  final ValueChanged<String>? onSpeakWord,
}) extends StatefulWidget {
  @override
  State<_CustomTapToSaveWordSheet> createState() =>
      _CustomTapToSaveWordSheetState();
}

final class _CustomTapToSaveWordSheetState()
    extends State<_CustomTapToSaveWordSheet> {
  late final TextEditingController _wordController = TextEditingController(
    text: widget.initialWord,
  );
  late final TextEditingController _contextController = TextEditingController(
    text: widget.initialContextSentence.length > 500
        ? widget.initialContextSentence.substring(0, 500)
        : widget.initialContextSentence,
  );
  final TextEditingController _translationController = TextEditingController();
  bool _isSaving = false;
  String? _wordError;
  String? _translationError;
  String? _formError;
  String? _draftKey;
  String? _draftWord;
  String? _draftTranslation;
  String? _draftContext;
  Timer? _lookupDebounce;
  int _lookupGeneration = 0;
  VocabLookupResult? _lookupResult;
  bool _isLookingUp = false;
  bool _onlineSearchAttempted = false;

  @override
  void initState() {
    super.initState();
    final initialWord = widget.initialWord.trim();
    if (initialWord.isNotEmpty && widget.vocabLookupRepository != null) {
      _isLookingUp = true;
      unawaited(_runLookup(initialWord, notifyBeforeAwait: false));
    }
  }

  @override
  void dispose() {
    _lookupDebounce?.cancel();
    _wordController.dispose();
    _contextController.dispose();
    _translationController.dispose();
    super.dispose();
  }

  VocabLookupRepository? _resolveLookupRepository() {
    if (widget.vocabLookupRepository case final repo?) {
      return repo;
    }
    try {
      return context.read<VocabLookupRepository>();
    } on Object {
      return null;
    }
  }

  void _scheduleLookup(String rawWord) {
    _lookupDebounce?.cancel();
    final trimmed = rawWord.trim();
    if (trimmed.isEmpty) {
      _lookupGeneration++;
      if (_lookupResult != null || _isLookingUp || _onlineSearchAttempted) {
        setState(() {
          _lookupResult = null;
          _isLookingUp = false;
          _onlineSearchAttempted = false;
        });
      }
      return;
    }
    if (_resolveLookupRepository() == null) {
      return;
    }
    _lookupDebounce = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_runLookup(trimmed)),
    );
  }

  Future<void> _runLookup(
    String query, {
    bool includeOnline = false,
    bool notifyBeforeAwait = true,
  }) async {
    final repo = _resolveLookupRepository();
    if (repo == null) {
      return;
    }
    final generation = ++_lookupGeneration;
    if (notifyBeforeAwait && mounted) {
      setState(() {
        _isLookingUp = true;
        if (!includeOnline) {
          _onlineSearchAttempted = false;
        }
      });
    }
    final result = await repo.lookup(
      query: query,
      contextSentence: _contextController.text.trim(),
      includeOnline: includeOnline,
    );
    if (!mounted || generation != _lookupGeneration) {
      return;
    }
    setState(() {
      _isLookingUp = false;
      _lookupResult = result;
      if (includeOnline) {
        _onlineSearchAttempted = true;
      }
    });
  }

  void _handleToggleSuggestion(String translation) {
    final nextText = VocabTranslationSuggestions.toggleTranslationSelection(
      _translationController.text,
      translation,
    );
    _translationController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    setState(() {
      _translationError = null;
      _formError = null;
    });
  }

  bool get _hasRequiredFields =>
      _wordController.text.trim().isNotEmpty &&
      _translationController.text.trim().isNotEmpty;

  void _speakWord() {
    final text = _wordController.text.trim();
    if (text.isEmpty) {
      return;
    }
    final speakCallback = widget.onSpeakWord;
    if (speakCallback != null) {
      speakCallback(text);
      return;
    }
    final synth = widget.speechSynthesizer;
    if (synth != null) {
      unawaited(synth.speak(text));
    }
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }
    final l10n = context.l10n;
    final trimmedWord = _wordController.text.trim();
    final trimmedTranslation = _translationController.text.trim();
    final rawContext = _contextController.text.trim();
    final normalizedContext = rawContext.isNotEmpty
        ? (rawContext.length > 500 ? rawContext.substring(0, 500) : rawContext)
        : null;

    String? wordError;
    if (trimmedWord.isEmpty) {
      wordError = l10n.vocabValidationWordEmpty;
    } else if (trimmedWord.length > 120) {
      wordError = l10n.vocabValidationWordTooLong;
    }

    String? translationError;
    if (trimmedTranslation.isEmpty) {
      translationError = l10n.vocabValidationTranslationEmpty;
    } else if (trimmedTranslation.length > 200) {
      translationError = l10n.vocabValidationTranslationTooLong;
    }

    if (wordError != null || translationError != null) {
      setState(() {
        _wordError = wordError;
        _translationError = translationError;
        _formError = null;
      });
      return;
    }

    if (_draftKey == null ||
        _draftWord != trimmedWord ||
        _draftTranslation != trimmedTranslation ||
        _draftContext != normalizedContext) {
      _draftKey = widget.uuidV7.generate();
      _draftWord = trimmedWord;
      _draftTranslation = trimmedTranslation;
      _draftContext = normalizedContext;
    }

    setState(() {
      _isSaving = true;
      _wordError = null;
      _translationError = null;
      _formError = null;
    });

    final result = await widget.vocabRepository.addWord(
      word: trimmedWord,
      translation: trimmedTranslation,
      contextSentence: normalizedContext,
      idempotencyKey: _draftKey ?? widget.uuidV7.generate(),
    );
    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pop(value.item.word);
      case Err(:final failure):
        if (failure.clientAction == ClientAction.showInline) {
          String? inlineWordError;
          String? inlineTranslationError;
          String? inlineFormError;
          for (final detail in failure.details) {
            if (detail.field == 'word') {
              inlineWordError = detail.issue;
            } else if (detail.field == 'translation') {
              inlineTranslationError = detail.issue;
            } else {
              inlineFormError = detail.issue;
            }
          }
          if (inlineWordError == null &&
              inlineTranslationError == null &&
              inlineFormError == null) {
            if (failure.errorCode == 'VOCAB_ALREADY_EXISTS') {
              inlineWordError = failure.uiMessageRu;
            } else {
              inlineFormError = failure.uiMessageRu;
            }
          }
          setState(() {
            _isSaving = false;
            _wordError = inlineWordError;
            _translationError = inlineTranslationError;
            _formError = inlineFormError;
          });
          return;
        }
        setState(() {
          _isSaving = false;
          _formError = failure.uiMessageRu;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasSpeech =
        widget.onSpeakWord != null || widget.speechSynthesizer != null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.readingSaveWordTitle,
                      style: AppTypography.h2,
                    ),
                  ),
                  const SizedBox(width: 12),
                  DarkUtilityIconButton(
                    icon: AppIcons.x,
                    size: 42,
                    tooltip: l10n.actionClose,
                    semanticsLabel: l10n.actionClose,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: EditorialTextField(
                      controller: _wordController,
                      label: l10n.vocabWordLabel,
                      hintText: l10n.vocabWordHint,
                      errorText: _wordError,
                      enabled: !_isSaving,
                      textInputAction: TextInputAction.next,
                      onChanged: (value) {
                        setState(() {
                          _wordError = null;
                          _formError = null;
                        });
                        _scheduleLookup(value);
                      },
                    ),
                  ),
                  if (hasSpeech) ...[
                    const SizedBox(width: 10),
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: _wordError != null ? 24 : 4,
                      ),
                      child: DarkUtilityIconButton(
                        icon: AppIcons.speakerHigh,
                        size: 46,
                        tooltip: l10n.vocabSpeakTooltip,
                        semanticsLabel: l10n.vocabSpeakTooltip,
                        onPressed: _speakWord,
                      ),
                    ),
                  ],
                ],
              ),
              if (_isLookingUp || _lookupResult != null) ...[
                const SizedBox(height: 12),
                VocabTranslationSuggestions(
                  result: _lookupResult,
                  isLoading: _isLookingUp,
                  currentTranslationText: _translationController.text,
                  onToggleTranslation: _handleToggleSuggestion,
                  canSearchMoreOnline:
                      !_onlineSearchAttempted &&
                      _lookupResult?.source == VocabLookupSource.offline,
                  onSearchMoreOnline: () => unawaited(
                    _runLookup(
                      _wordController.text.trim(),
                      includeOnline: true,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              EditorialTextField(
                controller: _contextController,
                label: l10n.vocabContextLabel,
                hintText: l10n.vocabContextPlaceholder,
                enabled: !_isSaving,
                maxLines: 3,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              EditorialTextField(
                controller: _translationController,
                label: l10n.vocabTranslationLabel,
                hintText: l10n.vocabTranslationHint,
                errorText: _translationError,
                enabled: !_isSaving,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {
                  _translationError = null;
                  _formError = null;
                }),
                onSubmitted: (_) {
                  if (!_isSaving && _hasRequiredFields) {
                    unawaited(_submit());
                  }
                },
              ),
              if (_formError case final errorText?) ...[
                const SizedBox(height: 12),
                EditorialFormErrorNotice(message: errorText),
              ],
              const SizedBox(height: 22),
              PrimaryPillButton(
                label: l10n.readingSaveWordTitle,
                isLoading: _isSaving,
                margin: EdgeInsets.zero,
                onPressed: _isSaving || !_hasRequiredFields
                    ? null
                    : () => unawaited(_submit()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
