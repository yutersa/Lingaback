import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_buttons.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

final class const StreakPillBadge({
  required final String primaryText,
  required final String secondaryText,
  final bool uppercase = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final resolvedPrimary = uppercase ? primaryText.toUpperCase() : primaryText;
    final resolvedSecondary = uppercase
        ? secondaryText.toUpperCase()
        : secondaryText;
    final primaryStyle = uppercase
        ? AppTypography.tabular(AppTypography.eyebrow)
              .copyWith(color: AppColors.inkPrimary)
        : AppTypography.tabular(
            AppTypography.meta,
          ).copyWith(fontWeight: FontWeight.w600, color: AppColors.inkPrimary);
    final secondaryStyle = uppercase
        ? AppTypography.tabular(AppTypography.eyebrow)
              .copyWith(color: AppColors.inkSecondary)
        : AppTypography.tabular(AppTypography.meta);

    return SizedBox(
      height: 34,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.pill)),
          border: Border.all(color: AppColors.borderStreak),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                AppIcons.lightningFill,
                size: 15,
                color: AppColors.inkPrimary,
              ),
              const SizedBox(width: 6),
              Text(resolvedPrimary, style: primaryStyle),
              if (resolvedSecondary.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(resolvedSecondary, style: secondaryStyle),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

final class const DailyProgressRing({
  required final double progress,
  required final IconData centerIcon,
  required final VoidCallback? onCenterTap,
  required final String centerSemanticsLabel,
  final SemanticCluster cluster = SemanticCluster.amber,
  final double diameter = 220,
  final double strokeWidth = 28,
  final bool isLoading = false,
  final bool centerActive = false,
  final bool animate = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final clampedProgress = progress.clamp(0.0, 1.0);
    final buttonDiameter = (diameter * 0.34).clamp(52.0, 72.0);

    return SizedBox.square(
      dimension: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: animate ? 0 : clampedProgress,
              end: clampedProgress,
            ),
            duration: animate ? AppMotion.progressRing : Duration.zero,
            curve: Curves.easeOutCubic,
            builder: (context, animatedProgress, _) => CustomPaint(
              size: Size.square(diameter),
              painter: _ProgressRingPainter(
                progress: animatedProgress,
                strokeWidth: strokeWidth,
                cluster: cluster,
              ),
            ),
          ),
          CircularActionButton(
            icon: centerIcon,
            onPressed: onCenterTap,
            semanticsLabel: centerSemanticsLabel,
            isLoading: isLoading,
            activeWhenDisabled: centerActive,
            size: buttonDiameter,
          ),
        ],
      ),
    );
  }
}

final class const EditorialProgressBar({
  required final double progress,
  final SemanticCluster? cluster,
  final double height = 4.5,
  final Color trackColor = AppColors.trackRing,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final activeCluster = cluster;
    final clamped = progress.clamp(0.0, 1.0);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.pill)),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.pill)),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              widthFactor: clamped,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: activeCluster == null ? AppColors.inkPrimary : null,
                  gradient: activeCluster == null
                      ? null
                      : AppGradients.cluster(activeCluster),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppRadii.pill),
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

final class const _ProgressRingPainter({
  required final double progress,
  required final double strokeWidth,
  required final SemanticCluster cluster,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.shortestSide - strokeWidth) / 2;
    if (radius <= 0) {
      return;
    }

    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = AppColors.trackRing
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) {
      return;
    }

    if (progress >= 0.999) {
      final fullPaint = Paint()
        ..shader = AppGradients.clusterSweep(cluster).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawCircle(center, radius, fullPaint);
      return;
    }

    final arcPaint = Paint()
      ..shader = AppGradients.clusterSweep(cluster).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.cluster != cluster;
}

final class const GrammarMasteryEmblem({
  required final double mastery,
  required final SemanticCluster cluster,
  required final SemanticGlyphShape glyphShape,
  final bool isLocked = false,
  final double size = 38,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final clamped = mastery.clamp(0.0, 1.0);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _GrammarMasteryRingPainter(
              progress: clamped,
              cluster: cluster,
            ),
          ),
          Opacity(
            opacity: isLocked ? 0.38 : 1.0,
            child: SemanticGlyph(
              cluster: cluster,
              shape: glyphShape,
              size: size * 0.44,
            ),
          ),
        ],
      ),
    );
  }
}

