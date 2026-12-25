import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';

final class const PrimaryPillButton({
  required final String label,
  required final VoidCallback? onPressed,
  final bool useIntroGradient = false,
  final bool isLoading = false,
  final double height = 56,
  final EdgeInsetsGeometry margin = const EdgeInsets.symmetric(horizontal: 20),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;
    final bool interactive = enabled && !isLoading;
    final bool activeFill = enabled || isLoading;
    final ShapeDecoration decoration = ShapeDecoration(
      shape: const StadiumBorder(),
      color: activeFill
          ? (useIntroGradient ? null : AppColors.inkPrimary)
          : AppColors.surfaceDisabled,
      gradient: activeFill && useIntroGradient
          ? AppGradients.primaryIntroCta
          : null,
    );

    return Padding(
      padding: margin,
      child: Semantics(
        button: true,
        enabled: interactive,
        label: label,
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: DecoratedBox(
            decoration: decoration,
            child: Material(
              type: MaterialType.transparency,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: interactive
                    ? () {
                        AppHaptics.mediumImpact();
                        pressCallback();
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Center(
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.inkOnPureWhite,
                            ),
                          )
                        : Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ctaPrimary.copyWith(
                              color: activeFill
                                  ? AppColors.inkOnPureWhite
                                  : AppColors.inkOnLight,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const InlinePillButton({
  required final String label,
  required final VoidCallback? onPressed,
  final bool isLoading = false,
  final double height = 44,
  final EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 28),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;
    final bool interactive = enabled && !isLoading;
    final bool activeFill = enabled || isLoading;

    return Semantics(
      button: true,
      enabled: interactive,
      label: label,
      child: Material(
        color: activeFill ? AppColors.inkPrimary : AppColors.surfaceDisabled,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: interactive
              ? () {
                  AppHaptics.mediumImpact();
                  pressCallback();
                }
              : null,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: padding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.inkOnPureWhite,
                      ),
                    )
                  else
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ctaPrimary.copyWith(
                          fontSize: 15,
                          color: activeFill
                              ? AppColors.inkOnPureWhite
                              : AppColors.inkOnLight,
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

final class const CircularActionButton({
  required final IconData icon,
  required final VoidCallback? onPressed,
  required final String semanticsLabel,
  final bool isLoading = false,
  final bool activeWhenDisabled = false,
  final double size = 56,
  final double iconSize = 22,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;
    final bool interactive = enabled && !isLoading;
    final bool activeFill = enabled || isLoading || activeWhenDisabled;

    return Semantics(
      button: true,
      enabled: interactive,
      label: semanticsLabel,
      child: Material(
        color: activeFill ? AppColors.inkPrimary : AppColors.surfaceDisabled,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: interactive
              ? () {
                  AppHaptics.mediumImpact();
                  pressCallback();
                }
              : null,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.inkOnPureWhite,
                      ),
                    )
                  : Icon(
                      icon,
                      size: iconSize,
                      color: activeFill
                          ? AppColors.inkOnPureWhite
                          : AppColors.inkOnLight,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const SkipPillButton({
  required final String label,
  required final VoidCallback? onPressed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    return Semantics(
      button: true,
      enabled: pressCallback != null,
      label: label,
      child: Material(
        color: AppColors.surfaceSkip,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: pressCallback == null
              ? null
              : () {
                  AppHaptics.lightTap();
                  pressCallback();
                },
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.link.copyWith(color: AppColors.inkSkip),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

final class const SecondaryGhostPillButton({
  required final String label,
  required final VoidCallback? onPressed,
  final bool isLoading = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;
    final bool interactive = enabled && !isLoading;

    return Semantics(
      button: true,
      enabled: interactive,
      label: label,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColors.borderGhost),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: interactive
              ? () {
                  AppHaptics.lightTap();
                  pressCallback();
                }
              : null,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Center(
                widthFactor: 1,
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.inkPrimary,
                        ),
                      )
                    : Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.link.copyWith(
                          color: enabled
                              ? AppColors.inkPrimary
                              : AppColors.inkTertiary,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const DestructiveOutlineButton({
  required final String label,
  required final VoidCallback? onPressed,
  final String? disclaimer,
  final bool isLoading = false,
  final EdgeInsetsGeometry margin = const EdgeInsets.symmetric(horizontal: 20),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;
    final bool interactive = enabled && !isLoading;
    final String? disclaimerText = disclaimer;

    final Widget button = Semantics(
      button: true,
      enabled: interactive,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: Material(
          color: AppColors.canvas,
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.borderDestructive),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: interactive
                ? () {
                    AppHaptics.lightTap();
                    pressCallback();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Center(
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.inkPrimary,
                        ),
                      )
                    : Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ctaPrimary.copyWith(
                          color: enabled
                              ? AppColors.inkPrimary
                              : AppColors.inkTertiary,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );

    if (disclaimerText == null) {
      return Padding(padding: margin, child: button);
    }

    return Padding(
      padding: margin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          button,
          const SizedBox(height: 12),
          Text(
            disclaimerText,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}

final class const AmbientGlassButton({
  required final String label,
  required final VoidCallback? onPressed,
  final double height = 52,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Material(
          color: AppColors.surfaceAmbientButton,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: pressCallback == null
                ? null
                : () {
                    AppHaptics.lightTap();
                    pressCallback();
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w500,
                    color: enabled
                        ? AppColors.inkPrimary
                        : AppColors.inkTertiary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const DarkUtilityIconButton({
  required final IconData icon,
  required final VoidCallback? onPressed,
  required final String semanticsLabel,
  final String? tooltip,
  final double size = 48,
  final bool outlined = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final VoidCallback? pressCallback = onPressed;
    final bool enabled = pressCallback != null;
    final double iconSize = size > 48 ? 22 : 20;
    final String? tooltipText = tooltip;

    final Widget button = Semantics(
      button: true,
      enabled: enabled,
      label: semanticsLabel,
      child: Material(
        color: outlined ? Colors.transparent : AppColors.surfaceUtility,
        shape: CircleBorder(
          side: outlined
              ? const BorderSide(color: AppColors.borderUtilityOutline)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: pressCallback == null
              ? null
              : () {
                  AppHaptics.lightTap();
                  pressCallback();
                },
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: Icon(
                icon,
                size: iconSize,
                color: enabled ? AppColors.inkPrimary : AppColors.inkTertiary,
              ),
            ),
          ),
        ),
      ),
    );

    if (tooltipText == null) {
      return button;
    }

    return Tooltip(message: tooltipText, child: button);
  }
}
