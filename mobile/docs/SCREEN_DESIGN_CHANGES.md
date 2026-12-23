# Changes List: перевод экранов на дизайн-систему (`yazykoved_mobile`) — Повторный аудит (Проход 2)

Источники сверки:
- Спецификация: [DESIGN.md](../lib/DESIGN.md)
- Инвентарь токенов и компонентов: [DESIGN_SYSTEM_INVENTORY.md](DESIGN_SYSTEM_INVENTORY.md)
- Актуальные рендеры (`25` экранов, `393×852`, `@2.0x`): [app_screens_renders.md](../renders/app_screens_renders.md) (`mobile/renders/*.png`)

## Сводка статусов

После первого прохода устранены почти все грубые нарушения `DESIGN.md §6.3` (множественные `#FFFFFF` CTA, `Divider` в лентах, светофорные кнопки, мультяшные иконки, `□`-глифы Material, нелокализованные слаги). Ниже — актуальный остаточный changes list (визуальные дефекты на рендерах, 2 оставшихся `1px`-разделителя в `_KeyboardAccessoryBar` по §6.3.4 и доводка кинетики §5).

| Статус | Экраны |
| :--- | :--- |
| **PASS** | Список текстов (`reading_list_page.dart`), История кристаллов (`ledger_page.dart`), `SyncStatusBanner` |
| **PARTIAL** | Вход и регистрация (`auth_page.dart`), Активный урок (`lesson_page.dart` + `lesson_exercise_input.dart`), Сессия чтения (`reading_session_page.dart`), Словарь (`vocab_page.dart`), Повторение слов (`vocab_review_page.dart`), Лига и квесты (`league_page.dart`), Профиль (`profile_page.dart`) |
| **NEEDS FIX** | Онбординг и сплэш (`onboarding_page.dart`), Тест определения уровня (`placement_page.dart`), Вкладка 1 — Обучение (`learn_page.dart`) |

---

## Сквозные правки в `core/` (закрывают дефекты сразу на нескольких экранах)

1. **`UnderlineTabBar`** (`mobile/lib/core/widgets/editorial_chips.dart:352`): голый `InkWell` рисует серый прямоугольный оверлей под активной вкладкой (`renders/02_auth_register.png`, `renders/18_reading_session_questions.png`) → задать `overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent)`.
2. **`AppBottomNavBar`** (`mobile/lib/core/router/app_bottom_nav_bar.dart:58–61`): `InkResponse(highlightShape: BoxShape.rectangle)` рисует серый прямоугольник под активной иконкой (`renders/08_tab_vocab.png`) → обнулить `focusColor`/`hoverColor`/`highlightColor`.
3. **`FloatingCelebrationGlyphs`** (`mobile/lib/core/widgets/editorial_progress.dart:421`): `depthOpacity` до `0.70` перебивает читаемость текста (`renders/04b_placement_completed.png`, `renders/13_tab_league_standings.png`) → снизить до `0.14–0.36` (или добавить параметр `maxOpacity`).
4. **Статус-пилюли** (`mobile/lib/core/widgets/editorial_feedback_and_pills.dart:163–226`, `mobile/lib/core/widgets/editorial_progress.dart:44–56`): выровнять высоту `EditorialEyebrowPill` до `34dp`, синхронизировать паддинг `ResourceStatusPill` и `StreakPillBadge` (`horizontal: 12`, gap `6dp`) и не использовать `AppTypography.eyebrow` (трекинг `+0.9`) для строчной кириллицы (`renders/05_tab_learn.png`, `renders/14_tab_profile.png`).
5. **`BorderlessAuraTextField`** (`mobile/lib/core/widgets/editorial_inputs.dart:173–183`): плейсхолдер `AppTypography.subtitle` → `#C8C8C8` (§5.2); убрать обёртку в видимую карточку для чистого безрамочного ввода (§4.3).
6. **`_KeyboardAccessoryBar`** (`lesson_page.dart:1070`, `placement_page.dart:1414`): убрать `Border(top: ...)` — `1px` разделители запрещены на иммерсивных экранах (§6.3.4 / §1.4).
7. **Reduced motion (`MediaQuery.disableAnimationsOf`)**: доподключить в `SplashRibbonAnimation`, `EditorialRotatingSubtitleHeadline`, `_SyncingSpinnerIcon` и `TweenAnimationBuilder` в `ledger_page.dart`.

