import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';

enum SemanticGlyphShape() {
  crown,
  zigzag,
  butterfly,
  chevronStar,
  concaveSail,
  roundedHexagon,
  flower,
  cloud,
  softPlus,
  squircle,
}

final class const SemanticGlyph({
  required final SemanticCluster cluster,
  required final SemanticGlyphShape shape,
  final double size = 64,
  final String? label,
  final double opacity = 1.0,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final clampedOpacity = opacity.clamp(0.0, 1.0);
    final glyph = CustomPaint(
      size: Size.square(size),
      painter: _SemanticGlyphPainter(
        cluster: cluster,
        shape: shape,
        opacity: clampedOpacity,
      ),
    );
    final resolvedLabel = label;
    final hasLabel = resolvedLabel != null && resolvedLabel.isNotEmpty;
    if (!hasLabel) {
      return SizedBox.square(dimension: size, child: glyph);
    }
    final labelStyle = clampedOpacity < 1.0
        ? AppTypography.glyphLabel.copyWith(
            color: AppTypography.glyphLabel.color?.withValues(
              alpha: clampedOpacity,
            ),
          )
        : AppTypography.glyphLabel;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          glyph,
          Padding(
            padding: EdgeInsets.all(size * 0.14),
            child: Text(
              resolvedLabel,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: labelStyle,
            ),
          ),
        ],
      ),
    );
  }
}

