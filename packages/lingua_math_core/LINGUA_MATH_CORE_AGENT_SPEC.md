# ТЕХНИЧЕСКАЯ СПЕЦИФИКАЦИЯ МОДУЛЯ `lingua_math_core` (Flutter 3.47+ / Dart 3.13.4)
## Полное руководство для ИИ-агента по разработке математического и алгоритмического ядра платформы «Lingua AI» (Курсовая работа №1 и Глава 2 ВКР)

---

## 1. Назначение документа и системные инструкции для ИИ-агента (Актуализация: Октябрь 2026)

Данный документ является **самодостаточным источником истины (Single Source of Truth)** для разработки пакета `packages/lingua_math_core` в составе монорепозитория кроссплатформенного приложения **Lingua AI** на стеке **Flutter 3.47.5 / Dart SDK 3.13.4**. ИИ-агенту не требуется обращаться к внешним документам для реализации доменного слоя.

### 1.1. Обязательный стандарт синтаксиса Dart 3.13.4 для ИИ-агента (Anti-Legacy Guard)

> **ВНИМАНИЕ ИИ-АГЕНТУ:** В проекте используется **Dart 3.13.4**. Строго запрещено генерировать шаблонный код эпохи Dart 2.19–3.4. ИИ-агент обязан соблюдать 4 правила современного синтаксиса:

1. **Primary Constructors (Первичные конструкторы — стабильны с Dart 3.13):**
   * Объявляйте неизменяемые модели, состояния и DTO через первичный конструктор в заголовке класса (`use_primary_constructors`, `use_declaring_parameters`).
   * Если у класса или `enum` нет методов, закрывайте заголовок точкой с запятой `;` вместо `{}` (`empty_container_bodies`, `unnecessary_primary_constructor_body`).
   * В конструкторах `enum` не пишите ключевое слово `const` (`unnecessary_const_in_enum_constructor`).
   * Пример эталонного кода на Dart 3.13:
     ```dart
     @immutable
     final class TrustedTimeSnapshot({
       required final DateTime trustedUtc,
       required final bool isClockTampered,
       required final Duration detectedDrift,
     });
     ```

2. **Dot Shorthands (Точечные сокращения контекстных типов — стабильны с Dart 3.10):**
   * Когда статический тип известен из сигнатуры возврата, поля, параметра функции или выражения `switch`, опускайте имя типа (`prefer-dot-shorthands`):
   * Пишите `CefrLevel level = .b1;`, `case .multipleChoice:`, `return .c2;`.

3. **Private Named Parameters (Приватные именованные параметры — стабильны с Dart 3.12):**
   * Используйте `{required final int _secret}` прямо в списке параметров конструктора вместо ручного маппинга через список инициализации `: _secret = secret`.

4. **Pub Workspaces (Нативный монорепозиторий Dart 3.11–3.13):**
   * В корневом `pubspec.yaml` используется `workspace: [packages/lingua_math_core, ...]`, а в `packages/lingua_math_core/pubspec.yaml` указывается `resolution: workspace`.

### 1.2. Архитектурные ограничения пакета (Pure Domain Layer)

1. **Нулевая зависимость от UI и внешних I/O:**
   * В `packages/lingua_math_core` **запрещено** импортировать `package:flutter/...`, `material_ui`, `cupertino_ui`, `dart:ui`, а также сетевые или БД-пакеты (`dio`, `http`, `drift`, `sqflite`).
2. **Полная детерминированность:**
   * Запрещены прямые вызовы `DateTime.now()` и `Random()` внутри алгоритмов. Время передается через интерфейс `ClockProvider`, генератор случайных чисел — через инжектируемый `math.Random`.
3. **Жесткий SLA по задержке (Каскад 1 перед LLM):**
   * Любой одиночный расчет ядра (SM-2/FSRS-6, Elo-IRT, Дамерау — Левенштейн, шаг автомата Мили) обязан выполняться быстрее **1 мс**, сборка урока из 7 упражнений на пуле из 500 кандидатов — быстрее **5 мс**.

---

## 2. Структура пакета, `pubspec.yaml` и эталонный `analysis_options.yaml`