---

## 0. Онбординг и сплэш (`mobile/lib/features/onboarding/presentation/onboarding_page.dart`, `mobile/lib/core/widgets/onboarding_visuals.dart` | DESIGN.md §1.2, §1.4, §4.1–4.2, §5.1, §6.3) — NEEDS FIX

- **Что исправлено:** 3D-сфера расширена до `~67%` ширины с дыханием `8s`, добавлены градиенты и авто-панорамирование в гекс-сетке, старт графика слайда 2 привязан к `_settledPageIndex == 1` (`380ms`), добавлены динамические скримы.
- **Наблюдения по PNG vs код:** `00_onboarding_splash.png`, `00b_onboarding_slide2.png`, `00c_onboarding_slide3.png` чистые. На `00a_onboarding_slide1.png` 3 дефекта в `OnboardingHexLensVisual` (`L244–304`): одновременно морфятся **3 ячейки**, в `(0,0)` при малом `glyphMorph` видна крошечная жёлтая точка-артефакт, а под мятной бабочкой и коралловым парусом просвечивают тёмные круглые подложки (`topAlpha`/`bottomAlpha` зажаты снизу `0.16`/`0.06`).
- **Осталось убрать (нарушения §6.3 / визуальные баги):** нарушений §6.3 нет; убрать тройной морфинг, точку-артефакт и неугасающий круг-подложку в `OnboardingHexLensVisual` (`L244–304`).
- **Статика (сейчас → нужно):**
  - `onboarding_visuals.dart:244–304`: выбирать строго **одну** ближайшую к центру линзы ячейку, гасить подложку круга до `alpha = 0`, заменить `Transform.scale(glyphMorph)` с `0` на плавный переход `0.78 → 1.0` + cross-fade (или `Path`-морфинг).
  - `onboarding_visuals.dart:10–59`: учесть `MediaQuery.disableAnimationsOf(context)` в `SplashRibbonAnimation`.
  - Минор (`onboarding_page.dart:198–201`): расширить высоту гекс-сетки с `44%` ближе к `55–82%` под нижний скрим (§5.1).
- **Недостающие состояния / компоненты:** нет (нет лишь PNG сверхнизкого viewport).
- **Кинетика (§5):** готово `SplashRibbonAnimation(900ms)`, `StoryProgressBar(6500ms)`, панорамирование `9000ms`, 3D-сфера `8000ms`, старт слайда 2 по `_settledPageIndex`; **осталось** — в `OnboardingTrendChartVisual` (`L362, 487`) шаг появления глифов `240ms` (`0.1 × 2400ms`) вместо `350–400ms` (§5.1).

---

## 1. Вход и регистрация (`mobile/lib/features/auth/presentation/auth_page.dart` | DESIGN.md §1.1, §1.4, §2.2, §4.1, §4.3, §5.2, §6.3) — PARTIAL

- **Что исправлено:** `glowAlignment(-0.7, -0.5)` в onboarding-промте, единый отступ `20dp` под `UnderlineTabBar`, проверка `_canSubmit` в `onSubmitted`, `ListenableBuilder`, `AnimatedSwitcher(250ms)` между состояниями.
- **Наблюдения по PNG vs код:** `01_auth_login.png` безупречен. На `02_auth_register.png` за активной вкладкой «Регистрация» в `UnderlineTabBar` виден серый прямоугольник `InkWell` — остальное пиксельно чисто.
- **Осталось убрать (нарушения §6.3 / визуальные баги):** серый прямоугольник в `UnderlineTabBar` (`editorial_chips.dart:352`). Нарушений §6.3 нет.
- **Статика (сейчас → нужно):** исправить `UnderlineTabBar` (см. сквозные правки); минор — добавить верхний/нижний `EditorialScrim` в `_buildOnboardingPrompt` (`L405–452`).
- **Недостающие состояния / компоненты:** кодом закрыты все состояния (нет свежих PNG для `AuthRegistrationPrompt` и валидации).
- **Кинетика (§5):** готово `EditorialSlideEntrance(450ms)`, `AnimatedSwitcher(250ms)`, `AnimatedSize` полей регистрации, `150ms` на вкладках/чипах; критичных пробелов нет.

