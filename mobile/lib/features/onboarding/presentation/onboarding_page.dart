import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/security/onboarding_store.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';

final class const OnboardingPage({
  required final OnboardingStore onboardingStore,
  required final VoidCallback onFinished,
  final VoidCallback? onStartGuestTrial,
  final bool skipSplash = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

final class _OnboardingPageState()
    extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  static const int _slideCount = 3;
  static const Duration _slideDuration = Duration(milliseconds: 6500);
  static const Duration _phaseFadeDuration = Duration(milliseconds: 450);
  static const Duration _pageAdvanceDuration = Duration(milliseconds: 320);

  final PageController _pageController = PageController();
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _slideController = AnimationController(
    vsync: this,
    duration: _slideDuration,
  );

  bool _splashFinished = false;
  bool _isCompleting = false;
  bool _showTopScrim = false;
  bool _showBottomScrim = false;
  int _pageIndex = 0;
  int _settledPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _slideController.addStatusListener(_handleSlideTimerStatus);
    if (widget.skipSplash) {
      _splashFinished = true;
      _slideController.forward();
    }
  }

  @override
  void dispose() {
    _slideController
      ..removeStatusListener(_handleSlideTimerStatus)
      ..dispose();
    _pageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSplashFinished() {
    if (!mounted || _splashFinished) {
      return;
    }
    setState(() {
      _splashFinished = true;
    });
    _slideController.forward(from: 0);
  }

  void _handleSlideTimerStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted || _isCompleting) {
      return;
    }
    if (_pageIndex < _slideCount - 1) {
      _goToNextSlide();
    }
  }

  void _onSlideChanged(int index) {
    if (!mounted || _isCompleting || index == _pageIndex) {
      return;
    }
    setState(() {
      _pageIndex = index;
    });
    _slideController
      ..reset()
      ..forward();
  }

  bool _handlePageScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0 || notification is! ScrollEndNotification) {
      return false;
    }
    if (!mounted || !_pageController.hasClients) {
      return false;
    }
    final settled = _pageController.page?.round() ?? _pageIndex;
    if (settled != _settledPageIndex) {
      setState(() {
        _settledPageIndex = settled;
      });
    }
    return false;
  }

  void _scheduleScrollScrimUpdate(ScrollMetrics metrics) {
    final showTop = metrics.extentBefore > 2;
    final showBottom = metrics.extentAfter > 2;
    if (showTop == _showTopScrim && showBottom == _showBottomScrim) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      final position = _scrollController.position;
      final nextTop = position.extentBefore > 2;
      final nextBottom = position.extentAfter > 2;
      if (nextTop != _showTopScrim || nextBottom != _showBottomScrim) {
        setState(() {
          _showTopScrim = nextTop;
          _showBottomScrim = nextBottom;
        });
      }
    });
  }

  void _goToNextSlide() {
    if (_isCompleting || _pageIndex >= _slideCount - 1) {
      return;
    }
    final nextIndex = _pageIndex + 1;
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        nextIndex,
        duration: _pageAdvanceDuration,
        curve: Curves.easeOutCubic,
      );
    } else {
      setState(() {
        _settledPageIndex = nextIndex;
      });
      _onSlideChanged(nextIndex);
    }
  }

  void _handleCompletePressed() {
    if (_isCompleting) {
      return;
    }
    _isCompleting = true;
    _slideController.stop();
    unawaited(_finishOnboarding());
  }

  Future<void> _finishOnboarding() async {
    await widget.onboardingStore.markCompleted();
    if (!mounted) {
      return;
    }
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showOnboarding = widget.skipSplash || _splashFinished;
    final slides = <({String title, String subtitle})>[
      (
        title: l10n.onboardingSlide1Title,
        subtitle: l10n.onboardingSlide1Subtitle,
      ),
      (
        title: l10n.onboardingSlide2Title,
        subtitle: l10n.onboardingSlide2Subtitle,
      ),
      (
        title: l10n.onboardingSlide3Title,
        subtitle: l10n.onboardingSlide3Subtitle,
      ),
    ];
    final activeSlide = slides[_pageIndex];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AnimatedSwitcher(
        duration: _phaseFadeDuration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: showOnboarding
            ? EditorialSlideEntrance(
                key: const ValueKey<String>('onboarding-carousel'),
                duration: _phaseFadeDuration,
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stageHeight = (constraints.maxHeight * 0.60).clamp(
                        240.0,
                        540.0,
                      );
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          NotificationListener<ScrollMetricsNotification>(
                            onNotification: (notification) {
                              if (notification.depth == 0) {
                                _scheduleScrollScrimUpdate(
                                  notification.metrics,
                                );
                              }
                              return false;
                            },
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification.depth == 0) {
                                  _scheduleScrollScrimUpdate(
                                    notification.metrics,
                                  );
                                }
                                return false;
                              },
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      SizedBox(
                                        height: stageHeight,
                                        child: NotificationListener<ScrollNotification>(
                                          onNotification:
                                              _handlePageScrollNotification,
                                          child: PageView(
                                            controller: _pageController,
                                            onPageChanged: _onSlideChanged,
                                            children: [
                                              OnboardingHexLensVisual(
                                                isActive:
                                                    _pageIndex == 0 ||
                                                    _settledPageIndex == 0,
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 44,
                                                ),
                                                child:
                                                    OnboardingTrendChartVisual(
                                                      isActive:
                                                          _settledPageIndex ==
                                                          1,
                                                      dayLabels: [
                                                        l10n.weekDayMon,
                                                        l10n.weekDayTue,
                                                        l10n.weekDayWed,
                                                        l10n.weekDayThu,
                                                        l10n.weekDayFri,
                                                        l10n.weekDaySat,
                                                        l10n.weekDaySun,
                                                      ],
                                                    ),
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 44,
                                                ),
                                                child:
                                                    OnboardingParticleSphereVisual(
                                                      isActive:
                                                          _pageIndex == 2 ||
                                                          _settledPageIndex ==
                                                              2,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: AnimatedSwitcher(
                                              duration: AppMotion.modalFade,
                                              child: Column(
                                                key: ValueKey<int>(_pageIndex),
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    activeSlide.title,
                                                    textAlign: TextAlign.center,
                                                    style: AppTypography.h1,
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Text(
                                                    activeSlide.subtitle,
                                                    textAlign: TextAlign.center,
                                                    style:
                                                        AppTypography.subtitle,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          AnimatedBuilder(
                                            animation: _slideController,
                                            builder: (context, _) =>
                                                StoryProgressBar(
                                                  itemCount: _slideCount,
                                                  activeIndex: _pageIndex,
                                                  activeProgress:
                                                      _slideController.value,
                                                ),
                                          ),
                                          const SizedBox(height: 16),
                                          PrimaryPillButton(
                                            useIntroGradient: true,
                                            label: _pageIndex < _slideCount - 1
                                                ? l10n.onboardingNextButton
                                                : l10n.onboardingStartButton,
                                            onPressed:
                                                _pageIndex < _slideCount - 1
                                                ? _goToNextSlide
                                                : _handleCompletePressed,
                                          ),
                                          const SizedBox(height: 4),
                                          if (_pageIndex == _slideCount - 1 &&
                                              widget.onStartGuestTrial != null)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                    vertical: 4,
                                                  ),
                                              child: SecondaryGhostPillButton(
                                                key: const ValueKey<String>(
                                                  'onboarding-guest-trial-button',
                                                ),
                                                label: l10n
                                                    .authTryGuestLessonButton,
                                                onPressed: () {
                                                  _slideController.stop();
                                                  widget.onStartGuestTrial
                                                      ?.call();
                                                },
                                              ),
                                            ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: Wrap(
                                              alignment: WrapAlignment.center,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              spacing: 6,
                                              runSpacing: 2,
                                              children: [
                                                Text(
                                                  l10n.onboardingHaveAccountPrompt,
                                                  style: AppTypography.link
                                                      .copyWith(
                                                        color: AppColors
                                                            .inkSecondary,
                                                        fontWeight:
                                                            FontWeight.w400,
                                                      ),
                                                ),
                                                Semantics(
                                                  button: true,
                                                  link: true,
                                                  label: l10n
                                                      .onboardingSignInAction,
                                                  child: InkWell(
                                                    onTap:
                                                        _handleCompletePressed,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                    overlayColor:
                                                        const WidgetStatePropertyAll<
                                                          Color
                                                        >(Colors.transparent),
                                                    child: ConstrainedBox(
                                                      constraints:
                                                          const BoxConstraints(
                                                            minHeight: 48,
                                                          ),
                                                      child: Align(
                                                        widthFactor: 1,
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 2,
                                                              ),
                                                          child: Text(
                                                            l10n.onboardingSignInAction,
                                                            style: AppTypography
                                                                .link
                                                                .copyWith(
                                                                  decoration:
                                                                      TextDecoration
                                                                          .underline,
                                                                  decorationColor:
                                                                      AppColors
                                                                          .inkLink,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_showTopScrim)
                            const Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              child: EditorialScrim(
                                direction: ScrimDirection.top,
                                height: 28,
                              ),
                            ),
                          if (_showBottomScrim)
                            const Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: EditorialScrim(
                                direction: ScrimDirection.bottom,
                                height: 36,
                              ),
                            ),
                          Positioned(
                            top: 8,
                            right: 20,
                            child: SkipPillButton(
                              label: l10n.onboardingSkipButton,
                              onPressed: _handleCompletePressed,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              )
            : SplashRibbonAnimation(
                key: const ValueKey<String>('onboarding-splash'),
                onCompleted: _handleSplashFinished,
              ),
      ),
    );
  }
}
