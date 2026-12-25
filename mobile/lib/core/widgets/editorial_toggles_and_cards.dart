import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_buttons.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_surfaces.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

enum _SettingsRowVariant() {
  navigation,
  singleChoice,
  toggle,
}

final class const EditorialToggleSwitch({
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  final Color activeTrackColor = AppColors.inkPrimary,
  final bool triggerHaptic = true,
  final String? semanticsLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ValueChanged<bool>? callback = onChanged;
    final Color thumbColor = value && activeTrackColor.computeLuminance() > 0.5
        ? AppColors.inkOnPureWhite
        : AppColors.inkPrimary;

    return Semantics(
      toggled: value,
      enabled: callback != null,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: callback == null
            ? null
            : () {
                if (triggerHaptic) {
                  AppHaptics.toggle(isOn: !value);
                }
                callback(!value);
              },
        child: AnimatedContainer(
          duration: AppMotion.toggleTransition,
          width: 52,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: value ? activeTrackColor : AppColors.trackInactive,
          ),
          child: AnimatedAlign(
            duration: AppMotion.toggleTransition,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: thumbColor,
              ),
              child: const SizedBox.square(dimension: 22),
            ),
          ),
        ),
      ),
    );
  }
}

final class const PillToggleCard({
  required final IconData icon,
  required final String title,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  final String? subtitle,
  final Color activeTrackColor = AppColors.inkPrimary,
  final bool triggerHaptic = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ValueChanged<bool>? callback = onChanged;
    final String? subtitleText = subtitle;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Material(
        color: AppColors.surfacePrimary,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: callback == null
              ? null
              : () {
                  if (triggerHaptic) {
                    AppHaptics.toggle(isOn: !value);
                  }
                  callback(!value);
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 66),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: AppColors.inkPrimary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.rowTitle,
                        ),
                        if (subtitleText != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitleText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: const Color(0xFF7E7E7E),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  EditorialToggleSwitch(
                    value: value,
                    onChanged: callback,
                    activeTrackColor: activeTrackColor,
                    triggerHaptic: triggerHaptic,
                    semanticsLabel: title,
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

final class const SettingsListRow._({
  required final _SettingsRowVariant variant,
  required final String title,
  final IconData? leadingIcon,
  final Widget? leading,
  final VoidCallback? onTap,
  final bool selected = false,
  final bool value = false,
  final ValueChanged<bool>? onChanged,
  final bool triggerHaptic = true,
  final String? trailingText,
  final Widget? trailing,
  final bool showDivider = true,
  super.key,
}) extends StatelessWidget {
  factory navigation({
    required String title,
    required VoidCallback? onTap,
    IconData? leadingIcon,
    Widget? leading,
    String? trailingText,
    Widget? trailing,
    bool showDivider = true,
    Key? key,
  }) => ._(
    variant: _SettingsRowVariant.navigation,
    title: title,
    leadingIcon: leadingIcon,
    leading: leading,
    onTap: onTap,
    trailingText: trailingText,
    trailing: trailing,
    showDivider: showDivider,
    key: key,
  );

  factory singleChoice({
    required String title,
    required bool selected,
    required VoidCallback? onTap,
    bool showDivider = true,
    Key? key,
  }) => ._(
    variant: _SettingsRowVariant.singleChoice,
    title: title,
    selected: selected,
    onTap: onTap,
    showDivider: showDivider,
    key: key,
  );

  factory toggle({
    required String title,
    required bool value,
    required ValueChanged<bool>? onChanged,
    IconData? leadingIcon,
    bool triggerHaptic = true,
    bool showDivider = true,
    Key? key,
  }) => ._(
    variant: _SettingsRowVariant.toggle,
    title: title,
    leadingIcon: leadingIcon,
    value: value,
    onChanged: onChanged,
    triggerHaptic: triggerHaptic,
    showDivider: showDivider,
    key: key,
  );

  @override
  Widget build(BuildContext context) {
    final IconData? icon = leadingIcon;
    final Widget? customLeading = leading;
    final ValueChanged<bool>? toggleCallback = onChanged;
    final Widget? customTrailing = trailing;
    final String? trailingLabel = trailingText;
    final VoidCallback? tapCallback = onTap;
    final VoidCallback? rowTap = switch (variant) {
      _SettingsRowVariant.toggle => toggleCallback == null
          ? null
          : () {
              if (triggerHaptic) {
                AppHaptics.toggle(isOn: !value);
              }
              toggleCallback(!value);
            },
      _SettingsRowVariant.singleChoice => tapCallback == null
          ? null
          : () {
              AppHaptics.selection();
              tapCallback();
            },
      _SettingsRowVariant.navigation => tapCallback == null
          ? null
          : () {
              AppHaptics.lightTap();
              tapCallback();
            },
    };

    final bool isNavDisabled =
        variant == _SettingsRowVariant.navigation && rowTap == null;
    final Color leadingColor = isNavDisabled
        ? AppColors.inkTertiary
        : (variant == _SettingsRowVariant.toggle
              ? AppColors.inkToggleIcon
              : AppColors.inkSecondary);

    final Widget trailingWidget = switch (variant) {
      _SettingsRowVariant.navigation => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (customTrailing != null) ...[
            customTrailing,
            const SizedBox(width: 8),
          ] else if (trailingLabel != null && trailingLabel.isNotEmpty) ...[
            Text(
              trailingLabel,
              style: AppTypography.tabular(
                AppTypography.meta,
              ).copyWith(color: isNavDisabled ? AppColors.inkTertiary : null),
            ),
            const SizedBox(width: 8),
          ],
          Icon(
            AppIcons.arrowRight,
            size: 20,
            color: isNavDisabled ? AppColors.inkTertiary : AppColors.inkArrow,
          ),
        ],
      ),
      _SettingsRowVariant.singleChoice =>
        selected
            ? const Icon(AppIcons.check, size: 20, color: AppColors.inkPrimary)
            : const SizedBox(width: 20),
      _SettingsRowVariant.toggle => EditorialToggleSwitch(
        value: value,
        onChanged: toggleCallback,
        triggerHaptic: triggerHaptic,
        semanticsLabel: title,
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: variant != _SettingsRowVariant.toggle,
          selected: variant == _SettingsRowVariant.singleChoice
              ? selected
              : null,
          toggled: variant == _SettingsRowVariant.toggle ? value : null,
          enabled: rowTap != null,
          label: title,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: rowTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 62),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      if (customLeading != null) ...[
                        customLeading,
                        const SizedBox(width: 14),
                      ] else if (icon != null) ...[
                        Icon(icon, size: 22, color: leadingColor),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: isNavDisabled
                              ? AppTypography.rowTitle.copyWith(
                                  color: AppColors.inkTertiary,
                                )
                              : AppTypography.rowTitle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      trailingWidget,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showDivider) const HairlineDivider(),
      ],
    );
  }
}

final class const LedgerListRow({
  required final String title,
  required final String timestamp,
  required final String primaryDelta,
  final Color primaryDeltaColor = AppColors.inkPrimary,
  final List<String> secondaryDeltas = const [],
  final bool showDivider = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.rowTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timestamp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabular(AppTypography.meta),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    primaryDelta,
                    style: AppTypography.tabular(AppTypography.rowTitle)
                        .copyWith(color: primaryDeltaColor),
                  ),
                  for (final detail in secondaryDeltas) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: AppTypography.tabular(AppTypography.meta),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
      if (showDivider) const HairlineDivider(),
    ],
  );
}

