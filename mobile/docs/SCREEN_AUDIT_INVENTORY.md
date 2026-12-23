# Рендеры и исходники экранов (`yazykoved_mobile`)

Актуализировано: **2026-12-17**  
Приложение к [DESIGN_SYSTEM_INVENTORY.md](DESIGN_SYSTEM_INVENTORY.md). Актуальный список замечаний и приоритетов — в [SCREEN_DESIGN_CHANGES.md](SCREEN_DESIGN_CHANGES.md).

Свежие рендеры (`393×852`, `@2.0x`, тема `AppTheme.dark`, шрифты `SourceSerif4` + `Inter`, иконки `Phosphor`, локаль `ru`) лежат в [../renders/](../renders/) (`25` PNG, 2026-12-17, каталог сравнения — [../renders/app_screens_renders.md](../renders/app_screens_renders.md)).

> [!NOTE]
> Каталоги `mobile/docs/renders/` (`11` PNG) и `mobile/docs/screen_sources/` (`15` `.dart`-снимков) — архивный baseline до миграции от **2026-12-16**. Ниже приведены **живые исходники** `mobile/lib/**` и **свежие рендеры** `mobile/renders/*.png`.

## Общая навигационная оболочка и общие виджеты

| Роль | Живой исходник |
| :--- | :--- |
| Маршруты (`AppRoutes`) | [../lib/core/router/app_routes.dart](../lib/core/router/app_routes.dart) |
| Роутинг и `_MainShellScaffold` (вкладки + `EditorialScrim(32)`) | [../lib/core/router/app_router.dart](../lib/core/router/app_router.dart) |
| Нижняя icon-only панель (`AppBottomNavBar`) | [../lib/core/router/app_bottom_nav_bar.dart](../lib/core/router/app_bottom_nav_bar.dart) |
| Баннер офлайна / синхронизации (`SyncStatusBanner`, `_SyncingSpinnerIcon`) | [../lib/features/sync/presentation/sync_status_banner.dart](../lib/features/sync/presentation/sync_status_banner.dart) |
| Механики ввода урока (`LessonExerciseInput`, `_PromptSurfaceCard`, `_OptionListInput`) | [../lib/features/lesson/presentation/widgets/lesson_exercise_input.dart](../lib/features/lesson/presentation/widgets/lesson_exercise_input.dart) |

---

## 0. Онбординг (`/onboarding`)

- **Живой исходник:** [../lib/features/onboarding/presentation/onboarding_page.dart](../lib/features/onboarding/presentation/onboarding_page.dart)
- **Классы:** `OnboardingPage`, `_OnboardingPageState`; визуалы в `onboarding_visuals.dart` (`SplashRibbonAnimation`, `OnboardingHexLensVisual`, `OnboardingTrendChartVisual`, `OnboardingParticleSphereVisual`, `StoryProgressBar`).
- **Рендеры:** [00_onboarding_splash.png](../renders/00_onboarding_splash.png), [00a_onboarding_slide1.png](../renders/00a_onboarding_slide1.png), [00b_onboarding_slide2.png](../renders/00b_onboarding_slide2.png), [00c_onboarding_slide3.png](../renders/00c_onboarding_slide3.png).

---

## 1. Вход и регистрация (`/auth`)

- **Живой исходник:** [../lib/features/auth/presentation/auth_page.dart](../lib/features/auth/presentation/auth_page.dart)
- **Классы:** `AuthPage`, `_AuthPageState`; использует `UnderlineTabBar`, `EditorialTextField`, `EditorialFilterChip`, `EditorialFormErrorNotice`, `PrimaryPillButton`, `SecondaryGhostPillButton`, `AmbientColorWashCard`, `SemanticGlyph`, `EditorialLoadingState`.
- **Рендеры:** [01_auth_login.png](../renders/01_auth_login.png), [02_auth_register.png](../renders/02_auth_register.png).

---

## 2. Тест определения уровня (`/placement`)

- **Живой исходник:** [../lib/features/placement/presentation/placement_page.dart](../lib/features/placement/presentation/placement_page.dart)
- **Классы:** `PlacementPage`, `_PlacementPageState`, `_IntroView`, `_ErrorView`, `_CompletedView`, `_OptionListInput`, `_WordOrderInput`, `_MatchingPairsInput`, `_PairButton`; использует `SkipPillButton`, `EditorialProgressBar`, `MonochromeChoiceCircle`, `EditorialChoiceRow`, `EditorialFilterChip`, `BorderlessAuraTextField`, `EditorialConfirmDialog`, `DailyProgressRing`, `FloatingCelebrationGlyphs`, `AmbientColorWashCard`, `EditorialScrim`.
- **Рендеры:** [03_placement_intro.png](../renders/03_placement_intro.png), [04_placement_question.png](../renders/04_placement_question.png), [04b_placement_completed.png](../renders/04b_placement_completed.png).