---

## 2. Тест определения уровня (`mobile/lib/features/placement/presentation/placement_page.dart` | DESIGN.md §1.1, §1.4, §2.2, §4.1–4.3, §5.2, §6.3) — NEEDS FIX

- **Что исправлено:** убран шов `DailyProgressRing`, дубли кнопок в аудио/речи и legacy-алиасы; выправлены `glowAlignment`, disabled CTA, круги 2×2, скримы, `FloatingCelebrationGlyphs(fullScreen: true)` и направление анимации `BorderlessAuraTextField`.
- **Наблюдения по PNG vs код:** `03_placement_intro.png` и `04_placement_question.png` чистые. На `04b_placement_completed.png` **2 визуальных бага**: (1) центральная `✓` в золотом `DailyProgressRing` (`L1071–1076`) рендерится как тусклая disabled-кнопка `#4A4A4A` с еле заметной тёмной галочкой (`onCenterTap: null` при `centerActive: false`); (2) яркие жёлтые короны `FloatingCelebrationGlyphs` (`opacity` до `0.70`) проходят прямо через серый подзаголовок и ломают его читаемость.
- **Осталось убрать (нарушения §6.3 / визуальные баги):**
  - `placement_page.dart:1071–1076`: включить `centerActive: true` (или контрастный бейдж) вместо тусклого `#4A4A4A` круга.
  - `editorial_progress.dart:421`: снизить `depthOpacity` фоновых корон до `0.14–0.36`.
  - `placement_page.dart:1414–1418`: убрать `Border(top: borderHairline)` в `_KeyboardAccessoryBar` (§6.3.4).
- **Статика (сейчас → нужно):**
  - `L1174`: считать диаметр кругов 2×2 от ширины экрана (`~169dp`, `43–44%` по §4.3), а не от `availableWidth` (`~155dp`).
  - `L140–149, 662–695`: добавить флаг `_isPlayingAudio` в `_playAudio` (индикация + защита от повторного тапа); пробросить `onSubmitted` в `BorderlessAuraTextField`.
  - `L1405–1479`: привести `_KeyboardAccessoryBar` к тулбару §5.2 (утилитарные круглые кнопки `48–52dp` + белая круглая `→`).
- **Недостающие состояния / компоненты:** `[DATA GAP]` `StickyWeeklyTracker` в `_CompletedView` (§5.2).
- **Кинетика (§5):** готово `AnimatedSwitcher(320ms)` между вопросами, `DailyProgressRing(1300ms)`, `FloatingCelebrationGlyphs`, горизонтальный `EditorialSlideEntrance(350ms)`, 3D Flip-to-Blur в `BorderlessAuraTextField`; **осталось** — `AnimatedSwitcher` верхнего уровня (`L248–273`) и пульсация микрофона/аудио.

---

## 3. Вкладка 1 — Обучение (`mobile/lib/features/learn/presentation/learn_page.dart`, `mobile/lib/core/widgets/habit_mosaic_promo_card.dart` | DESIGN.md §1.1, §1.4, §2.2–2.3, §4.1–4.3, §5.4, §6.3) — NEEDS FIX

