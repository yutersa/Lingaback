import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

enum WeeklySlotStatus() {
  pastEmpty,
  todayEmpty,
  filled,
  future,
}

final class const WeeklyTrackerDay({
  required final String label,
  required final WeeklySlotStatus status,
  final bool isToday = false,
  final SemanticCluster? cluster,
  final SemanticGlyphShape? glyphShape,
  final String? semanticsLabel,
});

final class const StickyWeeklyTracker({
  required final List<WeeklyTrackerDay> days,
  final ValueChanged<int>? onDayTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tapCallback = onDayTap;

    return Row(
      children: [
        for (var index = 0; index < days.length; index++)
          Expanded(
            child: _WeeklyDayColumn(
              day: days[index],
              onTap: tapCallback != null ? () => tapCallback(index) : null,
            ),
          ),
      ],
    );
  }
}

final class const _WeeklyDayColumn({
  required final WeeklyTrackerDay day,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final showTodayIndicator =
        day.isToday || day.status == WeeklySlotStatus.todayEmpty;
    final labelColor = day.status == WeeklySlotStatus.future
        ? AppColors.inkMuted
        : AppColors.inkPrimary;

    final Widget slotContent = switch (day.status) {
      WeeklySlotStatus.pastEmpty || WeeklySlotStatus.todayEmpty => const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceWeeklyPast,
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.borderWeeklySlot),
          ),
        ),
        child: Center(
          child: Icon(AppIcons.plus, size: 14, color: AppColors.inkWeeklyPlus),
        ),
      ),
      WeeklySlotStatus.filled => DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceWeeklyPast,
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.borderWeeklyFilledSlot),
          ),
        ),
        child: Center(
          child: SemanticGlyph(
            cluster: day.cluster ?? SemanticCluster.mint,
            shape: day.glyphShape ?? SemanticGlyphShape.flower,
            size: 28,
          ),
        ),
      ),
      WeeklySlotStatus.future => const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceWeeklyFuture,
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.borderWeeklyFutureSlot),
          ),
        ),
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 7,
          child: Align(
            alignment: Alignment.topCenter,
            child: showTodayIndicator
                ? const SizedBox(
                    width: 14,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.inkPrimary,
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        Text(
          day.label.toUpperCase(),
          style: AppTypography.micro.copyWith(fontSize: 12, color: labelColor),
        ),
        const SizedBox(height: 6),
        Semantics(
          button: onTap != null,
          label: day.semanticsLabel ?? day.label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox.square(dimension: 42, child: slotContent),
          ),
        ),
      ],
    );
  }
}