```text
packages/lingua_math_core/
├── pubspec.yaml
├── analysis_options.yaml
├── LINGUA_MATH_CORE_AGENT_SPEC.md                 # Настоящая спецификация
├── lib/
│   ├── lingua_math_core.dart                      # Barrel-файл публичного API
│   └── src/
│       ├── models/
│       │   ├── cefr_level.dart                    # Enum уровней CEFR (A1..C2) и маппинг Elo
│       │   ├── exercise_type.dart                 # Enum 7 типов механик и их веса
│       │   ├── subscription_tier.dart             # Enum тарифов (free, basic, premium)
│       │   ├── local_date.dart                    # Value-объект календарной даты (YYYY-MM-DD)
│       │   ├── user_domain_model.dart             # Полная сущность User (20+ полей ТЗ)
│       │   ├── exercise_domain_model.dart         # Полная сущность Exercise (16+ полей ТЗ)
│       │   ├── vocab_item_domain_model.dart       # Сущность карточки VocabItem (SM-2 + DSR FSRS-6)
│       │   ├── quest_domain_model.dart            # Сущность ежедневного квеста Quest + QuestActionType
│       │   ├── league_domain_model.dart           # Сущности League, LeagueTier, LeagueZone, LeaderboardEntry
│       │   └── pronunciation_result.dart          # Контракт оценки произношения и фонем (порог 70%)
│       ├── time/
│       │   ├── clock_provider.dart                # Абстракция часов + ControllableVirtualClock
│       │   └── anti_cheat_time_validator.dart     # Защита от перевода часов через монотонный таймер
│       ├── srs/
│       │   ├── srs_scheduler.dart                 # Единый интерфейс планировщика повторений
│       │   ├── sm2_fsrs_hybrid_engine.dart        # Движок SM-2 (раздел 4.1 ТЗ) + FSRS-6 (21 параметр)
│       │   ├── objective_quality_grader.dart      # Авто-вывод оценки q (0..5) и Grade G (1..4)
│       │   └── leech_detector.dart                # Детектор проблемных слов (5+ срывов подряд)
│       ├── elo/
│       │   ├── elo_irt_calculator.dart            # Психометрическая модель Elo-IRT + затухающий K(N)
│       │   ├── placement_test_engine.dart         # Оркестратор входного адаптивного теста (15 вопросов)
│       │   └── exercise_difficulty_estimator.dart # Априорная оценка сложности новых AI-упражнений
│       ├── lesson_optimizer/
│       │   ├── flow_channel_lesson_builder.dart   # Комбинаторный сборщик 7 упражнений по Pacing Curve
│       │   └── grammar_knowledge_graph.dart       # Граф знаний грамматики (DAG пререквизитов тем)
│       ├── string_metrics/
│       │   ├── text_normalizer.dart               # Нормализация строк и раскрытие сокращений (Каскад 1)
│       │   └── damerau_levenshtein_matcher.dart   # Матрица ДП O(N*M) и фильтр моторных опечаток
│       ├── gamification/
│       │   ├── xp_calculator.dart                 # Многофакторная формула опыта XP
│       │   ├── heart_regen_engine.dart            # Экономика жизней (4ч цикл, практика +1, Pro = бесконечность)
│       │   ├── streak_evaluator.dart              # Логика стриков, заморозок и пересечения полуночи
│       │   ├── shop_economy_engine.dart           # Покупка сердец (100 гемов), заморозок (200 гемов, макс 2), Pro авто-заморозка
│       │   ├── quest_progress_tracker.dart        # Прогресс квестов (clamped [0, target]) и клейм наград
│       │   └── league_leaderboard_calculator.dart # Ранжирование 30 игроков, зоны (1-7, 8-25, 26-30) и переходы лиг
│       ├── fsm/
│       │   ├── lesson_state.dart                  # Sealed-классы состояний, входов и сайд-эффектов урока
│       │   └── lesson_state_machine.dart          # Детерминированный автомат Мили для игрового цикла
│       └── sync_crdt/
│           └── crdt_state_merger.dart             # Алгебраическая полурешетка слияния оффлайн-состояний
├── bin/
│   └── run_simulations.dart                       # CLI-стенд имитационного моделирования Монте-Карло (CSV)
└── test/
    ├── srs_fsrs6_sm2_test.dart
    ├── elo_irt_placement_test.dart
    ├── flow_channel_builder_test.dart
    ├── damerau_levenshtein_test.dart
    ├── gamification_shop_league_test.dart
    ├── lesson_fsm_edge_cases_test.dart
    └── crdt_sync_test.dart
```

### Конфигурация `pubspec.yaml` (Dart 3.13.4)

```yaml
name: lingua_math_core
description: Pure Dart 3.13 mathematical and algorithmic core for Lingua AI adaptive language platform.
version: 1.0.0
publish_to: 'none'
resolution: workspace

environment:
  sdk: ^3.13.0

dependencies:
  collection: ^1.19.0
  meta: ^1.15.0

dev_dependencies:
  dart_code_linter: ^4.4.1
  lint: ^2.7.0
  test: ^1.25.8
```

### Эталонная конфигурация `analysis_options.yaml` (`package:lint/strict.yaml` + `dart_code_linter` 4.4.1 под Dart 3.13.4)

> **Важное примечание для ИИ-агента:** В Dart 3.13 плагин `dart_code_linter` подключается через корневой ключ `plugins:` (протокол `analysis_server_plugin`), а не через устаревший `analyzer.plugins`. Из `exclude` убраны `packages/**` и `test/**`, чтобы статический анализатор проверял математическое ядро и его модульные тесты. Лимит `number-of-parameters` увеличен до `24` для поддержки неизменяемых доменных сущностей (`User`, `Exercise`, `VocabItem`).