- **Что исправлено:** выровнен `topClearance`, пилюли в 2 ряда, `StreakPillBadge` в `UPPERCASE`, CTA мозаики переведена на `SecondaryGhostPillButton`, мозаика на `RadialGradient` `6.5×`, `onTap` на `CompactHistoryCard`.
- **Наблюдения по PNG vs код:**
  - `05_tab_learn.png`: чистые трекер, H1 и кольцо, но `B1` (`~26dp`) ниже соседнего `⚡ 7 ДНЕЙ` (`34dp`), а `+1 через 13:59` набрано строчными в широком `eyebrow` (`+0.9`).
  - `05b_tab_learn_lower.png`: **визуальный баг в `HabitMosaicPromoCard`** (`L345–353`) — `AppGradients.bottomScrim` (`→ #000000`) наложен на **всю** мозаику, создавая резкий горизонтальный шов `#000000 / #121212` над заголовком и утапливая нижние 2 ряда мозаики в черноту.
- **Осталось убрать (нарушения §6.3 / визуальные баги):** заменить полноразмерный `bottomScrim` в `habit_mosaic_promo_card.dart:345–353` на короткий нижний градиент (`48–64dp`), растворяющийся в `AppColors.surfacePrimary` (`#121212`). Нарушений §6.3 нет.
- **Статика (сейчас → нужно):**
  - Выровнять высоту `B1` (`34dp`) и регистр/шрифт `+1 через 13:59` (`L512–542`); `gems` форматировать через `formatNumber` (`L545`).
  - `L33`: `onRefresh` перевести на `load(silent: true)` (не размонтировать `RefreshIndicator`); `L48–50`: вызывать `cubit.load(silent: true)` после возврата из `_handleOpenLesson`.
  - `L470–478` (`hasHearts == false`): задать `glowAlignment: Alignment(0.0, -0.65)`; `L155`: блокировать пресеты также при `isRefillingHearts` / `!hasHearts`; `L726–767`: обернуть `_LearnErrorView` в `SingleChildScrollView`.
- **Недостающие состояния / компоненты:** в карточке последнего урока (`L355–372`) нет стека из 2 `AmbientGlassButton` («Повторить» / «Поделиться», §5.4/§6.2).
- **Кинетика (§5):** готово `DailyProgressRing(1300ms)`, `HabitMosaicPromoCard` drop + squash & stretch → zoom-out `6.5×`; **сломано / осталось** — (1) `habit_mosaic_promo_card.dart:111` стартует анимацию при `1px` видимости, поэтому она успевает закончиться ещё на `05_tab_learn.png` до доскролла → требовать `>= 40–50%` видимости; (2) по окончании (`L157–160`) точка скачет `4 → 0`, а клик по точкам не меняет контент; (3) `LearnLoading ↔ LearnReady ↔ LearnError` и `hasHearts` без `AnimatedSwitcher`.

---

## 4. Активный урок и ввод (`mobile/lib/features/lesson/presentation/lesson_page.dart`, `mobile/lib/features/lesson/presentation/widgets/lesson_exercise_input.dart` | DESIGN.md §1.1, §1.4, §2.2, §4.1–4.3, §5.2, §6.3) — PARTIAL

- **Что исправлено:** `StreakPillBadge` в `UPPERCASE`, `AnimatedSwitcher(300ms)` между состояниями, убран дубль `typoNotice`, починен `_isPlayingAudio` + пульсация, `multiSelect` без `split(',')`, развёрнута 3D Flip-to-Blur Aura, в `Completed` заполнен `ЧТ` и подключён полноэкранный `FloatingCelebrationGlyphs`.
- **Наблюдения по PNG vs код:** все 3 рендера (`06_lesson_active.png`, `06b_lesson_feedback.png`, `07_lesson_completed.png`) очень чистые — без `□`, обрезки, стыков и наложений. В коде найдены 3 точечных пробела.
- **Осталось убрать (нарушения §6.3 / визуальные баги):** `lesson_page.dart:1070` — убрать `Border(top: borderDivider)` в `_KeyboardAccessoryBar` (§6.3.4).
- **Статика (сейчас → нужно):**
  - `lesson_page.dart:318–408`: добавить верхний `EditorialScrim(top, height: 24)` под `_LessonTopBar` (и в `_LessonCompletedView` `L917`).
  - `lesson_page.dart:82–87`: исключить `LessonLoading` из диалога подтверждения выхода `_confirmAndExit()`.
  - `lesson_page.dart:293–297`: включить `listening` в режиме диктанта в `isTextEntryExercise`; `L745–758` (`_LessonGameOverView`): задать `glowAlignment: Alignment(0.0, -0.65)`; `L224–260`: обернуть `_LessonErrorView` в `SingleChildScrollView`.
  - `lesson_page.dart:595–600`: при `isTypoAccepted` делегировать в `_localizedEvaluationSubtitle` с фолбэком, чтобы показывать `matchedAnswer` (`case 'lesson.feedback.correct_typo'` сейчас недостижим).
  - `lesson_exercise_input.dart:517–534`: заменить единый `_isPlayingAudio` на `_playingRate`, иначе при тапе «Медленно» (`0.6x`) пульсирует кнопка «Прослушать»; `editorial_inputs.dart:173` — `hintStyle` `#C8C8C8`.