---

## 3. Вкладка 1 — Обучение (`/learn`)

- **Живой исходник:** [../lib/features/learn/presentation/learn_page.dart](../lib/features/learn/presentation/learn_page.dart)
- **Классы:** `LearnPage`, `_LearnReadyView`, `_RecentLessonsSection`, `_LearnHeroSection`, `_InterestPresetsStrip`, `_LongReadingCard`, `_GrammarTopicsCard`, `_GrammarTopicRow`, `_LearnErrorView`; использует `StickyWeeklyTracker`, `DailyProgressRing`, `StreakPillBadge`, `ResourceStatusPill`, `EditorialAccentHeadline`, `HabitMosaicPromoCard`, `CompactHistoryCard`, `EditorialFilterChip`, `EditorialProgressBar`, `AmbientColorWashCard`, `EditorialScrim`.
- **Рендеры:** [05_tab_learn.png](../renders/05_tab_learn.png), [05b_tab_learn_lower.png](../renders/05b_tab_learn_lower.png).

---

## 4. Активный урок (`/lesson/:lessonId`)

- **Живой исходник:** [../lib/features/lesson/presentation/lesson_page.dart](../lib/features/lesson/presentation/lesson_page.dart) + [../lib/features/lesson/presentation/widgets/lesson_exercise_input.dart](../lib/features/lesson/presentation/widgets/lesson_exercise_input.dart)
- **Классы:** `LessonPage`, `_LessonPageState`, `_LessonLoadingView`, `_LessonErrorView`, `_LessonActiveView`, `_LessonTopBar`, `_LessonSubmitBar`, `_LessonFeedbackBar`, `_LessonGameOverView`, `_LessonCompletedView`, `_CompletedMetricColumn`; использует `EditorialProgressBar`, `StreakPillBadge`, `ResourceStatusPill`, `EditorialChoiceRow`, `EditorialFilterChip`, `BorderlessAuraTextField`, `AmbientColorWashCard`, `EditorialConfirmDialog`, `DailyProgressRing`, `StickyWeeklyTracker`, `FloatingCelebrationGlyphs`, `PrimaryPillButton`.
- **Рендеры:** [06_lesson_active.png](../renders/06_lesson_active.png), [06b_lesson_feedback.png](../renders/06b_lesson_feedback.png), [07_lesson_completed.png](../renders/07_lesson_completed.png).

---

## 5. Список текстов для чтения (`/reading`)

- **Живой исходник:** [../lib/features/reading/presentation/reading_list_page.dart](../lib/features/reading/presentation/reading_list_page.dart)
- **Классы:** `ReadingListPage`, `_ReadingPassageCard`, `_ReadingEmptyCard`, `_ReadingErrorView`; использует `NightCatalogBackground`, `EditorialFilterChip`, `EditorialEyebrowPill`, `AmbientColorWashCard`, `InlinePillButton`, `SyncStatusBanner`, `EditorialLoadingState`, `EditorialScrim`.
- **Рендеры:** [16_reading_list.png](../renders/16_reading_list.png).

---

## 6. Сессия чтения (`/reading/:passageId`)

- **Живой исходник:** [../lib/features/reading/presentation/reading_session_page.dart](../lib/features/reading/presentation/reading_session_page.dart)
- **Классы:** `ReadingSessionPage`, `_ReadingSessionPageState`, `_PassagePane`, `_ActiveQuestionsPane`, `_ReadingGroupCard`, `_ReadingQuestionInput`, `_ReadingOptionTile`, `_CompletedReviewPane`, `_EvaluationCard`; использует `UnderlineTabBar`, `ResourceStatusPill`, `EditorialFilterChip`, `EditorialTextField`, `AmbientColorWashCard`, `DailyProgressRing`, `SecondaryGhostPillButton`, `PrimaryPillButton`, `EditorialScrim`.
- **Рендеры:** [17_reading_session_text.png](../renders/17_reading_session_text.png), [18_reading_session_questions.png](../renders/18_reading_session_questions.png).

