import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';

enum EditorialResourceKind() {
  heart,
  gem,
}

final class EditorialResourceIcon extends StatelessWidget {
  const new heart({
    this.size = 16,
    this.depleted = false,
    super.key,
  }) : kind = EditorialResourceKind.heart,
       cluster = SemanticCluster.coral;

  const new gem({
    this.size = 16,
    this.cluster = SemanticCluster.sky,
    bool muted = false,
    super.key,
  }) : kind = EditorialResourceKind.gem,
       depleted = muted;

  final EditorialResourceKind kind;
  final double size;
  final SemanticCluster? cluster;
  final bool depleted;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _EditorialResourceIconPainter(
        kind: kind,
        cluster: cluster,
        depleted: depleted,
      ),
    ),
  );
}

final class const _EditorialResourceIconPainter({
  required final EditorialResourceKind kind,
  required final SemanticCluster? cluster,
  required final bool depleted,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24.0, size.height / 24.0);
    switch (kind) {
      case EditorialResourceKind.heart:
        _paintHeart(canvas);
      case EditorialResourceKind.gem:
        _paintGem(canvas);
    }
    canvas.restore();
  }

  void _paintHeart(Canvas canvas) {
    final path = Path()
      ..moveTo(12, 21.0)
      ..cubicTo(11.4, 21.0, 2.4, 15.2, 2.4, 8.8)
      ..cubicTo(2.4, 5.1, 5.2, 2.8, 8.2, 2.8)
      ..cubicTo(10.1, 2.8, 11.4, 3.8, 12.0, 5.2)
      ..cubicTo(12.6, 3.8, 13.9, 2.8, 15.8, 2.8)
      ..cubicTo(18.8, 2.8, 21.6, 5.1, 21.6, 8.8)
      ..cubicTo(21.6, 15.2, 12.6, 21.0, 12.0, 21.0)
      ..close();

    if (depleted) {
      canvas
        ..drawPath(path, Paint()..color = const Color(0xFF452429))
        ..drawPath(
          path,
          Paint()
            ..color = const Color(0xFF8C4650)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..strokeJoin = StrokeJoin.round,
        );
      return;
    }

    final resolvedCluster = cluster ?? SemanticCluster.coral;
    final fillPaint = Paint()
      ..shader = AppGradients.cluster(resolvedCluster)
          .createShader(const Rect.fromLTWH(2, 2.5, 20, 19));
    canvas.drawPath(path, fillPaint);

    final highlight = Path()
      ..moveTo(5.4, 9.0)
      ..quadraticBezierTo(5.6, 6.2, 8.0, 5.6);
    canvas.drawPath(
      highlight,
      Paint()
        ..color = const Color(0x42FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintGem(Canvas canvas) {
    final outer = Path()
      ..moveTo(13.3, 3.6)
      ..lineTo(18.9, 10.6)
      ..quadraticBezierTo(20.02, 12.0, 18.9, 13.4)
      ..lineTo(13.3, 20.4)
      ..quadraticBezierTo(12.0, 22.025, 10.7, 20.4)
      ..lineTo(5.1, 13.4)
      ..quadraticBezierTo(3.98, 12.0, 5.1, 10.6)
      ..lineTo(10.7, 3.6)
      ..quadraticBezierTo(12.0, 1.975, 13.3, 3.6)
      ..close();

    final basePaint = Paint();
    if (depleted) {
      basePaint.shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7B7B82), Color(0xFF4F4F56)],
      ).createShader(const Rect.fromLTWH(3.5, 2.0, 17.0, 20.0));
    } else {
      final resolvedCluster = cluster ?? SemanticCluster.sky;
      basePaint.shader = AppGradients.cluster(resolvedCluster)
          .createShader(const Rect.fromLTWH(3.5, 2.0, 17.0, 20.0));
    }

    canvas
      ..drawPath(outer, basePaint)
      ..save()
      ..clipPath(outer)
      ..drawRect(
        const Rect.fromLTWH(3.5, 2.0, 8.5, 20.0),
        Paint()..color = const Color(0x1CFFFFFF),
      )
      ..restore();

    final highlight = Path()
      ..moveTo(10.8, 5.4)
      ..lineTo(7.2, 10.0);
    canvas.drawPath(
      highlight,
      Paint()
        ..color = const Color(0x48FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _EditorialResourceIconPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.cluster != cluster ||
      oldDelegate.depleted != depleted;
}