- **Недостающие состояния / компоненты:** `[DATA GAP]` `dailyXpGoal`/`todayXp` в `LessonCompleted` (кольцо пока показывает `accuracyRatio` вместо дневной цели XP, §6.2); `[PARTIAL]` `_KeyboardAccessoryBar` — полоска «Готово» вместо тулбара §5.2 (`микрофон` + `→`).
- **Кинетика (§5):** готово `AnimatedSwitcher(300ms)`, слайд между заданиями `320ms`, slide-up фидбека `220ms`, 3D Flip-to-Blur Aura (`280→700→400ms`), пульсация аудио/микрофона, Celebration Screen (`350ms` + `1300ms` + 22 глифа); **осталось** — плавный подъём/центрирование ауры с компактным тулбаром над IME (§5.2).

---

## 5. Список текстов для чтения (`mobile/lib/features/reading/presentation/reading_list_page.dart` | DESIGN.md §1.4, §2.2, §4.1, §4.3, §5.7, §6.3) — PASS

- **Что исправлено:** одна `#FFFFFF` CTA (`firstActiveIndex`), верхний скрим выровнен по `topBarOffset`, смягчена обводка `EditorialEyebrowPill`, локализованы темы (`ТЕХНОЛОГИИ`, `ПУТЕШЕСТВИЯ`, `КУЛЬТУРА`), убрана `passages.length` из `ValueKey`.
- **Наблюдения по PNG vs код:** `16_reading_list.png` чистый, ночной градиент и иерархия кнопок точны.
- **Осталось убрать (нарушения §6.3 / визуальные баги):** Нет.
- **Статика (миноры):** `L329–330` поднять `InlinePillButton` с `height: 40` до `44dp` (вровень с соседними `SecondaryGhostPillButton` и §4.1 `42–54dp`); `L87` поднять `padding.bottom` с `64` до `80–84dp` (скрим `72dp`); `L373–416` обернуть `_ReadingErrorView` в `SingleChildScrollView`.
- **Недостающие состояния / компоненты:** Нет.
- **Кинетика (§5):** готово `AnimatedSwitcher(150ms)` по фильтру, `EditorialFilterChip`, верхний/нижний скримы; минор — `Loading ↔ Error ↔ Ready` (`L62–143`) без `AnimatedSwitcher`.

---

## 6. Сессия чтения (`mobile/lib/features/reading/presentation/reading_session_page.dart` | DESIGN.md §1.4, §2.2, §4.1–4.3, §5.2, §6.3) — PARTIAL