```yaml
include: package:lint/strict.yaml

# Новый протокол плагинов анализатора Dart 3.10–3.13 (analysis_server_plugin)
plugins:
  dart_code_linter: ^4.4.1

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  exclude:
    - build/**
    - lib/**.g.dart
    - lib/**.freezed.dart
    - lib/core/prisma/**
    - lib/dataconnect_generated/**
    - android/**
    - ios/**
  errors:
    missing_required_param: error
    missing_return: error
    unused_local_variable: warning
    unused_field: warning

linter:
  rules:
    # Базовые строгие правила стиля и безопасности
    avoid_equals_and_hash_code_on_mutable_classes: true
    avoid_renaming_method_parameters: true
    cascade_invocations: true
    flutter_style_todos: true
    only_throw_errors: true
    prefer_expression_function_bodies: true
    prefer_final_locals: true
    prefer_single_quotes: true
    sort_constructors_first: true
    unawaited_futures: true
    unnecessary_lambdas: true
    use_decorated_box: true
    use_key_in_widget_constructors: true

    # Новые правила Dart 3.12–3.13 (Primary Constructors & Clean Code)
    async_return_with_no_await: true
    empty_container_bodies: true
    initialize_in_field_declaration: true
    prefer_initializing_formals: true
    simple_directive_paths: true
    unnecessary_const_in_enum_constructor: true
    unnecessary_primary_constructor_body: true
    unnecessary_type_name_in_constructor: true
    use_declaring_parameters: true
    use_primary_constructors: true

dart_code_linter:
  anti-patterns:
    - long-method
  metrics:
    cyclomatic-complexity: 20
    maximum-nesting-level: 5
    # Увеличено до 24, чтобы не блокировать первичные конструкторы и copyWith у доменных моделей User (24 поля) и Exercise (17 полей)
    number-of-parameters: 24
    source-lines-of-code: 120
    halstead-volume: 200
  metrics-exclude:
    - build/**
    - lib/**.g.dart
    - test/**
    - bin/**
  rules:
    # Новые правила DCL 4.2+ специально для Dart 3.10–3.13
    - prefer-dot-shorthands
    - avoid-non-exhaustive-switch-on-sealed-classes

    # Архитектурные и алгоритмические правила
    - avoid-cascade-after-if-null
    - avoid-collection-methods-with-unrelated-types
    - avoid-double-slash-imports
    - avoid-duplicate-exports
    - avoid-global-state
    - avoid-nested-conditional-expressions:
        acceptable-level: 3
    - avoid-redundant-async
    - avoid-throw-in-catch-block
    - avoid-unrelated-type-assertions
    - avoid-unnecessary-type-assertions
    - avoid-unnecessary-type-casts
    - avoid-unnecessary-conditionals
    - avoid-unused-parameters
    - no-boolean-literal-compare
    - no-empty-block
    - no-equal-then-else
    - no-object-declaration
    - prefer-commenting-analyzer-ignores
    - prefer-conditional-expressions
    - prefer-enums-by-name
    - prefer-first
    - prefer-immediate-return
    - prefer-iterable-of
    - prefer-last

    # Правила для Flutter UI (активны в клиентском пакете lingua_app_client)
    - avoid-border-all
    - avoid-returning-widgets
    - avoid-shrink-wrap-in-lists
    - avoid-unnecessary-setstate
    - avoid-wrapping-in-padding
    - prefer-const-border-radius
    - prefer-correct-edge-insets-constructor
    - prefer-extracting-callbacks
    - prefer-single-widget-per-file:
        ignore-private-widgets: true
    - prefer-using-list-view
    - use-setstate-synchronously
```

---

## 3. Полная спецификация доменных моделей (`lib/src/models/`)

Все поля моделей из Раздела 3 исходного ТЗ должны быть перенесены без сокращений.

### 3.1. Календарная дата (`LocalDate`), Уровни (`CefrLevel`), Тарифы (`SubscriptionTier`) и Типы упражнений (`ExerciseType`)

```dart
import 'package:meta/meta.dart';

@immutable
final class LocalDate(final int year, final int month, final int day)
    implements Comparable<LocalDate> {
  factory LocalDate.fromDateTime(DateTime localDateTime) =>
      LocalDate(localDateTime.year, localDateTime.month, localDateTime.day);

  int differenceInDays(LocalDate other) {
    final a = DateTime.utc(year, month, day);
    final b = DateTime.utc(other.year, other.month, other.day);
    return a.difference(b).inDays;
  }

  @override
  int compareTo(LocalDate other) => differenceInDays(other);

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

enum SubscriptionTier { free, basic, premium }

enum CefrLevel(
  final int minElo,
  final int maxEloExclusive,
  final int basePriorElo,
  final int difficultyTier,
) {
  a1(100, 1100, 950, 0),
  a2(1100, 1300, 1200, 1),
  b1(1300, 1500, 1400, 2),
  b2(1500, 1700, 1600, 3),
  c1(1700, 2000, 1850, 4),
  c2(2000, 3001, 2150, 5);

  static CefrLevel fromElo(int elo) {
    final clamped = elo.clamp(100, 3000);
    for (final level in CefrLevel.values) {
      if (clamped >= level.minElo && clamped < level.maxEloExclusive) {
        return level;
      }
    }
    return .c2;
  }
}

enum ExerciseType(
  final int cognitiveEloOffset,
  final double normativeSeconds,
  final double guessingProbability,
) {
  matchingPairs(-60, 18.0, 0.15),
  multipleChoice(-40, 10.0, 0.25),
  wordOrder(-10, 15.0, 0.05),
  fillBlank(10, 12.0, 0.02),
  listening(30, 15.0, 0.05),
  translation(50, 22.0, 0.0),
  speaking(70, 14.0, 0.0);
}
```

### 3.2. Сущность Пользователя (`UserDomainModel` — все поля Раздела 3.1 ТЗ + трекинг авто-заморозки Pro)

