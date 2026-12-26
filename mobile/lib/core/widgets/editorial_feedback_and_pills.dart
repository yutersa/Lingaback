import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_gradients.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_buttons.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_loader.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

final class const EditorialChoiceRow({
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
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
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.surfaceSelectedMono
                : AppColors.surfaceMattePill,
            borderRadius: BorderRadius.circular(AppRadii.actionRow),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: AppTypography.rowTitle.copyWith(
                color: selected
                    ? AppColors.inkOnPureWhite
                    : AppColors.inkPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const EditorialConfirmDialog({
  required final String title,
  required final String body,
  required final String confirmLabel,
  required final String cancelLabel,
  required final VoidCallback onConfirm,
  required final VoidCallback onCancel,
  final int confirmDelaySeconds = 0,
  final String Function(int remainingSeconds)? delayedConfirmLabelBuilder,
  super.key,
}) extends StatefulWidget {
  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String body,
    required String confirmLabel,
    required String cancelLabel,
    int confirmDelaySeconds = 0,
    String Function(int remainingSeconds)? delayedConfirmLabelBuilder,
  }) {
    AppHaptics.warning();
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: cancelLabel,
      barrierColor: AppColors.scrimBarrier,
      transitionDuration: AppMotion.modalFade,
      pageBuilder: (dialogContext, _, _) => EditorialConfirmDialog(
        title: title,
        body: body,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        confirmDelaySeconds: confirmDelaySeconds,
        delayedConfirmLabelBuilder: delayedConfirmLabelBuilder,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
        onCancel: () => Navigator.of(dialogContext).pop(false),
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<EditorialConfirmDialog> createState() => _EditorialConfirmDialogState();
}

final class _EditorialConfirmDialogState()
    extends State<EditorialConfirmDialog> {
  Timer? _countdownTimer;
  late int _remainingSeconds;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.confirmDelaySeconds > 0
        ? widget.confirmDelaySeconds
        : 0;
    if (_remainingSeconds > 0) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_remainingSeconds <= 1) {
          timer.cancel();
          setState(() {
            _remainingSeconds = 0;
          });
        } else {
          setState(() {
            _remainingSeconds -= 1;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = _remainingSeconds > 0;
    final resolvedConfirmLabel = isLocked
        ? (widget.delayedConfirmLabelBuilder?.call(_remainingSeconds) ??
              '${widget.confirmLabel} ($_remainingSeconds)')
        : widget.confirmLabel;

    return Center(
      child: FractionallySizedBox(
        widthFactor: 0.84,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Dialog(
            backgroundColor: AppColors.surfaceElevated,
            insetPadding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.modal),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: AppTypography.h2,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.body,
                    textAlign: TextAlign.center,
                    style: AppTypography.subtitle,
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      SecondaryGhostPillButton(
                        label: widget.cancelLabel,
                        onPressed: widget.onCancel,
                      ),
                      InlinePillButton(
                        label: resolvedConfirmLabel,
                        onPressed: isLocked ? null : widget.onConfirm,
                      ),
                    ],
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

final class const EditorialEyebrowPill({
  required final String label,
  final SemanticCluster? cluster,
  final bool uppercase = false,
  final Color? borderColor,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final activeCluster = cluster;
    final explicitBorder = borderColor;
    final displayText = uppercase ? label.toUpperCase() : label;
    final useEyebrowStyle =
        uppercase || displayText == displayText.toUpperCase();
    final textStyle =
        (useEyebrowStyle
                ? AppTypography.tabular(AppTypography.eyebrow)
                : AppTypography.tabular(AppTypography.meta)
                      .copyWith(fontWeight: FontWeight.w600))
            .copyWith(color: activeCluster?.accent ?? AppColors.inkPrimary);

    return SizedBox(
      height: 34,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: activeCluster?.chipFill ?? AppColors.surfaceMattePill,
          shape: explicitBorder != null
              ? StadiumBorder(side: BorderSide(color: explicitBorder))
              : const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            widthFactor: 1,
            child: Text(
              displayText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ),
      ),
    );
  }
}

final class const ResourceStatusPill({
  required final String text,
  final IconData? icon,
  final Widget? leading,
  final String? secondaryText,
  final Color? accentColor,
  final VoidCallback? onTap,
  final String? semanticsLabel,
  final bool uppercase = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final leadingIcon = icon;
    final leadingWidget = leading;
    final trailingText = secondaryText;
    final resolvedColor = accentColor ?? AppColors.inkPrimary;
    final tapCallback = onTap;
    final displayText = uppercase ? text.toUpperCase() : text;
    final displaySecondary = trailingText == null
        ? null
        : (uppercase ? trailingText.toUpperCase() : trailingText);
    final primaryAllCaps =
        uppercase || displayText == displayText.toUpperCase();
    final primaryStyle =
        (primaryAllCaps
                ? AppTypography.tabular(AppTypography.eyebrow)
                : AppTypography.tabular(AppTypography.meta)
                      .copyWith(fontWeight: FontWeight.w600))
            .copyWith(color: resolvedColor);
    final secondaryAllCaps =
        displaySecondary != null &&
        (uppercase || displaySecondary == displaySecondary.toUpperCase());
    final secondaryStyle =
        (secondaryAllCaps
                ? AppTypography.tabular(AppTypography.eyebrow)
                : AppTypography.tabular(AppTypography.meta))
            .copyWith(color: AppColors.inkSecondary);

    final content = SizedBox(
      height: 34,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surfaceMattePill,
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingWidget != null) ...[
                leadingWidget,
                const SizedBox(width: 6),
              ] else if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 14, color: resolvedColor),
                const SizedBox(width: 6),
              ],
              Text(displayText, style: primaryStyle),
              if (displaySecondary != null && displaySecondary.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(displaySecondary, style: secondaryStyle),
              ],
            ],
          ),
        ),
      ),
    );

    if (tapCallback == null) {
      return Semantics(label: semanticsLabel, child: content);
    }

    return Semantics(
      button: true,
      label: semanticsLabel ?? text,
      child: Material(
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: tapCallback,
          child: content,
        ),
      ),
    );
  }
}