final class const _GrammarMasteryRingPainter({
  required final double progress,
  required final SemanticCluster cluster,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 2.8;
    final radius = (size.shortestSide - strokeWidth) * 0.5;
    if (radius <= 0) {
      return;
    }
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = AppColors.trackRing
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.005) {
      return;
    }
    final arcPaint = Paint()
      ..shader = AppGradients.clusterSweep(cluster).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _GrammarMasteryRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.cluster != cluster;
}

final class const StoryProgressBar({
  required final int itemCount,
  required final int activeIndex,
  required final double activeProgress,
  final ValueChanged<int>? onSelect,
  final double activeTrackWidth = 48,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selectCallback = onSelect;
    final clampedProgress = activeProgress.clamp(0.0, 1.0);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < itemCount; index++) ...[
          if (index > 0) SizedBox(width: selectCallback == null ? 6 : 2),
          if (selectCallback == null)
            _buildSegment(index == activeIndex, clampedProgress)
          else
            Semantics(
              button: true,
              selected: index == activeIndex,
              label: '${index + 1}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => selectCallback(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 8,
                  ),
                  child: _buildSegment(index == activeIndex, clampedProgress),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildSegment(bool isActive, double clampedProgress) => isActive
      ? SizedBox(
          width: activeTrackWidth,
          height: 4.5,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.trackInactive,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: activeTrackWidth * clampedProgress,
                height: 4.5,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.inkPrimary,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadii.pill),
                    ),
                  ),
                ),
              ),
            ),
          ),
        )
      : const SizedBox.square(
          dimension: 4.5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.trackInactive,
              shape: BoxShape.circle,
            ),
          ),
        );
}

final class const CarouselDotIndicator({
  required final int count,
  required final int activeIndex,
  final ValueChanged<int>? onSelect,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selectCallback = onSelect;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < count; index++) ...[
          if (index > 0) SizedBox(width: selectCallback == null ? 6 : 2),
          if (selectCallback == null)
            _buildDot(index == activeIndex)
          else
            Semantics(
              button: true,
              selected: index == activeIndex,
              label: '${index + 1}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => selectCallback(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 8,
                  ),
                  child: _buildDot(index == activeIndex),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildDot(bool active) => active
      ? const SizedBox(
          width: 18,
          height: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceSelectedMono,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
            ),
          ),
        )
      : const SizedBox.square(
          dimension: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.trackInactive,
              shape: BoxShape.circle,
            ),
          ),
        );
}

final class const TickPaginationIndicator({
  required final int count,
  required final int activeIndex,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var index = 0; index < count; index++) ...[
        if (index > 0) const SizedBox(width: 10),
        if (index == activeIndex)
          const SizedBox(
            width: 5,
            height: 22,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.tickActive,
                borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
              ),
            ),
          )
        else
          const SizedBox(
            width: 2,
            height: 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.tickInactive,
                borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
              ),
            ),
          ),
      ],
    ],
  );
}

final class const EditorialSlideEntrance({
  required final Widget child,
  final Duration duration = const Duration(milliseconds: 350),
  final Offset beginOffset = const Offset(0, 0.06),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: 1),
    duration: duration,
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, t, target) {
      final dx = beginOffset.dx * (1 - t) * 160;
      final dy = beginOffset.dy * (1 - t) * 160;
      return Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(dx, dy), child: target),
      );
    },
  );
}

final class const FloatingCelebrationGlyphs({
  required final SemanticCluster cluster,
  required final SemanticGlyphShape shape,
  final double height = 180,
  final int count = 22,
  final bool fullScreen = false,
  final bool repeat = false,
  final double maxOpacity = 0.36,
  final double maxGlyphSize = 44,
  super.key,
}) extends StatefulWidget {
  @override
  State<FloatingCelebrationGlyphs> createState() =>
      _FloatingCelebrationGlyphsState();
}