| Поле | Тип Dart | Инварианты и правила из ТЗ |
| :--- | :--- | :--- |
| `id` | `String` | Неизменяемый UUID |
| `email` | `String` | Непустой email RFC 5322 |
| `displayName` | `String` | Длина $2..30$ символов |
| `avatarUrl` | `String?` | Опциональный URL или ID скина |
| `nativeLanguage` | `String` | Код ISO 639-1 (`'ru'`, `'es'`, `'de'`) |
| `targetLanguage` | `String` | Код ISO 639-1 (`'en'`, `'es'`, `'fr'`) |
| `currentLevel` | `CefrLevel` | Синхронизируется через `CefrLevel.fromElo(eloRating)` |
| `eloRating` | `int` | Диапазон $[100, 3000]$, старт: $1000$ (или $900$ при выборе «Я новичок») |
| `hearts` | `int` | Диапазон $[0, 5]$, старт: $5$ |
| `lastHeartRegenTimeUtc` | `DateTime?` | UTC метка времени последнего расчета сердец (`null`, если `hearts == 5`) |
| `currentStreak` | `int` | $\ge 0$, старт: $0$ |
| `longestStreak` | `int` | $\ge \text{currentStreak}$, старт: $0$ |
| `lastPlayedDate` | `LocalDate?` | Локальная календарная дата последней активности |
| `streakFreezes` | `int` | Диапазон $[0, 2]$, максимум в инвентаре: $2$ шт. |
| `lastProFreezeGrantedMonth` | `String?` | Формат `'YYYY-MM'` для выдачи 1 бесплатной авто-заморозки в месяц на тарифе Pro (Раздел 8 ТЗ) |
| `gems` | `int` | $\ge 0$, виртуальная валюта (кристаллы) |
| `totalXp` | `int` | $\ge 0$, общий накопленный опыт |
| `dailyXpEarned` | `int` | $\ge 0$, опыт за текущие локальные сутки |
| `isPremium` | `bool` | При `true` сердца не тратятся ($H = \infty$) и нет рекламы |
| `subscriptionTier` | `SubscriptionTier` | `.free`, `.basic`, `.premium` |
| `subscriptionExpiresAtUtc` | `DateTime?` | Дата истечения подписки |
| `interests` | `List<String>` | Выбранные темы (`['it', 'travel', 'cinema']`) |
| `dailyGoalXp` | `int` | Допустимые значения: $20, 50, 100$ XP |
| `calibrationExercisesCompleted` | `int` | Число ответов $N_u \ge 0$ для расчета динамического коэффициента $K(N_u)$ |

### 3.3. Сущность Упражнения (`ExerciseDomainModel` — все 16 полей Раздела 3.2 ТЗ)

* Поля: `id` (`String`), `type` (`ExerciseType`), `question` (`String`), `correctAnswer` (`String`), `acceptableAnswers` (`List<String>`), `options` (`List<String>?` — ровно 4 элемента для `.multipleChoice`), `pairs` (`Map<String, String>?` — от 3 до 5 пар для `.matchingPairs`), `shuffledWords` (`List<String>?` — для `.wordOrder`), `sentence` (`String?` — с маркером пропуска `___` для `.fillBlank`), `expectedText` (`String?` — для `.speaking`), `targetPhonemes` (`List<String>?` — например `['/θ/', '/ð/']`), `audioUrl` (`String?`), `explanation` (`String?`), `topic` (`String`), `level` (`CefrLevel`), `difficulty` (`int` в диапазоне $[100, 3000]$), `requiredMorphemeSuffix` (`String?` — опциональный проверяемый грамматический суффикс для защиты от прощения грамматических ошибок в Дамерау — Левенштейне).

### 3.4. Сущность Карточки Словаря (`VocabItemDomainModel` — Раздел 3.3 ТЗ + параметры DSR FSRS-6)

* Поля SM-2 из ТЗ: `id` (`String`), `userId` (`String`), `word` (`String`), `translation` (`String`), `contextSentence` (`String?`), `repetition` (`int`, старт $0$), `interval` (`int`, в днях, старт $0$), `easinessFactor` (`double`, старт $2.5$, минимум $1.3$), `nextReviewDateUtc` (`DateTime?`), `lapseCount` (`int`, старт $0$).
* Дополнительные поля FSRS-6 и детектора `Leech`: `stability` (`double`, $S > 0$, старт $0.0$), `difficultyFsrs` (`double`, $D \in [1.0, 10.0]$, старт $5.0$), `consecutiveFailures` (`int`, счетчик $c_{\text{fail}}$ для детекции 5 ошибок подряд), `isLeech` (`bool`, старт `false`), `lastReviewedAtUtc` (`DateTime?` — для разрешения конфликтов CRDT и расчета $t$).

### 3.5. Сущность Ежедневного Квеста (`QuestDomainModel` — Раздел 3.4 ТЗ)

```dart
enum QuestActionType { earnXp, completeLessons, perfectAnswers, speakWords }

@immutable
final class QuestDomainModel({
  required final String id,
  required final String title,
  required final QuestActionType actionType,
  required final int targetAmount,
  required final int currentAmount, // Всегда clamped в [0, targetAmount]
  required final int rewardGems,    // Диапазон 10..30 гемов
  required final bool isClaimed,
  required final LocalDate assignedDate,
}) {
  bool get isCompleted => currentAmount >= targetAmount;
  bool get canClaimReward => isCompleted && !isClaimed;
}
```

### 3.6. Сущности Соревновательной Лиги (`LeagueDomainModel` и `LeaderboardEntry` — Разделы 3.5 и 7.4 ТЗ)

