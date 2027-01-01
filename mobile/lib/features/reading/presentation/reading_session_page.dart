import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/feedback/domain/content_feedback_models.dart';
import 'package:yazykoved_mobile/features/feedback/presentation/content_report_sheet.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_text_utils.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_state.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/widgets/vocab_translation_suggestions.dart';

final class const ReadingSessionPage({
  required final String passageId,
  final SpeechSynthesizer? speechSynthesizer,
  final VocabRepository? vocabRepository,
  final VocabLookupRepository? vocabLookupRepository,
  final UuidV7? uuidV7,
  super.key,
}) extends StatefulWidget {
  @override
  State<ReadingSessionPage> createState() => _ReadingSessionPageState();
}

final class _ReadingSessionPageState()
    extends State<ReadingSessionPage>
    with WidgetsBindingObserver {
  final Map<String, TextEditingController> _controllers = {};
  SpeechSynthesizer? _activeSpeechSynthesizer;
  String? _playingParagraphId;
  int _audioGeneration = 0;
  String? _savedWordNotice;
  Timer? _savedNoticeTimer;
  int _compactTabIndex = 0;
  String? _highlightedLocation;
  int _highlightPulseNonce = 0;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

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

  void _stopParagraphAudio({bool updateState = true}) {
    _audioGeneration++;
    final synth = _activeSpeechSynthesizer ?? widget.speechSynthesizer;
    if (synth != null) {
      unawaited(synth.stop());
    }
    if (updateState && _playingParagraphId != null && mounted) {
      setState(() {
        _playingParagraphId = null;
      });
    } else {
      _playingParagraphId = null;
    }
  }

  Future<void> _toggleParagraphAudio(ReadingParagraph paragraph) async {
    final synth = _resolveSpeechSynthesizer();
    if (synth == null) {
      return;
    }
    _activeSpeechSynthesizer = synth;
    if (_playingParagraphId == paragraph.id) {
      _stopParagraphAudio();
      return;
    }
    final generation = ++_audioGeneration;
    setState(() {
      _playingParagraphId = paragraph.id;
    });
    await synth.stop();
    if (!mounted || generation != _audioGeneration) {
      return;
    }
    try {
      await synth.speak(paragraph.text);
    } on Object {
      await Future<void>.value();
    }
    if (mounted &&
        generation == _audioGeneration &&
        _playingParagraphId == paragraph.id) {
      setState(() {
        _playingParagraphId = null;
      });
    }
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
      builder: (_) => _TapToSaveWordSheet(
        initialWord: word,
        initialContextSentence: contextSentence,
        speechSynthesizer: synth,
        vocabRepository: vocabRepo,
        vocabLookupRepository: lookupRepo,
        uuidV7: uuidV7,
      ),
    );
    if (savedWord != null && savedWord.isNotEmpty && mounted) {
      _showSavedWordNotice(savedWord);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<ReadingSessionCubit>();
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _stopParagraphAudio();
        cubit.setTimerPaused(true);
      case AppLifecycleState.resumed:
        cubit.setTimerPaused(false);
    }
  }

  @override
  void dispose() {
    _savedNoticeTimer?.cancel();
    _stopParagraphAudio(updateState: false);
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
    _stopParagraphAudio();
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

  Future<void> _handleSubmit(
    BuildContext context,
    ReadingSessionActive active,
  ) async {
    final cubit = context.read<ReadingSessionCubit>();
    if (active.answeredCount == 0 && active.totalQuestionCount > 0) {
      final l10n = context.l10n;
      final confirmed = await EditorialConfirmDialog.show(
        context: context,
        title: l10n.readingEmptySubmitTitle,
        body: l10n.readingEmptySubmitBody,
        confirmLabel: l10n.readingEmptySubmitConfirm,
        cancelLabel: l10n.profileCancelAction,
      );
      if (confirmed != true || !context.mounted) {
        return;
      }
    }
    await cubit.submit();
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
                                  color: AppColors.surfaceMattePill,
                                  shape: StadiumBorder(),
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
                            ValueListenableBuilder<int>(
                              valueListenable: context
                                  .read<ReadingSessionCubit>()
                                  .elapsedSecondsListenable,
                              builder: (context, elapsedSeconds, _) {
                                final remaining = context
                                    .read<ReadingSessionCubit>()
                                    .remainingForElapsed(elapsedSeconds);
                                return ResourceStatusPill(
                                  icon: AppIcons.clock,
                                  text: formatCountdown(remaining),
                                  accentColor:
                                      remaining <= const Duration(minutes: 2)
                                      ? SemanticCluster.coral.accent
                                      : null,
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            DarkUtilityIconButton(
                              icon: AppIcons.flag,
                              size: 38,
                              tooltip: l10n.reportContentTooltip,
                              semanticsLabel: l10n.reportContentTooltip,
                              onPressed: () {
                                AppHaptics.lightTap();
                                unawaited(
                                  ContentReportSheet.show(
                                    context,
                                    contentKind:
                                        ContentReportKind.readingPassage,
                                    contentId: widget.passageId,
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_savedWordNotice case final notice?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: SemanticCluster.mint.chipFill,
                          borderRadius: BorderRadius.circular(
                            AppRadii.actionRow,
                          ),
                          border: Border.all(
                            color: SemanticCluster.mint.accent.withValues(
                              alpha: 0.45,
                            ),
                          ),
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
                                  notice,
                                  style: AppTypography.meta.copyWith(
                                    color: AppColors.inkPrimary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              DarkUtilityIconButton(
                                icon: AppIcons.x,
                                size: 32,
                                tooltip: l10n.actionClose,
                                semanticsLabel: l10n.actionClose,
                                onPressed: () {
                                  _savedNoticeTimer?.cancel();
                                  setState(() {
                                    _savedWordNotice = null;
                                  });
                                },
                              ),
                            ],
                          ),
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
                              onSubmit: () =>
                                  unawaited(_handleSubmit(context, active)),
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
      final hasSpeech = _resolveSpeechSynthesizer() != null;
      final hasVocab = _resolveVocabRepository() != null;
      final passagePane = _PassagePane(
        passage: passage,
        highlightedLocation: _highlightedLocation,
        highlightPulseNonce: _highlightPulseNonce,
        playingParagraphId: _playingParagraphId,
        onToggleParagraphAudio: hasSpeech
            ? (paragraph) => unawaited(_toggleParagraphAudio(paragraph))
            : null,
        onTapWord: hasVocab
            ? (word, sentence) => unawaited(_handleTapWord(word, sentence))
            : null,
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
  final String? playingParagraphId,
  final ValueChanged<ReadingParagraph>? onToggleParagraphAudio,
  final void Function(String word, String contextSentence)? onTapWord,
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
    final l10n = context.l10n;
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
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    AppIcons.bookmarkSimple,
                    size: 14,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.readingTapWordHint,
                    style: AppTypography.meta,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < passage.paragraphs.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              _buildParagraph(context, passage.paragraphs[i]),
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

  Widget _buildParagraph(BuildContext context, ReadingParagraph paragraph) {
    final l10n = context.l10n;
    final highlighted = _isParagraphHighlighted(paragraph);
    final isPlaying = widget.playingParagraphId == paragraph.id;
    final toggleAudio = widget.onToggleParagraphAudio;
    final bodyStyle = AppTypography.body.copyWith(height: 1.55);
    final textWidget = _InteractiveParagraphText(
      text: paragraph.text,
      style: bodyStyle,
      onTapWord: widget.onTapWord,
    );
    final content = toggleAudio == null
        ? textWidget
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: textWidget),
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
                onPressed: () => toggleAudio(paragraph),
              ),
            ],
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

final class const _InteractiveParagraphText({
  required final String text,
  required final TextStyle style,
  final void Function(String word, String contextSentence)? onTapWord,
}) extends StatefulWidget {
  @override
  State<_InteractiveParagraphText> createState() =>
      _InteractiveParagraphTextState();
}

final class _InteractiveParagraphTextState()
    extends State<_InteractiveParagraphText> {
  List<ReadingTextToken> _tokens = const <ReadingTextToken>[];
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  @override
  void initState() {
    super.initState();
    _rebuildTokens();
  }

  @override
  void didUpdateWidget(covariant _InteractiveParagraphText oldWidget) {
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
    final callback = widget.onTapWord;
    if (callback == null) {
      return;
    }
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
          callback(token.text, sentence);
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
    if (widget.onTapWord == null) {
      return Text(widget.text, style: widget.style);
    }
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

final class const _TapToSaveWordSheet({
  required final String initialWord,
  required final String initialContextSentence,
  required final VocabRepository vocabRepository,
  required final UuidV7 uuidV7,
  final SpeechSynthesizer? speechSynthesizer,
  final VocabLookupRepository? vocabLookupRepository,
}) extends StatefulWidget {
  @override
  State<_TapToSaveWordSheet> createState() => _TapToSaveWordSheetState();
}

final class _TapToSaveWordSheetState() extends State<_TapToSaveWordSheet> {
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
    final synth = widget.speechSynthesizer;
    final text = _wordController.text.trim();
    if (synth == null || text.isEmpty) {
      return;
    }
    unawaited(synth.speak(text));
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
    final synth = widget.speechSynthesizer;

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
                  if (synth != null) ...[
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
              color: selected ? cluster.chipFill : AppColors.surfaceMattePill,
              borderRadius: BorderRadius.circular(AppRadii.actionRow),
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
                    if (session.isOffline) ...[
                      const SizedBox(height: 14),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: SemanticCluster.amber.chipFill,
                          borderRadius: BorderRadius.circular(
                            AppRadii.actionRow,
                          ),
                          border: Border.all(
                            color: SemanticCluster.amber.accent.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.wifiSlash,
                                size: 16,
                                color: SemanticCluster.amber.accent,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.readingOfflineSubmittedNotice,
                                  style: AppTypography.meta.copyWith(
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
    final cleanedUserAnswers = [
      for (final raw in evaluationSnapshot?.userAnswers ?? const <String>[])
        if (raw.trim().isNotEmpty) raw.trim(),
    ];
    final hasUserAnswer = cleanedUserAnswers.isNotEmpty;
    final userAnswerText = hasUserAnswer
        ? cleanedUserAnswers.join(', ')
        : l10n.readingReviewNoAnswer;
    final rawCorrect = evaluationSnapshot?.correctAnswer.trim() ?? '';
    final fallbackCorrect = [
      for (final raw in evaluationSnapshot?.correctAnswers ?? const <String>[])
        if (raw.trim().isNotEmpty) raw.trim(),
    ].join(', ');
    final expectedText = rawCorrect.isNotEmpty ? rawCorrect : fallbackCorrect;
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
          const SizedBox(height: 10),
          Text(
            l10n.readingReviewYourAnswer(userAnswerText),
            style: AppTypography.meta.copyWith(
              color: hasUserAnswer ? cluster.accent : AppColors.inkSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (expectedText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l10n.readingReviewExpectedAnswer(expectedText),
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