final class const CompactHistoryCard({
  required final String title,
  required final String timestamp,
  required final SemanticCluster cluster,
  required final SemanticGlyphShape glyphShape,
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? tapCallback = onTap;

    return Semantics(
      button: tapCallback != null,
      label: '$title, $timestamp',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback == null
            ? null
            : () {
                AppHaptics.lightTap();
                tapCallback();
              },
        child: AmbientColorWashCard(
          cluster: cluster,
          height: 134,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h2SemiBold.copyWith(
                        color: cluster.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      timestamp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SemanticGlyph(cluster: cluster, shape: glyphShape, size: 66),
            ],
          ),
        ),
      ),
    );
  }
}

final class const UtilityActionCard({
  required final String title,
  required final IconData icon,
  required final VoidCallback? onPressed,
  required final String actionSemanticsLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfacePrimary,
      borderRadius: BorderRadius.circular(AppRadii.card),
    ),
    child: SizedBox(
      height: 134,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.h2,
              ),
            ),
            const SizedBox(width: 16),
            DarkUtilityIconButton(
              icon: icon,
              onPressed: onPressed,
              semanticsLabel: actionSemanticsLabel,
              size: 58,
            ),
          ],
        ),
      ),
    ),
  );
}

final class const ToolboxSlotShelf({
  required final List<Widget?> slots,
  required final ValueChanged<int> onEmptySlotTap,
  required final String addSemanticsLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 96,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: slots.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, index) {
        final Widget? slot = slots[index];
        if (slot != null) {
          return SizedBox(
            width: 76,
            height: 96,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.toolboxSlot),
              child: slot,
            ),
          );
        }
        return Semantics(
          button: true,
          label: addSemanticsLabel,
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(AppRadii.toolboxSlot),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.toolboxSlot),
              onTap: () => onEmptySlotTap(index),
              child: const CustomPaint(
                painter: _DashedSlotPainter(
                  color: AppColors.borderToolboxDash,
                  radius: AppRadii.toolboxSlot,
                ),
                child: SizedBox(
                  width: 76,
                  height: 96,
                  child: Center(
                    child: Icon(
                      AppIcons.plus,
                      size: 22,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

final class const _DashedSlotPainter({
  required final Color color,
  required final double radius,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashLength = 5.0;
    const dashGap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashLength;
        canvas.drawPath(
          metric.extractPath(
            distance,
            next > metric.length ? metric.length : next,
          ),
          paint,
        );
        distance = next + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedSlotPainter oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}
