import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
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
    with TickerProviderStateMixin {
  static const Duration _storyDuration = Duration(milliseconds: 5000);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1680),
  );
  late final AnimationController _storyController = AnimationController(
    vsync: this,
    duration: _storyDuration,
  );

  ScrollPosition? _scrollPosition;
  bool _hasStartedAnimation = false;
  bool _isVisibleInViewport = false;
  bool _visibilityCheckScheduled = false;
  bool _disableAnimations = false;
  int _selectedDotIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_handleIntroStatus);
    _storyController.addStatusListener(_handleStoryStatus);
  }

  void _handleIntroStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _syncStoryPlayback();
    }
  }

  void _handleStoryStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed ||
        !mounted ||
        widget.activeDotIndex != null) {
      return;
    }
    final safeDotCount = widget.dotCount < 1 ? 1 : widget.dotCount;
    if (safeDotCount <= 1) {
      return;
    }
    setState(() {
      _selectedDotIndex = (_selectedDotIndex + 1) % safeDotCount;
    });
    if (_isVisibleInViewport && !_disableAnimations) {
      _storyController.forward(from: 0);
    }
  }

  void _syncStoryPlayback() {
    final safeDotCount = widget.dotCount < 1 ? 1 : widget.dotCount;
    final canAutoPlay =
        _hasStartedAnimation &&
        _controller.isCompleted &&
        _isVisibleInViewport &&
        !_disableAnimations &&
        widget.activeDotIndex == null &&
        safeDotCount > 1;
    if (canAutoPlay) {
      if (!_storyController.isAnimating) {
        if (_storyController.isCompleted) {
          _storyController.forward(from: 0);
        } else {
          _storyController.forward();
        }
      }
    } else if (_storyController.isAnimating) {
      _storyController.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    final nextPosition = Scrollable.maybeOf(context)?.position;
    if (_scrollPosition != nextPosition) {
      _scrollPosition?.removeListener(_checkViewportVisibility);
      _scrollPosition = nextPosition;
      _scrollPosition?.addListener(_checkViewportVisibility);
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
    if (oldWidget.activeDotIndex != widget.activeDotIndex ||
        oldWidget.dotCount != widget.dotCount) {
      _syncStoryPlayback();
    }
  }

  void _scheduleVisibilityCheck() {
    if (_visibilityCheckScheduled) {
      return;
    }
    _visibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityCheckScheduled = false;
      _checkViewportVisibility();
    });
  }

  void _checkViewportVisibility() {
    if (!mounted) {
      return;
    }
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    _disableAnimations = disableAnimations;
    if (disableAnimations) {
      _isVisibleInViewport = true;
      _startAnimation(instant: true);
      _storyController.stop();
      return;
    }
    final scrollPosition = _scrollPosition;
    if (scrollPosition == null) {
      _isVisibleInViewport = true;
      _startAnimation();
      _syncStoryPlayback();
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
    final ratio = overlap > 0 ? overlap / cardHeight : 0.0;
    if (ratio >= 0.45) {
      _isVisibleInViewport = true;
      _startAnimation();
      _syncStoryPlayback();
    } else if (ratio < 0.35 && _isVisibleInViewport) {
      _isVisibleInViewport = false;
      _syncStoryPlayback();
    }
  }

  void _startAnimation({bool instant = false}) {
    if (_hasStartedAnimation) {
      return;
    }
    _hasStartedAnimation = true;
    if (instant) {
      _controller.value = 1;
      return;
    }
    _controller.forward();
  }

  void _handleDotTap(int index) {
    AppHaptics.selection();
    final dotTap = widget.onDotTap;
    final controlledIndex = widget.activeDotIndex;
    if (dotTap != null) {
      dotTap(index);
    }
    if (controlledIndex == null) {
      setState(() {
        _selectedDotIndex = index;
      });
      if (!_hasStartedAnimation || _controller.value < 1) {
        _hasStartedAnimation = true;
        if (_disableAnimations) {
          _controller.value = 1;
        } else {
          _controller.value = 1;
        }
      }
      if (!_disableAnimations && _isVisibleInViewport) {
        _storyController.forward(from: 0);
      } else if (!_disableAnimations) {
        _storyController.value = 0;
      }
    }
  }

  int _resolveActiveDot(int safeDotCount) {
    final controlledIndex = widget.activeDotIndex;
    if (controlledIndex != null) {
      return controlledIndex.clamp(0, safeDotCount - 1);
    }
    return _selectedDotIndex.clamp(0, safeDotCount - 1);
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_checkViewportVisibility);
    _controller
      ..removeStatusListener(_handleIntroStatus)
      ..dispose();
    _storyController
      ..removeStatusListener(_handleStoryStatus)
      ..dispose();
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
      (SemanticCluster.amber, SemanticGlyphShape.crown),
      (SemanticCluster.mint, SemanticGlyphShape.flower),
      (SemanticCluster.sky, SemanticGlyphShape.roundedHexagon),
      (SemanticCluster.coral, SemanticGlyphShape.butterfly),
      (SemanticCluster.mint, SemanticGlyphShape.chevronStar),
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
                RepaintBoundary(
                  child: ClipRect(
                    child: SizedBox(
                      height: stageHeight,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final total = _controller.value;
                          final dropT = (total / 0.285).clamp(0.0, 1.0);
                          final zoomT = ((total - 0.61) / 0.39).clamp(0.0, 1.0);
                          final curvedDrop = Curves.easeOutCubic.transform(
                            dropT,
                          );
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
                          final slideIndex = activeDot;
                          final (focusCluster, focusShape) =
                              focusSlides[slideIndex % focusSlides.length];
                          final clusterShift =
                              slideIndex % mosaicClusters.length;
                          final shapeShift = slideIndex;

                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              if (zoomT > 0)
                                Transform.scale(
                                  scale: 1 + 0.14 * (1 - curvedZoom),
                                  child: ShaderMask(
                                    blendMode: BlendMode.dstIn,
                                    shaderCallback: (bounds) => RadialGradient(
                                      radius: 0.56,
                                      colors: <Color>[
                                        const Color(0xFFFFFFFF)
                                            .withValues(alpha: curvedZoom),
                                        const Color(
                                          0xFFFFFFFF,
                                        ).withValues(alpha: 0.851 * curvedZoom),
                                        const Color(
                                          0xFFFFFFFF,
                                        ).withValues(alpha: 0.322 * curvedZoom),
                                        const Color(0x00FFFFFF),
                                      ],
                                      stops: const <double>[
                                        0.0,
                                        0.46,
                                        0.78,
                                        1.0,
                                      ],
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
                                                          zoomT > 0.5 &&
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
                                        child: AnimatedSwitcher(
                                          duration: disableAnimations
                                              ? Duration.zero
                                              : AppMotion.chipTransition,
                                          child: SemanticGlyph(
                                            key: ValueKey<int>(slideIndex),
                                            cluster: focusCluster,
                                            shape: focusShape,
                                            size: glyphSize,
                                            opacity: curvedDrop,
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
                            animation: _storyController,
                            builder: (context, _) {
                              final activeDot = _resolveActiveDot(safeDotCount);
                              final fill = disableAnimations
                                  ? 1.0
                                  : (_controller.isCompleted
                                        ? _storyController.value
                                        : 0.0);
                              return StoryProgressBar(
                                itemCount: safeDotCount,
                                activeIndex: activeDot,
                                activeProgress: fill,
                                activeTrackWidth: 30,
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
  Widget build(BuildContext context) {
    final targetOpacity = dimmed ? 0.45 : 1.0;
    if (disableAnimations) {
      return SemanticGlyph(
        cluster: cluster,
        shape: shape,
        size: 24,
        opacity: targetOpacity,
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetOpacity),
      duration: AppMotion.chipTransition,
      builder: (context, opacity, _) => SemanticGlyph(
        cluster: cluster,
        shape: shape,
        size: 24,
        opacity: opacity,
      ),
    );
  }
}