final class const _SemanticGlyphPainter({
  required final SemanticCluster cluster,
  required final SemanticGlyphShape shape,
  final double opacity = 1.0,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final clampedOpacity = opacity.clamp(0.0, 1.0);
    if (clampedOpacity <= 0) {
      return;
    }
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = AppGradients.cluster(cluster).createShader(rect);
    if (clampedOpacity < 1.0) {
      paint.color = const Color(0xFFFFFFFF).withValues(alpha: clampedOpacity);
    }
    final path = switch (shape) {
      SemanticGlyphShape.crown => _crownPath(size),
      SemanticGlyphShape.zigzag => _zigzagPath(size),
      SemanticGlyphShape.butterfly => _butterflyPath(size),
      SemanticGlyphShape.chevronStar => _chevronStarPath(size),
      SemanticGlyphShape.concaveSail => _concaveSailPath(size),
      SemanticGlyphShape.roundedHexagon => _roundedHexagonPath(size),
      SemanticGlyphShape.flower => _flowerPath(size),
      SemanticGlyphShape.cloud => _cloudPath(size),
      SemanticGlyphShape.softPlus => _softPlusPath(size),
      SemanticGlyphShape.squircle => _squirclePath(size),
    };
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SemanticGlyphPainter oldDelegate) =>
      oldDelegate.cluster != cluster ||
      oldDelegate.shape != shape ||
      oldDelegate.opacity != opacity;

  static Path _crownPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0.14 * w, 0.82 * h)
      ..lineTo(0.08 * w, 0.28 * h)
      ..lineTo(0.31 * w, 0.52 * h)
      ..lineTo(0.50 * w, 0.14 * h)
      ..lineTo(0.69 * w, 0.52 * h)
      ..lineTo(0.92 * w, 0.28 * h)
      ..lineTo(0.86 * w, 0.82 * h)
      ..close();
  }

  static Path _zigzagPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0.58 * w, 0.06 * h)
      ..lineTo(0.16 * w, 0.54 * h)
      ..lineTo(0.46 * w, 0.54 * h)
      ..lineTo(0.36 * w, 0.94 * h)
      ..lineTo(0.84 * w, 0.44 * h)
      ..lineTo(0.54 * w, 0.44 * h)
      ..close();
  }

  static Path _butterflyPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0.10 * w, 0.14 * h)
      ..lineTo(0.50 * w, 0.34 * h)
      ..lineTo(0.90 * w, 0.14 * h)
      ..lineTo(0.64 * w, 0.50 * h)
      ..lineTo(0.90 * w, 0.86 * h)
      ..lineTo(0.50 * w, 0.66 * h)
      ..lineTo(0.10 * w, 0.86 * h)
      ..lineTo(0.36 * w, 0.50 * h)
      ..close();
  }

  static Path _chevronStarPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0.50 * w, 0.04 * h)
      ..quadraticBezierTo(0.60 * w, 0.40 * h, 0.96 * w, 0.50 * h)
      ..quadraticBezierTo(0.60 * w, 0.60 * h, 0.50 * w, 0.96 * h)
      ..quadraticBezierTo(0.40 * w, 0.60 * h, 0.04 * w, 0.50 * h)
      ..quadraticBezierTo(0.40 * w, 0.40 * h, 0.50 * w, 0.04 * h)
      ..close();
  }

  static Path _concaveSailPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0.14 * w, 0.14 * h)
      ..quadraticBezierTo(0.50 * w, 0.28 * h, 0.86 * w, 0.14 * h)
      ..quadraticBezierTo(0.72 * w, 0.50 * h, 0.88 * w, 0.86 * h)
      ..quadraticBezierTo(0.50 * w, 0.72 * h, 0.12 * w, 0.86 * h)
      ..quadraticBezierTo(0.28 * w, 0.50 * h, 0.14 * w, 0.14 * h)
      ..close();
  }

  static Path _roundedHexagonPath(Size size) {
    const sides = 6;
    const fraction = 0.22;
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final radius = size.shortestSide * 0.45;
    final vertices = List<Offset>.generate(sides, (i) {
      final angle = -math.pi / 2 + i * (2 * math.pi / sides);
      return Offset(
        cx + radius * math.cos(angle),
        cy + radius * math.sin(angle),
      );
    });
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final prev = vertices[(i - 1 + sides) % sides];
      final curr = vertices[i];
      final next = vertices[(i + 1) % sides];
      final start = Offset.lerp(curr, prev, fraction) ?? curr;
      final end = Offset.lerp(curr, next, fraction) ?? curr;
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, end.dx, end.dy);
    }
    return path..close();
  }

  static Path _flowerPath(Size size) {
    const petals = 6;
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final s = size.shortestSide;
    final orbit = s * 0.23;
    final petalRadius = s * 0.21;
    final path = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: s * 0.24));
    for (var i = 0; i < petals; i++) {
      final angle = -math.pi / 2 + i * (2 * math.pi / petals);
      final center = Offset(
        cx + orbit * math.cos(angle),
        cy + orbit * math.sin(angle),
      );
      path.addOval(Rect.fromCircle(center: center, radius: petalRadius));
    }
    return path;
  }

  static Path _cloudPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..addRRect(
        RRect.fromLTRBR(
          0.12 * w,
          0.48 * h,
          0.88 * w,
          0.80 * h,
          Radius.circular(0.16 * h),
        ),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(0.26 * w, 0.58 * h), radius: 0.18 * w),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(0.42 * w, 0.40 * h), radius: 0.22 * w),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(0.64 * w, 0.46 * h), radius: 0.18 * w),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(0.75 * w, 0.62 * h), radius: 0.16 * w),
      );
  }

  static Path _softPlusPath(Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.5);
    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: 0.36 * w, height: 0.88 * h),
          Radius.circular(0.18 * w),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: 0.88 * w, height: 0.36 * h),
          Radius.circular(0.18 * h),
        ),
      );
  }

  static Path _squirclePath(Size size) {
    const steps = 64;
    const exponent = 2 / 3.4;
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final radius = size.shortestSide * 0.44;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final t = i * (2 * math.pi / steps);
      final cosT = math.cos(t);
      final sinT = math.sin(t);
      final x = cx + radius * cosT.sign * math.pow(cosT.abs(), exponent);
      final y = cy + radius * sinT.sign * math.pow(sinT.abs(), exponent);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }
}
