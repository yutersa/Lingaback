import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/router/app_bottom_nav_bar.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

Widget _wrapWithDarkTheme(Widget child) => MaterialApp(
  locale: const Locale('ru'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: AppTheme.dark,
  home: Scaffold(body: child),
);

void _expectNoBoxShadows(WidgetTester tester) {
  for (final box in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final decoration = box.decoration;
    if (decoration is BoxDecoration) {
      expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);
    }
  }
}

void main() {
  test(
    'Theme tokens, gradients, and Cyrillic Serif + Sans scale match OLED spec',
    () {
      expect(AppColors.canvas, const Color(0xFF000000));
      expect(AppColors.surfacePrimary, const Color(0xFF121212));
      expect(AppColors.surfaceSecondary, const Color(0xFF141414));
      expect(SemanticCluster.values.length, 4);
      expect(EditorialPalette.values.length, 11);

      expect(AppTypography.h1.fontFamily, 'SourceSerif4');
      expect(AppTypography.h2.fontFamily, 'SourceSerif4');
      expect(AppTypography.body.fontFamily, 'Inter');
      expect(AppTypography.ctaPrimary.fontFamily, 'Inter');
      expect(
        AppTypography.tabular(AppTypography.meta).fontFeatures,
        const <FontFeature>[FontFeature.tabularFigures()],
      );

      final theme = AppTheme.dark;
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AppColors.canvas);
      expect(theme.colorScheme.surface, AppColors.surfacePrimary);
      expect(theme.colorScheme.onSurface, AppColors.inkPrimary);
    },
  );

  testWidgets(
    'All editorial buttons render, tap, and respect disabled state without shadows',
    (WidgetTester tester) async {
      var primaryTapped = 0;
      var inlineTapped = 0;
      var circleTapped = 0;
      var skipTapped = 0;
      var ghostTapped = 0;
      var destructiveTapped = 0;
      var glassTapped = 0;
      var utilityTapped = 0;
      var disabledTapped = 0;

      await tester.pumpWidget(
        _wrapWithDarkTheme(
          SingleChildScrollView(
            child: Column(
              children: [
                PrimaryPillButton(
                  label: 'Продолжить',
                  onPressed: () => primaryTapped++,
                ),
                const PrimaryPillButton(label: 'Неактивная', onPressed: null),
                PrimaryPillButton(
                  label: 'Интро',
                  useIntroGradient: true,
                  onPressed: () => disabledTapped++,
                ),
                InlinePillButton(
                  label: 'Начать',
                  onPressed: () => inlineTapped++,
                ),
                CircularActionButton(
                  icon: AppIcons.arrowRight,
                  semanticsLabel: 'Дальше',
                  onPressed: () => circleTapped++,
                ),
                SkipPillButton(
                  label: 'Пропустить',
                  onPressed: () => skipTapped++,
                ),
                SecondaryGhostPillButton(
                  label: 'Обратная связь',
                  onPressed: () => ghostTapped++,
                ),
                DestructiveOutlineButton(
                  label: 'Сбросить прогресс',
                  disclaimer: 'Действие нельзя отменить.',
                  onPressed: () => destructiveTapped++,
                ),
                AmbientGlassButton(
                  label: 'Повторить сейчас',
                  onPressed: () => glassTapped++,
                ),
                DarkUtilityIconButton(
                  icon: AppIcons.microphone,
                  semanticsLabel: 'Микрофон',
                  onPressed: () => utilityTapped++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoBoxShadows(tester);

      await tester.tap(find.text('Продолжить'));
      await tester.tap(find.text('Начать'));
      await tester.tap(find.bySemanticsLabel('Дальше'));
      await tester.tap(find.text('Пропустить'));
      await tester.tap(find.text('Обратная связь'));
      await tester.tap(find.text('Сбросить прогресс'));
      await tester.tap(find.text('Повторить сейчас'));
      await tester.tap(find.bySemanticsLabel('Микрофон'));
      await tester.pump();

      expect(primaryTapped, 1);
      expect(inlineTapped, 1);
      expect(circleTapped, 1);
      expect(skipTapped, 1);
      expect(ghostTapped, 1);
      expect(destructiveTapped, 1);
      expect(glassTapped, 1);
      expect(utilityTapped, 1);
      expect(disabledTapped, 0);
      expect(find.text('Действие нельзя отменить.'), findsOneWidget);
    },
  );

  testWidgets(
    'Chips, choice circles, dual filter pills, underline tabs, toggles and cards handle interaction',
    (WidgetTester tester) async {
      var selectedChip = false;
      var addTapped = 0;
      var selectedCircle = false;
      var scale = AnalyticsScale.week;
      var prevTapped = 0;
      var tabIndex = 0;
      var toggled = false;
      var emptySlotTapped = -1;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _wrapWithDarkTheme(
            SingleChildScrollView(
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      EditorialFilterChip(
                        label: 'Грамматика',
                        selected: selectedChip,
                        cluster: SemanticCluster.sky,
                        onTap: () =>
                            setState(() => selectedChip = !selectedChip),
                      ),
                      EditorialAddChipButton(
                        semanticsLabel: 'Добавить тег',
                        onTap: () => addTapped++,
                      ),
                    ],
                  ),
                  MonochromeChoiceCircle(
                    label: '10 мин\nв день',
                    selected: selectedCircle,
                    diameter: 120,
                    onTap: () =>
                        setState(() => selectedCircle = !selectedCircle),
                  ),
                  DualFloatingFilterPills(
                    selectedScale: scale,
                    onScaleChanged: (next) => setState(() => scale = next),
                    rangeLabel: '13–19 ДЕК',
                    onPreviousRange: () => prevTapped++,
                    onNextRange: null,
                  ),
                  UnderlineTabBar(
                    tabs: const ['Упражнения', 'Звук и речь'],
                    selectedIndex: tabIndex,
                    onChanged: (next) => setState(() => tabIndex = next),
                  ),
                  PillToggleCard(
                    icon: AppIcons.bell,
                    title: 'Напоминания',
                    subtitle: 'Ежедневно в 19:00',
                    value: toggled,
                    onChanged: (next) => setState(() => toggled = next),
                  ),
                  SettingsListRow.navigation(
                    leadingIcon: AppIcons.globe,
                    title: 'Язык интерфейса',
                    onTap: () {},
                  ),
                  SettingsListRow.singleChoice(
                    title: 'Русский',
                    selected: true,
                    onTap: () {},
                  ),
                  const CompactHistoryCard(
                    title: 'Артикли',
                    timestamp: 'Сегодня, 14:20',
                    cluster: SemanticCluster.mint,
                    glyphShape: SemanticGlyphShape.flower,
                  ),
                  UtilityActionCard(
                    title: 'Экспорт отчёта',
                    icon: AppIcons.exportIcon,
                    actionSemanticsLabel: 'Экспортировать',
                    onPressed: () {},
                  ),
                  ToolboxSlotShelf(
                    slots: const [null, Text('Deck 1')],
                    addSemanticsLabel: 'Закрепить колоду',
                    onEmptySlotTap: (index) => emptySlotTapped = index,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoBoxShadows(tester);

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pump();
      }

      await tapVisible(find.text('Грамматика'));
      await tapVisible(find.bySemanticsLabel('Добавить тег'));
      await tapVisible(find.text('10 мин\nв день'));
      await tapVisible(find.text('M'));
      await tapVisible(find.bySemanticsLabel('Previous'));
      await tapVisible(find.text('Звук и речь'));
      await tapVisible(find.text('Напоминания'));
      await tapVisible(find.bySemanticsLabel('Закрепить колоду'));
      await tester.pumpAndSettle();

      expect(selectedChip, isTrue);
      expect(addTapped, 1);
      expect(selectedCircle, isTrue);
      expect(scale, AnalyticsScale.month);
      expect(prevTapped, 1);
      expect(tabIndex, 1);
      expect(toggled, isTrue);
      expect(emptySlotTapped, 0);
    },
  );

  testWidgets(
    'WeeklyTracker, Progress indicators, Headlines, Surfaces, and Overlays render and tap cleanly',
    (WidgetTester tester) async {
      var dayTapped = -1;
      var ringTapped = 0;
      var quickGuideDismissed = 0;

      await tester.pumpWidget(
        _wrapWithDarkTheme(
          SingleChildScrollView(
            child: Column(
              children: [
                StickyWeeklyTracker(
                  onDayTap: (index) => dayTapped = index,
                  days: const [
                    WeeklyTrackerDay(
                      label: 'Пн',
                      status: WeeklySlotStatus.filled,
                      cluster: SemanticCluster.mint,
                      glyphShape: SemanticGlyphShape.roundedHexagon,
                    ),
                    WeeklyTrackerDay(
                      label: 'Вт',
                      status: WeeklySlotStatus.pastEmpty,
                    ),
                    WeeklyTrackerDay(
                      label: 'Ср',
                      status: WeeklySlotStatus.todayEmpty,
                      isToday: true,
                    ),
                    WeeklyTrackerDay(
                      label: 'Чт',
                      status: WeeklySlotStatus.future,
                    ),
                    WeeklyTrackerDay(
                      label: 'Пт',
                      status: WeeklySlotStatus.future,
                    ),
                    WeeklyTrackerDay(
                      label: 'Сб',
                      status: WeeklySlotStatus.future,
                    ),
                    WeeklyTrackerDay(
                      label: 'Вс',
                      status: WeeklySlotStatus.future,
                    ),
                  ],
                ),
                const StreakPillBadge(
                  primaryText: '5 ДНЕЙ',
                  secondaryText: 'СЕРИЯ',
                ),
                DailyProgressRing(
                  progress: 0.65,
                  centerIcon: AppIcons.plus,
                  centerSemanticsLabel: 'Быстрый урок',
                  onCenterTap: () => ringTapped++,
                ),
                const StoryProgressBar(
                  itemCount: 5,
                  activeIndex: 1,
                  activeProgress: 0.5,
                ),
                const CarouselDotIndicator(count: 6, activeIndex: 2),
                const TickPaginationIndicator(count: 4, activeIndex: 1),
                const EditorialAccentHeadline(
                  prefix: 'Практикую ',
                  accentEntity: 'грамматику',
                  cluster: SemanticCluster.sky,
                ),
                const EditorialInvertedCardHeadline(
                  italicLine: 'Уверенный',
                  accentLine: 'прогресс',
                  cluster: SemanticCluster.amber,
                ),
                const EditorialTwoToneHeadline(
                  primaryText: 'Закрепите виджет',
                  secondaryText: 'на главный экран',
                ),
                const EditorialRotatingSubtitleHeadline(
                  staticLine: 'Учись вместе с',
                  rotatingLines: ['друзьями', 'напарником'],
                ),
                const NightCatalogBackground(
                  child: BacklightHaloContainer(child: Text('Виджет')),
                ),
                EditorialSquircleTile(
                  palette: EditorialPalette.pineForest,
                  pattern: EditorialTilePattern.concentricRings,
                  title: 'Чтение',
                  counterLabel: '12 текстов',
                  onTap: () {},
                ),
                const CoachmarkTooltip(
                  title: 'Сохраняйте темы',
                  body: 'Добавляйте любимые колоды в быстрый доступ.',
                ),
                QuickGuideDialog(
                  title: 'Жесты',
                  items: const [
                    QuickGuideItem(
                      icon: AppIcons.arrowRight,
                      description: 'Свайп влево для следующей карточки',
                    ),
                  ],
                  actionLabel: 'Понятно',
                  onDismiss: () => quickGuideDismissed++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoBoxShadows(tester);
      expect(find.text('ПН'), findsOneWidget);

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pump();
      }

      await tapVisible(find.bySemanticsLabel('Пн'));
      await tapVisible(find.bySemanticsLabel('Быстрый урок'));
      await tapVisible(find.text('Понятно'));

      expect(dayTapped, 0);
      expect(ringTapped, 1);
      expect(quickGuideDismissed, 1);
    },
  );

  testWidgets(
    'FloatingTranslucentDock and icon-only AppBottomNavBar render and handle actions cleanly',
    (WidgetTester tester) async {
      var navIndex = 0;
      var dockAction = 0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: FloatingTranslucentDock(
                  title: 'Артикли в контексте',
                  description: '6 упражнений на закрепление темы.',
                  cluster: SemanticCluster.coral,
                  actionSemanticsLabel: 'Начать урок',
                  onAction: () => dockAction++,
                ),
              ),
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: navIndex,
                onTap: (index) => setState(() => navIndex = index),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoBoxShadows(tester);

      final navBar = find.byType(AppBottomNavBar);
      expect(navBar, findsOneWidget);
      expect(
        find.descendant(of: navBar, matching: find.byType(Text)),
        findsNothing,
      );

      await tester.tap(
        find.descendant(
          of: navBar,
          matching: find.bySemanticsLabel('Лига и квесты'),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Начать урок'));
      await tester.pumpAndSettle();

      expect(navIndex, 2);
      expect(dockAction, 1);
    },
  );

  testWidgets(
    'Inputs, choices, confirm dialog, progress bar, pills, segmented bar, flashcard, rating bar, ledger row, and loading state work cleanly',
    (WidgetTester tester) async {
      var textValue = '';
      var auraValue = '';
      var selectedChoice = false;
      var segmentedIndex = 0;
      var priceTapped = 0;
      var revealed = false;
      var ratingTapped = '';
      bool? confirmResult;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _wrapWithDarkTheme(
            SingleChildScrollView(
              child: Column(
                children: [
                  EditorialTextField(
                    label: 'Почта',
                    hintText: 'Введите email',
                    errorText: 'Проверьте адрес',
                    onChanged: (value) => textValue = value,
                  ),
                  BorderlessAuraTextField(
                    hintText: 'Ваш перевод',
                    backgroundGlyph: SemanticGlyphShape.squircle,
                    onChanged: (value) => auraValue = value,
                  ),
                  const EditorialFormErrorNotice(message: 'Неверный пароль'),
                  EditorialChoiceRow(
                    label: 'Вариант ответа',
                    selected: selectedChoice,
                    onTap: () =>
                        setState(() => selectedChoice = !selectedChoice),
                  ),
                  const EditorialProgressBar(
                    progress: 0.6,
                    cluster: SemanticCluster.mint,
                  ),
                  const EditorialEyebrowPill(
                    label: 'B1',
                    cluster: SemanticCluster.sky,
                  ),
                  const ResourceStatusPill(
                    icon: AppIcons.heart,
                    text: '4/5',
                    secondaryText: '+1 через 12м',
                  ),
                  SegmentedPillBar(
                    labels: const ['К повторению', 'Все', 'Сложные'],
                    selectedIndex: segmentedIndex,
                    onChanged: (index) =>
                        setState(() => segmentedIndex = index),
                  ),
                  EditorialPricePillButton(
                    icon: AppIcons.diamond,
                    label: '100',
                    onPressed: () => priceTapped++,
                  ),
                  const EditorialPricePillButton(
                    label: 'Запас полон',
                    onPressed: null,
                  ),
                  SizedBox(
                    height: 220,
                    child: EditorialFlashcard(
                      word: 'harbor',
                      revealLabel: 'Показать перевод',
                      revealed: revealed,
                      translation: 'гавань',
                      contextSentence: 'Safe harbor ahead.',
                      onTapReveal: () => setState(() => revealed = true),
                    ),
                  ),
                  SrsRatingPillBar(
                    againLabel: 'Не помню',
                    hardLabel: 'Трудно',
                    goodLabel: 'Хорошо',
                    easyLabel: 'Легко',
                    onAgain: () => ratingTapped = 'again',
                    onHard: () => ratingTapped = 'hard',
                    onGood: () => ratingTapped = 'good',
                    onEasy: () => ratingTapped = 'easy',
                  ),
                  LedgerListRow(
                    title: 'Награда за урок',
                    timestamp: 'Сегодня, 12:00',
                    primaryDelta: '+25',
                    primaryDeltaColor: SemanticCluster.mint.accent,
                    secondaryDeltas: const ['+20 XP'],
                  ),
                  Builder(
                    builder: (dialogContext) => InlinePillButton(
                      label: 'Открыть диалог',
                      onPressed: () async {
                        confirmResult = await EditorialConfirmDialog.show(
                          context: dialogContext,
                          title: 'Подтвердить?',
                          body: 'Описание действия',
                          confirmLabel: 'Да',
                          cancelLabel: 'Отмена',
                        );
                      },
                    ),
                  ),
                  const SizedBox(
                    height: 110,
                    child: EditorialLoadingState(
                      cluster: SemanticCluster.sky,
                      shape: SemanticGlyphShape.cloud,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      _expectNoBoxShadows(tester);

      await tester.enterText(find.byType(TextField).at(0), 'user@test.ru');
      await tester.enterText(find.byType(TextField).at(1), 'Hello');
      await tester.pump();
      expect(textValue, 'user@test.ru');
      expect(auraValue, 'Hello');
      expect(find.text('Неверный пароль'), findsOneWidget);

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await tester.pump(const Duration(milliseconds: 200));
      }

      await tapVisible(find.text('Вариант ответа'));
      expect(selectedChoice, isTrue);

      await tapVisible(find.text('Все'));
      expect(segmentedIndex, 1);

      await tapVisible(find.text('100'));
      expect(priceTapped, 1);

      await tapVisible(find.text('Показать перевод'));
      expect(find.text('гавань'), findsOneWidget);
      expect(find.text('Safe harbor ahead.'), findsOneWidget);

      await tapVisible(find.text('Хорошо'));
      expect(ratingTapped, 'good');

      await tapVisible(find.text('Открыть диалог'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Подтвердить?'), findsOneWidget);
      await tester.tap(find.text('Да'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(confirmResult, isTrue);
    },
  );

  testWidgets(
    'Wave 1 core additions handle loading inline CTA, active disabled ring, dimmed nav row, disabled SRS bar, and finite kinetic helpers',
    (WidgetTester tester) async {
      var swipeLeftCalls = 0;
      var swipeRightCalls = 0;
      var loadingTapCalls = 0;

      await tester.pumpWidget(
        _wrapWithDarkTheme(
          SingleChildScrollView(
            child: Column(
              children: [
                InlinePillButton(
                  label: 'Забрать',
                  isLoading: true,
                  onPressed: () => loadingTapCalls++,
                ),
                const DailyProgressRing(
                  progress: 1,
                  centerIcon: AppIcons.check,
                  onCenterTap: null,
                  centerActive: true,
                  centerSemanticsLabel: 'Готово',
                  animate: false,
                ),
                SettingsListRow.navigation(
                  leadingIcon: AppIcons.gearSix,
                  title: 'Недоступно',
                  trailingText: 'Заблокировано',
                  onTap: null,
                ),
                const SrsRatingPillBar(
                  againLabel: 'Не помню',
                  hardLabel: 'Трудно',
                  goodLabel: 'Хорошо',
                  easyLabel: 'Легко',
                  onAgain: null,
                  onHard: null,
                  onGood: null,
                  onEasy: null,
                ),
                const BorderlessAuraTextField(
                  hintText: 'Аура',
                  backgroundGlyph: SemanticGlyphShape.butterfly,
                  animateFlip: true,
                ),
                SizedBox(
                  height: 220,
                  child: EditorialFlashcard(
                    word: 'lantern',
                    revealLabel: 'Открыть',
                    revealed: true,
                    translation: 'фонарь',
                    onTapReveal: null,
                    onSwipeLeft: () => swipeLeftCalls++,
                    onSwipeRight: () => swipeRightCalls++,
                  ),
                ),
                const EditorialSlideEntrance(
                  child: FloatingCelebrationGlyphs(
                    cluster: SemanticCluster.amber,
                    shape: SemanticGlyphShape.crown,
                    height: 120,
                    count: 4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Забрать'));
      expect(loadingTapCalls, 0);

      final loadingDecorator = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(InlinePillButton),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(loadingDecorator.color, AppColors.inkPrimary);

      final ringButtonMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(DailyProgressRing),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(ringButtonMaterial.color, AppColors.inkPrimary);

      final disabledNavTitle = tester.widget<Text>(find.text('Недоступно'));
      expect(disabledNavTitle.style?.color, AppColors.inkTertiary);

      final srsOpacity = tester.widget<AnimatedOpacity>(
        find
            .descendant(
              of: find.byType(SrsRatingPillBar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(srsOpacity.opacity, 0.45);

      await tester.ensureVisible(find.byType(EditorialFlashcard));
      await tester.fling(
        find.byType(EditorialFlashcard),
        const Offset(-200, 0),
        800,
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.fling(
        find.byType(EditorialFlashcard),
        const Offset(200, 0),
        800,
      );
      await tester.pump(const Duration(milliseconds: 1200));

      expect(swipeLeftCalls, 1);
      expect(swipeRightCalls, 1);
      expect(find.byType(SemanticGlyph), findsWidgets);
    },
  );

  testWidgets(
    'SplashRibbonAnimation, Onboarding visuals, and HabitMosaicPromoCard settle cleanly and handle CTA',
    (WidgetTester tester) async {
      var splashCompleted = 0;
      var promoTapped = 0;

      await tester.pumpWidget(
        _wrapWithDarkTheme(
          SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(
                  height: 200,
                  child: SplashRibbonAnimation(
                    onCompleted: () => splashCompleted++,
                  ),
                ),
                const SizedBox(height: 260, child: OnboardingHexLensVisual()),
                const SizedBox(
                  height: 240,
                  child: OnboardingTrendChartVisual(
                    dayLabels: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
                  ),
                ),
                const SizedBox(
                  height: 260,
                  child: OnboardingParticleSphereVisual(),
                ),
                HabitMosaicPromoCard(
                  title: 'Привычка без перегрузки',
                  body: 'Один короткий урок в день собирает устойчивый ритм.',
                  ctaLabel: 'Заниматься сейчас',
                  onCtaTap: () => promoTapped++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 600));

      _expectNoBoxShadows(tester);
      expect(splashCompleted, 1);
      expect(find.text('Привычка без перегрузки'), findsOneWidget);

      await tester.ensureVisible(find.text('Заниматься сейчас'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Заниматься сейчас'));
      await tester.pump();
      expect(promoTapped, 1);
    },
  );

  testWidgets(
    'FillBlankPromptText, EditorialActionPresetPill, GrammarMasteryEmblem, interactive StoryProgressBar, and HabitMosaicPromoCard story loop work cleanly',
    (WidgetTester tester) async {
      var clearedBlank = 0;
      var presetTapped = 0;
      var selectedStoryIndex = -1;

      await tester.pumpWidget(
        _wrapWithDarkTheme(
          SingleChildScrollView(
            child: Column(
              children: [
                const FillBlankPromptText(
                  text: 'She ___ to work.',
                  filledAnswer: '',
                  cluster: SemanticCluster.sky,
                ),
                FillBlankPromptText(
                  text: 'She ___ to work.',
                  filledAnswer: 'goes',
                  cluster: SemanticCluster.sky,
                  onClearAnswer: () => clearedBlank++,
                ),
                EditorialActionPresetPill(
                  label: 'Работа и бизнес',
                  cluster: SemanticCluster.amber,
                  glyphShape: SemanticGlyphShape.crown,
                  onTap: () => presetTapped++,
                ),
                const Row(
                  children: [
                    GrammarMasteryEmblem(
                      mastery: 0.45,
                      cluster: SemanticCluster.sky,
                      glyphShape: SemanticGlyphShape.squircle,
                    ),
                    GrammarMasteryEmblem(
                      mastery: 0.85,
                      cluster: SemanticCluster.mint,
                      glyphShape: SemanticGlyphShape.roundedHexagon,
                    ),
                    GrammarMasteryEmblem(
                      mastery: 0.0,
                      cluster: SemanticCluster.sky,
                      glyphShape: SemanticGlyphShape.flower,
                      isLocked: true,
                    ),
                  ],
                ),
                StoryProgressBar(
                  itemCount: 4,
                  activeIndex: 1,
                  activeProgress: 0.4,
                  onSelect: (idx) => selectedStoryIndex = idx,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      _expectNoBoxShadows(tester);
      await tester.tap(find.text('goes'));
      await tester.tap(find.text('Работа и бизнес'));
      await tester.tap(find.bySemanticsLabel('3'));
      await tester.pump();

      expect(clearedBlank, 1);
      expect(presetTapped, 1);
      expect(selectedStoryIndex, 2);

      await tester.pumpWidget(
        _wrapWithDarkTheme(
          Center(
            child: HabitMosaicPromoCard(
              title: 'Ритм дня',
              body: 'Короткий урок каждый день.',
              ctaLabel: 'Начать',
              dotCount: 3,
              onCtaTap: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pump(const Duration(milliseconds: 500));

      var storyBar = tester.widget<StoryProgressBar>(
        find.byType(StoryProgressBar),
      );
      expect(storyBar.activeIndex, 0);
      expect(storyBar.activeProgress, greaterThan(0));

      await tester.pump(const Duration(milliseconds: 5000));
      storyBar = tester.widget<StoryProgressBar>(
        find.byType(StoryProgressBar),
      );
      expect(storyBar.activeIndex, 1);
    },
  );
}
