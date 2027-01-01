import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_models.dart';
import 'package:yazykoved_mobile/features/profile/presentation/progress_stats_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/progress_stats_state.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

const double _cardRadius = 28;
const double _subTileRadius = 18;
const Color _heatmapLevel0 = Color(0xFF1C1C1F);
const Color _heatmapLevel1 = Color(0xFF5C430E);
const Color _heatmapLevel2 = Color(0xFF996E12);
const Color _heatmapLevel3 = Color(0xFFD19B17);
const Color _heatmapLevel4 = Color(0xFFF5B71A);
const Color _vocabNewColor = Color(0xFF3A3A3E);
const Color _radarFillColor = Color(0x387B8CFF);
const Color _radarStrokeColor = Color(0xFF7B8CFF);
const Color _radarGridColor = Color(0xFF262626);

const List<Color> _heatmapPalette = [
  _heatmapLevel0,
  _heatmapLevel1,
  _heatmapLevel2,
  _heatmapLevel3,
  _heatmapLevel4,
];

final class const ProgressStatsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final localeCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.canvas,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DarkUtilityIconButton(
                      icon: AppIcons.arrowLeft,
                      size: 42,
                      tooltip: l10n.readingBackTooltip,
                      semanticsLabel: l10n.readingBackTooltip,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.progressStatsTitle,
                        maxLines: 1,
                        style: AppTypography.h1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<ProgressStatsCubit, ProgressStatsState>(
              builder: (context, state) => switch (state) {
                ProgressStatsLoading() => const EditorialLoadingState(
                  cluster: SemanticCluster.sky,
                ),
                ProgressStatsError(:final failure, :final period) =>
                  _ProgressStatsErrorCard(
                    message: failure.localizedMessage(localeCode),
                    bottomInset: bottomInset,
                    onRetry: () => unawaited(
                      context.read<ProgressStatsCubit>().load(period: period),
                    ),
                  ),
                ProgressStatsLoaded(:final snapshot) => RefreshIndicator(
                  onRefresh: () => context.read<ProgressStatsCubit>().load(
                    period: snapshot.period,
                    silent: true,
                  ),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20, 8, 20, bottomInset + 32),
                    children: [
                      SegmentedPillBar(
                        labels: [
                          l10n.progressStatsPeriod30d,
                          l10n.progressStatsPeriod90d,
                          l10n.progressStatsPeriodAll,
                        ],
                        selectedIndex: snapshot.period.index,
                        onChanged: (index) => unawaited(
                          context.read<ProgressStatsCubit>().selectPeriod(
                            ProgressPeriod.values[index],
                          ),
                        ),
                      ),
                      if (!snapshot.hasAnyActivity) ...[
                        const SizedBox(height: 16),
                        _EmptyActivityHintBanner(
                          hint: l10n.progressStatsEmptyHint,
                        ),
                      ],
                      const SizedBox(height: 16),
                      _HeroKpiBentoCard(snapshot: snapshot),
                      const SizedBox(height: 16),
                      _ActivityHeatmapCard(
                        days: snapshot.heatmapDays,
                        activeDaysCount: snapshot.activeDaysCount,
                      ),
                      const SizedBox(height: 16),
                      _VocabGrowthCard(vocab: snapshot.vocab),
                      const SizedBox(height: 16),
                      _SkillMapCard(skills: snapshot.skills),
                    ],
                  ),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class const _EmptyActivityHintBanner({required final String hint})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceMattePill,
      borderRadius: BorderRadius.circular(_subTileRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(AppIcons.sparkle, size: 18, color: SemanticCluster.amber.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              hint,
              style: AppTypography.caption.copyWith(
                color: AppColors.inkBodySoft,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

final class const _HeroKpiBentoCard({
  required final ProgressStatsSnapshot snapshot,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentStreakText = l10n
        .learnStreakDays(snapshot.currentStreak)
        .replaceFirst(
          '${snapshot.currentStreak}',
          formatNumber(snapshot.currentStreak),
        );
    final bestStreakText = l10n
        .learnStreakDays(snapshot.longestStreak)
        .replaceFirst(
          '${snapshot.longestStreak}',
          formatNumber(snapshot.longestStreak),
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _KpiMetricTile(
                    icon: AppIcons.graduationCap,
                    cluster: SemanticCluster.sky,
                    label: l10n.progressStatsLevelLabel,
                    value: cefrToWire(snapshot.currentLevel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiMetricTile(
                    icon: AppIcons.lightning,
                    cluster: SemanticCluster.amber,
                    label: l10n.progressStatsTotalXpLabel,
                    value: formatNumber(snapshot.totalXp),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _KpiMetricTile(
                    icon: AppIcons.fireFill,
                    cluster: SemanticCluster.coral,
                    label: l10n.progressStatsCurrentStreakLabel,
                    value: currentStreakText,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiMetricTile(
                    icon: AppIcons.trophy,
                    cluster: SemanticCluster.mint,
                    label: l10n.progressStatsBestStreakLabel,
                    value: bestStreakText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class const _KpiMetricTile({
  required final IconData icon,
  required final SemanticCluster cluster,
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceMattePill,
      borderRadius: BorderRadius.circular(_subTileRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: cluster.ambientGlow,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 30,
              height: 30,
              child: Center(child: Icon(icon, size: 16, color: cluster.accent)),
            ),
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.tabular(AppTypography.h2SemiBold),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.meta,
          ),
        ],
      ),
    ),
  );
}

final class const _ActivityHeatmapCard({
  required final List<ActivityDayCell> days,
  required final int activeDaysCount,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final subtitleText = l10n
        .progressStatsHeatmapSubtitle(activeDaysCount)
        .replaceFirst('$activeDaysCount', formatNumber(activeDaysCount));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.progressStatsHeatmapTitle,
                    style: AppTypography.h2,
                  ),
                ),
                const SizedBox(width: 12),
                DecoratedBox(
                  decoration: const ShapeDecoration(
                    color: AppColors.surfaceMattePill,
                    shape: StadiumBorder(),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      subtitleText,
                      style: AppTypography.tabular(AppTypography.meta)
                          .copyWith(color: AppColors.inkBodySoft),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            AnimatedSize(
              duration: AppMotion.chipTransition,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compactMonth = days.isNotEmpty && days.length <= 35;
                  final cols = compactMonth
                      ? 6
                      : (days.isEmpty ? 13 : (days.length + 6) ~/ 7);
                  final rows = compactMonth
                      ? (days.length + cols - 1) ~/ cols
                      : 7;
                  final gap = compactMonth ? 7.0 : 4.5;
                  final available = constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : 280.0;
                  final rawCell = (available - gap * (cols - 1)) / cols;
                  final cellSize = compactMonth
                      ? rawCell.clamp(16.0, 56.0)
                      : rawCell.clamp(8.0, 28.0);
                  final gridWidth = cols * cellSize + gap * (cols - 1);
                  final gridHeight = rows * cellSize + gap * (rows - 1);
                  final cellRadius = (cellSize * 0.28).clamp(4.0, 11.0);

                  return Center(
                    child: SizedBox(
                      width: gridWidth,
                      height: gridHeight,
                      child: CustomPaint(
                        painter: _ActivityHeatmapPainter(
                          days: days,
                          columns: cols,
                          rows: rows,
                          cellSize: cellSize,
                          gap: gap,
                          cellRadius: cellRadius,
                          rowMajor: compactMonth,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(l10n.progressStatsHeatmapLess, style: AppTypography.micro),
                const SizedBox(width: 8),
                for (var i = 0; i < _heatmapPalette.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: _heatmapPalette[i],
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const SizedBox(width: 10, height: 10),
                  ),
                ],
                const SizedBox(width: 8),
                Text(l10n.progressStatsHeatmapMore, style: AppTypography.micro),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _ActivityHeatmapPainter({
  required final List<ActivityDayCell> days,
  required final int columns,
  required final int rows,
  required final double cellSize,
  required final double gap,
  required final double cellRadius,
  required final bool rowMajor,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final totalSlots = columns * rows;
    final leadingBlanks = math.max(0, totalSlots - days.length);
    final paint = Paint()..style = PaintingStyle.fill;
    final radius = Radius.circular(cellRadius);

    for (var slot = 0; slot < totalSlots; slot++) {
      final col = rowMajor ? slot % columns : slot ~/ rows;
      final row = rowMajor ? slot ~/ columns : slot % rows;
      final dayIndex = slot - leadingBlanks;
      final level = dayIndex < 0 || dayIndex >= days.length
          ? 0
          : days[dayIndex].intensityLevel.clamp(0, _heatmapPalette.length - 1);
      paint.color = _heatmapPalette[level];
      final left = col * (cellSize + gap);
      final top = row * (cellSize + gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, cellSize, cellSize),
          radius,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityHeatmapPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.columns != columns ||
      oldDelegate.rows != rows ||
      oldDelegate.cellSize != cellSize ||
      oldDelegate.cellRadius != cellRadius ||
      oldDelegate.rowMajor != rowMajor;
}

final class const _VocabGrowthCard({required final VocabMasteryBreakdown vocab})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final totalText = l10n
        .progressStatsVocabTotal(vocab.totalCount)
        .replaceFirst('${vocab.totalCount}', formatNumber(vocab.totalCount));
    final dueText = l10n
        .progressStatsVocabDue(vocab.dueNowCount)
        .replaceFirst('${vocab.dueNowCount}', formatNumber(vocab.dueNowCount));
    final segments = <(int, Color)>[
      if (vocab.masteredCount > 0)
        (vocab.masteredCount, SemanticCluster.mint.accent),
      if (vocab.learningCount > 0)
        (vocab.learningCount, SemanticCluster.amber.accent),
      if (vocab.newCount > 0) (vocab.newCount, _vocabNewColor),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.progressStatsVocabTitle,
                    style: AppTypography.h2,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  totalText,
                  style: AppTypography.tabular(AppTypography.rowTitle)
                      .copyWith(color: AppColors.inkBodySoft),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: ColoredBox(
                color: _heatmapLevel0,
                child: SizedBox(
                  height: 12,
                  child: segments.isEmpty
                      ? null
                      : Row(
                          children: [
                            for (var i = 0; i < segments.length; i++) ...[
                              if (i > 0)
                                const ColoredBox(
                                  color: AppColors.surfacePrimary,
                                  child: SizedBox(width: 2, height: 12),
                                ),
                              Expanded(
                                flex: segments[i].$1,
                                child: ColoredBox(
                                  color: segments[i].$2,
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _VocabLegendStat(
                    color: SemanticCluster.mint.accent,
                    label: l10n.progressStatsVocabMastered,
                    count: vocab.masteredCount,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _VocabLegendStat(
                    color: SemanticCluster.amber.accent,
                    label: l10n.progressStatsVocabLearning,
                    count: vocab.learningCount,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _VocabLegendStat(
                    color: _vocabNewColor,
                    label: l10n.progressStatsVocabNew,
                    count: vocab.newCount,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: DecoratedBox(
                decoration: const ShapeDecoration(
                  color: AppColors.surfaceMattePill,
                  shape: StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIcons.cards,
                        size: 15,
                        color: vocab.dueNowCount > 0
                            ? SemanticCluster.amber.accent
                            : AppColors.inkSecondary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          dueText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.tabular(AppTypography.caption)
                              .copyWith(color: AppColors.inkBodySoft),
                        ),
                      ),
                    ],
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

final class const _VocabLegendStat({
  required final Color color,
  required final String label,
  required final int count,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: const SizedBox(width: 8, height: 8),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.meta,
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        formatNumber(count),
        style: AppTypography.tabular(AppTypography.sectionTitle),
      ),
    ],
  );
}

final class const _SkillMapCard({required final List<SkillProgressItem> skills})
    extends StatelessWidget {
  static String _skillLabel(AppLocalizations l10n, SkillKind kind) =>
      switch (kind) {
        SkillKind.grammar => l10n.progressStatsSkillGrammar,
        SkillKind.vocab => l10n.progressStatsSkillVocab,
        SkillKind.reading => l10n.progressStatsSkillReading,
        SkillKind.listening => l10n.progressStatsSkillListening,
        SkillKind.speaking => l10n.progressStatsSkillSpeaking,
      };

  static SemanticCluster _skillCluster(SkillKind kind) => switch (kind) {
    SkillKind.grammar => SemanticCluster.sky,
    SkillKind.vocab => SemanticCluster.mint,
    SkillKind.reading => SemanticCluster.amber,
    SkillKind.listening => SemanticCluster.sky,
    SkillKind.speaking => SemanticCluster.coral,
  };

  static SemanticGlyphShape _skillGlyphShape(SkillKind kind) => switch (kind) {
    SkillKind.grammar => SemanticGlyphShape.roundedHexagon,
    SkillKind.vocab => SemanticGlyphShape.flower,
    SkillKind.reading => SemanticGlyphShape.squircle,
    SkillKind.listening => SemanticGlyphShape.cloud,
    SkillKind.speaking => SemanticGlyphShape.softPlus,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final orderedSkills = <SkillProgressItem>[
      for (final kind in SkillKind.values)
        skills.firstWhere(
          (item) => item.kind == kind,
          orElse: () =>
              SkillProgressItem(kind: kind, scoreRatio: 0, samplesCount: 0),
        ),
    ];
    final radarLabels = <String>[
      for (final item in orderedSkills) _skillLabel(l10n, item.kind),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfacePrimary,
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.progressStatsSkillsTitle, style: AppTypography.h2),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 280.0;
                return SizedBox(
                  width: width,
                  height: 224,
                  child: CustomPaint(
                    painter: _SkillRadarPainter(
                      skills: orderedSkills,
                      labels: radarLabels,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < orderedSkills.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              _SkillProgressRow(
                cluster: _skillCluster(orderedSkills[i].kind),
                shape: _skillGlyphShape(orderedSkills[i].kind),
                label: _skillLabel(l10n, orderedSkills[i].kind),
                scoreRatio: orderedSkills[i].scoreRatio,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final class _SkillRadarPainter({
  required final List<SkillProgressItem> skills,
  required final List<String> labels,
}) extends CustomPainter {
  static const int _sides = 5;
  static const List<double> _rings = [0.25, 0.5, 0.75, 1.0];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 6);
    final maxRadius = math.min(size.width * 0.28, size.height * 0.34);

    final gridPaint = Paint()
      ..color = _radarGridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final ring in _rings) {
      final ringPath = Path();
      final r = maxRadius * ring;
      for (var i = 0; i < _sides; i++) {
        final pt = _vertexPoint(center, r, i);
        if (i == 0) {
          ringPath.moveTo(pt.dx, pt.dy);
        } else {
          ringPath.lineTo(pt.dx, pt.dy);
        }
      }
      ringPath.close();
      canvas.drawPath(ringPath, gridPaint);
    }

    for (var i = 0; i < _sides; i++) {
      canvas.drawLine(center, _vertexPoint(center, maxRadius, i), gridPaint);
    }

    final polygonPath = Path();
    final vertexDots = <Offset>[];
    for (var i = 0; i < _sides; i++) {
      final ratio = i < skills.length
          ? skills[i].scoreRatio.clamp(0.0, 1.0)
          : 0.0;
      final effectiveRatio = ratio <= 0.0 ? 0.05 : ratio;
      final pt = _vertexPoint(center, maxRadius * effectiveRatio, i);
      vertexDots.add(pt);
      if (i == 0) {
        polygonPath.moveTo(pt.dx, pt.dy);
      } else {
        polygonPath.lineTo(pt.dx, pt.dy);
      }
    }
    polygonPath.close();

    final fillPaint = Paint()
      ..color = _radarFillColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = _radarStrokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;
    final dotPaint = Paint()
      ..color = _radarStrokeColor
      ..style = PaintingStyle.fill;

    canvas
      ..drawPath(polygonPath, fillPaint)
      ..drawPath(polygonPath, strokePaint);
    for (final dot in vertexDots) {
      canvas.drawCircle(dot, 3.5, dotPaint);
    }

    final labelRadius = maxRadius + 14;
    for (var i = 0; i < _sides && i < labels.length; i++) {
      final anchor = _vertexPoint(center, labelRadius, i);
      final painter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: AppTypography.micro.copyWith(color: AppColors.inkSecondary),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.42);

      final rawDx = switch (i) {
        0 => anchor.dx - painter.width / 2,
        1 || 2 => anchor.dx,
        _ => anchor.dx - painter.width,
      };
      final rawDy = switch (i) {
        0 => anchor.dy - painter.height,
        2 || 3 => anchor.dy - painter.height * 0.2,
        _ => anchor.dy - painter.height * 0.5,
      };
      final maxDx = math.max(0.0, size.width - painter.width);
      final maxDy = math.max(0.0, size.height - painter.height);
      painter.paint(
        canvas,
        Offset(rawDx.clamp(0.0, maxDx), rawDy.clamp(0.0, maxDy)),
      );
    }
  }

  static Offset _vertexPoint(Offset center, double radius, int index) {
    final angle = -math.pi / 2 + (2 * math.pi * index / _sides);
    return Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
  }

  @override
  bool shouldRepaint(covariant _SkillRadarPainter oldDelegate) =>
      oldDelegate.skills != skills || oldDelegate.labels != labels;
}

final class const _SkillProgressRow({
  required final SemanticCluster cluster,
  required final SemanticGlyphShape shape,
  required final String label,
  required final double scoreRatio,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final clamped = scoreRatio.clamp(0.0, 1.0);
    final percentText = '${(clamped * 100).round()}%';

    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceMattePill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: SizedBox.square(
            dimension: 36,
            child: Center(
              child: SemanticGlyph(cluster: cluster, shape: shape, size: 18),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    percentText,
                    style: AppTypography.tabular(AppTypography.bodyStrong),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: ColoredBox(
                  color: _heatmapLevel0,
                  child: SizedBox(
                    height: 6,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: clamped,
                        child: ColoredBox(
                          color: cluster.accent,
                          child: const SizedBox.expand(),
                        ),
                      ),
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

final class const _ProgressStatsErrorCard({
  required final String message,
  required final double bottomInset,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(_cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.l10n.progressStatsTitle, style: AppTypography.h2),
              const SizedBox(height: 8),
              Text(message, style: AppTypography.subtitle),
              const SizedBox(height: 20),
              PrimaryPillButton(
                label: context.l10n.actionRetry,
                margin: EdgeInsets.zero,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
