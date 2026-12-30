import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/router/app_router.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_cubit.dart';
import 'package:yazykoved_mobile/features/learn/presentation/learn_state.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';

final class const LearnPage({super.key}) extends StatefulWidget {
  @override
  State<LearnPage> createState() => _LearnPageState();
}

final class _LearnPageState()
    extends State<LearnPage>
    with WidgetsBindingObserver {
  bool _isTabActive = true;
  bool _isAppResumed = true;
  LearnCubit? _observedCubit;
  bool? _lastTickerActive;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _isAppResumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isTabActive = ShellTabScope.isTabActive(context, 0);
    _syncTickerActive();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed != resumed) {
      _isAppResumed = resumed;
      _syncTickerActive();
    }
  }

  void _syncTickerActive() {
    if (!mounted) {
      return;
    }
    final cubit = context.read<LearnCubit>();
    final active = _isTabActive && _isAppResumed;
    if (!identical(_observedCubit, cubit) || _lastTickerActive != active) {
      _observedCubit = cubit;
      _lastTickerActive = active;
      cubit.setTickerActive(active);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final heartCountdownListenable = context
        .read<LearnCubit>()
        .nextHeartRemainingListenable;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: BlocBuilder<LearnCubit, LearnState>(
        builder: (context, state) => AnimatedSwitcher(
          duration: disableAnimations ? Duration.zero : AppMotion.modalFade,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: switch (state) {
            LearnLoading() => const EditorialLoadingState(
              key: ValueKey<String>('learn-loading'),
            ),
            LearnError(:final failure) => SafeArea(
              bottom: false,
              child: _LearnErrorView(
                key: const ValueKey<String>('learn-error'),
                message: failure.uiMessageRu,
                onRetry: () => context.read<LearnCubit>().load(),
              ),
            ),
            LearnReady() => _LearnReadyView(
              key: const ValueKey<String>('learn-ready'),
              state: state,
              heartCountdownListenable: heartCountdownListenable,
              onRefresh: () => context.read<LearnCubit>().load(silent: true),
              onStartLesson: ({presetId, focusInterest, grammarTopicCode}) =>
                  _handleStartLesson(
                    context,
                    presetId: presetId,
                    focusInterest: focusInterest,
                    grammarTopicCode: grammarTopicCode,
                  ),
              onRefillHearts: () => unawaited(_confirmAndRefillHearts(context)),
              onPracticeVocabForHeart: () =>
                  unawaited(_handlePracticeVocabForHeart(context)),
              onOpenReading: () => context.push(AppRoutes.reading),
              onOpenLesson: (lessonId) => _handleOpenLesson(context, lessonId),
            ),
          },
        ),
      ),
    );
  }

  Future<void> _handlePracticeVocabForHeart(BuildContext context) async {
    final cubit = context.read<LearnCubit>();
    await context.push<bool>(AppRoutes.vocabReview);
    if (context.mounted) {
      await cubit.load(silent: true);
    }
  }

  Future<void> _handleOpenLesson(BuildContext context, String lessonId) async {
    final cubit = context.read<LearnCubit>();
    await context.push<bool>(AppRoutes.lessonPath(lessonId));
    if (context.mounted) {
      await cubit.load(silent: true);
    }
  }

  Future<void> _handleStartLesson(
    BuildContext context, {
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) async {
    final cubit = context.read<LearnCubit>();
    final result = await cubit.startLesson(
      presetId: presetId,
      focusInterest: focusInterest,
      grammarTopicCode: grammarTopicCode,
    );
    if (!context.mounted) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        await context.push<bool>(AppRoutes.lessonPath(value));
        if (context.mounted) {
          await cubit.load(silent: true);
        }
      case Err(:final failure):
        ErrorBannerHost.maybeOf(context)?.presentForeground(failure);
    }
  }

  Future<void> _confirmAndRefillHearts(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await EditorialConfirmDialog.show(
      context: context,
      title: l10n.learnRefillConfirmTitle,
      body: l10n.learnRefillConfirmBody,
      confirmLabel: l10n.learnRefillConfirmAction,
      cancelLabel: l10n.learnRefillCancelAction,
    );
    if (confirmed == true && context.mounted) {
      await _handleRefillHearts(context);
    }
  }

  Future<void> _handleRefillHearts(BuildContext context) async {
    final result = await context.read<LearnCubit>().refillHearts();
    if (!context.mounted) {
      return;
    }
    if (result case Err(:final failure)) {
      ErrorBannerHost.maybeOf(context)?.presentForeground(failure);
    }
  }
}