```dart
enum LeagueTier(final int orderIndex, final int promotionRewardGems) {
  bronze(0, 25),
  silver(1, 40),
  gold(2, 60),
  sapphire(3, 80),
  ruby(4, 100),
  diamond(5, 150);
}

enum LeagueZone {
  promotion,  // Места 1..7 (топ-7 переходят в следующую лигу)
  safe,       // Места 8..25 (остаются в текущей лиге)
  relegation, // Места 26..30 (понижаются в предыдущую лигу)
}

@immutable
final class LeaderboardEntry({
  required final String userId,
  required final String displayName,
  final String? avatarUrl,
  required final int weeklyXp,
  required final int eloRating,
  required final int rank,       // 1..30
  required final LeagueZone zone,
  required final DateTime lastActivityUtc,
});
```

### 3.7. Контракт оценки произношения (`PronunciationEvaluationResult` — Раздел 6.3 ТЗ)

* Поля: `accuracyScore` (`int` в диапазоне $[0, 100]$), `isCorrect` (`bool` — строго `accuracyScore >= 70`), `mispronouncedPhonemes` (`List<String>`), `feedback` (`String`), `isSilentOrNoise` (`bool` — истинно при `accuracyScore == 0`).

---

## 4. Спецификация математических модулей (Алгоритмы и формулы)

### 4.1. Модуль 1: Защита времени (`AntiCheatTimeValidator`)

Хранит опорную точку синхронизации с сервером $(T_{\text{srv}}^{(0)}, M^{(0)})$, где $M^{(0)}$ — показание монотонного таймера ОС (`Stopwatch` / `elapsedRealtime`). При текущем системном времени $T_{\text{sys}}$ и монотонном счетчике $M$:

$$T_{\text{monotonic}} = \begin{cases} 
T_{\text{srv}}^{(0)} + (M - M^{(0)}), & \text{если } M \ge M^{(0)} \text{ (без перезагрузки устройства)} \\
T_{\text{sys}}, & \text{если } M < M^{(0)} \text{ (после перезагрузки до первой синхронизации)}
\end{cases}$$

При допуске аппаратного дрейфа кварца $\varepsilon_{\text{drift}} = 120\text{ сек}$:
* Если $T_{\text{sys}} - T_{\text{monotonic}} > \varepsilon_{\text{drift}}$, выставляется флаг `isClockTampered = true`.
* Доверенное время для всех таймеров регенерации сердец вычисляется как $T_{\text{trusted}} = \min(T_{\text{sys}}, T_{\text{monotonic}})$.

---

### 4.2. Модуль 2: Двухрежимный движок интервальных повторений (`Sm2FsrsHybridEngine`: SM-2 + FSRS-6)

Поддерживает как классический алгоритм **SM-2** (раздел 4.1 ТЗ), так и современную 21-параметрическую модель **FSRS-6** (раздел 11.2 ТЗ).

#### 4.2.1. Математическая модель FSRS-6 (21 параметр $w_0 \dots w_{20}$)
Дефолтные веса FSRS-6:
```dart
const List<double> kFsrs6DefaultWeights = [
  0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194,
  0.001, 1.8722, 0.1666, 0.796, 1.4835, 0.0614, 0.2629,
  1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542,
];
```

1. **Кривая забывания FSRS-6 с параметром затухания $w_{20} = 0.1542$:**
   $$R(t, S) = \left(1.0 + \text{factor}(w_{20}) \cdot \frac{t}{S}\right)^{-w_{20}}, \quad \text{где } \text{factor}(w_{20}) = 0.9^{-\frac{1.0}{w_{20}}} - 1.0$$
   Индекс срочности повторения карточки: $U(t, S) = 1.0 - R(t, S)$.

2. **Оптимальный интервал $I$ под целевую вероятность удержания $R_{\text{req}} = 0.90$:**
   $$I(S, R_{\text{req}}) = \max\left(1,\; \text{round}\left(\frac{S}{\text{factor}(w_{20})} \cdot \left(R_{\text{req}}^{-\frac{1.0}{w_{20}}} - 1.0\right)\right)\right)$$

3. **Начальная стабильность и трудность после первого ответа $G \in \{1\text{ (Again)}, 2\text{ (Hard)}, 3\text{ (Good)}, 4\text{ (Easy)}\}$:**
   $$S_0(G) = w_{G-1}, \quad D_0(G) = \text{clamp}\left(1.0,\; 10.0,\; w_4 - e^{w_5 \cdot (G - 1)} + 1.0\right)$$

4. **Обновление трудности $D'$ с возвратом к среднему (Mean Reversion):**
   $$\Delta D(G) = -w_6 \cdot (G - 3.0), \quad D_{\text{temp}} = D + \Delta D(G) \cdot \frac{10.0 - D}{9.0}$$
   $$D' = \text{clamp}\left(1.0,\; 10.0,\; w_7 \cdot D_0(4) + (1.0 - w_7) \cdot D_{\text{temp}}\right)$$