- **Что исправлено:** убрано просвечивание карточек под нижней CTA, выровнены пилюли шапки, починен regex подсветки абзаца, добавлены `DailyProgressRing(140)`, `FloatingCelebrationGlyphs(fullScreen: true)`, `_highlightPulseNonce`.
- **Наблюдения по PNG vs код:** `17_reading_session_text.png` очень чистый. На `18_reading_session_questions.png` 2 дефекта: (1) серая прямоугольная подсветка `InkWell` на вкладке «Вопросы» в `UnderlineTabBar`; (2) верхние скругления 1-й карточки вопросов затемнены верхним скримом (`padding.top: 12` < `EditorialScrim(24)`).
- **Осталось убрать (нарушения §6.3 / визуальные баги):** убрать серый фон в `UnderlineTabBar` (`editorial_chips.dart:352`); поднять `padding.top` (`L525, L834`: `12 → 24`, `L433`: `16 → 24`). Нарушений §6.3 нет.
- **Статика (сейчас → нужно):** `L602, L656` скрывать пустой `group.instruction`; `L189–235` обернуть ошибку в `SingleChildScrollView`; добавить `PageStorageKey` для сохранения позиции скролла между вкладками «Текст» / «Вопросы».
- **Недостающие состояния / компоненты:** кодом закрыты все состояния (нет свежих PNG для `Completed`/`Error`/подсветки абзаца).
- **Кинетика (§5):** готово `UnderlineTabBar(150ms)`, `Scrollable.ensureVisible(300ms)`, импульс подсветки `500ms`, горизонтальный слайд `350ms` + `DailyProgressRing` + `FloatingCelebrationGlyphs`; минор — внешний `Loading → Active` без `AnimatedSwitcher`.

---

## 7. Вкладка 2 — Словарь (`mobile/lib/features/vocab/presentation/vocab_page.dart` | DESIGN.md §1.1, §1.4, §2.2, §4.1, §4.3–4.5, §5, §6.3) — PARTIAL

- **Что исправлено:** убран `top: BorderSide` при раскрытии карточки, верхний скрим выровнен по `topBarOffset`, нижний скрим увеличен до `64dp`, добавлены `caretDown` (`AnimatedRotation`) и `maxLines: 1`.
- **Наблюдения по PNG vs код:** `08_tab_vocab.png` и `09_vocab_add_sheet.png` чистые, но на `08_tab_vocab.png` виден серый прямоугольник под активной вкладкой в `AppBottomNavBar`; на `09_vocab_add_sheet.png` при пустых полях «Сохранить» активна (`#FFFFFF`).
- **Осталось убрать (нарушения §6.3 / визуальные баги):** прямоугольную подсветку в `app_bottom_nav_bar.dart:58–61`. Нарушений §6.3 в `vocab_page.dart` нет.
- **Статика (сейчас → нужно):** `L547` увеличить `DarkUtilityIconButton(40 → 42dp, §4.1)`; в `_AddWordSheet` (`L555–585`) сбрасывать ошибки по `onChanged` и согласовать disabled-состояние «Сохранить» при пустых полях; `L441–481` обернуть `_VocabErrorView` в `SingleChildScrollView`.
- **Недостающие состояния / компоненты:** `[DATA GAP]` `deleteWord` отсутствует в `vocab_repository.dart`.
- **Кинетика (§5):** готово `AnimatedSwitcher(150ms)`, `SegmentedPillBar(150ms)`, `AnimatedSize` + `AnimatedRotation`; **осталось** — в `L360–380` при сворачивании карточки ребёнок мгновенно подменяется на `SizedBox.shrink()`, из-за чего `AnimatedOpacity` не успевает отыграть fade-out.

---

## 8. Повторение слов (`mobile/lib/features/vocab/presentation/vocab_review_page.dart` | DESIGN.md §1.3, §2.2, §4.1–4.2, §4.5, §5.2, §5.8, §6.3) — PARTIAL