---

## 7. Вкладка 2 — Словарь (`/vocab`)

- **Живой исходник:** [../lib/features/vocab/presentation/vocab_page.dart](../lib/features/vocab/presentation/vocab_page.dart)
- **Классы:** `VocabPage`, `_VocabPageState`, `_VocabFilterBar`, `_VocabList`, `_VocabItemCard`, `_VocabEmptyCard`, `_VocabErrorView`, `_AddWordSheet`; использует `SegmentedPillBar`, `AmbientColorWashCard`, `SemanticGlyph`, `DarkUtilityIconButton`, `EditorialTextField`, `PrimaryPillButton`, `InlinePillButton`, `SyncStatusBanner`, `EditorialScrim`.
- **Рендеры:** [08_tab_vocab.png](../renders/08_tab_vocab.png), [09_vocab_add_sheet.png](../renders/09_vocab_add_sheet.png).

---

## 8. Повторение слов (`/vocab/review`)

- **Живой исходник:** [../lib/features/vocab/presentation/vocab_review_page.dart](../lib/features/vocab/presentation/vocab_review_page.dart)
- **Классы:** `VocabReviewPage`, `_VocabReviewPageState`, `_ReviewActiveView`, `_ReviewCompletedView`, `_ReviewEmptyView`, `_ReviewErrorView`; использует `EditorialFlashcard`, `SrsRatingPillBar`, `QuickGuideDialog`, `EditorialProgressBar`, `DailyProgressRing`, `FloatingCelebrationGlyphs`, `AmbientGlassButton`, `PrimaryPillButton`, `SecondaryGhostPillButton`.
- **Рендеры:** [10_vocab_review_front.png](../renders/10_vocab_review_front.png), [11_vocab_review_revealed.png](../renders/11_vocab_review_revealed.png).

---

## 9. Вкладка 3 — Лига и квесты (`/league`)

- **Живой исходник:** [../lib/features/league/presentation/league_page.dart](../lib/features/league/presentation/league_page.dart)
- **Классы:** `LeaguePage`, `_SectionTitle`, `_QuestsSection`, `_QuestCard`, `_ShopSection`, `_ShopItemCard`, `_LeagueStandingsSection`, `_ZoneHeader`, `_ParticipantRow`, `_LeagueErrorView`; использует `EditorialRotatingSubtitleHeadline`, `ResourceStatusPill`, `EditorialProgressBar`, `EditorialPricePillButton`, `InlinePillButton`, `SecondaryGhostPillButton`, `AmbientColorWashCard`, `SemanticGlyph`, `FloatingCelebrationGlyphs`, `SyncStatusBanner`, `EditorialScrim`.
- **Рендеры:** [12_tab_league.png](../renders/12_tab_league.png), [13_tab_league_standings.png](../renders/13_tab_league_standings.png).

---

## 10. Вкладка 4 — Профиль (`/profile`)

- **Живой исходник:** [../lib/features/profile/presentation/profile_page.dart](../lib/features/profile/presentation/profile_page.dart)
- **Классы:** `ProfilePage`, `_ProfilePageState`, `_ProfileIdentityCard`, `_LevelAndStreakCard`, `_SettingsSection`, `_AccountActionsSection`, `_ProfileErrorView`; использует `AmbientColorWashCard`, `EditorialEyebrowPill`, `EditorialProgressBar`, `StreakPillBadge`, `ResourceStatusPill`, `SecondaryGhostPillButton`, `SettingsListRow`, `HairlineDivider`, `EditorialFilterChip`, `DestructiveOutlineButton`, `EditorialConfirmDialog`, `SyncStatusBanner`.
- **Рендеры:** [14_tab_profile.png](../renders/14_tab_profile.png).

---

## 11. История кристаллов (`/profile/ledger`)

- **Живой исходник:** [../lib/features/profile/presentation/ledger_page.dart](../lib/features/profile/presentation/ledger_page.dart)
- **Классы:** `LedgerPage`, `_BalanceSummaryCard`, `_LedgerEntriesList`, `_LedgerErrorView`; использует `AmbientColorWashCard`, `SemanticGlyph`, `LedgerListRow`, `HairlineDivider`, `SecondaryGhostPillButton`, `SyncStatusBanner`, `EditorialScrim`.
- **Рендеры:** [15_profile_ledger.png](../renders/15_profile_ledger.png).
