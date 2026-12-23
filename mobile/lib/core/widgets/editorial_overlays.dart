import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_buttons.dart';

final class const QuickGuideItem({
  required final IconData icon,
  required final String description,
});

final class const QuickGuideDialog({
  required final String title,
  required final List<QuickGuideItem> items,
  required final String actionLabel,
  final VoidCallback? onDismiss,
  super.key,
}) extends StatelessWidget {
  static Future<void> show(
    BuildContext context, {
    required String title,
    required List<QuickGuideItem> items,
    required String actionLabel,
  }) => showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.scrimBarrier,
    transitionDuration: AppMotion.modalFade,
    pageBuilder: (dialogContext, _, _) => QuickGuideDialog(
      title: title,
      items: items,
      actionLabel: actionLabel,
      onDismiss: () => Navigator.of(dialogContext).pop(),
    ),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => Center(
    child: FractionallySizedBox(
      widthFactor: 0.76,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Dialog(
          backgroundColor: AppColors.surfaceElevated,
          insetPadding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.modal),
          ),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.h2,
                ),
                const SizedBox(height: 24),
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        items[i].icon,
                        color: AppColors.inkPrimary,
                        size: 24,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          items[i].description,
                          style: AppTypography.body,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),
                InlinePillButton(
                  label: actionLabel,
                  onPressed:
                      onDismiss ?? () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

enum CoachmarkTailPosition() {
  top,
  bottom,
}

final class const CoachmarkTooltip({
  required final String title,
  required final String body,
  final CoachmarkTailPosition tailPosition = CoachmarkTailPosition.top,
  final double tailAlignmentX = 0.0,
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tail = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppRadii.coachmark),
      child: Align(
        alignment: Alignment(tailAlignmentX.clamp(-1.0, 1.0), 0),
        heightFactor: 1,
        child: RepaintBoundary(
          child: CustomPaint(
            size: const Size(16, 8),
            painter: _CoachmarkTailPainter(position: tailPosition),
          ),
        ),
      ),
    );
    final card = Material(
      color: AppColors.surfaceCoachmark,
      borderRadius: BorderRadius.circular(AppRadii.coachmark),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.bodyStrong.copyWith(
                  color: AppColors.inkOnPureWhite,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: AppTypography.body.copyWith(
                  fontSize: 14,
                  color: AppColors.inkCoachmarkBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tailPosition == CoachmarkTailPosition.top) tail,
          card,
          if (tailPosition == CoachmarkTailPosition.bottom) tail,
        ],
      ),
    );
  }
}

final class const _CoachmarkTailPainter({
  required final CoachmarkTailPosition position,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = switch (position) {
      CoachmarkTailPosition.top =>
        Path()
          ..moveTo(0, h)
          ..lineTo(w * 0.5, 0)
          ..lineTo(w, h)
          ..close(),
      CoachmarkTailPosition.bottom =>
        Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w * 0.5, h)
          ..close(),
    };
    canvas.drawPath(path, Paint()..color = AppColors.surfaceCoachmark);
  }

  @override
  bool shouldRepaint(covariant _CoachmarkTailPainter oldDelegate) =>
      oldDelegate.position != position;
}
