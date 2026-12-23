import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';

enum ScrimDirection() {
  top,
  bottom,
}

final class const EditorialScrim({
  required final ScrimDirection direction,
  final double height = 72,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: direction == ScrimDirection.top
              ? AppGradients.topScrim
              : AppGradients.bottomScrim,
        ),
      ),
    ),
  );
}

final class const AmbientColorWashCard({
  required final SemanticCluster cluster,
  required final Widget child,
  final Alignment glowAlignment = const Alignment(0.75, 0.0),
  final double borderRadius = AppRadii.cardLarge,
  final EdgeInsetsGeometry padding = const EdgeInsets.all(20),
  final double? height,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceAmbientBase,
        gradient: AppGradients.ambientWash(cluster, center: glowAlignment),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: height != null
          ? SizedBox(height: height, child: content)
          : content,
    );
  }
}

final class const NightCatalogBackground({
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: AppGradients.nightCatalog),
    child: child,
  );
}

final class const BacklightHaloContainer({
  required final Widget child,
  final double borderRadius = AppRadii.card,
  final EdgeInsetsGeometry padding = const EdgeInsets.all(20),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      const Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppGradients.backlightHalo),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceNearBlack,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    ],
  );
}

enum EditorialTilePattern() {
  verticalLines,
  concentricRings,
  dotMatrix,
  horizontalDashes,
  crossingArcs,
  ellipticalOrbits,
  arcLabyrinth,
  nestedSquares,
  curvedFan,
  diagonalRays,
}

final class const EditorialSquircleTile({
  required final EditorialPalette palette,
  required final EditorialTilePattern pattern,
  required final String title,
  final String? counterLabel,
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final resolvedCounter = counterLabel;
    final hasCounter = resolvedCounter != null && resolvedCounter.isNotEmpty;
    return AspectRatio(
      aspectRatio: 1 / 1.05,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.squircle),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppGradients.editorialTile(palette),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _EditorialTilePatternPainter(pattern: pattern),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.h2,
                    ),
                  ),
                  if (hasCounter)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 24,
                      child: Text(
                        resolvedCounter,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontSize: 14,
                          color: const Color(0xE0FFFFFF),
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
  }
}

final class const _EditorialTilePatternPainter({
  required final EditorialTilePattern pattern,
}) extends CustomPainter {
  static const Color _inkColor = Color(0x24FFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = _inkColor
      ..strokeWidth = 1.25
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()..color = _inkColor;

    switch (pattern) {
      case EditorialTilePattern.verticalLines:
        _paintVerticalLines(canvas, size, strokePaint);
      case EditorialTilePattern.concentricRings:
        _paintConcentricRings(canvas, size, strokePaint);
      case EditorialTilePattern.dotMatrix:
        _paintDotMatrix(canvas, size, dotPaint);
      case EditorialTilePattern.horizontalDashes:
        _paintHorizontalDashes(canvas, size, strokePaint);
      case EditorialTilePattern.crossingArcs:
        _paintCrossingArcs(canvas, size, strokePaint);
      case EditorialTilePattern.ellipticalOrbits:
        _paintEllipticalOrbits(canvas, size, strokePaint);
      case EditorialTilePattern.arcLabyrinth:
        _paintArcLabyrinth(canvas, size, strokePaint);
      case EditorialTilePattern.nestedSquares:
        _paintNestedSquares(canvas, size, strokePaint);
      case EditorialTilePattern.curvedFan:
        _paintCurvedFan(canvas, size, strokePaint);
      case EditorialTilePattern.diagonalRays:
        _paintDiagonalRays(canvas, size, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialTilePatternPainter oldDelegate) =>
      oldDelegate.pattern != pattern;

  static void _paintVerticalLines(Canvas canvas, Size size, Paint paint) {
    final step = size.width / 8;
    for (var x = step * 0.5; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  static void _paintConcentricRings(Canvas canvas, Size size, Paint paint) {
    final center = size.center(Offset.zero);
    final maxRadius = size.longestSide * 0.72;
    for (var i = 1; i <= 5; i++) {
      canvas.drawCircle(center, maxRadius * (i / 5), paint);
    }
  }

  static void _paintDotMatrix(Canvas canvas, Size size, Paint paint) {
    final step = size.width / 7;
    for (var y = step * 0.5; y < size.height; y += step) {
      for (var x = step * 0.5; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.5, paint);
      }
    }
  }

  static void _paintHorizontalDashes(Canvas canvas, Size size, Paint paint) {
    final rowStep = size.height / 7;
    final dashLength = size.width * 0.16;
    final gap = size.width * 0.10;
    for (var row = 0; row < 7; row++) {
      final y = rowStep * (row + 0.5);
      var x = row.isOdd ? dashLength * 0.5 : 0.0;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset(x + dashLength, y), paint);
        x += dashLength + gap;
      }
    }
  }

  static void _paintCrossingArcs(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(-0.1 * w, 0.25 * h)
      ..quadraticBezierTo(0.5 * w, 0.05 * h, 1.1 * w, 0.75 * h)
      ..moveTo(-0.1 * w, 0.75 * h)
      ..quadraticBezierTo(0.5 * w, 0.95 * h, 1.1 * w, 0.25 * h)
      ..moveTo(0.2 * w, -0.1 * h)
      ..quadraticBezierTo(0.05 * w, 0.5 * h, 0.8 * w, 1.1 * h);
    canvas.drawPath(path, paint);
  }

  static void _paintEllipticalOrbits(Canvas canvas, Size size, Paint paint) {
    final center = size.center(Offset.zero);
    final rx = size.width * 0.58;
    final ry = size.height * 0.24;
    for (var i = 0; i < 3; i++) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate((i - 1) * (math.pi / 4))
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
          paint,
        )
        ..restore();
    }
  }

  static void _paintArcLabyrinth(Canvas canvas, Size size, Paint paint) {
    final center = size.center(Offset.zero);
    final maxRadius = size.longestSide * 0.65;
    for (var i = 1; i <= 4; i++) {
      final radius = maxRadius * (i / 4);
      final start = i * (math.pi / 3);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        math.pi * 1.45,
        false,
        paint,
      );
    }
  }

  static void _paintNestedSquares(Canvas canvas, Size size, Paint paint) {
    final center = size.center(Offset.zero);
    final base = size.shortestSide * 0.92;
    for (var i = 0; i < 4; i++) {
      final side = base * (1 - i * 0.2);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(i * (math.pi / 14))
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          paint,
        )
        ..restore();
    }
  }

  static void _paintCurvedFan(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    for (var i = 1; i <= 6; i++) {
      final t = i / 6;
      path
        ..moveTo(0, h)
        ..quadraticBezierTo(w * 0.25 * t, h * (1 - 0.85 * t), w, h * (1 - t));
    }
    canvas.drawPath(path, paint);
  }

  static void _paintDiagonalRays(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;
    final step = w / 6;
    for (var x = -h; x < w + h; x += step) {
      canvas.drawLine(Offset(x, h), Offset(x + h, 0), paint);
    }
  }
}

final class const HairlineDivider({
  final double horizontalIndent = 20,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: horizontalIndent),
    child: const SizedBox(
      height: 1,
      width: double.infinity,
      child: ColoredBox(color: AppColors.borderDivider),
    ),
  );
}
