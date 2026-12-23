import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_buttons.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_progress.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

final class const HabitMosaicPromoCard({
  required final String title,
  required final String body,
  required final String ctaLabel,
  required final VoidCallback onCtaTap,
  final int? activeDotIndex,
  final int dotCount = 5,
  final bool isLoading = false,
  final bool enabled = true,
  final ValueChanged<int>? onDotTap,
  super.key,
}) extends StatefulWidget {
  @override
  State<HabitMosaicPromoCard> createState() => _HabitMosaicPromoCardState();
}

final class _HabitMosaicPromoCardState()
    extends State<HabitMosaicPromoCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1680),
  );

  ScrollPosition? _scrollPosition;
  bool _hasStartedAnimation = false;
  bool _visibilityCheckScheduled = false;
  bool _hasUserSelectedDot = false;
  int _selectedDotIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPosition = Scrollable.maybeOf(context)?.position;
    if (_scrollPosition != nextPosition) {
      _scrollPosition?.removeListener(_checkViewportVisibility);
      _scrollPosition = nextPosition;
      if (!_hasStartedAnimation) {
        _scrollPosition?.addListener(_checkViewportVisibility);
      }
    }
    _scheduleVisibilityCheck();
  }

  @override
  void didUpdateWidget(covariant HabitMosaicPromoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final safeDotCount = widget.dotCount < 1 ? 1 : widget.dotCount;
    if (_selectedDotIndex >= safeDotCount) {
      _selectedDotIndex = 0;
    }
  }

  void _scheduleVisibilityCheck() {
    if (_hasStartedAnimation || _visibilityCheckScheduled) {
      return;
    }
    _visibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityCheckScheduled = false;
      _checkViewportVisibility();
    });
  }

  void _checkViewportVisibility() {
    if (!mounted || _hasStartedAnimation) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _startAnimation(instant: true);
      return;
    }
    final scrollPosition = _scrollPosition;
    if (scrollPosition == null) {
      _startAnimation();
      return;
    }
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        !renderObject.attached) {
      return;
    }
    final topLeft = renderObject.localToGlobal(Offset.zero);
    final cardTop = topLeft.dy;
    final cardHeight = renderObject.size.height;
    if (cardHeight <= 0) {
      return;
    }
    final cardBottom = cardTop + cardHeight;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final scrollableObject = scrollPosition.context.storageContext
        .findRenderObject();
    var visibleTop = 0.0;
    var visibleBottom = viewportHeight;
    if (scrollableObject is RenderBox && scrollableObject.hasSize) {
      final scrollOrigin = scrollableObject.localToGlobal(Offset.zero);
      visibleTop = math.max(0.0, scrollOrigin.dy);
      visibleBottom = math.min(
        viewportHeight,
        scrollOrigin.dy + scrollableObject.size.height,
      );
    }
    final overlap =
        math.min(cardBottom, visibleBottom) - math.max(cardTop, visibleTop);
    if (overlap > 0 && overlap / cardHeight >= 0.45) {
      _startAnimation();
    }
  }

  void _startAnimation({bool instant = false}) {
    if (_hasStartedAnimation) {
      return;
    }
    _hasStartedAnimation = true;
    _scrollPosition?.removeListener(_checkViewportVisibility);
    if (instant) {
      _controller.value = 1;
      return;
    }
    _controller.forward();
  }

  void _handleDotTap(int index) {
    final dotTap = widget.onDotTap;
    final controlledIndex = widget.activeDotIndex;
    if (dotTap != null) {
      dotTap(index);
    }
    if (controlledIndex == null) {
      setState(() {
        _hasUserSelectedDot = true;
        _selectedDotIndex = index;
      });
      if (!_hasStartedAnimation || _controller.value < 1) {
        _hasStartedAnimation = true;
        _scrollPosition?.removeListener(_checkViewportVisibility);
        if (MediaQuery.disableAnimationsOf(context)) {
          _controller.value = 1;
        } else {
          _controller.forward();
        }
      }
    }
  }

  int _resolveActiveDot(int safeDotCount) {
    final controlledIndex = widget.activeDotIndex;
    if (controlledIndex != null) {
      return controlledIndex.clamp(0, safeDotCount - 1);
    }
    if (_hasUserSelectedDot) {
      return _selectedDotIndex.clamp(0, safeDotCount - 1);
    }
    final progress = _controller.value;
    if (progress <= 0) {
      return 0;
    }
    return (progress * safeDotCount).floor().clamp(0, safeDotCount - 1);
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_checkViewportVisibility);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const mosaicClusters = <SemanticCluster>[
      SemanticCluster.amber,
      SemanticCluster.mint,
      SemanticCluster.sky,
      SemanticCluster.coral,
    ];
    const mosaicShapes = <SemanticGlyphShape>[
      SemanticGlyphShape.crown,
      SemanticGlyphShape.flower,
      SemanticGlyphShape.roundedHexagon,
      SemanticGlyphShape.butterfly,
      SemanticGlyphShape.chevronStar,
      SemanticGlyphShape.squircle,
      SemanticGlyphShape.concaveSail,
    ];
    const focusSlides = <(SemanticCluster, SemanticGlyphShape)>[
      (SemanticCluster.sky, SemanticGlyphShape.roundedHexagon),
      (SemanticCluster.mint, SemanticGlyphShape.flower),
      (SemanticCluster.coral, SemanticGlyphShape.butterfly),
      (SemanticCluster.sky, SemanticGlyphShape.chevronStar),
      (SemanticCluster.amber, SemanticGlyphShape.crown),
    ];
    final safeDotCount = widget.dotCount < 1 ? 1 : widget.dotCount;
    final ctaInteractive = widget.enabled && !widget.isLoading;
    final interactiveDots =
        widget.onDotTap != null || widget.activeDotIndex == null;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfacePrimary,
          borderRadius: BorderRadius.circular(AppRadii.cardLarge),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 350.0;
            final startCircleSize = (cardWidth * 0.78).clamp(140.0, 312.0);
            final endCircleSize = startCircleSize / 6.5;
            final stageHeight = (startCircleSize * 0.96).clamp(224.0, 296.0);
            final startGlyphSize = startCircleSize * 0.36;
            final endGlyphSize = endCircleSize * 0.58;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRect(
                  child: SizedBox(
                    height: stageHeight,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final total = _controller.value;
                        final dropT = (total / 0.285).clamp(0.0, 1.0);
                        final zoomT = ((total - 0.61) / 0.39).clamp(0.0, 1.0);
                        final curvedDrop = Curves.easeOutCubic.transform(dropT);
                        final curvedZoom = Curves.easeInOutCubic.transform(
                          zoomT,
                        );
                        final scaleY = dropT < 0.7
                            ? 1.18 - 0.18 * (dropT / 0.7)
                            : (dropT < 0.9
                                  ? 0.84 + 0.16 * ((dropT - 0.7) / 0.2)
                                  : 1.0);
                        final scaleX = dropT < 0.7
                            ? 0.88 + 0.12 * (dropT / 0.7)
                            : (dropT < 0.9
                                  ? 1.16 - 0.16 * ((dropT - 0.7) / 0.2)
                                  : 1.0);
                        final dropOffsetY = -56.0 * (1 - curvedDrop);
                        final circleSize =
                            startCircleSize +
                            (endCircleSize - startCircleSize) * curvedZoom;
                        final glyphSize =
                            startGlyphSize +
                            (endGlyphSize - startGlyphSize) * curvedZoom;
                        final activeDot = _resolveActiveDot(safeDotCount);
                        final slideIndex =
                            (_hasUserSelectedDot ||
                                widget.activeDotIndex != null)
                            ? activeDot
                            : focusSlides.length - 1;
                        final (focusCluster, focusShape) =
                            focusSlides[slideIndex % focusSlides.length];
                        final clusterShift =
                            _hasUserSelectedDot || widget.activeDotIndex != null
                            ? (slideIndex + 1) % mosaicClusters.length
                            : 0;
                        final shapeShift =
                            _hasUserSelectedDot || widget.activeDotIndex != null
                            ? slideIndex
                            : 0;

                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            if (zoomT > 0)
                              Opacity(
                                opacity: curvedZoom,
                                child: Transform.scale(
                                  scale: 1 + 0.14 * (1 - curvedZoom),
                                  child: ShaderMask(
                                    blendMode: BlendMode.dstIn,
                                    shaderCallback: (bounds) =>
                                        const RadialGradient(
                                          radius: 0.56,
                                          colors: <Color>[
                                            Color(0xFFFFFFFF),
                                            Color(0xD9FFFFFF),
                                            Color(0x52FFFFFF),
                                            Color(0x00FFFFFF),
                                          ],
                                          stops: <double>[0.0, 0.46, 0.78, 1.0],
                                        ).createShader(bounds),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 16,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          for (var row = 0; row < 4; row++) ...[
                                            if (row > 0)
                                              const SizedBox(height: 12),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceEvenly,
                                              children: [
                                                for (
                                                  var col = 0;
                                                  col < 7;
                                                  col++
                                                )
                                                  if (row == 1 && col == 3)
                                                    SizedBox.square(
                                                      dimension: endCircleSize
                                                          .clamp(28.0, 44.0),
                                                    )
                                                  else
                                                    _MosaicTile(
                                                      cluster:
                                                          mosaicClusters[(row +
                                                                  col +
                                                                  clusterShift) %
                                                              mosaicClusters
                                                                  .length],
                                                      shape:
                                                          mosaicShapes[(row *
                                                                      7 +
                                                                  col +
                                                                  shapeShift) %
                                                              mosaicShapes
                                                                  .length],
                                                      dimmed:
                                                          (_hasUserSelectedDot ||
                                                              widget.activeDotIndex !=
                                                                  null) &&
                                                          mosaicClusters[(row +
                                                                      col +
                                                                      clusterShift) %
                                                                  mosaicClusters
                                                                      .length] !=
                                                              focusCluster,
                                                      disableAnimations:
                                                          disableAnimations,
                                                    ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Transform.translate(
                              offset: Offset(
                                0,
                                dropOffsetY + (curvedZoom * -16),
                              ),
                              child: Transform.scale(
                                scaleX: scaleX,
                                scaleY: scaleY,
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    color: AppColors.surfaceElevated,
                                    shape: BoxShape.circle,
                                  ),
                                  child: SizedBox.square(
                                    dimension: circleSize,
                                    child: Center(
                                      child: Opacity(
                                        opacity: curvedDrop,
                                        child: AnimatedSwitcher(
                                          duration: disableAnimations
                                              ? Duration.zero
                                              : AppMotion.chipTransition,
                                          child: SemanticGlyph(
                                            key: ValueKey<int>(slideIndex),
                                            cluster: focusCluster,
                                            shape: focusShape,
                                            size: glyphSize,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 56,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: <Color>[
                                        Color(0x00121212),
                                        AppColors.surfacePrimary,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(widget.title, style: AppTypography.h2),
                      const SizedBox(height: 6),
                      Text(widget.body, style: AppTypography.subtitle),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: SecondaryGhostPillButton(
                              label: widget.ctaLabel,
                              isLoading: widget.isLoading,
                              onPressed: ctaInteractive
                                  ? widget.onCtaTap
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, _) {
                              final activeDot = _resolveActiveDot(safeDotCount);
                              return CarouselDotIndicator(
                                count: safeDotCount,
                                activeIndex: activeDot,
                                onSelect: interactiveDots
                                    ? _handleDotTap
                                    : null,
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

final class const _MosaicTile({
  required final SemanticCluster cluster,
  required final SemanticGlyphShape shape,
  required final bool dimmed,
  required final bool disableAnimations,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    duration: disableAnimations ? Duration.zero : AppMotion.chipTransition,
    opacity: dimmed ? 0.45 : 1,
    child: SemanticGlyph(cluster: cluster, shape: shape, size: 24),
  );
}