final class const _FloatingGlyphSpec({
  required final double size,
  required final double baseXFraction,
  required final double staticYFraction,
  required final double phase,
  required final int speedCycles,
  required final double swayAmplitude,
  required final double swayCycles,
  required final double swayPhase,
  required final double startAngle,
  required final double rotationDelta,
  required final double depthOpacity,
}) {
  static List<_FloatingGlyphSpec> generate({
    required int count,
    required int seed,
    required double maxOpacity,
    required double maxGlyphSize,
  }) {
    final safeCount = count < 1 ? 1 : count;
    const goldenRatio = 0.6180339887498949;
    final rng = math.Random(seed);
    final clampedMaxOpacity = maxOpacity.clamp(0.08, 1.0);
    final minOpacity = (clampedMaxOpacity * 0.39).clamp(
      0.06,
      clampedMaxOpacity,
    );
    final clampedMaxSize = maxGlyphSize.clamp(12.0, 64.0);
    final minSize = math.min(16.0, clampedMaxSize);
    final sizeSpan = math.max(0.0, clampedMaxSize - minSize);

    return List<_FloatingGlyphSpec>.generate(safeCount, (index) {
      final size = minSize + (rng.nextDouble() * sizeSpan);
      final sizeT = sizeSpan > 0 ? (size - minSize) / sizeSpan : 0.5;
      final baseX = ((index * goldenRatio) + 0.13) % 1.0;
      final jitterX = (rng.nextDouble() - 0.5) * 0.06;
      final staticY =
          ((index + 0.5) / safeCount +
                  (rng.nextDouble() - 0.5) * (0.25 / safeCount))
              .clamp(0.06, 0.94);
      final phase = ((index / safeCount) + (rng.nextDouble() * 0.08)) % 1.0;
      final speedCycles = rng.nextDouble() > 0.7 ? 2 : 1;
      final swayAmplitude = 10.0 + (rng.nextDouble() * 18.0);
      final swayCycles = 1.0 + (rng.nextDouble() * 1.5);
      final swayPhase = rng.nextDouble() * 2 * math.pi;
      final startAngle = (rng.nextDouble() - 0.5) * 0.9;
      final direction = rng.nextBool() ? 1.0 : -1.0;
      final rotationDelta = direction * (0.5 + (rng.nextDouble() * 1.1));
      final depthOpacity =
          minOpacity + (sizeT * (clampedMaxOpacity - minOpacity));

      return _FloatingGlyphSpec(
        size: size,
        baseXFraction: (baseX + jitterX).clamp(0.04, 0.96),
        staticYFraction: staticY,
        phase: phase,
        speedCycles: speedCycles,
        swayAmplitude: swayAmplitude,
        swayCycles: swayCycles,
        swayPhase: swayPhase,
        startAngle: startAngle,
        rotationDelta: rotationDelta,
        depthOpacity: depthOpacity,
      );
    }, growable: false);
  }
}