final class const _LearnReadyView({
  required final LearnReady state,
  required final ValueListenable<Duration?> heartCountdownListenable,
  required final Future<void> Function() onRefresh,
  required final Future<void> Function({
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  })
  onStartLesson,
  required final VoidCallback onRefillHearts,
  required final VoidCallback onPracticeVocabForHeart,
  required final VoidCallback onOpenReading,
  required final ValueChanged<String> onOpenLesson,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showLongReadingCard = SessionModeAdvisor.shouldRecommendLongReading(
      level: state.user.currentLevel,
      preferredMode: state.preferredSessionMode,
    );
    final interestPresets = [
      for (final preset in state.presets)
        if (preset.sessionMode == PresetSessionMode.interestPreset) preset,
    ];
    final weekDays = _buildWeeklyDays(
      context,
      state.user,
      state.weeklyActivity,
    );
    final hasHearts = state.user.isPremium || state.user.hearts > 0;
    final isBusy = state.isStartingLesson || state.isRefillingHearts;
    final recentLessons = state.recentLessons.take(3).toList();
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isCompactViewport = viewportHeight < 640;
    final isShortViewport = viewportHeight < 720;
    final topClearance =
        topInset +
        (isCompactViewport ? 96.0 : (isShortViewport ? 100.0 : 104.0));

    return Stack(
      children: [
        RefreshIndicator(
          color: AppColors.inkPrimary,
          backgroundColor: AppColors.surfacePrimary,
          edgeOffset: topClearance,
          onRefresh: onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              top: topClearance,
              bottom: 96 + bottomInset,
            ),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: SyncStatusBanner(),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _LearnHeroSection(
                      state: state,
                      heartCountdownListenable: heartCountdownListenable,
                      onStartLesson: onStartLesson,
                      onRefillHearts: onRefillHearts,
                      onPracticeVocabForHeart: onPracticeVocabForHeart,
                    ),
                  ),
                  if (interestPresets.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    _InterestPresetsStrip(
                      presets: interestPresets,
                      enabled: !isBusy && hasHearts,
                      onSelectPreset: (preset) => onStartLesson(
                        presetId: preset.id,
                        focusInterest: preset.interestCodes.isNotEmpty
                            ? preset.interestCodes.first
                            : null,
                      ),
                    ),
                  ],
                  if (showLongReadingCard) ...[
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _LongReadingCard(onOpenReading: onOpenReading),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HabitMosaicPromoCard(
                          title: l10n.learnHabitPromoTitle,
                          body: l10n.learnHabitPromoBody,
                          ctaLabel: hasHearts
                              ? l10n.learnHabitPromoCta
                              : l10n.learnRefillHeartsButton,
                          isLoading: hasHearts
                              ? state.isStartingLesson
                              : state.isRefillingHearts,
                          enabled: !isBusy,
                          onCtaTap: () {
                            if (isBusy) {
                              return;
                            }
                            if (hasHearts) {
                              unawaited(onStartLesson());
                            } else {
                              onRefillHearts();
                            }
                          },
                        ),
                        if (!hasHearts) ...[
                          const SizedBox(height: 10),
                          AmbientGlassButton(
                            label: l10n.learnPracticeVocabForHeart,
                            height: 48,
                            onPressed: isBusy ? null : onPracticeVocabForHeart,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (recentLessons.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    _RecentLessonsSection(
                      lessons: recentLessons,
                      canStartLesson: !isBusy && hasHearts,
                      onOpenLesson: onOpenLesson,
                      onStartLesson: onStartLesson,
                    ),
                  ],
                  const SizedBox(height: 32),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                l10n.learnGrammarSectionTitle,
                                style: AppTypography.h2,
                              ),
                            ),
                            if (state.grammar.nodes.isNotEmpty) ...[
                              const SizedBox(width: 12),
                              Text(
                                '${state.grammar.nodes.where((n) => n.mastery >= 0.75).length}/${state.grammar.nodes.length}',
                                style: AppTypography.tabular(
                                  AppTypography.meta,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        _GrammarTopicsCard(
                          grammar: state.grammar,
                          onSelectTopic: !isBusy && hasHearts
                              ? (topicCode) => unawaited(
                                  onStartLesson(grammarTopicCode: topicCode),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topInset + 96,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppGradients.topNavScrim),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topInset + 108,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppGradients.topLeftCornerScrim,
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topInset + 108,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppGradients.topRightCornerScrim,
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 8),
            child: StickyWeeklyTracker(days: weekDays),
          ),
        ),
      ],
    );
  }

  List<WeeklyTrackerDay> _buildWeeklyDays(
    BuildContext context,
    UserDomainModel user,
    List<bool> weeklyActivity,
  ) {
    final l10n = context.l10n;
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
    final nowLocal = DateTime.now();
    final todayIndex = nowLocal.weekday - 1;
    final todayUtc = LocalDate.fromDateTime(nowLocal.toUtc());
    final practicedToday =
        user.dailyXpEarned > 0 &&
        (user.lastPlayedDate == null || user.lastPlayedDate == todayUtc);

    return [
      for (var index = 0; index < labels.length; index++)
        _buildTrackerDay(
          index: index,
          todayIndex: todayIndex,
          label: labels[index],
          shape: shapes[index],
          currentStreak: user.currentStreak,
          practicedToday: practicedToday,
          weeklyActivity: weeklyActivity,
        ),
    ];
  }

  WeeklyTrackerDay _buildTrackerDay({
    required int index,
    required int todayIndex,
    required String label,
    required SemanticGlyphShape shape,
    required int currentStreak,
    required bool practicedToday,
    required List<bool> weeklyActivity,
  }) {
    final isToday = index == todayIndex;
    if (index > todayIndex) {
      return WeeklyTrackerDay(label: label, status: WeeklySlotStatus.future);
    }
    final isTodayActive =
        practicedToday ||
        (todayIndex >= 0 &&
            todayIndex < weeklyActivity.length &&
            weeklyActivity[todayIndex]);
    if (isToday) {
      return WeeklyTrackerDay(
        label: label,
        status: isTodayActive
            ? WeeklySlotStatus.filled
            : WeeklySlotStatus.todayEmpty,
        isToday: true,
        cluster: SemanticCluster.amber,
        glyphShape: shape,
      );
    }
    final daysAgo = todayIndex - index;
    final pastStreakDays = isTodayActive
        ? (currentStreak > 0 ? currentStreak - 1 : 0)
        : currentStreak;
    final isFilled =
        (index < weeklyActivity.length && weeklyActivity[index]) ||
        daysAgo <= pastStreakDays;
    return WeeklyTrackerDay(
      label: label,
      status: isFilled ? WeeklySlotStatus.filled : WeeklySlotStatus.pastEmpty,
      cluster: SemanticCluster.mint,
      glyphShape: shape,
    );
  }
}

final class const _RecentLessonsSection({
  required final List<RecentLessonEntry> lessons,
  required final bool canStartLesson,
  required final ValueChanged<String> onOpenLesson,
  required final Future<void> Function({
    String? presetId,
    String? focusInterest,
  })
  onStartLesson,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nowUtc = DateTime.timestamp();
    const clusters = [
      SemanticCluster.mint,
      SemanticCluster.sky,
      SemanticCluster.amber,
    ];
    const shapes = [
      SemanticGlyphShape.flower,
      SemanticGlyphShape.roundedHexagon,
      SemanticGlyphShape.crown,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.learnRecentSectionTitle, style: AppTypography.h2),
          const SizedBox(height: 14),
          for (var i = 0; i < lessons.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _RecentLessonItem(
              lesson: lessons[i],
              nowUtc: nowUtc,
              cluster: clusters[i % clusters.length],
              glyphShape: shapes[i % shapes.length],
              canStartLesson: canStartLesson,
              onOpenLesson: onOpenLesson,
              onStartLesson: onStartLesson,
            ),
          ],
        ],
      ),
    );
  }
}

