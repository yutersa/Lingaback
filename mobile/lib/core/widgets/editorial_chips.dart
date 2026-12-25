import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

enum AnalyticsScale() {
  week,
  month,
  all,
}

final class const EditorialFilterChip({
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
  final SemanticCluster cluster = SemanticCluster.coral,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? tapCallback = onTap;
    return Semantics(
      button: true,
      selected: selected,
      enabled: tapCallback != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        child: AnimatedContainer(
          duration: AppMotion.chipTransition,
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: ShapeDecoration(
            color: selected ? cluster.chipFill : AppColors.surfaceSecondary,
            shape: StadiumBorder(
              side: BorderSide(
                color: selected ? cluster.accent : AppColors.borderChip,
                width: selected ? 1.5 : 1,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: selected ? cluster.accent : AppColors.inkBodySoft,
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

final class const EditorialActionPresetPill({
  required final String label,
  required final SemanticCluster cluster,
  required final SemanticGlyphShape glyphShape,
  required final VoidCallback? onTap,
  final String? trailingMeta,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? tapCallback = onTap;
    final enabled = tapCallback != null;
    final resolvedMeta = trailingMeta?.trim();

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: AppColors.surfaceSecondary,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColors.borderChip),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: tapCallback == null
              ? null
              : () {
                  AppHaptics.lightTap();
                  tapCallback();
                },
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: enabled ? 1.0 : 0.45,
                    child: SemanticGlyph(
                      cluster: cluster,
                      shape: glyphShape,
                      size: 15,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: enabled
                            ? AppColors.inkPrimary
                            : AppColors.inkTertiary,
                      ),
                    ),
                  ),
                  if (resolvedMeta != null && resolvedMeta.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      resolvedMeta,
                      style: AppTypography.tabular(AppTypography.meta),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Icon(
                    AppIcons.arrowRight,
                    size: 14,
                    color: enabled
                        ? AppColors.inkSecondary
                        : AppColors.inkTertiary,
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

final class const EditorialAddChipButton({
  required final VoidCallback? onTap,
  required final String semanticsLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? tapCallback = onTap;
    return Semantics(
      button: true,
      enabled: tapCallback != null,
      label: semanticsLabel,
      child: Material(
        color: AppColors.surfaceSecondary,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.borderChip)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: tapCallback == null
              ? null
              : () {
                  AppHaptics.lightTap();
                  tapCallback();
                },
          child: const SizedBox(
            width: 54,
            height: 42,
            child: Center(
              child: Icon(AppIcons.plus, size: 18, color: AppColors.inkPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

final class const MonochromeChoiceCircle({
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
  final double? diameter,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isSingleWord = !label.trim().contains(' ');
    final labelText = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: isSingleWord ? 1 : 2,
      softWrap: !isSingleWord,
      overflow: isSingleWord ? TextOverflow.visible : TextOverflow.ellipsis,
      style: AppTypography.rowTitle.copyWith(
        color: selected ? AppColors.inkOnPureWhite : const Color(0xFF9E9E9E),
      ),
    );
    final Widget circle = AnimatedContainer(
      duration: AppMotion.chipTransition,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.surfaceSelectedMono : AppColors.canvas,
        border: Border.all(
          color: selected
              ? AppColors.surfaceSelectedMono
              : AppColors.borderMonoCircle,
        ),
      ),
      alignment: Alignment.center,
      child: isSingleWord
          ? FittedBox(fit: BoxFit.scaleDown, child: labelText)
          : labelText,
    );

    final double? fixedDiameter = diameter;
    final Widget sizedCircle = fixedDiameter == null
        ? AspectRatio(aspectRatio: 1, child: circle)
        : SizedBox.square(dimension: fixedDiameter, child: circle);

    final VoidCallback? tapCallback = onTap;
    return Semantics(
      button: true,
      selected: selected,
      enabled: tapCallback != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        child: sizedCircle,
      ),
    );
  }
}

final class const DualFloatingFilterPills({
  required final AnalyticsScale selectedScale,
  required final ValueChanged<AnalyticsScale> onScaleChanged,
  required final String rangeLabel,
  required final VoidCallback? onPreviousRange,
  required final VoidCallback? onNextRange,
  final String weekLabel = 'W',
  final String monthLabel = 'M',
  final String allLabel = '∞',
  final String previousSemanticsLabel = 'Previous',
  final String nextSemanticsLabel = 'Next',
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final segments = [
      (scale: AnalyticsScale.week, label: weekLabel),
      (scale: AnalyticsScale.month, label: monthLabel),
      (scale: AnalyticsScale.all, label: allLabel),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: AppColors.surfaceSecondary,
              shape: StadiumBorder(),
            ),
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final segment in segments)
                      _ScaleSegmentButton(
                        label: segment.label,
                        selected: segment.scale == selectedScale,
                        onTap: () => onScaleChanged(segment.scale),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: AppColors.surfaceSecondary,
                shape: StadiumBorder(),
              ),
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _RangeStepperButton(
                        icon: AppIcons.caretLeft,
                        semanticsLabel: previousSemanticsLabel,
                        onPressed: onPreviousRange,
                      ),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            rangeLabel.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.meta.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                        ),
                      ),
                      _RangeStepperButton(
                        icon: AppIcons.caretRight,
                        semanticsLabel: nextSemanticsLabel,
                        onPressed: onNextRange,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class const _ScaleSegmentButton({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: AnimatedContainer(
        duration: AppMotion.chipTransition,
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? AppColors.surfaceActiveSegment : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.inkPrimary : AppColors.inkSecondary,
          ),
        ),
      ),
    ),
  );
}

final class const _RangeStepperButton({
  required final IconData icon,
  required final String semanticsLabel,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: pressCallback == null
            ? null
            : () {
                AppHaptics.selection();
                pressCallback();
              },
        child: SizedBox(
          width: 32,
          height: 36,
          child: Center(
            child: Icon(
              icon,
              size: 16,
              color: enabled
                  ? AppColors.inkMuted
                  : AppColors.inkStepperDisabled,
            ),
          ),
        ),
      ),
    );
  }
}

final class const UnderlineTabBar({
  required final List<String> tabs,
  required final int selectedIndex,
  required final ValueChanged<int> onChanged,
  final bool enabled = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < tabs.length; index++)
        Expanded(
          child: _UnderlineTabItem(
            label: tabs[index],
            selected: index == selectedIndex,
            onTap: enabled ? () => onChanged(index) : null,
          ),
        ),
    ],
  );
}

final class const _UnderlineTabItem({
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? tapCallback = onTap;
    return Semantics(
      button: true,
      selected: selected,
      enabled: tapCallback != null,
      label: label,
      child: InkWell(
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
        child: SizedBox(
          height: 48,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.rowTitle.copyWith(
                        color: selected
                            ? AppColors.inkPrimary
                            : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: AppMotion.chipTransition,
                height: 2,
                color: selected ? AppColors.inkPrimary : Colors.transparent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class const SegmentedPillBar({
  required final List<String> labels,
  required final int selectedIndex,
  required final ValueChanged<int> onChanged,
  final bool enabled = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const ShapeDecoration(
      color: AppColors.surfaceSecondary,
      shape: StadiumBorder(),
    ),
    child: SizedBox(
      height: 44,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (var index = 0; index < labels.length; index++)
              Expanded(
                flex: labels[index].length.clamp(6, 16),
                child: _SegmentedPillItem(
                  label: labels[index],
                  selected: index == selectedIndex,
                  onTap: enabled ? () => onChanged(index) : null,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

final class const _SegmentedPillItem({
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? tapCallback = onTap;
    return Semantics(
      button: true,
      selected: selected,
      enabled: tapCallback != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.selection();
                tapCallback();
              },
        child: AnimatedContainer(
          duration: AppMotion.chipTransition,
          height: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: selected ? AppColors.surfaceActiveSegment : Colors.transparent,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.inkPrimary : AppColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