- **Что исправлено:** персистентный `SecureVocabGuideStore`, `QuickGuideDialog.show`, описание свайпов в ARB, `8dp` поля карточки, `FittedBox` в `SrsRatingPillBar`, интерактивное перетаскивание карточки, полноэкранный `FloatingCelebrationGlyphs`.
- **Наблюдения по PNG vs код:** `10_vocab_review_front.png` и `11_vocab_review_revealed.png` чистые и выразительные, но общий `Padding.fromLTRB(8, ...)` (`L177`) прижимает к краям не только карточку (§5.8), но и кнопки шапки (`✕`, `?`) с прогресс-баром.
- **Осталось убрать (нарушения §6.3 / визуальные баги):** в `_ReviewCompletedView` (`L349–375`) две кликабельные `#FFFFFF` кнопки с одним действием `onFinish` — сделать `✓` в кольце неинтерактивной (`onCenterTap: null, centerActive: true`).
- **Статика (сейчас → нужно):** `L177–228` оставить `horizontal: 8` только на карточке, а шапке и `EditorialProgressBar` вернуть `16–20dp`; `L392–406` (`_ReviewEmptyView`) задать `glowAlignment: Alignment(0.0, -0.6)`; `L384–491` обернуть `Empty`/`Error` в `SingleChildScrollView`.
- **Недостающие состояния / компоненты:** `[DATA GAP]` нижний док `Share`/`Bookmark`, `+` и вертикальный свайп смены колоды (§5.8).
- **Кинетика (§5):** готово 3D-раскрытие (`320ms`), интерактивный свайп с наклоном и подсветкой, `SrsRatingPillBar(220ms)`, `DailyProgressRing(1300ms)`, `FloatingCelebrationGlyphs`; **осталось** — (1) после успешного свайпа `onHorizontalDragEnd` вызывает `_springBack()`, карточка дёргается к центру, а `AnimatedSwitcher` всегда уводит уходящую карточку влево (`Offset(-0.18, 0)`) даже при свайпе вправо; (2) `_ReviewCompletedView` (`L340`) слайдится вертикально вместо горизонтального `350ms` (§5.2); (3) нет `AnimatedSwitcher` на верхнем `switch (state)`.

---

## 9. Вкладка 3 — Лига и квесты (`mobile/lib/features/league/presentation/league_page.dart` | DESIGN.md §1.1, §1.4, §2.2–2.3, §4.1–4.2, §5.6, §6.3) — PARTIAL

- **Что исправлено:** H1 `32sp`, пауза 4s-таймера на Loading/Error, `formatNumber` и переход в леджер на кристаллах, `glowAlignment(-0.7, 0.0)`, `minWidth: 40` для рангов `100+`, `SingleChildScrollView` в ошибке.
- **Наблюдения по PNG vs код:** `12_tab_league.png` и таблица рейтинга в `13_tab_league_standings.png` чистые. В баннере «Алмазная лига» на `13_tab_league_standings.png` видны **пустые серые круги и пилюли-заглушки** от `_AmbientReactionSilhouettes` (`L756–896`, верхний правый круг срезан кромкой карточки на `yFraction: -0.18`), а `FloatingCelebrationGlyphs` рисует корону поверх текста «Алмазная» и срезанную корону внизу.
- **Осталось убрать (нарушения §6.3 / визуальные баги):** убрать пустые серые заглушки `_AmbientReactionSilhouettes` (`L583, L734–935`) или наполнить их реальными «эфирными» эмодзи/облачками поддержки (§5.6); в `92dp`-баннере ограничить зону/размер/opacity `FloatingCelebrationGlyphs`, чтобы глифы не пересекали текст. Нарушений §6.3 нет.
- **Статика (сейчас → нужно):** `L52, L56` поднять `padding.top` с `topInset + 108` до `topInset + 116` (шапка + скрим ≈ `113dp`); минор — резервировать верхний отступ в `_LeagueErrorView` (`L44–50`).
- **Недостающие состояния / компоненты:** по §5.6 отсутствуют настоящие эфирные эмодзи-реакции (`48–52dp`) и облачка поддержки с текстом `14sp`.
- **Кинетика (§5):** готово `EditorialRotatingSubtitleHeadline`, `AnimatedSwitcher(150ms)`, `EditorialProgressBar(280ms)`, `FloatingCelebrationGlyphs(repeat: true)`; **осталось** — `_AmbientReactionSilhouettes` качается на месте вместо дрейфа снизу вверх (§5.6); `EditorialRotatingSubtitleHeadline` не останавливает `Timer.periodic` при `disableAnimationsOf`.

---

