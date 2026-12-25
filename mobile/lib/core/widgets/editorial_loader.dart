import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';

final class const EditorialOrbitalLoader({
  final double size = 52,
  final SemanticCluster? accentCluster,
  super.key,
}) extends StatefulWidget {
  @override
  State<EditorialOrbitalLoader> createState() => _EditorialOrbitalLoaderState();
}

final class _EditorialOrbitalLoaderState()
    extends State<EditorialOrbitalLoader>
    with SingleTickerProviderStateMixin {
  static final math.Random _random = math.Random();
  static int _lastClusterIndex = -1;

  late final AnimationController _controller;
  late final SemanticCluster _cluster;

  @override
  void initState() {
    super.initState();
    final provided = widget.accentCluster;
    if (provided != null) {
      _cluster = provided;
    } else {
      const values = SemanticCluster.values;
      var index = _random.nextInt(values.length);
      if (values.length > 1 && index == _lastClusterIndex) {
        index = (index + 1 + _random.nextInt(values.length - 1)) % values.length;
      }
      _lastClusterIndex = index;
      _cluster = values[index];
    }
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0.35;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) => CustomPaint(
          painter: _EditorialOrbitalLoaderPainter(
            progress: _controller.value,
            cluster: _cluster,
          ),
        ),
      ),
    ),
  );
}

final class const _EditorialOrbitalLoaderPainter({
  required final double progress,
  required final SemanticCluster cluster,
}) extends CustomPainter {
  static const Color _outerRingColor = Color(0xFFA2A2A6);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerRadius = size.shortestSide * 0.285;
    final strokeWidth = size.shortestSide * 0.11;
    final rawInOut = 0.5 * (1.0 - math.cos(2 * math.pi * progress));
    final inOut = Curves.easeInOutSine.transform(rawInOut);
    final smallCenterAngle = 4 * math.pi * progress;
    final rOut = outerRadius * 1.40;
    final rIn = outerRadius * 0.58;
    final rSmall = rOut + (rIn - rOut) * inOut;
    final smallSweep = ((outerRadius * 1.50) / rSmall).clamp(0.95, 2.55);

    final outerPaint = Paint()
      ..color = _outerRingColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final gapProgress = ((inOut - 0.14) / 0.52).clamp(0.0, 1.0);
    final gapFactor = Curves.easeInOutCubic.transform(gapProgress);
    final gapSweep = 2.15 * gapFactor;
    final gapCenter = smallCenterAngle - 0.25;

    if (gapSweep < 0.02) {
      canvas.drawCircle(center, outerRadius, outerPaint);
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        gapCenter + gapSweep / 2,
        2 * math.pi - gapSweep,
        false,
        outerPaint,
      );
    }

    final smallRect = Rect.fromCircle(center: center, radius: rSmall);
    final shaderRect = Rect.fromCircle(
      center: center,
      radius: rSmall + strokeWidth / 2,
    );
    final smallPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = AppGradients.cluster(cluster).createShader(shaderRect);

    canvas.drawArc(
      smallRect,
      smallCenterAngle - smallSweep / 2,
      smallSweep,
      false,
      smallPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _EditorialOrbitalLoaderPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.cluster != cluster;
}