5. **Обновление стабильности при повторении в другой день ($t \ge 1$ день):**
   * При успешном вспоминании ($G \in \{2, 3, 4\}$):
     $$S_r'(D, S, R, G) = S \cdot \left(1.0 + e^{w_8} \cdot (11.0 - D) \cdot S^{-w_9} \cdot \left(e^{w_{10} \cdot (1.0 - R)} - 1.0\right) \cdot \text{hardPenalty}(G) \cdot \text{easyBonus}(G)\right)$$
     где $\text{hardPenalty}(2) = w_{15}$ (иначе $1.0$), $\text{easyBonus}(4) = w_{16}$ (иначе $1.0$).
   * При забывании ($G = 1$):
     $$S_f'(D, S, R) = \min\left(S,\; w_{11} \cdot D^{-w_{12}} \cdot \left((S + 1.0)^{w_{13}} - 1.0\right) \cdot e^{w_{14} \cdot (1.0 - R)}\right)$$

6. **Демпфирование повторного показа в тот же день ($t < 1$ день):**
   $$S_{\text{same-day}}'(S, G) = S \cdot e^{w_{17} \cdot (G - 3.0 + w_{18})} \cdot S^{-w_{19}}$$

#### 4.2.2. Классический режим SM-2 и учет опоздания (Overdue Bonus)
* Формула фактора легкости из раздела 4.1 ТЗ:
  $$EF' = \max\left(1.3,\; EF + \left(0.1 - (5 - q) \cdot (0.08 + (5 - q) \cdot 0.02)\right)\right)$$
* Интервалы при $q \ge 3$:
  * $n = 0 \implies n' = 1,\; I' = 1$ день;
  * $n = 1 \implies n' = 2,\; I' = 6$ дней;
  * $n \ge 2 \implies n' = n + 1$:
    * В строгом режиме ТЗ (`enableOverdueBonus: false`): $I' = \text{round}(I \cdot EF')$;
    * С учетом опоздания (`enableOverdueBonus: true`): $I' = \text{round}\left(\left(I + \max\left(0.0, \frac{\Delta t_{\text{days}} - I}{2.0}\right)\right) \cdot EF'\right)$.
* При $q < 3$: $n' = 0,\; I' = 0,\; \text{lapseCount}' = \text{lapseCount} + 1,\; c_{\text{fail}}' = c_{\text{fail}} + 1$.
* **Правило `Leech` (Раздел 10 ТЗ):** Если $c_{\text{fail}}' \ge 5$, устанавливается `isLeech = true`, $EF' = 1.3$ и возвращается сигнал `shouldTriggerMnemonicMicroExercise = true`.

---

### 4.3. Модуль 3: Психометрическая модель мастерства (`EloIrtCalculator`, `PlacementTestEngine`, `ExerciseDifficultyEstimator`)

1. **Вероятность успеха и информация Фишера:**
   $$E(R_u, R_e) = \frac{1.0}{1.0 + 10^{\frac{R_e - R_u}{400.0}}}, \quad I_{\text{Fisher}}(R_u, R_e) = 4.0 \cdot E(R_u, R_e) \cdot (1.0 - E(R_u, R_e))$$
2. **Затухающий коэффициент $K(N_u)$:**
   $$K(N_u) = K_{\min} + \frac{K_{\max} - K_{\min}}{1.0 + \alpha \cdot N_u}, \quad K_{\min} = 32.0,\; K_{\max} = 240.0,\; \alpha = 0.5$$
   (при `useDynamicK: false` используется константа $K = 32.0$ из раздела 4.2 ТЗ).
3. **Входной адаптивный тест (`PlacementTestEngine`, раздел 7.1 ТЗ):**
   * 15 вопросов, старт на вопросе 1 со сложности $R_{\text{target}}^{(1)} = 1300$ (`CefrLevel.b1`).
   * После каждого ответа целевая сложность следующего вопроса меняется на $+150$ при верном ответе и $-150$ при ошибке (в диапазоне $[100, 3000]$).
   * Если пользователь выбрал на онбординге «Я новичок», устанавливается $R_u = 900$ (`CefrLevel.a1`).
4. **Правило калибровки после завершения целого урока (Раздел 4.2 ТЗ):**
   Помимо пошагового обновления по упражнениям, движок поддерживает пакетный расчет за урок: если итоговая точность урока $\text{accuracyRatio} \ge 0.70$, то $S_{\text{lesson}} = 1.0$, иначе $S_{\text{lesson}} = 0.0$ относительно средней сложности упражнений урока $\bar{R}_e$.
5. **Априорная сложность новых AI-упражнений (`ExerciseDifficultyEstimator`):**
   $$R_e^{(0)} = \text{clamp}\left(100,\; 3000,\; \text{round}\left(R_{\text{base}}(\text{level}) + \Phi_{\text{lex}} + \Phi_{\text{synt}} + \Phi_{\text{mech}}(\text{type}) + \Phi_{\text{phon}}\right)\right)$$

---

### 4.4. Модуль 4: Комбинаторный сборщик урока (`FlowChannelLessonBuilder`) и Граф знаний грамматики (`GrammarKnowledgeGraph`)

1. **Кривая темпа урока из 7 упражнений (`Pacing Curve`):**
   $$\mathbf{r}^* = \left(R_u - 60,\; R_u - 40,\; R_u - 10,\; R_u + 20,\; R_u + 50,\; R_u + 80,\; R_u - 30\right)$$
   Обеспечивает выбор упражнений в коридоре $R_u \pm 100$ (ожидаемая вероятность успеха $50\%–65\%$), минимум 3 различных типа упражнений в уроке, отсутствие 3 одинаковых типов подряд и приоритет карточек из `dueVocab` и интересов `user.interests`.
