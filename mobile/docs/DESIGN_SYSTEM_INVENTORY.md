# Инвентарь дизайн-системы (`yazykoved_mobile`)

Актуализировано: **2026-12-17**  
Источник спецификации: [DESIGN.md](../lib/DESIGN.md)  
Единый barrel-экспорт: `mobile/lib/core/theme/design_system.dart`

## 1. Токены, шрифты и тема (`mobile/lib/core/theme/`, `mobile/assets/fonts/`)

| Компонент / Символ | Файл | Роль |
| :--- | :--- | :--- |
| `AppColors`, `SemanticCluster`, `EditorialPalette` | `mobile/lib/core/theme/app_colors.dart` | OLED-поверхности (`#000000` canvas, `#121212`/`#141414` карточки и чипы, `#1E1E1E` модалки, `0xE6161616` док), обводки, чернила, 4 кластера (`coral`, `amber`, `mint`, `sky`) и 11 редакционных матовых тонов |
| `AppRadii`, `AppMotion` | `mobile/lib/core/theme/app_tokens.dart` | Радиусы скруглений (`card`, `cardLarge`, `squircle`, `dock`, `modal`, `coachmark`, `toolboxSlot`, `actionRow`, `pill`) и длительности анимаций |
| `AppGradients` | `mobile/lib/core/theme/app_gradients.dart` | Ночной фон каталога (`nightCatalog`), скримы (`topScrim`, `bottomScrim`), `ambientWash`, `backlightHalo`, `primaryIntroCta`, `editorialTile`, `cluster`, `clusterSweep` (с `GradientRotation(-math.pi / 2)`), `tabSocialActive` |
| `AppTypography` | `mobile/lib/core/theme/app_typography.dart` | Кириллическая пара `SourceSerif4` + `Inter` (`h1`, `h1SemiBold`, `h2`, `h2SemiBold`, `glyphLabel`, `subtitle`, `rowTitle`, `ctaPrimary`, `eyebrow`, `meta`, `link`), совместимые алиасы (`display`, `headline`, `sectionTitle`, `body`, `bodyStrong`, `caption`, `micro`) и `tabular()` (`tabular-nums`) |
| `AppIcons` | `mobile/lib/core/theme/app_icons.dart` | Централизованные иконки `phosphor_flutter` (Regular / Fill), включая контурные `heart`, `diamond`, `snowflake` |
| `AppTheme.dark` | `mobile/lib/core/theme/app_theme.dart` | Базовая тёмная OLED-тема приложения (`Brightness.dark`, подключена в `mobile/lib/app.dart`) |
| `SourceSerif4-*`, `Inter-*` | `mobile/assets/fonts/`, `mobile/pubspec.yaml` | Статические шрифты (10 `.ttf`-файлов) с поддержкой кириллицы и латиницы |

## 2. Поверхности, скримы и глифы (`mobile/lib/core/widgets/`)

| Компонент / Символ | Файл | Роль |
| :--- | :--- | :--- |
| `SemanticGlyph`, `SemanticGlyphShape` | `mobile/lib/core/widgets/semantic_glyph.dart` | 10 векторных кластерных глифов (`crown`, `zigzag`, `butterfly`, `chevronStar`, `concaveSail`, `roundedHexagon`, `flower`, `cloud`, `softPlus`, `squircle`) с градиентной заливкой и опциональной подписью |
| `EditorialScrim`, `ScrimDirection` | `mobile/lib/core/widgets/editorial_surfaces.dart` | Верхний и нижний градиентный скрим растворения в `#000000` (не перехватывает нажатия) |
| `AmbientColorWashCard` | `mobile/lib/core/widgets/editorial_surfaces.dart` | Карточка `#0E0A0A` с радиальным свечением цвета активного кластера (управляется `glowAlignment`) |
| `NightCatalogBackground` | `mobile/lib/core/widgets/editorial_surfaces.dart` | Глубокий вертикальный ночной фон для каталога и чтения |
| `BacklightHaloContainer` | `mobile/lib/core/widgets/editorial_surfaces.dart` | Контейнер `#050505` с мягким контровым гало на `#000000` |
| `EditorialSquircleTile`, `EditorialTilePattern` | `mobile/lib/core/widgets/editorial_surfaces.dart` | Сквиркл-тайл категории с матовой палитрой, 10 фоновыми паттернами и счётчиком |
| `HairlineDivider` | `mobile/lib/core/widgets/editorial_surfaces.dart` | Разделитель `1px #1F1F1F` с отступами строго для настроек и утилитарных списков |

## 3. Редакционные заголовки и оверлеи (`mobile/lib/core/widgets/`)