## 10. Вкладка 4 — Профиль (`mobile/lib/features/profile/presentation/profile_page.dart` | DESIGN.md §1.1, §1.4, §2.2, §4.1–4.4, §5.9, §6.3) — PARTIAL

- **Что исправлено:** добавлен интерес `'technology'`, `glowAlignment(-0.75, 0)`, смягчена обводка `B1`, блокировка всех контролов при `isBusy`, `SingleChildScrollView` в ошибке, монохромная `DestructiveOutlineButton` + `EditorialConfirmDialog`.
- **Наблюдения по PNG vs код:** `14_tab_profile.png` чистый (`→`, `1 340`, `HairlineDivider(20dp)`), но 3 сложенные статус-пилюли (`L315–336`) визуально несогласованы: `7 ДНЕЙ ТЕКУЩАЯ СЕРИЯ` в `UPPERCASE` (`padding: 12`), а `14 дней Лучший результат` и `1 из 2 Заморозки` — в нижнем регистре с широким трекингом `eyebrow +0.9` и `padding: 14` (сдвиг иконок на `2dp`).
- **Осталось убрать (нарушения §6.3 / визуальные баги):** нарушений §6.3 нет; выровнять регистр и паддинг 3 пилюль.
- **Статика (сейчас → нужно):**
  - `L325–336`: добавить `uppercase: true` на обе `ResourceStatusPill` и синхронизировать паддинг `12dp` + gap `6dp` со `StreakPillBadge`.
  - `L94, L98, L170–196`: заменить полупрозрачный `EditorialScrim` за H1 «Профиль» на плотный `ColoredBox(AppColors.canvas)` + `EditorialScrim(24)` снизу (`padding.top: topInset + 84`), как в `LeaguePage`/`LedgerPage`.
  - Минор (`L86–92`): резервировать верхний отступ в `_ProfileErrorView`.
- **Недостающие состояния / компоненты:** Нет.
- **Кинетика (§5):** всё ключевое для §5.9 готово (`EditorialFilterChip`, `EditorialProgressBar`, `EditorialConfirmDialog`).

---

## 11. История кристаллов (`mobile/lib/features/profile/presentation/ledger_page.dart` | DESIGN.md §1.1, §1.4, §2.2, §4.1, §4.4, §5.5, §5.9, §6.3) — PASS

- **Что исправлено:** `LedgerCubit.load(silent: true)`, плотная `#000000` шапка + `EditorialScrim(24)`, рабочий `TweenAnimationBuilder<int>(350ms)` с `formatNumber`, `SingleChildScrollView` в ошибке.
- **Наблюдения по PNG vs код:** `15_profile_ledger.png` чистый и выверенный (`1 340 кристаллов`, `+25`, `−100`, `HairlineDivider(20dp)` без висячего разделителя). Едва заметный нюанс — верхний край карточки баланса на `~10dp` задевает хвост `24dp` скрима.
- **Осталось убрать (нарушения §6.3 / визуальные баги):** Нет.
- **Статика (миноры):** `L50, L54` поднять `padding.top`/`edgeOffset` с `topInset + 124` до `topInset + 136`; `L82–85` текст пустого состояния перевести с `h2` на `body` (`inkSecondary`); `L42–48` резервировать верхний отступ в `_LedgerErrorView`.
- **Недостающие состояния / компоненты:** Нет.
- **Кинетика (§5):** готово `TweenAnimationBuilder(350ms)`, `fade-in 180ms` новых строк, `AnimatedSwitcher(150ms)`; минор — обнулять длительность при `disableAnimationsOf`.

---

## Общий виджет: `SyncStatusBanner` (`mobile/lib/features/sync/presentation/sync_status_banner.dart` | DESIGN.md §1.1, §4.2, §5, §6.3) — PASS

- **Наблюдения / Статика:** полностью соответствует токенам, корректно скрыт на всех рендерах.
- **Кинетика (§5):** готово `AnimatedSize` + `AnimatedSwitcher(220ms)` + вращение `_SyncingSpinnerIcon`; минор — останавливать вращение при `MediaQuery.disableAnimationsOf(context)`.