2. **Граф знаний грамматики (`GrammarKnowledgeGraph` — Раздел 11.3 ТЗ):**
   Ориентированный ациклический граф (DAG) грамматических тем $G = (V_{\text{grammar}}, E_{\text{prereq}})$ (например, `present_simple -> adverbs_of_frequency -> past_simple -> present_perfect`). При серии из $\ge 2$ ошибок на узле $v$ метод `findWeakPrerequisites(String topicId, Map<String, double> topicMastery)` возвращает родительские темы-пререквизиты с уровнем освоения $< 0.75$ для включения в следующий урок.

---

### 4.5. Модуль 5: Каскад 1 — Нечеткое сравнение строк и детектор опечаток (`TextNormalizer` + `DamerauLevenshteinMatcher`)

1. **Нормализация текста (`TextNormalizer`):**
   * Приведение к нижнему регистру, замена типографских апострофов, раскрытие контракций (`"i'm" -> "i am"`, `"don't" -> "do not"`, `"can't" -> "cannot"`, `"won't" -> "will not"`, `"i've" -> "i have"` и др.), удаление конечных знаков препинания (`.`, `,`, `!`, `?`, `;`, `:`), схлопывание двойных пробелов и `trim()`.
2. **Расстояние Дамерау — Левенштейна $d_{DL}(u, c^*)$:**
   * Если $d_{DL} == 0 \implies$ `isCorrect: true, hasMinorTypos: false, accuracyPercentage: 100, needsSemanticAiCheck: false`.
   * Если $d_{DL} == 1$, длина эталона $|c^*| \ge 5$ и не нарушен `requiredMorphemeSuffix` $\implies$ `isCorrect: true, hasMinorTypos: true, accuracyPercentage: 92, needsSemanticAiCheck: false`.
   * Иначе $\implies$ `isCorrect: false, needsSemanticAiCheck: true` (передача во второй каскад — семантический AI-модуль при наличии сети).

---

### 4.6. Модуль 6: Экономика геймификации, Магазин, Квесты и Лиги (`lib/src/gamification/`)

1. **Калькулятор опыта (`XpCalculator`, раздел 4.3 ТЗ):**
   * При неверном ответе: $0$ XP.
   * При верном ответе: База $10$ XP + Бонус сложности ($2 \times \text{difficultyTier}$, где `difficultyTier` $\in \{0..5\}$) + Бонус серии ($\ge 7 \implies +5$ XP; $3..6 \implies +2$ XP; $<3 \implies 0$ XP) + Бонус скорости ($< 10$ сек $\implies +3$ XP) $-$ Штраф за подсказку (`usedHint` $\implies -5$ XP, но итого за верный ответ с подсказкой **не менее $5$ XP**).
   * Бонус завершения урока: $+25$ XP.

2. **Регенерация сердец (`HeartRegenEngine`, раздел 4.4 ТЗ):**
   * Максимум $5$ сердец, регенерация $1$ сердца каждые $4$ часа ($14400$ сек) с обязательным сохранением остатка времени неполного цикла:
     $$\text{newLastRegenTimeUtc} = \text{lastHeartRegenTimeUtc} + (H_{\text{new}} - H_{\text{current}}) \times 4\text{ hours}$$
   * При потере сердца с $4 \to 3$ (когда таймер уже запущен) `lastHeartRegenTimeUtc` **не перезаписывается**.
   * Режим «Практика ради сердец»: успешное прохождение тренировочного урока начисляет $+1$ сердце ($\min(5, H + 1)$).
   * При `user.isPremium == true` сердца не расходуются.

3. **Магазин и Премиум-бонусы (`ShopEconomyEngine`, разделы 4.4, 4.5, 8 ТЗ):**
   * `purchaseHeartRefill(UserDomainModel user, DateTime trustedNowUtc)`: проверяет `!user.isPremium && user.hearts < 5 && user.gems >= 100`. Списывает $100$ гемов, устанавливает `hearts = 5`, `lastHeartRegenTimeUtc = null`.
   * `purchaseStreakFreeze(UserDomainModel user)`: проверяет `user.streakFreezes < 2 && user.gems >= 200`. Списывает $200$ гемов, увеличивает `streakFreezes` на $+1$ (максимум в инвентаре — $2$ шт.).
   * `grantMonthlyProFreezeIfEligible(UserDomainModel user, LocalDate today)`: если `user.subscriptionTier == .premium`, `user.streakFreezes < 2` и `user.lastProFreezeGrantedMonth != 'YYYY-MM'`, бесплатно начисляет $+1$ заморозку и обновляет `lastProFreezeGrantedMonth`.

4. **Стрики и пересечение полуночи (`StreakEvaluator`, разделы 4.5 и 10 ТЗ):**
   * Сравнение идет строго по `lessonStartedLocalDate` (календарной дате старта урока):
     * `daysDiff <= 0`: без изменений;
     * `daysDiff == 1`: `currentStreak + 1`;
     * `daysDiff >= 2` и `streakFreezes >= daysDiff - 1`: стрик сохраняется и увеличивается (`currentStreak + 1`), списывается `daysDiff - 1` заморозок;
     * `daysDiff >= 2` и заморозок не хватает: стрик сбрасывается в `1`, `streakFreezes = 0`.