final class const EditorialPricePillButton({
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final Widget? leading,
  final bool isLoading = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final bool interactive = enabled && !isLoading;
    final IconData? leadingIcon = icon;
    final Widget? leadingWidget = leading;

    return Semantics(
      button: true,
      enabled: interactive,
      label: label,
      child: Material(
        color: enabled ? AppColors.surfaceMattePill : AppColors.surfacePrimary,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: interactive ? onPressed : null,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                widthFactor: 1,
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.inkPrimary,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (leadingWidget != null) ...[
                            leadingWidget,
                            const SizedBox(width: 6),
                          ] else if (leadingIcon != null) ...[
                            Icon(
                              leadingIcon,
                              size: 16,
                              color: enabled
                                  ? AppColors.inkPrimary
                                  : AppColors.inkSecondary,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.tabular(AppTypography.link)
                                .copyWith(
                                  color: enabled
                                      ? AppColors.inkPrimary
                                      : AppColors.inkSecondary,
                                ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const EditorialFlashcard({
  required final String word,
  required final String revealLabel,
  required final bool revealed,
  required final VoidCallback? onTapReveal,
  final VoidCallback? onSwipeLeft,
  final VoidCallback? onSwipeRight,
  final VoidCallback? onSpeak,
  final String? speakTooltip,
  final String? translation,
  final String? contextSentence,
  final EditorialPalette palette = EditorialPalette.pineForest,
  super.key,
}) extends StatefulWidget {
  @override
  State<EditorialFlashcard> createState() => _EditorialFlashcardState();
}

final class _EditorialFlashcardState()
    extends State<EditorialFlashcard>
    with SingleTickerProviderStateMixin {
  double _dragOffsetX = 0;
  double _springStartX = 0;

  late final AnimationController _springController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  )..addListener(_onSpringTick);

  void _onSpringTick() {
    if (!mounted) {
      return;
    }
    final curved = Curves.easeOutCubic.transform(_springController.value);
    setState(() {
      _dragOffsetX = _springStartX * (1 - curved);
    });
  }

  void _springBack({required bool disableAnimations}) {
    if (disableAnimations || _dragOffsetX.abs() < 0.5) {
      _springController.stop();
      setState(() {
        _dragOffsetX = 0;
      });
      return;
    }
    _springStartX = _dragOffsetX;
    _springController.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant EditorialFlashcard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.word != widget.word ||
            oldWidget.revealed != widget.revealed) &&
        (_dragOffsetX != 0 || _springController.isAnimating)) {
      _springController.stop();
      _dragOffsetX = 0;
    }
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTranslation = widget.translation;
    final resolvedSentence = widget.contextSentence;
    final swipeLeft = widget.onSwipeLeft;
    final swipeRight = widget.onSwipeRight;
    final speakCallback = widget.onSpeak;
    final speakLabel = widget.speakTooltip ?? '';
    final allowSwipe =
        widget.revealed && (swipeLeft != null || swipeRight != null);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final dragThreshold = (cardWidth * 0.28).clamp(64.0, 100.0);
        final maxOffset = cardWidth * 0.6;
        final dragProgress = (_dragOffsetX.abs() / dragThreshold).clamp(
          0.0,
          1.0,
        );
        final Color? highlightAccent = _dragOffsetX < -1 && swipeLeft != null
            ? SemanticCluster.coral.accent
            : (_dragOffsetX > 1 && swipeRight != null
                  ? SemanticCluster.mint.accent
                  : null);
        final translateX = disableAnimations ? 0.0 : _dragOffsetX;
        final rotation = disableAnimations
            ? 0.0
            : (_dragOffsetX / 1200).clamp(-0.14, 0.14);

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: allowSwipe
              ? (_) {
                  if (_springController.isAnimating) {
                    _springController.stop();
                  }
                }
              : null,
          onHorizontalDragUpdate: allowSwipe
              ? (details) {
                  final rawDelta = details.delta.dx;
                  final movingIntoDisabledDirection =
                      (rawDelta < 0 &&
                          _dragOffsetX <= 0 &&
                          swipeLeft == null) ||
                      (rawDelta > 0 && _dragOffsetX >= 0 && swipeRight == null);
                  final appliedDelta = movingIntoDisabledDirection
                      ? rawDelta * 0.25
                      : rawDelta;
                  setState(() {
                    _dragOffsetX = (_dragOffsetX + appliedDelta).clamp(
                      -maxOffset,
                      maxOffset,
                    );
                  });
                }
              : null,
          onHorizontalDragEnd: allowSwipe
              ? (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if ((velocity < -300 || _dragOffsetX <= -dragThreshold) &&
                      swipeLeft != null) {
                    swipeLeft();
                    return;
                  }
                  if ((velocity > 300 || _dragOffsetX >= dragThreshold) &&
                      swipeRight != null) {
                    swipeRight();
                    return;
                  }
                  _springBack(disableAnimations: disableAnimations);
                }
              : null,
          onHorizontalDragCancel: allowSwipe
              ? () => _springBack(disableAnimations: disableAnimations)
              : null,
          child: Transform.translate(
            offset: Offset(translateX, 0),
            child: Transform.rotate(
              angle: rotation,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.cardLarge),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: highlightAccent == null
                      ? const BoxDecoration()
                      : BoxDecoration(
                          color: highlightAccent.withValues(
                            alpha: dragProgress * 0.18,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppRadii.cardLarge,
                          ),
                        ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppGradients.editorialTile(widget.palette),
                      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
                    ),
                    child: Stack(
                      children: [
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            onTap: switch ((
                              widget.revealed,
                              widget.onTapReveal,
                            )) {
                              (false, final VoidCallback callback) => () {
                                AppHaptics.lightTap();
                                callback();
                              },
                              _ => null,
                            },
                            child: Padding(
                              padding: speakCallback != null
                                  ? const EdgeInsets.fromLTRB(24, 64, 24, 32)
                                  : const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 32,
                                    ),
                              child: Center(
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        widget.word,
                                        textAlign: TextAlign.center,
                                        style: AppTypography.h1SemiBold,
                                      ),
                                      const SizedBox(height: 24),
                                      AnimatedSwitcher(
                                        duration: disableAnimations
                                            ? Duration.zero
                                            : const Duration(milliseconds: 320),
                                        transitionBuilder: disableAnimations
                                            ? (child, _) => child
                                            : (child, animation) {
                                                final curved = CurvedAnimation(
                                                  parent: animation,
                                                  curve: Curves.easeOutCubic,
                                                );
                                                return AnimatedBuilder(
                                                  animation: curved,
                                                  child: child,
                                                  builder: (context, target) {
                                                    final angle =
                                                        (1 - curved.value) *
                                                        math.pi *
                                                        0.35;
                                                    return Opacity(
                                                      opacity: curved.value,
                                                      child: Transform(
                                                        alignment:
                                                            Alignment.center,
                                                        transform:
                                                            Matrix4.identity()
                                                              ..setEntry(
                                                                3,
                                                                2,
                                                                0.0012,
                                                              )
                                                              ..rotateY(angle),
                                                        child: target,
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                        child: widget.revealed
                                            ? Column(
                                                key: const ValueKey<bool>(true),
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (resolvedTranslation !=
                                                      null)
                                                    Text(
                                                      resolvedTranslation,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: AppTypography.h2,
                                                    ),
                                                  if (resolvedSentence !=
                                                          null &&
                                                      resolvedSentence
                                                          .isNotEmpty) ...[
                                                    const SizedBox(height: 16),
                                                    Text(
                                                      resolvedSentence,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: AppTypography.body
                                                          .copyWith(
                                                            color: const Color(
                                                              0xC7FFFFFF,
                                                            ),
                                                          ),
                                                    ),
                                                  ],
                                                ],
                                              )
                                            : ConstrainedBox(
                                                key: const ValueKey<bool>(
                                                  false,
                                                ),
                                                constraints:
                                                    const BoxConstraints(
                                                      maxWidth: 240,
                                                    ),
                                                child: AmbientGlassButton(
                                                  label: widget.revealLabel,
                                                  onPressed: widget.onTapReveal,
                                                ),
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (speakCallback != null)
                          Positioned(
                            top: 16,
                            right: 16,
                            child: DarkUtilityIconButton(
                              icon: AppIcons.speakerHigh,
                              size: 40,
                              tooltip: widget.speakTooltip,
                              semanticsLabel: speakLabel,
                              onPressed: speakCallback,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

final class const SrsRatingPillBar({
  required final String againLabel,
  required final String hardLabel,
  required final String goodLabel,
  required final String easyLabel,
  required final VoidCallback? onAgain,
  required final VoidCallback? onHard,
  required final VoidCallback? onGood,
  required final VoidCallback? onEasy,
  final int? highlightedIndex,
  final String? suggestedBadgeLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final badgeLabel = suggestedBadgeLabel;
    final suggestedSlot = highlightedIndex;
    final SemanticCluster? suggestedCluster = switch (suggestedSlot) {
      0 => SemanticCluster.coral,
      1 => SemanticCluster.amber,
      2 => SemanticCluster.sky,
      3 => SemanticCluster.mint,
      _ => null,
    };
    final AlignmentGeometry badgeAlignment = switch (suggestedSlot) {
      0 => Alignment.centerLeft,
      1 => const Alignment(-0.34, 0),
      2 => const Alignment(0.34, 0),
      3 => Alignment.centerRight,
      _ => Alignment.center,
    };

    final row = Row(
      children: [
        Expanded(
          child: _SrsRatingPill(
            label: againLabel,
            cluster: SemanticCluster.coral,
            highlighted: suggestedSlot == 0,
            onTap: onAgain,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SrsRatingPill(
            label: hardLabel,
            cluster: SemanticCluster.amber,
            highlighted: suggestedSlot == 1,
            onTap: onHard,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SrsRatingPill(
            label: goodLabel,
            cluster: SemanticCluster.sky,
            highlighted: suggestedSlot == 2,
            onTap: onGood,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SrsRatingPill(
            label: easyLabel,
            cluster: SemanticCluster.mint,
            highlighted: suggestedSlot == 3,
            onTap: onEasy,
          ),
        ),
      ],
    );

    if (suggestedCluster == null || badgeLabel == null || badgeLabel.isEmpty) {
      return row;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: badgeAlignment,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: suggestedCluster.chipFill,
              shape: StadiumBorder(
                side: BorderSide(
                  color: suggestedCluster.accent.withValues(alpha: 0.65),
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                badgeLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.micro.copyWith(
                  color: suggestedCluster.accent,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        row,
      ],
    );
  }
}

final class const _SrsRatingPill({
  required final String label,
  required final SemanticCluster cluster,
  required final VoidCallback? onTap,
  final bool highlighted = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final shape = highlighted
        ? StadiumBorder(side: BorderSide(color: cluster.accent, width: 1.5))
        : const StadiumBorder();

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: AnimatedOpacity(
        duration: AppMotion.chipTransition,
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: cluster.chipFill,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTypography.caption.copyWith(
                        fontWeight: highlighted
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: cluster.accent,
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

final class const FillBlankPromptText({
  required final String text,
  required final String filledAnswer,
  required final SemanticCluster cluster,
  final TextStyle? style,
  final VoidCallback? onClearAnswer,
  super.key,
}) extends StatelessWidget {
  static final RegExp _blankPattern = RegExp('_{2,}');

  static bool containsBlank(String text) => _blankPattern.hasMatch(text);

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? AppTypography.h2;
    final match = _blankPattern.firstMatch(text);
    if (match == null) {
      return Text(text, style: baseStyle);
    }

    final before = text.substring(0, match.start);
    final after = text.substring(match.end);
    final trimmedAnswer = filledAnswer.trim();
    final hasAnswer = trimmedAnswer.isNotEmpty;
    final clearCallback = onClearAnswer;
    final blankPill = AnimatedContainer(
      duration: AppMotion.chipTransition,
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minWidth: 74),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: hasAnswer ? cluster.chipFill : AppColors.surfaceUtility,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        hasAnswer ? trimmedAnswer : '\u00A0\u00A0\u00A0',
        textAlign: TextAlign.center,
        style: baseStyle.copyWith(
          color: hasAnswer ? cluster.accent : AppColors.inkSecondary,
          fontWeight: hasAnswer ? FontWeight.w600 : baseStyle.fontWeight,
        ),
      ),
    );

    final blankSpanChild = hasAnswer && clearCallback != null
        ? Semantics(
            button: true,
            label: trimmedAnswer,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: clearCallback,
              child: blankPill,
            ),
          )
        : blankPill;

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          if (before.isNotEmpty) TextSpan(text: before),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: blankSpanChild,
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
    );
  }
}

final class const EditorialLoadingState({
  final SemanticCluster cluster = SemanticCluster.amber,
  final SemanticGlyphShape shape = SemanticGlyphShape.flower,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Center(child: EditorialOrbitalLoader(size: 52));
}