final class _FloatingCelebrationGlyphsState()
    extends State<FloatingCelebrationGlyphs>
    with SingleTickerProviderStateMixin {
  static const Duration _celebrationDuration = Duration(milliseconds: 2200);
  static const Duration _ambientDuration = Duration(milliseconds: 9000);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _durationFor(widget.repeat),
  );
  late List<_FloatingGlyphSpec> _specs = _buildSpecs();
  bool _started = false;
  bool _disableAnimations = false;

  Duration _durationFor(bool repeat) =>
      repeat ? _ambientDuration : _celebrationDuration;

  List<_FloatingGlyphSpec> _buildSpecs() => _FloatingGlyphSpec.generate(
    count: widget.count,
    seed: (widget.cluster.index * 997) + (widget.shape.index * 37) + 13,
    maxOpacity: widget.maxOpacity,
    maxGlyphSize: widget.maxGlyphSize,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    _disableAnimations = disableAnimations;
    if (disableAnimations) {
      _controller.stop();
      return;
    }
    if (!_started) {
      _started = true;
      if (widget.repeat) {
        _controller.repeat();
      } else {
        _controller.forward();
      }
    } else if (widget.repeat && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant FloatingCelebrationGlyphs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count ||
        oldWidget.cluster != widget.cluster ||
        oldWidget.shape != widget.shape ||
        oldWidget.maxOpacity != widget.maxOpacity ||
        oldWidget.maxGlyphSize != widget.maxGlyphSize) {
      _specs = _buildSpecs();
    }
    if (oldWidget.repeat != widget.repeat) {
      _controller.duration = _durationFor(widget.repeat);
      if (!_disableAnimations) {
        _started = true;
        if (widget.repeat) {
          _controller.repeat();
        } else {
          _controller.forward(from: 0);
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildStack({
    required double width,
    required double height,
    required double raw,
    required bool staticMode,
  }) => Stack(
    clipBehavior: widget.fullScreen ? Clip.hardEdge : Clip.none,
    children: [
      for (final spec in _specs)
        _buildParticle(
          spec: spec,
          width: width,
          height: height,
          raw: raw,
          staticMode: staticMode,
        ),
    ],
  );

  Widget _buildParticle({
    required _FloatingGlyphSpec spec,
    required double width,
    required double height,
    required double raw,
    required bool staticMode,
  }) {
    final double left;
    final double top;
    final double angle;
    final double opacity;

    if (staticMode) {
      final maxLeft = math.max(4.0, width - spec.size - 4.0);
      left = (width * spec.baseXFraction - spec.size * 0.5).clamp(4.0, maxLeft);
      top = (height * spec.staticYFraction - spec.size * 0.5).clamp(
        0.0,
        math.max(0.0, height - spec.size),
      );
      angle = spec.startAngle;
      opacity = spec.depthOpacity * 0.6;
    } else if (widget.repeat) {
      final localT = ((raw * spec.speedCycles) + spec.phase) % 1.0;
      final sway =
          math.sin((localT * spec.swayCycles * 2 * math.pi) + spec.swayPhase) *
          spec.swayAmplitude;
      final rawLeft = (width * spec.baseXFraction) - (spec.size * 0.5) + sway;
      left = widget.fullScreen
          ? rawLeft
          : rawLeft.clamp(4.0, math.max(4.0, width - spec.size - 4.0));
      top = (height + spec.size * 0.5) - (localT * (height + spec.size * 2.0));
      angle = spec.startAngle + (localT * spec.rotationDelta);
      final fade = localT < 0.14
          ? Curves.easeOut.transform(localT / 0.14)
          : localT > 0.80
          ? 1 -
                Curves.easeIn.transform(
                  ((localT - 0.80) / 0.20).clamp(0.0, 1.0),
                )
          : 1.0;
      opacity = fade * spec.depthOpacity;
    } else {
      final delay = spec.phase * 0.35;
      final localT = ((raw - delay) / (1 - delay)).clamp(0.0, 1.0);
      final sway =
          math.sin((localT * spec.swayCycles * 2 * math.pi) + spec.swayPhase) *
          spec.swayAmplitude;
      final rawLeft = (width * spec.baseXFraction) - (spec.size * 0.5) + sway;
      left = widget.fullScreen
          ? rawLeft
          : rawLeft.clamp(4.0, math.max(4.0, width - spec.size - 4.0));
      top = (height - spec.size * 0.4) - (localT * (height + spec.size * 0.6));
      angle = spec.startAngle + (localT * spec.rotationDelta);
      final fade = localT < 0.20
          ? Curves.easeOut.transform(localT / 0.20)
          : localT > 0.58
          ? 1 -
                Curves.easeIn.transform(
                  ((localT - 0.58) / 0.42).clamp(0.0, 1.0),
                )
          : 1.0;
      opacity = fade * spec.depthOpacity;
    }

    return Positioned(
      left: 0,
      top: 0,
      child: Transform.translate(
        offset: Offset(left, top),
        child: Transform.rotate(
          angle: angle,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: SemanticGlyph(
              cluster: widget.cluster,
              shape: widget.shape,
              size: spec.size,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 320.0;
          final resolvedHeight =
              widget.fullScreen && constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : widget.height;

          final content = _disableAnimations
              ? _buildStack(
                  width: width,
                  height: resolvedHeight,
                  raw: 0,
                  staticMode: true,
                )
              : AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => _buildStack(
                    width: width,
                    height: resolvedHeight,
                    raw: _controller.value,
                    staticMode: false,
                  ),
                );

          return SizedBox(
            width: widget.fullScreen && constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : double.infinity,
            height: resolvedHeight,
            child: content,
          );
        },
      ),
    ),
  );
}
