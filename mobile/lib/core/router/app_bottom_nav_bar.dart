import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';

final class const AppBottomNavBar({
  required final int currentIndex,
  required final ValueChanged<int> onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final labels = [
      l10n.navLearn,
      l10n.navVocab,
      l10n.navLeague,
      l10n.navProfile,
    ];

    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 36 + bottomInset,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppGradients.bottomNavScrim,
              ),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                for (var index = 0; index < labels.length; index++)
                  Expanded(
                    child: _BottomNavItem(
                      label: labels[index],
                      index: index,
                      selected: index == currentIndex,
                      onTap: () {
                        AppHaptics.selection();
                        onTap(index);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

final class const _BottomNavItem({
  required final String label,
  required final int index,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    container: true,
    label: label,
    child: InkResponse(
      onTap: onTap,
      containedInkWell: true,
      highlightShape: BoxShape.rectangle,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      child: SizedBox(
        height: 62,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Center(
            child: CustomPaint(
              size: const Size.square(28),
              painter: _NavTabIconPainter(index: index, selected: selected),
            ),
          ),
        ),
      ),
    ),
  );
}

final class const _NavTabIconPainter({
  required final int index,
  required final bool selected,
}) extends CustomPainter {
  static const double _strokeWidth = 2.15;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24.0, size.height / 24.0);
    switch (index) {
      case 0:
        _paintHomeRays(canvas);
      case 1:
        _paintCalendar(canvas);
      case 2:
        _paintFriends(canvas);
      case 3:
        _paintBench(canvas);
    }
    canvas.restore();
  }

  void _paintHomeRays(Canvas canvas) {
    final segments = [
      (
        start: const Offset(12, 2.5),
        end: const Offset(12, 9.0),
        bounds: const Rect.fromLTRB(10, 2.5, 14, 9.0),
        cluster: SemanticCluster.coral,
      ),
      (
        start: const Offset(15.0, 12),
        end: const Offset(21.5, 12),
        bounds: const Rect.fromLTRB(15.0, 10, 21.5, 14),
        cluster: SemanticCluster.amber,
      ),
      (
        start: const Offset(12, 15.0),
        end: const Offset(12, 21.5),
        bounds: const Rect.fromLTRB(10, 15.0, 14, 21.5),
        cluster: SemanticCluster.mint,
      ),
      (
        start: const Offset(2.5, 12),
        end: const Offset(9.0, 12),
        bounds: const Rect.fromLTRB(2.5, 10, 9.0, 14),
        cluster: SemanticCluster.sky,
      ),
    ];

    for (final segment in segments) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round;

      if (selected) {
        paint.shader = AppGradients.cluster(segment.cluster)
            .createShader(segment.bounds);
      } else {
        paint.color = AppColors.navIconInactive;
      }

      canvas.drawLine(segment.start, segment.end, paint);
    }
  }

  void _paintCalendar(Canvas canvas) {
    final paint = Paint()
      ..color = selected ? AppColors.inkPrimary : AppColors.navIconInactive
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(3.5, 5.5, 20.5, 20.5),
          const Radius.circular(3.5),
        ),
        paint,
      )
      ..drawLine(const Offset(8, 3.0), const Offset(8, 6.5), paint)
      ..drawLine(const Offset(16, 3.0), const Offset(16, 6.5), paint)
      ..drawLine(const Offset(3.5, 10.0), const Offset(20.5, 10.0), paint);
  }

  void _paintFriends(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (selected) {
      paint.shader = AppGradients.tabSocialActive.createShader(
        const Rect.fromLTWH(0, 0, 24, 24),
      );
    } else {
      paint.color = AppColors.navIconInactive;
    }

    final primaryShoulders = Path()
      ..moveTo(3.5, 19.5)
      ..quadraticBezierTo(4.5, 14.2, 9.5, 14.2)
      ..quadraticBezierTo(14.5, 14.2, 15.5, 19.5);

    final secondaryShoulders = Path()
      ..moveTo(15.5, 14.5)
      ..quadraticBezierTo(19.5, 14.8, 20.5, 19.5);

    canvas
      ..drawCircle(const Offset(9.5, 8.5), 3.0, paint)
      ..drawPath(primaryShoulders, paint)
      ..drawCircle(const Offset(16.0, 9.5), 2.4, paint)
      ..drawPath(secondaryShoulders, paint);
  }

  void _paintBench(Canvas canvas) {
    final topPaint = Paint()
      ..color = selected ? AppColors.tabLibraryTop : AppColors.navIconInactive
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final legsPaint = Paint()
      ..color = selected ? AppColors.tabLibraryLegs : AppColors.navIconInactive
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(3.5, 5.5, 20.5, 9.5),
          const Radius.circular(1.75),
        ),
        topPaint,
      )
      ..drawLine(const Offset(7.5, 9.5), const Offset(5.0, 19.5), legsPaint)
      ..drawLine(const Offset(16.5, 9.5), const Offset(19.0, 19.5), legsPaint)
      ..drawLine(const Offset(6.3, 14.5), const Offset(17.7, 14.5), legsPaint);
  }

  @override
  bool shouldRepaint(covariant _NavTabIconPainter oldDelegate) =>
      oldDelegate.index != index || oldDelegate.selected != selected;
}