5. **Трекер квестов (`QuestProgressTracker`, раздел 3.4 ТЗ):**
   * Обновляет `currentAmount = (currentAmount + delta).clamp(0, targetAmount)` по типам `.earnXp`, `.completeLessons`, `.perfectAnswers`, `.speakWords`.
   * Метод `claimQuestReward(UserDomainModel user, QuestDomainModel quest)` начисляет `quest.rewardGems` ($10..30$ гемов) и ставит `isClaimed = true` (идемпотентно).

6. **Соревновательные лиги (`LeagueLeaderboardCalculator`, разделы 3.5 и 7.4 ТЗ):**
   * Сортирует группу из 30 участников по убыванию `weeklyXp` (при равенстве — по убыванию `eloRating`, затем по более раннему `lastActivityUtc`).
   * Присваивает ранги $1..30$ и зоны:
     * Ранги $1..7 \implies$ `LeagueZone.promotion` (переход в следующий `LeagueTier` в понедельник `00:00:00 UTC` + награда `promotionRewardGems`);
     * Ранги $8..25 \implies$ `LeagueZone.safe` (сохранение текущей лиги);
     * Ранги $26..30 \implies$ `LeagueZone.relegation` (понижение в предыдущий `LeagueTier`, кроме `LeagueTier.bronze`).

---

### 4.7. Модуль 7: Конечный автомат урока (`LessonStateMachine` — Автомат Мили) и CRDT-синхронизация (`CrdtStateMerger`)

1. **Обработка всех состояний и краевых случаев в `LessonStateMachine`:**
   * Переходы: `Loading -> InProgress(i) -> AnswerEvaluating(i) -> FeedbackGood(i) / FeedbackBad(i) -> GameOver(i, expireUtc) / Completed`.
   * **Прощение тишины при первой попытке говорения (Раздел 10 ТЗ):** Если в упражнении `.speaking` получен `accuracyScore == 0` и `hasUsedSilenceForgiveness == false`, сердце не списывается, серия ответов не сбрасывается, эмитится `LessonSilentAudioRetryEffect`, и вопрос остается активным с `hasUsedSilenceForgiveness: true`.
   * **Заморозка урока на 15 минут при 0 сердец (Раздел 10 ТЗ):** При `heartsRemaining == 0` у бесплатного пользователя переход из `FeedbackBad(i)` ведет в `LessonGameOverState(frozenProgressState, freezeExpiresAtUtc: nowUtc + 15 min)` с сайд-эффектом `LessonHeartsExhaustedEvent`. При поступлении сигнала пополнения сердец до истечения 15 минут урок продолжается с текущего индекса.
   * **Изолированные сайд-эффекты (Раздел 5.2 ТЗ):** `LessonCorrectAnswerEvent` (анимация маскота `triggerSuccess()`, Haptic Light), `LessonWrongAnswerEvent` (`triggerFail()`, Haptic Heavy Error), `LessonHeartsExhaustedEvent`, `LessonFinishedEvent`.

2. **Бесконфликтное слияние оффлайн-состояний (`CrdtStateMerger`, раздел 9.2 ТЗ):**
   * Опыт (`totalXp`, `weeklyXp`) и кристаллы (`gems`) складываются по дельтам уникальных событий (`PN-Counter`);
   * Стрик (`currentStreak`, `longestStreak`) выбирается по максимуму (`Max-Semilattice`);
   * Карточки словаря (`VocabItemDomainModel`) объединяются по наиболее поздней метке времени ответа `lastReviewedAtUtc` (`LWW-Element-Set`).

---

## 5. Вычислительный стенд Монте-Карло (`bin/run_simulations.dart`)

Скрипт `bin/run_simulations.dart` запускается командой `dart run bin/run_simulations.dart` с фиксированным зерном `Random(42)` и генерирует 3 CSV-файла в папку `simulation_output/` для построения графиков в Главу 4 Курсовой работы №1 и ВКР:
1. **`placement_convergence.csv`:** Сходимость адаптивного Placement Test (15 вопросов) с динамическим $K(N_u)$ против статического $K=32$ на 500 виртуальных учениках.
2. **`srs_retention_90d.csv`:** Сравнение **FSRS-6 (21 параметр)** против классического **SM-2** на горизонте 90 дней (доля удерживаемых слов, ежедневная нагрузка повторений, число `leech`-слов).
3. **`flow_and_hearts_balance.csv`:** Точность ответов и информационная отдача Фишера по 7 слотов `Pacing Curve` и среднее число уроков до исчерпания 5 сердец на бесплатном тарифе.

---

## 6. Чек-лист приемки для ИИ-агента (Definition of Done)

1. В `pubspec.yaml` указан `sdk: ^3.13.0` и `resolution: workspace`, используется синтаксис Primary Constructors и Dot Shorthands Dart 3.13.
2. Команда `dart analyze --fatal-infos --fatal-warnings` с настроенным `package:lint/strict.yaml` и `dart_code_linter` проходит с **0 ошибок и 0 предупреждений**.
3. Реализованы все модели из Раздела 3 и все алгоритмические модули из Раздела 4 без `TODO` и заглушек.
4. Все модульные тесты в `test/` (включая все 6 краевых сценариев из Раздела 10 ТЗ, магазин, квесты и лиги) успешно проходят (`dart test`).
5. Команда `dart run bin/run_simulations.dart` выполняется быстрее 3 секунд и создает 3 CSV-файла в `simulation_output/`.