| Компонент / Символ | Файл | Роль |
| :--- | :--- | :--- |
| `EditorialAccentHeadline` | `mobile/lib/core/widgets/editorial_headline.dart` | Заголовок с выделением переменной сущности цветным курсивом |
| `EditorialInvertedCardHeadline` | `mobile/lib/core/widgets/editorial_headline.dart` | Двухстрочный заголовок карточки: белый курсив + прямое акцентное начертание |
| `EditorialTwoToneHeadline` | `mobile/lib/core/widgets/editorial_headline.dart` | Двухтональный заголовок (`#FFFFFF` + `#7A7A7A`) |
| `EditorialRotatingSubtitleHeadline` | `mobile/lib/core/widgets/editorial_headline.dart` | Статичная белая строка + ротирующийся курсивный подзаголовок |
| `QuickGuideDialog`, `QuickGuideItem` | `mobile/lib/core/widgets/editorial_overlays.dart` | Тёмное центрированное модальное окно справки по жестам и функциям |
| `CoachmarkTooltip`, `CoachmarkTailPosition` | `mobile/lib/core/widgets/editorial_overlays.dart` | Контрастный белый контекстный тултип с треугольным хвостиком |

## 4. Кнопки (`mobile/lib/core/widgets/editorial_buttons.dart`)

| Компонент / Символ | Роль |
| :--- | :--- |
| `PrimaryPillButton` | Основная полноширинная белая капсула (disabled, loading и интро-градиент) |
| `InlinePillButton` | Компактная белая капсула по ширине контента для карточек, модалов и баннеров |
| `CircularActionButton` | Белая круглая кнопка действия (`→`, `+`, `✓`) |
| `SkipPillButton` | Тёмная капсула пропуска в шапке экрана |
| `SecondaryGhostPillButton` | Второстепенная контурная капсула |
| `DestructiveOutlineButton` | Монохромная контурная кнопка осторожного/деструктивного действия с опциональным дисклеймером |
| `AmbientGlassButton` | Полупрозрачная полноширинная капсула для стека внутри Ambient-карточек |
| `DarkUtilityIconButton` | Тёмная круглая (залитая или контурная) утилитарная кнопка с иконкой |

## 5. Чипы, фильтры и вкладки (`mobile/lib/core/widgets/editorial_chips.dart`)

| Компонент / Символ | Роль |
| :--- | :--- |
| `EditorialFilterChip` | Мультиселект-чип с плавной тонировкой кластера без скачка размера |
| `EditorialAddChipButton` | Капсульная кнопка `+` в конце группы чипов |
| `MonochromeChoiceCircle` | Монохромный круг одиночного выбора (сетка 2×2) |
| `DualFloatingFilterPills`, `AnalyticsScale` | Двойная плавающая панель фильтров: переключатель масштаба (`W / M / ∞`) + степпер дат |
| `UnderlineTabBar` | Двухвкладочная панель с чётким белым подчёркиванием активного сегмента |
| `SegmentedPillBar` | Многосегментная тёмная капсула-переключатель (`#141414`, активный сегмент `#2A2A2A`) |

## 6. Поля ввода и ошибки (`mobile/lib/core/widgets/editorial_inputs.dart`)

| Компонент / Символ | Роль |
| :--- | :--- |
| `EditorialTextField` | OLED-поле ввода (`AppColors.surfaceSecondary`, `AppRadii.actionRow`, `1px AppColors.borderChip`) |
| `BorderlessAuraTextField` | Безрамочное центрированное поле свободного ввода поверх `AmbientColorWashCard` с высоким тонким курсором `40dp × 2px` |
| `EditorialFormErrorNotice` | Мягкий блок/строка ошибки формы без агрессивной красной рамки |

## 7. Тогглы, списки, карточки и полки (`mobile/lib/core/widgets/editorial_toggles_and_cards.dart`)

| Компонент / Символ | Роль |
| :--- | :--- |
| `EditorialToggleSwitch` | Монохромный / акцентный пилюльный переключатель |
| `PillToggleCard` | Полноширинная пилюльная карточка-переключатель для настроек параметров |
| `SettingsListRow` (`.navigation`, `.singleChoice`, `.toggle`) | Плоская строка настроек с разделителем и `→`, `✓` или `EditorialToggleSwitch` |
| `LedgerListRow` | Утилитарная строка истории транзакций с `HairlineDivider` и стеком `tabular`-дельт |
| `CompactHistoryCard` | Компактная Ambient-карточка записи истории с глифом справа |
| `UtilityActionCard` | Нейтральная карточка действия с круглой тёмной кнопкой |
| `ToolboxSlotShelf` | Горизонтальная полка закреплённых колод с пунктирными `+`-слотами |

## 8. Фидбек, пилюли, флеш-карточки и лоадеры (`mobile/lib/core/widgets/editorial_feedback_and_pills.dart`)