final class const _RecentLessonItem({
  required final RecentLessonEntry lesson,
  required final DateTime nowUtc,
  required final SemanticCluster cluster,
  required final SemanticGlyphShape glyphShape,
  required final bool canStartLesson,
  required final ValueChanged<String> onOpenLesson,
  required final Future<void> Function({
    String? presetId,
    String? focusInterest,
  })
  onStartLesson,
}) extends StatefulWidget {
  @override
  State<_RecentLessonItem> createState() => _RecentLessonItemState();
}

final class _RecentLessonItemState() extends State<_RecentLessonItem> {
  static const Set<String> _validInterestCodes = <String>{
    'daily',
    'travel',
    'business',
    'culture',
    'science',
  };

  Timer? _copiedResetTimer;
  bool _isCopied = false;

  static String? _resolveFocusInterest(String rawTopic) {
    final normalized = rawTopic.trim().toLowerCase();
    return _validInterestCodes.contains(normalized) ? normalized : null;
  }

  @override
  void dispose() {
    _copiedResetTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleShare(String title, String meta) async {
    await Clipboard.setData(ClipboardData(text: '$title — $meta'));
    if (!mounted) {
      return;
    }
    _copiedResetTimer?.cancel();
    setState(() {
      _isCopied = true;
    });
    _copiedResetTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _isCopied = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lesson = widget.lesson;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final title = lesson.topicTitle.isEmpty
        ? l10n.learnRecentLessonFallbackTitle
        : lesson.topicTitle;
    final meta = l10n.learnRecentLessonMeta(
      formatRelativeDateRu(
        lesson.completedAtUtc,
        nowUtc: widget.nowUtc,
        l10n: l10n,
      ),
      lesson.xpEarned,
    );
    final shouldResumeExisting = !lesson.isCompleted && lesson.id.isNotEmpty;
    final canLaunch = shouldResumeExisting || widget.canStartLesson;
    void launchLesson() {
      if (shouldResumeExisting) {
        widget.onOpenLesson(lesson.id);
      } else {
        unawaited(
          widget.onStartLesson(
            focusInterest: _resolveFocusInterest(lesson.topicTitle),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CompactHistoryCard(
          title: title,
          timestamp: meta,
          cluster: widget.cluster,
          glyphShape: widget.glyphShape,
          onTap: canLaunch ? launchLesson : null,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: AmbientGlassButton(
                label: l10n.actionRetry,
                height: 44,
                onPressed: canLaunch ? launchLesson : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AmbientGlassButton(
                label: l10n.learnShareProgress,
                height: 44,
                onPressed: () => unawaited(_handleShare(title, meta)),
              ),
            ),
          ],
        ),
        AnimatedSwitcher(
          duration: disableAnimations
              ? Duration.zero
              : AppMotion.chipTransition,
          child: _isCopied
              ? Padding(
                  key: const ValueKey<bool>(true),
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.learnShareCopied,
                    textAlign: TextAlign.center,
                    style: AppTypography.meta.copyWith(
                      color: SemanticCluster.mint.accent,
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey<bool>(false)),
        ),
      ],
    );
  }
}

final class const _LearnHeroSection({
  required final LearnReady state,
  required final ValueListenable<Duration?> heartCountdownListenable,
  required final VoidCallback onStartLesson,
  required final VoidCallback onRefillHearts,
  required final VoidCallback onPracticeVocabForHeart,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = state.user;
    final hasHearts = user.isPremium || user.hearts > 0;
    final goalXp = user.dailyGoalXp > 0 ? user.dailyGoalXp : 1;
    final dailyProgress = (user.dailyXpEarned / goalXp).clamp(0.0, 1.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final isCompactViewport = viewportHeight < 640;
    final isShortViewport = viewportHeight < 720;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorialAccentHeadline(
          prefix: l10n.learnHeroHeadlinePrefix,
          accentEntity: l10n.learnHeroHeadlineAccent,
          cluster: hasHearts ? SemanticCluster.amber : SemanticCluster.coral,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          l10n.lessonSubtitle,
          textAlign: TextAlign.center,
          style: AppTypography.subtitle,
        ),
        SizedBox(height: isCompactViewport ? 10 : (isShortViewport ? 14 : 20)),
        AnimatedSwitcher(
          duration: disableAnimations ? Duration.zero : AppMotion.modalFade,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: hasHearts
              ? Column(
                  key: const ValueKey<bool>(true),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final widthCap = constraints.maxWidth.isFinite
                              ? (constraints.maxWidth * 0.66).clamp(
                                  152.0,
                                  240.0,
                                )
                              : 228.0;
                          final heightCap = isCompactViewport
                              ? 152.0
                              : (isShortViewport ? 172.0 : 236.0);
                          final diameter = widthCap < heightCap
                              ? widthCap
                              : heightCap;
                          final strokeWidth = diameter <= 160
                              ? 18.0
                              : (diameter <= 184
                                    ? 20.0
                                    : (diameter <= 220 ? 24.0 : 26.0));
                          return DailyProgressRing(
                            progress: dailyProgress,
                            diameter: diameter,
                            strokeWidth: strokeWidth,
                            centerIcon: AppIcons.plus,
                            centerSemanticsLabel: l10n.learnStartLesson,
                            isLoading: state.isStartingLesson,
                            onCenterTap: state.isStartingLesson
                                ? null
                                : onStartLesson,
                          );
                        },
                      ),
                    ),
                    SizedBox(height: isShortViewport ? 6 : 10),
                    Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: state.isStartingLesson ? null : onStartLesson,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: isShortViewport ? 4 : 8,
                          ),
                          child: Text(
                            l10n.learnStartLesson,
                            textAlign: TextAlign.center,
                            style: AppTypography.h2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.learnDailyGoalLabel(
                        user.dailyXpEarned,
                        user.dailyGoalXp,
                      ),
                      textAlign: TextAlign.center,
                      style: AppTypography.tabular(AppTypography.meta),
                    ),
                  ],
                )
              : AmbientColorWashCard(
                  key: const ValueKey<bool>(false),
                  cluster: SemanticCluster.coral,
                  glowAlignment: const Alignment(0, -0.65),
                  child: Column(
                    children: [
                      const SemanticGlyph(
                        cluster: SemanticCluster.coral,
                        shape: SemanticGlyphShape.concaveSail,
                        size: 56,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.learnHeartsEmptyTitle,
                        textAlign: TextAlign.center,
                        style: AppTypography.h2,
                      ),
                      if (!user.isPremium)
                        ValueListenableBuilder<Duration?>(
                          valueListenable: heartCountdownListenable,
                          builder: (context, remaining, _) {
                            if (remaining == null) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                l10n.learnHeartsEmptyCountdown(
                                  formatCountdown(remaining),
                                ),
                                textAlign: TextAlign.center,
                                style: AppTypography.tabular(
                                  AppTypography.subtitle,
                                ),
                              ),
                            );
                          },
                        ),
                      const SizedBox(height: 20),
                      PrimaryPillButton(
                        label: l10n.learnRefillHeartsButton,
                        isLoading: state.isRefillingHearts,
                        margin: EdgeInsets.zero,
                        onPressed: state.isRefillingHearts
                            ? null
                            : onRefillHearts,
                      ),
                      const SizedBox(height: 10),
                      AmbientGlassButton(
                        label: l10n.learnPracticeVocabForHeart,
                        height: 48,
                        onPressed: state.isRefillingHearts
                            ? null
                            : onPracticeVocabForHeart,
                      ),
                    ],
                  ),
                ),
        ),
        SizedBox(height: isCompactViewport ? 10 : (isShortViewport ? 14 : 18)),
        Column(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                EditorialEyebrowPill(
                  label: user.currentLevel.name.toUpperCase(),
                ),
                Semantics(
                  label: l10n.learnStreakDays(user.currentStreak),
                  child: StreakPillBadge(
                    primaryText: '${user.currentStreak}',
                    secondaryText: l10n.learnStreakDaysSuffix(
                      user.currentStreak,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ValueListenableBuilder<Duration?>(
                  valueListenable: heartCountdownListenable,
                  builder: (context, remaining, _) {
                    final countdownText =
                        !user.isPremium && user.hearts < 5 && remaining != null
                        ? l10n.countdownMinutes(formatCountdown(remaining))
                        : null;
                    return ResourceStatusPill(
                      leading: EditorialResourceIcon.heart(
                        size: 16,
                        depleted: !user.isPremium && user.hearts == 0,
                      ),
                      text: user.isPremium
                          ? '∞'
                          : l10n.learnHeartsValue(user.hearts, 5),
                      secondaryText: countdownText,
                      accentColor: !user.isPremium && user.hearts <= 1
                          ? SemanticCluster.coral.accent
                          : null,
                    );
                  },
                ),
                ResourceStatusPill(
                  leading: const EditorialResourceIcon.gem(size: 16),
                  text: formatNumber(user.gems),
                  onTap: () => context.push(AppRoutes.profileLedger),
                  semanticsLabel: l10n.learnGemsLedgerTooltip,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

final class const _InterestPresetsStrip({
  required final List<SessionPreset> presets,
  required final bool enabled,
  required final void Function(SessionPreset preset) onSelectPreset,
}) extends StatelessWidget {
  static (SemanticCluster, SemanticGlyphShape) _visualForPreset(
    SessionPreset preset,
    int index,
  ) {
    final primaryCode = preset.interestCodes.isNotEmpty
        ? preset.interestCodes.first.toLowerCase()
        : '';
    return switch (primaryCode) {
      'business' => (SemanticCluster.amber, SemanticGlyphShape.crown),
      'culture' => (SemanticCluster.coral, SemanticGlyphShape.flower),
      'daily' => (SemanticCluster.mint, SemanticGlyphShape.roundedHexagon),
      'science' ||
      'technology' => (SemanticCluster.sky, SemanticGlyphShape.chevronStar),
      'travel' => (SemanticCluster.mint, SemanticGlyphShape.concaveSail),
      _ => const <(SemanticCluster, SemanticGlyphShape)>[
        (SemanticCluster.amber, SemanticGlyphShape.crown),
        (SemanticCluster.coral, SemanticGlyphShape.flower),
        (SemanticCluster.mint, SemanticGlyphShape.roundedHexagon),
        (SemanticCluster.sky, SemanticGlyphShape.chevronStar),
      ][index % 4],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final useEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(l10n.learnPresetsSectionTitle, style: AppTypography.h2),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (var i = 0; i < presets.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Builder(
                  builder: (context) {
                    final (cluster, shape) = _visualForPreset(presets[i], i);
                    return EditorialActionPresetPill(
                      label: useEnglish
                          ? presets[i].titleEn
                          : presets[i].titleRu,
                      cluster: cluster,
                      glyphShape: shape,
                      onTap: enabled ? () => onSelectPreset(presets[i]) : null,
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

final class const _LongReadingCard({required final VoidCallback onOpenReading})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AmbientColorWashCard(
      cluster: SemanticCluster.mint,
      glowAlignment: const Alignment(-0.7, -0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SemanticGlyph(
            cluster: SemanticCluster.mint,
            shape: SemanticGlyphShape.roundedHexagon,
            size: 56,
          ),
          const SizedBox(height: 16),
          Text(l10n.learnLongReadingCardTitle, style: AppTypography.h2),
          const SizedBox(height: 6),
          Text(
            l10n.learnLongReadingCardSubtitle,
            style: AppTypography.subtitle,
          ),
          const SizedBox(height: 20),
          AmbientGlassButton(
            label: l10n.learnLongReadingCardButton,
            onPressed: onOpenReading,
          ),
        ],
      ),
    );
  }
}

final class const _GrammarTopicsCard({
  required final GrammarGraphSnapshot grammar,
  final ValueChanged<String>? onSelectTopic,
}) extends StatelessWidget {
  static const List<SemanticGlyphShape> _shapes = <SemanticGlyphShape>[
    SemanticGlyphShape.roundedHexagon,
    SemanticGlyphShape.squircle,
    SemanticGlyphShape.flower,
    SemanticGlyphShape.chevronStar,
    SemanticGlyphShape.softPlus,
    SemanticGlyphShape.concaveSail,
    SemanticGlyphShape.crown,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nodes = grammar.nodes;
    if (nodes.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(l10n.learnGrammarEmpty, style: AppTypography.subtitle),
        ),
      );
    }

    int? focusIndex;
    for (var i = 0; i < nodes.length; i++) {
      if (nodes[i].mastery < 0.75 &&
          grammar.resolveFirstWeakTitle(nodes[i]) == null) {
        focusIndex = i;
        break;
      }
    }

    final grouped = <CefrLevel, List<(int, GrammarNode)>>{};
    for (var i = 0; i < nodes.length; i++) {
      if (i == focusIndex) {
        continue;
      }
      grouped.putIfAbsent(nodes[i].cefrLevel, () => []).add((i, nodes[i]));
    }
    const levelOrder = <CefrLevel>[
      CefrLevel.a1,
      CefrLevel.a2,
      CefrLevel.b1,
      CefrLevel.b2,
      CefrLevel.c1,
      CefrLevel.c2,
    ];

    final topicSelector = onSelectTopic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (focusIndex case final idx?) ...[
          _GrammarFocusCard(
            node: nodes[idx],
            glyphShape: _shapes[idx % _shapes.length],
            onTap: topicSelector != null
                ? () => topicSelector(nodes[idx].code)
                : null,
          ),
        ],
        for (final level in levelOrder)
          if (grouped[level] case final entries? when entries.isNotEmpty) ...[
            SizedBox(
              height: focusIndex != null || level != levelOrder.first ? 18 : 0,
            ),
            Row(
              children: [
                Text(
                  level.name.toUpperCase(),
                  style: AppTypography.eyebrow.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: SizedBox(
                    height: 1,
                    child: ColoredBox(color: AppColors.borderDivider),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.card),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfacePrimary,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = 0; j < entries.length; j++) ...[
                      if (j > 0) const HairlineDivider(horizontalIndent: 16),
                      _GrammarTopicRow(
                        node: entries[j].$2,
                        glyphShape: _shapes[entries[j].$1 % _shapes.length],
                        weakTopicTitle: grammar.resolveFirstWeakTitle(
                          entries[j].$2,
                        ),
                        onTap: topicSelector != null
                            ? () => topicSelector(entries[j].$2.code)
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
      ],
    );
  }
}

final class const _GrammarFocusCard({
  required final GrammarNode node,
  required final SemanticGlyphShape glyphShape,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tapCallback = onTap;
    final percent = (node.mastery * 100).round();
    final content = AmbientColorWashCard(
      cluster: SemanticCluster.sky,
      glowAlignment: const Alignment(0.85, -0.35),
      borderRadius: AppRadii.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EditorialEyebrowPill(
                label: node.cefrLevel.name.toUpperCase(),
                cluster: SemanticCluster.sky,
              ),
              const Spacer(),
              SemanticGlyph(
                cluster: SemanticCluster.sky,
                shape: glyphShape,
                size: 32,
              ),
              if (tapCallback != null) ...[
                const SizedBox(width: 10),
                const Icon(
                  AppIcons.arrowRight,
                  size: 18,
                  color: AppColors.inkArrow,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(node.title, style: AppTypography.h2),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: EditorialProgressBar(
                  progress: node.mastery,
                  cluster: SemanticCluster.sky,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$percent%',
                style: AppTypography.tabular(AppTypography.meta).copyWith(
                  color: AppColors.inkPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (tapCallback != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.learnGrammarTapHint,
              style: AppTypography.meta.copyWith(color: AppColors.inkSecondary),
            ),
          ],
        ],
      ),
    );

    if (tapCallback == null) {
      return content;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: Semantics(
        button: true,
        label: l10n.learnGrammarLessonTitle(node.title),
        hint: l10n.learnGrammarTapHint,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () {
              AppHaptics.selection();
              tapCallback();
            },
            child: content,
          ),
        ),
      ),
    );
  }
}

final class const _GrammarTopicRow({
  required final GrammarNode node,
  required final SemanticGlyphShape glyphShape,
  required final String? weakTopicTitle,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tapCallback = onTap;
    final percent = (node.mastery * 100).round();
    final isMastered = node.mastery >= 0.75;
    final cluster = isMastered ? SemanticCluster.mint : SemanticCluster.sky;
    final isLocked = weakTopicTitle != null && !isMastered;

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          GrammarMasteryEmblem(
            mastery: node.mastery,
            cluster: cluster,
            glyphShape: glyphShape,
            isLocked: isLocked,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  node.title,
                  style: AppTypography.rowTitle.copyWith(
                    color: isLocked ? AppColors.inkSkip : AppColors.inkPrimary,
                  ),
                ),
                if (weakTopicTitle case final title?) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      SizedBox.square(
                        dimension: 5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: SemanticCluster.amber.accent.withValues(
                              alpha: 0.72,
                            ),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.learnRefreshTopicHint(title),
                          style: AppTypography.meta.copyWith(
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (tapCallback != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.learnGrammarTapHint,
                    style: AppTypography.meta.copyWith(
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$percent%',
            style: AppTypography.tabular(AppTypography.meta).copyWith(
              color: isMastered
                  ? SemanticCluster.mint.accent
                  : (node.mastery > 0
                        ? AppColors.inkPrimary
                        : AppColors.inkSecondary),
              fontWeight: node.mastery > 0 ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          if (tapCallback != null) ...[
            const SizedBox(width: 8),
            const Icon(
              AppIcons.arrowRight,
              size: 16,
              color: AppColors.inkArrow,
            ),
          ],
        ],
      ),
    );

    if (tapCallback == null) {
      return rowContent;
    }

    return Semantics(
      button: true,
      label: l10n.learnGrammarLessonTitle(node.title),
      hint: l10n.learnGrammarTapHint,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () {
            AppHaptics.selection();
            tapCallback();
          },
          child: rowContent,
        ),
      ),
    );
  }
}

final class const _LearnErrorView({
  required final String message,
  required final VoidCallback onRetry,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SemanticGlyph(
                    cluster: SemanticCluster.coral,
                    shape: SemanticGlyphShape.zigzag,
                    size: 56,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.learnErrorTitle,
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
    );
  }
}
