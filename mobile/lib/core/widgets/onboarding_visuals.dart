import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_surfaces.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

final class const SplashRibbonAnimation({
  required final VoidCallback onCompleted,
  final Duration duration = const Duration(milliseconds: 900),
  super.key,
}) extends StatefulWidget {
  @override
  State<SplashRibbonAnimation> createState() => _SplashRibbonAnimationState();
}

final class _SplashRibbonAnimationState()
    extends State<SplashRibbonAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _didComplete = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_didComplete && mounted) {
        _didComplete = true;
        widget.onCompleted();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 1;
      if (!_didComplete) {
        _didComplete = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.onCompleted();
          }
        });
      }
      return;
    }
    if (!_didComplete && !_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.canvas,
    child: Center(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: const Size.square(180),
          painter: _SplashRibbonPainter(progress: _controller.value),
        ),
      ),
    ),
  );
}

final class const _SplashRibbonPainter({required final double progress})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final t = Curves.easeInOutCubic.transform(progress.clamp(0.0, 1.0));
    final radius = (size.shortestSide * 0.36) * (1 - t * 0.88);
    final stroke = (18.0 * (1 - t * 0.65)).clamp(4.0, 18.0);
    final sweep = (math.pi * 1.45) * (1 - t * 0.72);
    final spin = t * math.pi * 1.8;

    final amberRect = Rect.fromCircle(
      center: Offset(center.dx - radius * 0.14 * (1 - t), center.dy),
      radius: radius,
    );
    final coralRect = Rect.fromCircle(
      center: Offset(center.dx + radius * 0.14 * (1 - t), center.dy),
      radius: radius,
    );

    final amberPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          SemanticCluster.amber.gradientTop,
          SemanticCluster.amber.gradientBottom,
        ],
      ).createShader(amberRect);

    final coralPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          SemanticCluster.coral.gradientTop,
          SemanticCluster.sky.gradientBottom,
        ],
      ).createShader(coralRect);

    canvas
      ..drawArc(coralRect, spin + math.pi, sweep, false, coralPaint)
      ..drawArc(amberRect, spin, sweep, false, amberPaint);

    if (t > 0.45) {
      final dotT = ((t - 0.45) / 0.55).clamp(0.0, 1.0);
      final dotRadius = (22.0 * (1 - dotT * 0.72)).clamp(5.0, 22.0);
      final dotPaint = Paint()
        ..color = SemanticCluster.amber.accent.withValues(
          alpha: (1 - dotT * 0.2).clamp(0.0, 1.0),
        );
      canvas.drawCircle(center, dotRadius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SplashRibbonPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

final class const OnboardingHexLensVisual({
  final bool isActive = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<OnboardingHexLensVisual> createState() =>
      _OnboardingHexLensVisualState();
}

final class _OnboardingHexLensVisualState()
    extends State<OnboardingHexLensVisual>
    with SingleTickerProviderStateMixin {
  static const Duration _cycleDuration = Duration(milliseconds: 9000);
  static const List<SemanticCluster> _clusters = <SemanticCluster>[
    SemanticCluster.coral,
    SemanticCluster.amber,
    SemanticCluster.mint,
    SemanticCluster.sky,
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _cycleDuration,
  );
  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncPlayback();
  }

  @override
  void didUpdateWidget(OnboardingHexLensVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncPlayback();
    }
  }

  void _syncPlayback() {
    if (_disableAnimations) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    if (widget.isActive) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static SemanticGlyphShape? _glyphShapeForCell(int q, int r) =>
      switch ((q, r)) {
        (0, 0) => SemanticGlyphShape.flower,
        (1, 0) => SemanticGlyphShape.butterfly,
        (-1, 0) => SemanticGlyphShape.chevronStar,
        (0, 1) => SemanticGlyphShape.concaveSail,
        (0, -1) => SemanticGlyphShape.roundedHexagon,
        (1, -1) => SemanticGlyphShape.crown,
        (-1, 1) => SemanticGlyphShape.squircle,
        _ => null,
      };

  static SemanticCluster _clusterForCell(int q, int r) {
    final index =
        ((q + r * 3 + 1) % _clusters.length + _clusters.length) %
        _clusters.length;
    return _clusters[index];
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final angle = _controller.value * math.pi * 2;
          const stepX = 68.0;
          const stepY = 58.0;
          const baseDiameter = 52.0;

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 393.0;
              final height = constraints.maxHeight.isFinite
                  ? constraints.maxHeight
                  : 334.0;
              final cx = width * 0.5;
              final cy = height * 0.46;
              final panX = -math.sin(angle) * 20.0;
              final panY = -math.sin(angle * 2) * 10.0;
              final lensRawX = math.sin(angle) * 68.0;
              final lensRawY = math.sin(angle * 2) * 38.0;
              final rMin = ((-cy - 24) / stepY).floor();
              final rMax = ((height - cy + 24) / stepY).ceil();
              int? closestQ;
              int? closestR;
              var closestDistSq = double.infinity;

              for (var r = rMin; r <= rMax; r++) {
                final qMin = ((-cx - 28) / stepX - r * 0.5).floor();
                final qMax = ((width - cx + 28) / stepX - r * 0.5).ceil();
                for (var q = qMin; q <= qMax; q++) {
                  final rawX = (q + r * 0.5) * stepX;
                  final rawY = r * stepY;
                  final dx = rawX - lensRawX;
                  final dy = rawY - lensRawY;
                  final distSq = dx * dx + dy * dy;
                  if (distSq < closestDistSq) {
                    closestDistSq = distSq;
                    closestQ = q;
                    closestR = r;
                  }
                }
              }

              final children = <Widget>[];

              for (var r = rMin; r <= rMax; r++) {
                final qMin = ((-cx - 28) / stepX - r * 0.5).floor();
                final qMax = ((width - cx + 28) / stepX - r * 0.5).ceil();
                for (var q = qMin; q <= qMax; q++) {
                  final rawX = (q + r * 0.5) * stepX;
                  final rawY = r * stepY;
                  final dx = rawX - lensRawX;
                  final dy = rawY - lensRawY;
                  final distSq = dx * dx + dy * dy;
                  final dist = math.sqrt(distSq);
                  final focus = math.exp(-distSq / (2 * 64.0 * 64.0));
                  final push = dist > 0.001
                      ? 14.0 *
                            (dist / 64.0) *
                            math.exp(-distSq / (2 * 72.0 * 72.0))
                      : 0.0;
                  final nx = dist > 0.001 ? dx / dist : 0.0;
                  final ny = dist > 0.001 ? dy / dist : 0.0;
                  final diameter = baseDiameter * (1.0 + 0.44 * focus);
                  final left = cx + rawX + panX + nx * push - diameter * 0.5;
                  final top = cy + rawY + panY + ny * push - diameter * 0.5;
                  final cluster = _clusterForCell(q, r);
                  final glyphShape = _glyphShapeForCell(q, r);
                  final isClosestCell = q == closestQ && r == closestR;
                  final glyphMorph = isClosestCell && glyphShape != null
                      ? Curves.easeOutCubic.transform(
                          ((focus - 0.872) / 0.078).clamp(0.0, 1.0),
                        )
                      : 0.0;
                  final plateVisibility = (1.0 - glyphMorph).clamp(0.0, 1.0);
                  final topAlpha = ((0.36 + 0.42 * focus) * plateVisibility)
                      .clamp(0.0, 0.84);
                  final bottomAlpha = ((0.14 + 0.24 * focus) * plateVisibility)
                      .clamp(0.0, 0.52);

                  children.add(
                    Positioned(
                      left: left,
                      top: top,
                      child: SizedBox.square(
                        dimension: diameter,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (plateVisibility > 0.001)
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        cluster.gradientTop.withValues(
                                          alpha: topAlpha,
                                        ),
                                        cluster.gradientBottom.withValues(
                                          alpha: bottomAlpha,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (glyphShape != null && glyphMorph > 0.01)
                              Opacity(
                                opacity: glyphMorph,
                                child: Transform.scale(
                                  scale: 0.78 + 0.22 * glyphMorph,
                                  child: SemanticGlyph(
                                    cluster: cluster,
                                    shape: glyphShape,
                                    size: diameter,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
              }

              children
                ..add(
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: EditorialScrim(
                      direction: ScrimDirection.top,
                      height: 36,
                    ),
                  ),
                )
                ..add(
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: EditorialScrim(
                      direction: ScrimDirection.bottom,
                      height: 56,
                    ),
                  ),
                );

              return Stack(fit: StackFit.expand, children: children);
            },
          );
        },
      ),
    ),
  );
}

final class const OnboardingTrendChartVisual({
  required final List<String> dayLabels,
  final bool isActive = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<OnboardingTrendChartVisual> createState() =>
      _OnboardingTrendChartVisualState();
}

final class _OnboardingTrendChartVisualState()
    extends State<OnboardingTrendChartVisual>
    with SingleTickerProviderStateMixin {
  static const Duration _startDelay = Duration(milliseconds: 380);
  static const int _staggerMs = 380;
  static const int _glyphAnimMs = 620;
  static const int _totalDurationMs = _staggerMs * 6 + _glyphAnimMs;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalDurationMs),
  );
  Timer? _startTimer;
  bool _disableAnimations = false;
  bool _hasStartedForActive = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncPlayback();
  }

  @override
  void didUpdateWidget(OnboardingTrendChartVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncPlayback();
    }
  }

  void _syncPlayback() {
    if (_disableAnimations) {
      _startTimer?.cancel();
      _startTimer = null;
      _hasStartedForActive = true;
      _controller
        ..stop()
        ..value = 1;
      return;
    }
    if (!widget.isActive) {
      _startTimer?.cancel();
      _startTimer = null;
      _hasStartedForActive = false;
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    if (_hasStartedForActive) {
      return;
    }
    _hasStartedForActive = true;
    _controller
      ..stop()
      ..value = 0;
    _startTimer?.cancel();
    _startTimer = Timer(_startDelay, () {
      if (!mounted || !widget.isActive || _disableAnimations) {
        return;
      }
      _controller.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const heights = <double>[0.58, 0.36, 0.72, 0.44, 0.66, 0.28, 0.50];
    const clusters = <SemanticCluster>[
      SemanticCluster.coral,
      SemanticCluster.amber,
      SemanticCluster.mint,
      SemanticCluster.sky,
      SemanticCluster.amber,
      SemanticCluster.mint,
      SemanticCluster.coral,
    ];
    const shapes = <SemanticGlyphShape>[
      SemanticGlyphShape.flower,
      SemanticGlyphShape.chevronStar,
      SemanticGlyphShape.concaveSail,
      SemanticGlyphShape.roundedHexagon,
      SemanticGlyphShape.butterfly,
      SemanticGlyphShape.squircle,
      SemanticGlyphShape.crown,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : 260.0;
            final trackHeight = (height - 44).clamp(120.0, 260.0);

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              i < widget.dayLabels.length
                                  ? widget.dayLabels[i].toUpperCase()
                                  : '',
                              style: AppTypography.eyebrow,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: trackHeight,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CustomPaint(
                                    size: Size(2, trackHeight),
                                    painter: const _FadingColumnLinePainter(),
                                  ),
                                  Builder(
                                    builder: (context) {
                                      final start =
                                          (i * _staggerMs) / _totalDurationMs;
                                      const span =
                                          _glyphAnimMs / _totalDurationMs;
                                      final rawT =
                                          ((_controller.value - start) / span)
                                              .clamp(0.0, 1.0);
                                      final easedT = Curves.easeOutCubic
                                          .transform(rawT);
                                      final overshoot = rawT < 0.68
                                          ? Curves.easeOut.transform(
                                                  rawT / 0.68,
                                                ) *
                                                1.08
                                          : 1.08 -
                                                Curves.easeInOut.transform(
                                                      (rawT - 0.68) / 0.32,
                                                    ) *
                                                    0.08;
                                      final topY =
                                          (trackHeight - 38) * (1 - heights[i]);
                                      return Positioned(
                                        top: topY,
                                        child: Opacity(
                                          opacity: easedT,
                                          child: Transform.scale(
                                            scale: overshoot,
                                            child: SemanticGlyph(
                                              cluster: clusters[i],
                                              shape: shapes[i],
                                              size: 36,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

final class const _FadingColumnLinePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x26FFFFFF), Color(0x00FFFFFF)],
      ).createShader(rect)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _FadingColumnLinePainter oldDelegate) => false;
}

final class const OnboardingParticleSphereVisual({
  final bool isActive = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<OnboardingParticleSphereVisual> createState() =>
      _OnboardingParticleSphereVisualState();
}

final class _OnboardingParticleSphereVisualState()
    extends State<OnboardingParticleSphereVisual>
    with SingleTickerProviderStateMixin {
  static const Duration _cycleDuration = Duration(milliseconds: 8000);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _cycleDuration,
  );
  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncPlayback();
  }

  @override
  void didUpdateWidget(OnboardingParticleSphereVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncPlayback();
    }
  }

  void _syncPlayback() {
    if (_disableAnimations) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    if (widget.isActive) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : 393.0;
      final height = constraints.maxHeight.isFinite
          ? constraints.maxHeight
          : 334.0;
      final side = math.min(math.min(width * 0.76, height), 420.0);

      return Center(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: Size.square(side),
              painter: _ParticleSpherePainter(progress: _controller.value),
            ),
          ),
        ),
      );
    },
  );
}

final class const _ParticleSpherePainter({required final double progress})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final phase = progress * math.pi * 2;
    final breathe = 1.0 + 0.038 * math.sin(phase);
    final radius = size.shortestSide * 0.44 * breathe;
    final yaw = phase;
    final tilt = 0.28 + 0.05 * math.sin(phase);
    const dustyRose = Color(0xFFE5A8BE);

    for (var latStep = -5; latStep <= 5; latStep++) {
      final phi = latStep * (math.pi / 12);
      final ringRadius = math.cos(phi);
      final yRaw = math.sin(phi);
      final count = (16 * ringRadius).round().clamp(4, 16);

      for (var lonStep = 0; lonStep < count; lonStep++) {
        final theta = (lonStep / count) * math.pi * 2 + yaw;
        final xRaw = ringRadius * math.cos(theta);
        final zRaw = ringRadius * math.sin(theta);
        final yTilt = yRaw * math.cos(tilt) - zRaw * math.sin(tilt);
        final zTilt = yRaw * math.sin(tilt) + zRaw * math.cos(tilt);
        final depth = ((zTilt + 1) * 0.5).clamp(0.0, 1.0);
        final light = ((xRaw * 0.35 - yTilt * 0.45 + zTilt * 0.8 + 1) * 0.5)
            .clamp(0.0, 1.0);
        final dotRadius = 1.0 + 2.8 * math.pow(light, 1.4);
        final alpha = (0.12 + 0.88 * math.pow(depth, 1.2)).clamp(0.0, 1.0);
        final paint = Paint()..color = dustyRose.withValues(alpha: alpha);

        canvas.drawCircle(
          Offset(center.dx + xRaw * radius, center.dy + yTilt * radius),
          dotRadius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ParticleSpherePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