| Компонент / Символ | Роль |
| :--- | :--- |
| `EditorialChoiceRow` | Строка одиночного выбора для длинных текстовых вариантов без галочки и белой обводки |
| `EditorialConfirmDialog` | Центрированный тёмный модал подтверждения (`#1E1E1E`, `AppRadii.modal`, монохромные кнопки) |
| `EditorialEyebrowPill` | Контурная eyebrow-капсула (`UPPERCASE`) для CEFR и статусных меток |
| `ResourceStatusPill` | Тёмная капсула ресурсов и счётчиков (`#121212`, `1px #222222`, `tabular-nums`) |
| `EditorialPricePillButton` | Компактная контурная капсула цены с иконкой кристалла и состоянием загрузки |
| `EditorialFlashcard` | Полноэкранная матовая карточка (`EditorialPalette`) с 3D-поворотом и горизонтальным свайпом |
| `SrsRatingPillBar` | Нижняя панель из 4 тонированных кластерных капсул оценки повторения |
| `EditorialLoadingState` | OLED-экран загрузки с кластерным глифом |

## 9. Прогресс, промо, онбординг, док и навигация (`mobile/lib/core/widgets/`, `mobile/lib/core/router/`)

| Компонент / Символ | Файл | Роль |
| :--- | :--- | :--- |
| `HabitMosaicPromoCard` | `mobile/lib/core/widgets/habit_mosaic_promo_card.dart` | Промо-карточка привычки с анимацией drop-in → zoom-out в 7-колоночную мозаику |
| `SplashRibbonAnimation` | `mobile/lib/core/widgets/onboarding_visuals.dart` | Ленточная анимация сплэш-экрана |
| `OnboardingHexLensVisual` | `mobile/lib/core/widgets/onboarding_visuals.dart` | Гексагональная сетка с магнитной линзой для слайда 1 онбординга |
| `OnboardingTrendChartVisual` | `mobile/lib/core/widgets/onboarding_visuals.dart` | 7-колоночный график трендов для слайда 2 онбординга |
| `OnboardingParticleSphereVisual` | `mobile/lib/core/widgets/onboarding_visuals.dart` | 3D-сфера из частиц для слайда 3 онбординга |
| `FloatingTranslucentDock` | `mobile/lib/core/widgets/floating_translucent_dock.dart` | Плавающий стеклянный док (`BackdropFilter`) с кросс-фейдом текста и встроенной кнопкой `→` |
| `AppBottomNavBar` | `mobile/lib/core/router/app_bottom_nav_bar.dart` | Нижняя панель навигации `#000000` (icon-only, без верхней границы, 4 цветных активных состояния, `Semantics`) |
| `_MainShellScaffold` | `mobile/lib/core/router/app_router.dart` | Навигационная оболочка со `StackFit.expand` и нижним `EditorialScrim` (`height: 32`) над `AppBottomNavBar` |
| `StickyWeeklyTracker`, `WeeklyTrackerDay`, `WeeklySlotStatus` | `mobile/lib/core/widgets/weekly_tracker_strip.dart` | 7-дневный трекер со статусами прошлое/сегодня/заполнено/будущее |
| `StreakPillBadge` | `mobile/lib/core/widgets/editorial_progress.dart` | Тёмный бейдж серии занятий (`⚡ N ДНЕЙ`) |
| `DailyProgressRing` | `mobile/lib/core/widgets/editorial_progress.dart` | Кольцо дневного прогресса с градиентной дугой и центральной круглой кнопкой |
| `EditorialProgressBar` | `mobile/lib/core/widgets/editorial_progress.dart` | Тонкий капсульный прогресс-бар (`AppRadii.pill`, кластерный градиент) |
| `StoryProgressBar` | `mobile/lib/core/widgets/editorial_progress.dart` | Story-индикатор онбординга с заполняемым активным треком |
| `CarouselDotIndicator` | `mobile/lib/core/widgets/editorial_progress.dart` | Точечный индикатор карусели с вытянутым активным слотом |
| `TickPaginationIndicator` | `mobile/lib/core/widgets/editorial_progress.dart` | Вертикальный штрих-индикатор для аналитики |
| `EditorialSlideEntrance` | `mobile/lib/core/widgets/editorial_progress.dart` | Плавное появление блока с коротким сдвигом и fade-in |
| `FloatingCelebrationGlyphs` | `mobile/lib/core/widgets/editorial_progress.dart` | Всплывающие полупрозрачные копии кластерного глифа (используется на экранах завершения и в лиге) |

## 10. Тесты и аудит экранов

- `mobile/test/widgets/design_system_components_test.dart` — модульные и виджет-тесты токенов, типографики, `AppTheme.dark` и компонентов дизайн-системы.
- `mobile/test/widgets/onboarding_widget_test.dart` — виджет-тесты сплэша и слайдов онбординга.
- [SCREEN_AUDIT_INVENTORY.md](SCREEN_AUDIT_INVENTORY.md) — актуальная карта всех 12 экранов и свежих рендеров (`../renders/*.png`).
- [SCREEN_DESIGN_CHANGES.md](SCREEN_DESIGN_CHANGES.md) — итоги повторного аудита от 2026-12-17 и остаток правок по каждому экрану.
