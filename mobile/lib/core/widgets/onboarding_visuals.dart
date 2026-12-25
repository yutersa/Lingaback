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

  static const List<String> _englishFlagPool = <String>[
    'uk',
    'us',
    'ca',
    'au',
    'ie',
    'nz',
  ];

  static String _flagCodeForCell(int q, int r) => switch ((q, r)) {
    (0, 0) => 'uk',
    (1, 0) => 'us',
    (-1, 0) => 'ca',
    (0, 1) => 'au',
    (0, -1) => 'ie',
    (1, -1) => 'nz',
    (-1, 1) => 'uk',
    _ =>
      _englishFlagPool[(((q * 7 + r * 13 + 31) % _englishFlagPool.length) +
              _englishFlagPool.length) %
          _englishFlagPool.length],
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
                  final isClosestCell = q == closestQ && r == closestR;
                  final flagCode = isClosestCell
                      ? _flagCodeForCell(q, r)
                      : null;
                  final flagMorph = isClosestCell
                      ? Curves.easeOutCubic.transform(
                          ((focus - 0.74) / 0.20).clamp(0.0, 1.0),
                        )
                      : 0.0;
                  final plateVisibility = (1.0 - flagMorph).clamp(0.0, 1.0);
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
                            if (flagCode != null && flagMorph > 0.01)
                              Opacity(
                                opacity: flagMorph,
                                child: Transform.scale(
                                  scale: 0.86 + 0.14 * flagMorph,
                                  child: RepaintBoundary(
                                    child: CustomPaint(
                                      size: Size.square(diameter),
                                      painter: _CircularFlagPainter(
                                        code: flagCode,
                                        opacity: flagMorph,
                                      ),
                                    ),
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

final class const _CircularFlagPainter({
  required final String code,
  required final double opacity,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide * 0.5;
    final rect = Rect.fromCircle(center: center, radius: r);
    final x = rect.left;
    final y = rect.top;
    final d = rect.width;

    canvas
      ..save()
      ..clipPath(Path()..addOval(rect));

    switch (code) {
      case 'uk':
        _paintUk(canvas, x, y, d, r, center);
      case 'us':
        _paintUs(canvas, x, y, d, r);
      case 'ca':
        _paintCa(canvas, x, y, d, r, center);
      case 'au':
        _paintSouthernCross(canvas, x, y, d, r, center, redStars: false);
      case 'nz':
        _paintSouthernCross(canvas, x, y, d, r, center, redStars: true);
      case 'ie':
        _paintIe(canvas, x, y, d);
      default:
        _paintUk(canvas, x, y, d, r, center);
    }

    final vignettePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.2),
        radius: 1.0,
        colors: <Color>[
          Color(0x05000000),
          Color(0x24000000),
          Color(0x61000000),
        ],
        stops: <double>[0.15, 0.75, 1.0],
      ).createShader(rect);
    canvas
      ..drawRect(rect, vignettePaint)
      ..restore();

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0x73FFFFFF).withValues(alpha: 0.35 * opacity);
    canvas.drawCircle(center, r - 0.5, rimPaint);
  }

  static void _paintUk(
    Canvas canvas,
    double x,
    double y,
    double d,
    double r,
    Offset center,
  ) {
    final bg = Paint()..color = const Color(0xFF0D2A6B);
    final whiteStroke = Paint()
      ..color = const Color(0xFFF2F4F8)
      ..strokeWidth = r * 0.34
      ..style = PaintingStyle.stroke;
    final redStroke = Paint()
      ..color = const Color(0xFFD93040)
      ..strokeWidth = r * 0.14
      ..style = PaintingStyle.stroke;
    final whiteFill = Paint()..color = const Color(0xFFF2F4F8);
    final redFill = Paint()..color = const Color(0xFFD93040);

    canvas
      ..drawRect(Rect.fromLTWH(x, y, d, d), bg)
      ..drawLine(Offset(x, y), Offset(x + d, y + d), whiteStroke)
      ..drawLine(Offset(x + d, y), Offset(x, y + d), whiteStroke)
      ..drawLine(Offset(x, y), Offset(x + d, y + d), redStroke)
      ..drawLine(Offset(x + d, y), Offset(x, y + d), redStroke)
      ..drawRect(Rect.fromLTWH(x, center.dy - r * 0.28, d, r * 0.56), whiteFill)
      ..drawRect(Rect.fromLTWH(center.dx - r * 0.28, y, r * 0.56, d), whiteFill)
      ..drawRect(Rect.fromLTWH(x, center.dy - r * 0.16, d, r * 0.32), redFill)
      ..drawRect(Rect.fromLTWH(center.dx - r * 0.16, y, r * 0.32, d), redFill);
  }

  static void _paintUs(Canvas canvas, double x, double y, double d, double r) {
    final white = Paint()..color = const Color(0xFFF2F4F8);
    final red = Paint()..color = const Color(0xFFC9323E);
    final blue = Paint()..color = const Color(0xFF193366);
    canvas.drawRect(Rect.fromLTWH(x, y, d, d), white);
    final stripe = d / 11;
    for (var i = 0; i < 11; i += 2) {
      canvas.drawRect(Rect.fromLTWH(x, y + i * stripe, d, stripe), red);
    }
    canvas.drawRect(Rect.fromLTWH(x, y, d * 0.54, d * 0.52), blue);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        canvas.drawCircle(
          Offset(x + d * (0.16 + col * 0.13), y + d * (0.17 + row * 0.13)),
          r * 0.055,
          white,
        );
      }
    }
  }

  static void _paintCa(
    Canvas canvas,
    double x,
    double y,
    double d,
    double r,
    Offset center,
  ) {
    final red = Paint()..color = const Color(0xFFD42E3B);
    final white = Paint()..color = const Color(0xFFF2F4F8);
    final cx = center.dx;
    final cy = center.dy;
    final leaf = Path()
      ..moveTo(cx, cy - r * 0.34)
      ..lineTo(cx + r * 0.12, cy - r * 0.08)
      ..lineTo(cx + r * 0.30, cy - r * 0.04)
      ..lineTo(cx + r * 0.14, cy + r * 0.12)
      ..lineTo(cx + r * 0.18, cy + r * 0.28)
      ..lineTo(cx, cy + r * 0.20)
      ..lineTo(cx - r * 0.18, cy + r * 0.28)
      ..lineTo(cx - r * 0.14, cy + r * 0.12)
      ..lineTo(cx - r * 0.30, cy - r * 0.04)
      ..lineTo(cx - r * 0.12, cy - r * 0.08)
      ..close();
    canvas
      ..drawRect(Rect.fromLTWH(x, y, d * 0.27, d), red)
      ..drawRect(Rect.fromLTWH(x + d * 0.27, y, d * 0.46, d), white)
      ..drawRect(Rect.fromLTWH(x + d * 0.73, y, d * 0.27, d), red)
      ..drawPath(leaf, red);
  }

  static void _paintSouthernCross(
    Canvas canvas,
    double x,
    double y,
    double d,
    double r,
    Offset center, {
    required bool redStars,
  }) {
    final bg = Paint()..color = const Color(0xFF0F2B6E);
    final white = Paint()..color = const Color(0xFFF2F4F8);
    final red = Paint()..color = const Color(0xFFD93040);
    final starPaint = Paint()
      ..color = redStars ? const Color(0xFFE24450) : const Color(0xFFF2F4F8);

    canvas
      ..drawRect(Rect.fromLTWH(x, y, d, d), bg)
      ..drawRect(Rect.fromLTWH(x, y + r * 0.42, r, r * 0.20), white)
      ..drawRect(Rect.fromLTWH(x + r * 0.42, y, r * 0.20, r), white)
      ..drawRect(Rect.fromLTWH(x, y + r * 0.47, r, r * 0.10), red)
      ..drawRect(Rect.fromLTWH(x + r * 0.47, y, r * 0.10, r), red);

    const stars = <(double, double)>[
      (0.42, -0.22),
      (0.56, 0.05),
      (0.34, 0.26),
      (0.16, 0.42),
    ];
    for (final (sx, sy) in stars) {
      canvas.drawCircle(
        Offset(center.dx + r * sx, center.dy + r * sy),
        r * 0.08,
        starPaint,
      );
    }
  }

  static void _paintIe(Canvas canvas, double x, double y, double d) {
    final green = Paint()..color = const Color(0xFF1C8A52);
    final white = Paint()..color = const Color(0xFFF2F4F8);
    final orange = Paint()..color = const Color(0xFFE8833A);
    canvas
      ..drawRect(Rect.fromLTWH(x, y, d / 3, d), green)
      ..drawRect(Rect.fromLTWH(x + d / 3, y, d / 3, d), white)
      ..drawRect(Rect.fromLTWH(x + (d * 2) / 3, y, d / 3 + 1, d), orange);
  }

  @override
  bool shouldRepaint(covariant _CircularFlagPainter oldDelegate) =>
      oldDelegate.code != code || oldDelegate.opacity != opacity;
}
