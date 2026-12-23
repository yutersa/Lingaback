# 05 — Техническое задание на мобильное приложение «Языковед» (`yazykoved_mobile`)

> **Версия:** 1.0 · **Дата:** 12.12.2026 · **Статус:** к реализации
> **Платформа:** Android-first, Flutter; iOS — следующий этап.
> **Основание:** текущее состояние каталога `Lingaback`: `contracts/openapi.yaml` (28 путей, 30 операций), `contracts/error_catalog.json` (32 кода), `contracts/client_sqlite_schema.sql` (12 таблиц), seeded-каталог `contracts/schema_yazykoved.sql` (10 тем, 14 связей, 21 упражнение), спецификации `01`–`04`, пакет `packages/lingua_math_core`.
> **Назначение документа:** единое ТЗ для разработки мобильного клиента. Документ консолидирует продуктовые, архитектурные и контрактные требования и не заменяет нормативные контракты; при расхождении приоритет у `contracts/*` и `specs/01`–`04`.

---

## 1. Общие сведения

### 1.1. Наименование и обозначение

| Параметр | Значение |
| :--- | :--- |
| Наименование продукта | «Языковед» |
| Наименование клиента | `yazykoved_mobile` |
| Тип приложения | Мобильный клиент платформы изучения английского языка |
| Целевая платформа MVP | Android (Flutter, Android API 26+) |
| Язык интерфейса | Русский (основной), английский (заложен) |
| Направление обучения | Русский → английский |
| Целевая аудитория | Русскоязычные пользователи уровня A1–C2 |

### 1.2. Текущее состояние каталога

Мобильный клиент ещё не реализован: в `mobile/lib` присутствует только `core/database/schema.drift`, конфигурационные файлы (`analysis_options.yaml`, `build.yaml`, `l10n.yaml`) и `assets/errors/error_catalog.json`. Отсутствуют `pubspec.yaml`, `main.dart`, ARB-ресурсы, шрифты и feature-модули. Настоящее ТЗ описывает целевую реализацию с нуля, начиная с Phase 0.

### 1.3. Источники истины

| Артефакт | Роль |
| :--- | :--- |
| `contracts/openapi.yaml` | Нормативный HTTP-контракт: 28 путей, 30 операций, схемы запросов и ответов |
| `contracts/error_catalog.json` | 32 кода ошибок, `client_action`, `retryable`, русские сообщения |
| `contracts/client_sqlite_schema.sql` | Нормативная схема локальной БД: 12 таблиц, индексы, CHECK-ограничения |
| `contracts/schema_yazykoved.sql` | Нормативный seeded-каталог: грамматические темы, упражнения, лига |
| `BACKEND_AGENT_SPEC.md` | Поведение backend: JWT, идемпотентность, экономика, CRDT, лимиты |
| `specs/01-product-and-ux-spec.md` | Экраны, копирайт, дизайн-система, запрет жаргона |
| `specs/02-mobile-flutter-architecture.md` | Стек, Clean Architecture, Drift, Dio, тестирование |
| `specs/03-offline-sync-and-core-reuse.md` | Офлайн-хранение, outbox, CRDT, границы `lingua_math_core` |
| `specs/04-mobile-implementation-roadmap.md` | Фазовый план реализации |
| `mobile/AGENTS.md` | Жёсткие правила разработки мобильного клиента |

### 1.4. Термины и сокращения

| Термин | Определение |
| :--- | :--- |
| CEFR | Общеевропейская шкала уровней: A1, A2, B1, B2, C1, C2 |
| CAT | Адаптивный тест на определение уровня (15 вопросов) |
| SRS | Система интервального повторения слов |
| FSRS / SM-2 | Алгоритмы SRS; в UI не выводятся |
| CRDT | Бесконфликтная синхронизация офлайн-изменений |
| G-Counter | Растущий счётчик офлайн-дельт XP и кристаллов |
| LWW | Правило «побеждает последнее обновление» для словарных карточек |
| Outbox | Локальная очередь идемпотентных мутаций для повторной отправки |
| UUIDv7 | Версия UUID по RFC 9562; обязательна для `Idempotency-Key` |
| JWT | Токен доступа; access — 900 секунд, refresh — 30 дней |
| ARB | Ресурсный файл Flutter `gen-l10n` для локализации |
| CTA | Основное действие экрана |
| DoD | Definition of Done, критерий завершённости этапа |

---

## 2. Назначение, цели и принципы продукта

### 2.1. Назначение

Мобильное приложение «Языковед» — ежедневный тренажёр английского языка для русскоязычных пользователей. Приложение закрывает полный цикл: регистрация → определение уровня → ежедневный урок из 7 заданий → личный словарь с повторением → ежедневные задания и недельная лига → профиль и история наград.

Клиент работает поверх существующего backend `Lingaback` и не содержит собственной учебной логики, влияющей на баланс, уровень или награды. Все расчёты (Elo, FSRS, сердца, кристаллы, лига) выполняются на сервере; клиент отображает результат и обеспечивает офлайн-сценарии словаря.

### 2.2. Цели

| Цель | Измеримый результат |
| :--- | :--- |
| Ежедневная учебная привычка | Пользователь может пройти урок за 5–10 минут без инструкций |
| Персонализация | Урок и тест подстраиваются под уровень A1–C2 без показа числовых рейтингов |
| Удержание лексики | Словарь с интервальным повторением и понятными статусами запоминания |
| Прозрачная мотивация | XP, кристаллы, серия дней, лига и задания видны в понятных терминах |
| Офлайн-устойчивость | Словарь и повторение работают без сети; изменения не теряются |
| Доверие | Все награды и балансы подтверждаются сервером; нет двойных списаний |

### 2.3. Принципы

1. **Server authority.** XP, кристаллы, сердца, Elo, результаты теста, награды урока и лига — только серверные значения. Клиент не коммитит их как истину.
2. **Офлайн-first для словаря.** Словарь и повторение доступны без сети; изменения синхронизируются через CRDT.
3. **Нулевой алгоритмический жаргон.** В UI нет FSRS, Elo, CRDT, outbox, DAG, leech и числовых порогов.
4. **Одно главное действие на экран.** Основная кнопка одна; вторичные действия — текстовые или компактные.
5. **Functional Flat, light-only.** Тёплые нейтральные поверхности, тонкие границы, без теней, градиентов и тёмной темы.
6. **Ровно 4 вкладки.** Пятая вкладка запрещена.
7. **Локализация готова с первого дня.** Все строки — в ARB, доступ через `context.l10n`.
8. **Контракт первичен.** Любое расхождение с `contracts/*` — блокер, а не повод для локального обхода.

---

## 3. Границы проекта

### 3.1. Входит в объём

- Android-приложение на Flutter (Dart 3.14+, Flutter 3.50+).
- Регистрация, вход, refresh-токены, выход, удаление аккаунта.
- Тест на определение уровня (15 вопросов, A1–C2).
- Главный экран обучения: статус, сердца, серия, кристаллы, темы и грамматика.
- Урок из 7 заданий, все 7 механик, обратная связь, 0 сердец, завершение.
- Словарь: фильтры, добавление слова, карточки повторения, офлайн-режим.
- Ежедневные задания, недельная лига, магазин сердец и заморозки.
- Профиль, история кристаллов, локальная цель XP, интересы.
- Локальная БД Drift, outbox, CRDT-синхронизация, полная очистка данных.
- Локализация ru/en, дизайн-система, тесты и проверки `make verify-*`.

### 3.2. Не входит в объём текущего этапа

| Исключение | Комментарий |
| :--- | :--- |
| iOS-приложение | Следующий этап; архитектура должна допускать добавление |
| Изменения backend и учебного контента | Выполняются отдельной командой; зависимости описаны в §7.10 |
| Покупки и подписки | `subscription_tier` отображается, но платёжного сценария нет |
| Push-уведомления и напоминания | В контракте отсутствуют |
| Аналитика и crash-reporting | Требуют отдельного согласования и SDK |
| Социальные функции, чат, профили друзей | Вне продукта |
| Desktop/web-раннеры | Запрещены |
| Административная панель | Вне продукта |
| Полноценные офлайн-уроки | Урок требует сети; офлайн доступен только словарь |
| Собственный синтез/распознавание речи beyond TTS/STT | Используются ML Kit GenAI и системные fallback |

---

## 4. Пользователи и ключевые сценарии

### 4.1. Роли

| Роль | Описание |
| :--- | :--- |
| Гость | Не авторизован; видит только `/auth` |
| Пользователь | Авторизован; проходит обучение, ведёт словарь, участвует в лиге |
| Возвращающийся пользователь | Открывает приложение после перерыва; серия и сердца восстанавливаются по серверу |

### 4.2. Ключевые пользовательские истории

| ID | История | Результат |
| :--- | :--- | :--- |
| UJ-01 | Как новый пользователь, я регистрируюсь, выбираю интересы и прохожу тест уровня | Попадаю на `/learn` с уровнем A1–C2 |
| UJ-02 | Как пользователь, я открываю приложение и вижу, сколько у меня сердец и когда следующее | Понимаю, можно ли начать урок |
| UJ-03 | Как пользователь, я прохожу урок из 7 заданий и вижу результат | Получаю XP, кристаллы и точность |
| UJ-04 | Как пользователь, я добавляю слово и повторяю его в удобное время | Слово закрепляется, статус меняется |
| UJ-05 | Как пользователь, я выполняю ежедневные задания и слежу за лигой | Вижу прогресс и зону лиги |
| UJ-06 | Как пользователь, я занимаюсь в метро без сети | Повторяю слова; при появлении сети прогресс отправляется |
| UJ-07 | Как пользователь, я выхожу из аккаунта или удаляю его | Локальные данные полностью очищаются |

---

## 5. Функциональные требования

### 5.1. Авторизация и аккаунт (`/auth`)

**FR-AUTH-01. Холодный старт.**
- Если `access_token` и `refresh_token` отсутствуют — показать `/auth`.
- Если токены есть — выполнить `GET /api/v1/auth/me`; при успехе открыть `/learn`, при `force_logout` — очистить данные и открыть `/auth`.
- Во время проверки показывать нейтральный splash без формы входа.
- Критерий: повторный запуск с валидной сессией не показывает `/auth`.

**FR-AUTH-02. Вход.**
- Поля: «Электронная почта», «Пароль» с кнопкой показа/скрытия.
- Кнопка «Войти» активна только при непустых полях.
- Запрос: `POST /api/v1/auth/login` с `email`, `password`, `device_fingerprint`.
- Ошибки `AUTH_INVALID_CREDENTIALS` и `VALIDATION_ERROR` — inline под формой или полем.
- После успеха сохранить токены в `FlutterSecureStorage` и открыть `/learn`.

**FR-AUTH-03. Регистрация.**
- Поля: «Имя» (`display_name`), «Электронная почта», «Пароль» (8–128 символов).
- Блок «Интересные темы»: чипы `daily`, `travel`, `business`, `culture`, `science` с русскими подписями; множественный выбор без галочек.
- Запрос: `POST /api/v1/auth/register` с `Idempotency-Key` (UUIDv7), `device_fingerprint` (4–128 символов), `native_language="ru"`, `target_language="en"`, `interests`.
- Ошибка `AUTH_EMAIL_ALREADY_EXISTS` — inline под полем почты; `VALIDATION_ERROR` — по `details[].field`.
- После успеха предложить `/placement` с возможностью пропустить и перейти на `/learn` (уровень A1).

**FR-AUTH-04. Жизненный цикл токенов.**
- Access JWT живёт 900 секунд, refresh — 30 дней.
- `AuthRefreshInterceptor` выполняет ровно один refresh при конкурентных `401 AUTH_TOKEN_EXPIRED`, сохраняет ротированные токены и повторяет исходные запросы.
- При `AUTH_REFRESH_INVALID`, `AUTH_REFRESH_REUSE_DETECTED` или любом `force_logout` — немедленная очистка и переход на `/auth`.
- `device_fingerprint` генерируется один раз (UUIDv7), хранится в secure storage и отправляется при регистрации, входе, refresh и CRDT-синхронизации.

**FR-AUTH-05. Выход.**
- Диалог подтверждения → `POST /api/v1/auth/logout` с `refresh_token` → `LocalWipeService.wipeAll()` → `/auth`.
- Если серверный logout недоступен, после подтверждения всё равно выполнить локальную очистку и показать баннер: сессия завершена на устройстве, серверная истечёт по TTL.

**FR-AUTH-06. Удаление аккаунта.**
- Пункт «Удалить аккаунт» красным текстом; диалог с предупреждением о безвозвратном удалении.
- Запрос: `DELETE /api/v1/auth/me` с UUIDv7 `Idempotency-Key`.
- После `204` — полная очистка локальной БД и secure storage, переход на `/auth`.
- Критерий: после удаления в локальной БД не остаётся ни одной строки пользователя.

### 5.2. Тест на определение уровня (`/placement`)

**FR-PLACE-01. Запуск.**
- `POST /api/v1/placement/start` с `total_questions = 15`.
- Сохранить `session_id` локально для восстановления (см. §7.10, G7).
- Показывать прогресс «Вопрос N из 15» и кнопку закрытия с подтверждением выхода.

**FR-PLACE-02. Прохождение.**
- Рендерить `next_exercise` по типу задания (те же 7 механик, что в уроке).
- Ответ: `POST /api/v1/placement/{session_id}/answer` с `exercise_id`, `user_answer`, `response_time_seconds`.
- `response_time_seconds` измеряется от показа задания до нажатия «Ответить», ограничен 0–600.
- Кнопка «Ответить» неактивна, пока ответ не выбран или не введён.
- При `is_finished=false` показывать следующий вопрос; при `true` — экран результата.

**FR-PLACE-03. Результат.**
- Крупный бейдж `estimated_cefr_level` A1–C2.
- Русское пояснение уровня (рекомендуемая формулировка — в таблице ниже).
- Числовые `current_estimated_elo` и `current_target_difficulty` не показывать.
- Кнопка «Перейти к обучению» → `/learn`.

| Уровень | Рекомендуемое пояснение |
| :--- | :--- |
| A1 | «Начальный: понимаете знакомые слова и простые фразы, можете представиться и ответить на простые вопросы.» |
| A2 | «Базовый: справляетесь с повседневными ситуациями, короткими сообщениями и простыми объявлениями.» |
| B1 | «Уверенный базовый: понимаете главные мысли в повседневных темах и можете поддержать разговор.» |
| B2 | «Выше среднего: понимаете сложные тексты и свободно обсуждаете большинство тем.» |
| C1 | «Продвинутый: гибко используете язык в работе, учёбе и общении, понимаете сложные тексты.» |
| C2 | «Свободный: понимаете практически всё и точно выражаете мысли в любой ситуации.» |

**FR-PLACE-04. Восстановление и повтор.**
- После закрытия G7 (§7.10): при наличии сохранённого `session_id` и незавершённой сессии — `GET /api/v1/placement/{session_id}` и продолжить с текущего вопроса.
- Ошибки `PLACEMENT_NOT_FOUND` и `PLACEMENT_ALREADY_FINISHED` — баннер; предложить начать заново.
- Из `/profile` доступна кнопка «Пройти тест уровня заново».

### 5.3. Главный экран обучения (`/learn`, вкладка 0)

**FR-LEARN-01. Верхняя полоса статуса.**
- Четыре индикатора: уровень CEFR, серия дней (`current_streak`), сердца `0..5`, кристаллы (`gems`).
- Числа — с `FontFeature.tabularFigures()`.
- Если сердец меньше 5 — показывать обратный отсчёт «+1 через ЧЧ:ММ»; данные из `last_heart_regen_at` и `next_heart_in_seconds`.
- Нажатие на кристаллы ведёт на `/profile/ledger`.
- Данные обновлять при открытии экрана и возврате из урока: `GET /api/v1/auth/me` + `GET /api/v1/economy/balance`.

**FR-LEARN-02. Восстановление сердец.**
- При открытии `/learn` вызывать `POST /api/v1/economy/hearts/regen` без `client_timestamp` (серверное время), чтобы не зависеть от часов устройства.
- Обновлять сердца и `next_heart_in_seconds` из ответа.
- Таймер обратного отсчёта — display-only; не разблокирует урок локально.

**FR-LEARN-03. Карточка урока.**
- Заголовок «Ежедневный урок», подпись «7 заданий по вашему уровню».
- Кнопка «Начать урок» вызывает `POST /api/v1/lessons/generate` и открывает `/lesson/{lessonId}`.
- При `hearts == 0` кнопка заменяется блоком «Сердца закончились — следующее восстановится через ММ:СС» и кнопкой «Восстановить за 100 кристаллов» (`POST /api/v1/economy/shop/hearts`).
- Ошибки `LESSON_HEARTS_EXHAUSTED`, `LESSON_INSUFFICIENT_EXERCISES`, `INSUFFICIENT_GEMS` — верхний баннер `ErrorBannerPresenter`.

**FR-LEARN-04. Темы и грамматика.**
- `GET /api/v1/lessons/grammar`; список 10 тем в единой белой карточке с разделителями.
- В строке: название темы, бейдж уровня, процент освоения (`mastery * 100`, округление), тонкая полоса прогресса 4 dp.
- Если `weak_prerequisite_codes` не пуст — одна строка «Сначала лучше освежить: <Название темы>» цветом `#B45309`; подставлять `title` первой слабой темы, без кодов и порогов.
- Кэшировать темы и связи в `cached_knowledge_nodes` / `cached_knowledge_prerequisites` / `local_knowledge_mastery`.

**FR-LEARN-05. Состояния.**
- Загрузка: скелетон/индикатор без подстановки фиктивных данных.
- Ошибка сети: баннер, кэшированные данные остаются доступны.
- Пустое состояние тем: спокойный текст «Темы появятся после первого урока» (ARB-ключ).

### 5.4. Урок (`/lesson/:lessonId`)

**FR-LESSON-01. Загрузка и восстановление.**
- `GET /api/v1/lessons/{lessonId}`; сохранять сессию и 7 слотов в `local_lesson_sessions` / `local_lesson_session_items`.
- При повторном открытии активной сессии восстанавливать `current_index`, hearts, combo, state.
- При state `feedback_good` / `feedback_bad` после process death показывать нейтральную панель «Ответ принят» с кнопкой «Дальше» (детали предыдущего ответа не восстанавливаются, если не закэшированы).
- Верхняя панель: `X` с подтверждением «Выйти из урока?», прогресс `current_index + 1` из 7, сердца `remaining_hearts`, combo при `combo_streak >= 2`.

**FR-LESSON-02. Механики заданий.**
- Поддержать все 7 значений `exercise_type`; заголовки и взаимодействие — в таблице.

| `exercise_type` | Заголовок | Взаимодействие |
| :--- | :--- | :--- |
| `matching_pairs` | «Сопоставьте пары» | Две колонки плиток; выбор пары; совпавшая пара фиксируется и подсвечивается `#158068` |
| `multiple_choice` | «Выберите верный ответ» | Вертикальный список вариантов, минимум 48 dp; выбранный вариант явно выделен |
| `word_order` | «Соберите фразу» | Банк слов-чипов внизу, строка сборки сверху; добавление и снятие по нажатию |
| `fill_blank` | «Заполните пропуск» | Фраза с пропуском + текстовое поле (или выбор из предложенных слов, если контракт отдаёт варианты) |
| `listening` | «Послушайте и ответьте» | Кнопка воспроизведения (обычная/замедленная), поле ответа; текст для TTS — из контракта (см. §7.10, G3) |
| `translation` | «Переведите фразу» | Исходная фраза + однострочное/многострочное поле ввода |
| `speaking` | «Произнесите вслух» | Кнопка записи «Нажмите и произнесите», индикатор громкости, отправка в `/pronunciation` |

**FR-LESSON-03. Отправка ответа.**
- `POST /api/v1/lessons/{lessonId}/answer` с `user_answer` (до 500 символов) и `response_time_seconds` (0–600).
- Генерировать UUIDv7 `Idempotency-Key` на каждую логическую попытку; повтор при сетевой ошибке — с тем же ключом.
- До ответа сервер не должен раскрывать правильный ответ; клиент не вычисляет правильность как истину.
- Урок требует сети. При сетевой ошибке показать «Нет сети» и дать повторить; в outbox не сохранять, так как операция не входит в разрешённые типы §8.5.

**FR-LESSON-04. Обратная связь.**
- **Верно** (`is_correct=true`, `is_typo_accepted=false`): зелёная полоса `#158068` на `#ECFDF5`, «Верно», `+N XP`, кнопка «Дальше».
- **Опечатка** (`is_correct=true`, `is_typo_accepted=true`): спокойная подсказка «Почти точно — небольшая опечатка, ответ засчитан» и правильное написание; кнопка «Дальше».
- **Ошибка** (`is_correct=false`): красная полоса `#B91C1C` на `#FEF2F2`, показ правильного ответа, обновление сердец из `session.remaining_hearts`, кнопка «Дальше».
- **Тишина/шум на `speaking`**: если `state == "in_progress"` и `has_used_silence_forgiveness == true` без списания сердца — «Не удалось расслышать — попробуйте произнести ещё раз» и кнопка повторной записи.
- Кнопка «Дальше» вызывает `POST /api/v1/lessons/{lessonId}/next`.

**FR-LESSON-05. Голосовые задания.**
- `SpeechSynthesizer`: ML Kit GenAI TTS через `MethodChannel`; fallback `flutter_tts`.
- `SpeechRecognizer`: ML Kit GenAI Speech Recognition; fallback `speech_to_text`.
- Локальная оценка произношения: `DamerauLevenshteinMatcher` из `lingua_math_core`; отправить `accuracy_score` 0–100, `mispronounced_phonemes`, `is_silent_or_noise` в `/pronunciation`.
- В debug-сборке предусмотреть триггер «тишина» для эмулятора без микрофона.
- Критерий: первая тишина не списывает сердце; повторная запись доступна.

**FR-LESSON-06. 0 сердец (`game_over`).**
- Экран «Сердца закончились»; пояснение «Вы можете восстановить полный запас сердец за кристаллы и продолжить с этого же задания или вернуться позже».
- Кнопка «Восстановить 5 сердец за 100 кристаллов» → `POST /api/v1/lessons/{lessonId}/refill`.
- При `INSUFFICIENT_GEMS` — баннер и кнопка «Вернуться на главную».
- Критерий: после refill урок продолжается с того же задания, сердца = 5.

**FR-LESSON-07. Завершение (`completed`).**
- Заголовок «Урок завершён».
- Три метрики: «Заработано XP» (`xp_earned`), «Награда» (`+25` кристаллов), «Точность» (`accuracy_ratio * 100`).
- Кнопка «Продолжить» → `/learn`; обновить профиль, квесты и лигу.
- Критерий: награда и XP совпадают с серверным ответом; повторный вызов completion не создаёт дубль.

**FR-LESSON-08. Выход.**
- `X` → диалог «Выйти из урока?»; при подтверждении — `/learn`; сессия сохраняется на сервере и может быть продолжена.
- Критерий: выход не списывает сердца и не завершает урок.

### 5.5. Словарь (`/vocab`, вкладка 1)

**FR-VOCAB-01. Список.**
- `GET /api/v1/vocab?limit=50&offset=...`; пагинация при прокрутке.
- Фильтры: «К повторению» (`due_only=true`), «Все», «Сложные» (`is_leech=true`; при необходимости локальный фильтр по кэшу).
- Строка: слово, перевод, статус и человекочитаемая дата следующего повторения.
- Статусы: «Новое» (`repetition == 0 && !is_leech`), «Повторяется», «Закреплено» (`interval_days >= 14 && !is_leech`), «Сложное» (`is_leech`).
- Даты: «Сегодня», «Завтра», «Через 4 дня», «18 окт»; сырой ISO не показывать.
- Если есть слова к повторению — карточка «Повторить сейчас (N слов)» → `/vocab/review`.

**FR-VOCAB-02. Добавление слова.**
- Кнопка `+` 48×48 dp → модальный лист «Добавить слово».
- Поля «Слово на английском» (1–120), «Перевод» (1–200); кнопка «Сохранить» → `POST /api/v1/vocab` с UUIDv7.
- `VOCAB_ALREADY_EXISTS` — inline под полем слова; `VALIDATION_ERROR` — по полям.
- После успеха добавить слово в локальный кэш и обновить список.

**FR-VOCAB-03. Повторение.**
- Экран `/vocab/review`: прогресс «3 из 12», карточка слова, кнопка «Показать перевод».
- После раскрытия — 4 кнопки: «Не помню» (1), «Трудно» (2), «Хорошо» (3), «Легко» (4).
- Онлайн: `POST /api/v1/vocab/{id}/review` с `rating`, `algorithm="fsrs6"`; обновить карточку из ответа.
- Офлайн: локальный расчёт через `Sm2FsrsHybridEngine`, обновление `local_vocab_items` с `sync_status='pending'`, накопление дельт в `local_crdt_counters`; серверная синхронизация — `POST /api/v1/sync/crdt`.
- После последнего слова — «Повторение завершено» с количеством слов и кнопкой «Вернуться в словарь».

**FR-VOCAB-04. Пустые состояния.**
- Нет слов: «Пока нет слов. Добавьте первое слово, чтобы начать повторять.» + кнопка добавления.
- Нет слов к повторению: «На сегодня всё повторено» + переход ко всем словам.
- Ошибка сети: баннер, кэш остаётся доступным.

### 5.6. Лига, задания и магазин (`/league`, вкладка 2)

**FR-LEAGUE-01. Ежедневные задания.**
- `GET /api/v1/economy/quests`; 3 карточки в белом блоке.
- Человекочитаемые названия с ICU-плюрализацией: «Заработать {target} XP», «Пройти {target} урока», «Дать {target} точных ответов», «Выполнить {target} устных заданий».
- Прогресс `current_amount / target_amount`, справа награда `+N` или «Выполнено».
- `reward_claimed` не показывать как отдельное действие, пока не появится контракт на получение награды (см. §7.10, G5).

**FR-LEAGUE-02. Недельная лига.**
- `GET /api/v1/economy/league`; русское название tier, обратный отсчёт до `cycle_ends_at` («До конца недели: 3 д 14 ч»).
- Таблица до 30 участников: место, имя, `weekly_xp` с `tabularFigures`.
- Строка текущего пользователя — фон `#EFECE5`, жирный шрифт.
- Зоны брать из `zone` сервера: 1–7 «Зона повышения» (`#158068`), 8–25 «Сохранение лиги» (`#5E5C56`), 26–30 «Зона понижения» (`#B91C1C`).
- Названия лиг: bronze — «Бронзовая», silver — «Серебряная», gold — «Золотая», sapphire — «Сапфировая», ruby — «Рубиновая», emerald — «Изумрудная», amethyst — «Аметистовая», pearl — «Жемчужная», obsidian — «Обсидиановая», diamond — «Алмазная».

**FR-LEAGUE-03. Магазин.**
- «Восстановить 5 сердец» — 100 кристаллов, `POST /api/v1/economy/shop/hearts`; при `hearts == 5` кнопка неактивна, подпись «Запас полон».
- «Заморозка ударного режима» — 200 кристаллов, `POST /api/v1/economy/shop/streak-freeze`; при `streak_freezes == 2` кнопка неактивна, подпись «Максимум 2».
- Ошибки `INSUFFICIENT_GEMS`, `HEARTS_ALREADY_FULL`, `STREAK_FREEZE_LIMIT_REACHED` — баннер; баланс обновлять из ответа.
- Покупки в офлайне не инициировать; кнопки показывают «Нет сети» (см. §8.6).

### 5.7. Профиль и история кристаллов (`/profile`, вкладка 3, `/profile/ledger`)

**FR-PROFILE-01. Индикатор сети.**
- Показывать **только** при отсутствии сети или активной отправке: «Нет сети · прогресс сохраняется на устройстве» / «Отправляем сохранённый прогресс…».
- В обычном онлайн-режиме блок полностью скрыт.

**FR-PROFILE-02. Карточка профиля.**
- Аватар-инициалы на `#EFECE5`, имя, почта, направление «Русский → Английский».

**FR-PROFILE-03. Уровень и серия.**
- Текущий CEFR и полоса прогресса к следующему уровню по границам `CefrLevel` из `lingua_math_core`; числовой Elo не показывать.
- Кнопка «Пройти тест уровня заново» → `/placement`.
- Серия: текущая, лучшая, доступные заморозки `X из 2`.

**FR-PROFILE-04. Кристаллы и настройки.**
- «История кристаллов» с текущим балансом → `/profile/ledger`.
- «Дневная цель XP»: 30, 50 или 100; хранится локально в `local_user_profile.daily_goal_xp`; отображать прогресс `daily_xp_earned / goal`. Серверный `daily_goal_xp` показывать как значение по умолчанию, пока пользователь не выбрал своё.
- «Темы интересов»: просмотр выбранных интересов русскими чипами; редактирование в MVP недоступно (нет endpoint).

**FR-PROFILE-05. Аккаунт.**
- «Выйти из аккаунта» и «Удалить аккаунт» — по FR-AUTH-05/06.
- После выхода/удаления — полная очистка БД и secure storage.

**FR-PROFILE-06. История кристаллов.**
- `GET /api/v1/economy/ledger?limit=50&offset=...`; постраничная загрузка.
- Подписи операций: `lesson_reward` — «Награда за урок», `quest_reward` — «Награда за ежедневное задание», `shop_heart_refill` — «Восстановление сердец», `shop_streak_freeze` — «Заморозка ударного режима», `streak_freeze_consumed` — «Сработала заморозка серии», `crdt_offline_sync` — «Синхронизация офлайн-прогресса», `admin_adjustment` — «Корректировка баланса».
- Сумма `+25` зелёным или `-100` красным в `tabularFigures`; дата «Сегодня, 14:20», «Вчера, 19:05», «12 ноя».

### 5.8. Офлайн-режим и синхронизация (`features/sync`)

**FR-SYNC-01. Определение сети.**
- Поддерживать `connectivity_plus` или эквивалент, разрешённый архитектурой; состояние сети — единый источник для индикатора и диспетчера.
- Не показывать индикатор, если нет фактической отправки и сеть доступна.

**FR-SYNC-02. Локальный кэш.**
- Все чтения сначала отдают кэш из Drift, затем обновляются с сервера.
- Серверные ответы записываются в соответствующие таблицы в одной транзакции.

**FR-SYNC-03. Outbox.**
- Очередь `offline_mutation_outbox` строго FIFO по `outbox_id`; голова очереди блокирует следующие строки.
- Сохранять `idempotency_key` и канонический `payload_json`; при повторе использовать тот же ключ.
- Backoff: `base = min(2^retry_count, 300)` секунд, `delay = random() * base`; сохранять `next_retry_at_ms` и `retry_count`.
- 5 состояний диспетчера: `idle`, `draining`, `backing_off`, `auth_paused`, `offline_paused`.
- При `force_logout` — остановить диспетчер, выполнить wipe, перейти на `/auth`.

**FR-SYNC-04. Обработка ответов.**
- `2xx` — удалить строку, применить ответ к кэшу, перейти к следующей.
- `409 IDEMPOTENCY_IN_FLIGHT`, `503 DATABASE_UNAVAILABLE`, таймаут — оставить `pending`, backoff.
- `429`, `500` — оставить `pending`, backoff, баннер (retryable).
- `401 AUTH_TOKEN_EXPIRED` — `auth_paused`, дождаться refresh, повторить голову.
- `409 IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`, `400 INVALID_IDEMPOTENCY_KEY`, `422 VALIDATION_ERROR` — `failed_permanent`, залогировать `trace_id`, разблокировать очередь.
- `409 INSUFFICIENT_GEMS` для покупки — `failed_permanent`, баннер, обновить баланс.

**FR-SYNC-05. CRDT.**
- `POST /api/v1/sync/crdt` с `device_id`, `xp_g_counter`, `gems_g_counter`, `vocab_updates`.
- G-Counter — только неотрицательные дельты; `hearts` никогда не синхронизировать.
- `vocab_updates` — LWW по `last_reviewed_at` / `updated_at`; `is_leech = local || remote`; `lapse_count = max`.
- После `200` — обновить профиль из `balance`, обнулить только отправленные дельты, снять dirty-флаги в одной транзакции.
- При `409 CRDT_SYNC_CONFLICT` — перезагрузить `GET /economy/balance` и `GET /vocab`, очистить некорректные дельты, показать баннер.

**FR-SYNC-06. Триггеры синхронизации.**
- Появление сети, возврат приложения из фона, успешный refresh, ручное обновление экрана.
- Не запускать тяжёлую синхронизацию при каждом переходе между вкладками; debounce не менее 1 секунды.

**FR-SYNC-07. Полная очистка.**
- `LocalWipeService.wipeAll()`: остановить воркеры → удалить токены → `DELETE FROM` 12 таблиц в дочернем порядке → `PRAGMA wal_checkpoint(TRUNCATE)` → `VACUUM` → сбросить состояние Cubit/BLoC → `/auth`.
- Порядок таблиц: `local_lesson_session_items`, `local_lesson_sessions`, `cached_exercises`, `cached_knowledge_prerequisites`, `local_knowledge_mastery`, `cached_knowledge_nodes`, `local_vocab_items`, `cached_quests`, `cached_league_snapshot`, `local_crdt_counters`, `offline_mutation_outbox`, `local_user_profile`.

### 5.9. Сквозные требования

**FR-X-01. Идемпотентность.**
- UUIDv7 на все 16 мутаций, требующих `Idempotency-Key` (список — §7.3).
- Один и тот же ключ при повторах; новый ключ — только для новой логической попытки.
- Двойной тап по кнопке не создаёт дубль награды или списания.

**FR-X-02. Ошибки.**
- Любая ошибка API или локального слоя → `AppFailure` по `contracts/error_catalog.json` → `ErrorBannerPresenter` по `client_action`.
- `ScaffoldMessenger.showSnackBar` с произвольным текстом запрещён.

**FR-X-03. Навигация.**
- 4 вкладки через `StatefulShellRoute.indexedStack`; состояние вкладок сохраняется.
- 5 полноэкранных маршрутов вне панели: `/auth`, `/placement`, `/lesson/:lessonId`, `/vocab/review`, `/profile/ledger`.
- При `force_logout` — сброс стека на `/auth`.

**FR-X-04. Локализация.**
- Все видимые строки — в `mobile/lib/l10n/app_ru.arb` и `app_en.arb`; в коде — `context.l10n.<key>`.
- ICU plural для «1 день / 2 дня / 5 дней», «1 кристалл / 2 кристалла / 5 кристаллов».
- Форматирование чисел: неразрывный пробел, запятая для дробей, русские даты.

**FR-X-05. Запрет жаргона.**
- В UI и ARB запрещены: FSRS, SM-2, stability, difficulty_fsrs, Elo, эло, CAT-тест, IRT, DAG, граф знаний, пререквизиты, leech, пиявка, Каскад 1, Дамерау–Левенштейн, FSM, CRDT, G-Counter, LWW, outbox, economy_ledger, idempotency_key.
- Проверка — автоматическая в `scripts/verify_mobile_gates.py` и widget-тестах.

---

## 6. Учебный каталог (текущее наполнение)

### 6.1. Грамматические темы (10 узлов, 14 связей)

| Код | Название | CEFR | Пререквизиты |
| :--- | :--- | :--- | :--- |
| `present_simple` | Present Simple | A1 | — |
| `adverbs_of_frequency` | Adverbs of Frequency | A1 | `present_simple` |
| `present_continuous` | Present Continuous | A1 | `present_simple` |
| `past_simple` | Past Simple | A2 | `present_simple` |
| `past_continuous` | Past Continuous | A2 | `past_simple`, `present_continuous` |
| `present_perfect` | Present Perfect | B1 | `past_simple`, `present_simple` |
| `past_perfect` | Past Perfect | B2 | `past_simple`, `present_perfect` |
| `conditionals_first` | First Conditional | B1 | `present_simple` |
| `conditionals_second` | Second Conditional | B2 | `past_simple`, `conditionals_first` |
| `passive_voice` | Passive Voice | B2 | `past_simple`, `present_perfect` |

Порог слабого пререквизита — `mastery < 0.75`; в UI выводится только человекочитаемая рекомендация.

### 6.2. Упражнения (21 позиция, по 3 на каждую механику)

| ID | Тип | Тема | CEFR | Elo | Формулировка |
| :--- | :--- | :--- | :--- | ---: | :--- |
| E01 | `matching_pairs` | daily | A1 | 700 | Match the everyday morning actions with their Russian translations. |
| E02 | `multiple_choice` | daily | A1 | 780 | She ___ coffee every morning before work. |
| E03 | `word_order` | travel | A1 | 850 | Arrange the words: always / tickets / online / We / buy |
| E04 | `fill_blank` | travel | A1 | 920 | The train is ___ at platform four right now. |
| E05 | `listening` | daily | A1 | 960 | Type the phrase you hear at the bakery counter. |
| E06 | `translation` | travel | A1 | 1000 | Translate into English: Где находится ближайшая станция метро? |
| E07 | `speaking` | daily | A1 | 1040 | Read aloud: I usually walk to the library after lunch. |
| E08 | `matching_pairs` | travel | A1 | 1090 | Match the airport terms with their meanings. |
| E09 | `multiple_choice` | culture | A2 | 1140 | Yesterday we ___ the historic gallery in the old town. |
| E10 | `word_order` | business | A2 | 1200 | Arrange the words: were / the / reviewing / quarter / They / report |
| E11 | `fill_blank` | business | A2 | 1260 | Our team has already ___ the updated contract to the client. |
| E12 | `listening` | travel | B1 | 1320 | Type the announcement you hear regarding the flight gate. |
| E13 | `translation` | business | B1 | 1380 | Translate into English: Если погода улучшится, мы проведём встречу в парке. |
| E14 | `speaking` | culture | B1 | 1440 | Read aloud: The exhibition has attracted thousands of visitors since May. |
| E15 | `matching_pairs` | science | B2 | 1520 | Match the scientific concepts with their Russian equivalents. |
| E16 | `multiple_choice` | science | B2 | 1600 | Before the observatory opened, researchers had already ___ the orbital drift. |
| E17 | `word_order` | business | B2 | 1680 | Arrange the words: would / had / We / expand / capital / more / if / we |
| E18 | `fill_blank` | science | C1 | 1780 | The manuscript was carefully ___ by three independent reviewers. |
| E19 | `listening` | culture | C1 | 1880 | Type the curator commentary about the restored fresco. |
| E20 | `translation` | science | C2 | 2000 | Translate into English: Эксперимент был бы воспроизведён, если бы исходные параметры сохранились. |
| E21 | `speaking` | culture | C2 | 2100 | Read aloud: Subtle shifts in intonation can completely invert pragmatic intent. |

Полные данные (правильные ответы, допустимые варианты, дистракторы, суффиксы) — в `contracts/schema_yazykoved.sql`. Клиент не хардкодит упражнения; каталог приходит с сервера и кэшируется.

### 6.3. Распределение каталога

| Признак | Значения |
| :--- | :--- |
| Механики | По 3 упражнения на каждую из 7 механик |
| Уровни | A1 — 8, A2 — 3, B1 — 3, B2 — 3, C1 — 2, C2 — 2 |
| Темы | daily — 4, travel — 5, business — 4, culture — 4, science — 4 |
| Elo | 700–2100; в UI не показывается |
| Интересы | `daily`, `travel`, `business`, `culture`, `science` |

### 6.4. Игровые константы и экономика

| Параметр | Значение |
| :--- | :--- |
| Сердца | 0–5; восстановление 1 сердца раз в 4 часа |
| Восстановление сердец в магазине | 100 кристаллов, до 5 |
| Заморозка серии | 200 кристаллов, максимум 2 |
| Награда за урок | +25 кристаллов + XP за ответы; +25 XP бонус, если `correct_count > 0` |
| Ежедневные задания по умолчанию | `earn_xp` 50 → 25 кристаллов; `complete_lessons` 2 → 30; `perfect_answers` 5 → 20 |
| Лига по умолчанию | bronze, promotion 500 XP, relegation 100 XP, цикл 7 дней |
| Участники лиги | до 30; зоны 1–7 / 8–25 / 26–30 |
| Длина урока | 7 заданий; не менее 3 типов; не более 2 одинаковых типов подряд |
| Placement | 15 вопросов, A1–C2 |
| Дневная цель XP | 30 / 50 / 100 (локальная настройка) |

### 6.5. Политика работы с контентом

- Источник контента — backend; клиент не содержит текстов упражнений, ответов и дистракторов.
- Названия грамматических тем приходят как `title` (английский учебный термин) и выводятся как есть; инструкции задания локализуются в ARB.
- При расширении каталога новые упражнения и темы должны появляться без обновления приложения.
- Если для текущего уровня и коридора сложности недостаточно упражнений, сервер возвращает `LESSON_INSUFFICIENT_EXERCISES`; клиент показывает понятный баннер и предлагает повторить позже.

---

## 7. API и интеграция

### 7.1. Окружение

| Параметр | Значение |
| :--- | :--- |
| Базовый URL | `String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000')` |
| Эмулятор Android | `http://10.0.2.2:8000` |
| Физическое устройство | `adb reverse tcp:8000 tcp:8000` или LAN IP |
| Release | Только HTTPS; cleartext запрещён |
| Debug | `android:usesCleartextTraffic="true"` только в debug-манифесте |
| Формат | JSON, UTF-8, ISO-8601 UTC |
| Заголовки | `Authorization: Bearer <jwt>`, `Idempotency-Key`, `X-Request-Id` |

### 7.2. Аутентификация

- Регистрация: `POST /api/v1/auth/register`; тело `{ email, password, display_name, device_fingerprint, native_language, target_language, interests }`; `201 AuthSessionResponse`.
- Вход: `POST /api/v1/auth/login`; тело `{ email, password, device_fingerprint }`; `200 AuthSessionResponse`.
- Refresh: `POST /api/v1/auth/refresh`; тело `{ refresh_token, device_fingerprint }`; single-use rotation.
- Выход: `POST /api/v1/auth/logout`; тело `{ refresh_token }`; `204`.
- Профиль: `GET /api/v1/auth/me`; `200 UserProfileResponse`.
- Удаление: `DELETE /api/v1/auth/me`; `204`; каскадное удаление.
- Access JWT: 900 секунд; refresh: 30 дней; повторное использование refresh отзывает всю family.

### 7.3. Идемпотентность

UUIDv7 обязателен для 16 операций:

1. `POST /api/v1/auth/register`
2. `DELETE /api/v1/auth/me`
3. `POST /api/v1/vocab`
4. `POST /api/v1/vocab/{vocab_id}/review`
5. `POST /api/v1/placement/start`
6. `POST /api/v1/placement/{session_id}/answer`
7. `PUT /api/v1/lessons/grammar/{topic_code}`
8. `POST /api/v1/lessons/generate`
9. `POST /api/v1/lessons/{lesson_id}/answer`
10. `POST /api/v1/lessons/{lesson_id}/pronunciation`
11. `POST /api/v1/lessons/{lesson_id}/next`
12. `POST /api/v1/lessons/{lesson_id}/refill`
13. `POST /api/v1/economy/hearts/regen`
14. `POST /api/v1/economy/shop/hearts`
15. `POST /api/v1/economy/shop/streak-freeze`
16. `POST /api/v1/sync/crdt`

Без `Idempotency-Key`: `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`.

Правила:
- Same key + same payload → replay без побочных эффектов.
- Same key + different payload → `409 IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`.
- Concurrent duplicate → `409 IDEMPOTENCY_IN_FLIGHT` (retryable).
- UUIDv4 и не-UUID → `400 INVALID_IDEMPOTENCY_KEY`.

### 7.4. Полный перечень операций (30)

| Метод | Путь | Назначение | Idem |
| :--- | :--- | :--- | :---: |
| GET | `/healthz` | Проверка живости; клиентом не используется | — |
| GET | `/readyz` | Проверка БД; клиентом не используется | — |
| POST | `/api/v1/auth/register` | Регистрация | Y |
| POST | `/api/v1/auth/login` | Вход | — |
| POST | `/api/v1/auth/refresh` | Ротация токенов | — |
| POST | `/api/v1/auth/logout` | Выход | — |
| GET | `/api/v1/auth/me` | Профиль | — |
| DELETE | `/api/v1/auth/me` | Удаление аккаунта | Y |
| GET | `/api/v1/vocab` | Список слов | — |
| POST | `/api/v1/vocab` | Добавить слово | Y |
| POST | `/api/v1/vocab/{vocab_id}/review` | Оценка повторения | Y |
| POST | `/api/v1/placement/start` | Начать тест уровня | Y |
| GET | `/api/v1/placement/{session_id}` | Состояние теста | — |
| POST | `/api/v1/placement/{session_id}/answer` | Ответ теста | Y |
| GET | `/api/v1/lessons/grammar` | Темы и грамматика | — |
| PUT | `/api/v1/lessons/grammar/{topic_code}` | Обновить освоение темы | Y |
| POST | `/api/v1/lessons/generate` | Сгенерировать урок | Y |
| GET | `/api/v1/lessons/{lesson_id}` | Получить урок | — |
| POST | `/api/v1/lessons/{lesson_id}/answer` | Ответ урока | Y |
| POST | `/api/v1/lessons/{lesson_id}/pronunciation` | Оценка произношения | Y |
| POST | `/api/v1/lessons/{lesson_id}/next` | Следующее задание | Y |
| POST | `/api/v1/lessons/{lesson_id}/refill` | Восстановить сердца в уроке | Y |
| GET | `/api/v1/economy/balance` | Баланс | — |
| GET | `/api/v1/economy/ledger` | История кристаллов | — |
| POST | `/api/v1/economy/hearts/regen` | Регенерация сердец | Y |
| POST | `/api/v1/economy/shop/hearts` | Купить сердца | Y |
| POST | `/api/v1/economy/shop/streak-freeze` | Купить заморозку | Y |
| GET | `/api/v1/economy/quests` | Ежедневные задания | — |
| GET | `/api/v1/economy/league` | Недельная лига | — |
| POST | `/api/v1/sync/crdt` | Офлайн-синхронизация | Y |

### 7.5. Ошибки и `client_action`

Формат ошибки: `{ error_code, message, details: [{ field, issue }], trace_id, timestamp }`; `X-Request-Id` совпадает с `trace_id`.

| `client_action` | Поведение UI | Коды |
| :--- | :--- | :--- |
| `none` | Тихое логирование с `trace_id`; для `IDEMPOTENCY_KEY_PAYLOAD_MISMATCH` строка outbox → `failed_permanent` | `ROUTE_NOT_FOUND`, `METHOD_NOT_ALLOWED`, `INVALID_IDEMPOTENCY_KEY`, `IDEMPOTENCY_KEY_PAYLOAD_MISMATCH` |
| `refresh_token` | Один прозрачный refresh и повтор запроса; баннер только при неудаче | `AUTH_TOKEN_EXPIRED` |
| `force_logout` | Очистка secure storage и всех 12 таблиц, переход на `/auth`, баннер | `AUTH_TOKEN_MISSING`, `AUTH_TOKEN_INVALID`, `AUTH_REFRESH_INVALID`, `AUTH_REFRESH_REUSE_DETECTED`, `USER_NOT_FOUND` |
| `show_inline` | Сообщение под полем, 13 sp `#B91C1C`, иконка предупреждения | `VALIDATION_ERROR`, `AUTH_EMAIL_ALREADY_EXISTS`, `AUTH_INVALID_CREDENTIALS`, `VOCAB_ALREADY_EXISTS` |
| `show_banner` | Единый верхний баннер 4000 мс с закрытием 48×48 dp | `INTERNAL_SERVER_ERROR`, `RATE_LIMIT_EXCEEDED`, `CLOCK_TAMPERING_DETECTED`, `VOCAB_NOT_FOUND`, `PLACEMENT_NOT_FOUND`, `PLACEMENT_ALREADY_FINISHED`, `GRAMMAR_TOPIC_NOT_FOUND`, `LESSON_NOT_FOUND`, `LESSON_INSUFFICIENT_EXERCISES`, `LESSON_INVALID_STATE_TRANSITION`, `LESSON_HEARTS_EXHAUSTED`, `INSUFFICIENT_GEMS`, `HEARTS_ALREADY_FULL`, `STREAK_FREEZE_LIMIT_REACHED`, `LEAGUE_NOT_FOUND`, `CRDT_SYNC_CONFLICT` |
| `queue_retry` | Сохранить в outbox с тем же ключом; показать «Нет сети · прогресс сохраняется на устройстве» | `DATABASE_UNAVAILABLE`, `IDEMPOTENCY_IN_FLIGHT`, сетевые таймауты, отсутствие сети |

### 7.6. Пагинация и лимиты

| Параметр | Значение |
| :--- | :--- |
| `GET /vocab` | `limit` 1–200, по умолчанию 50; `offset >= 0`; `due_only` |
| `GET /economy/ledger` | `limit` 1–200, по умолчанию 50; `offset >= 0` |
| Ответ урока | `user_answer` ≤ 500 символов; `response_time_seconds` 0–600 |
| Placement | `total_questions` 1–30, по умолчанию 15; `user_answer` ≤ 500 |
| CRDT | `device_id` 4–128; неотрицательные G-Counter |
| Таймауты | connect 10 с, receive 20 с; повтор только идемпотентных операций |

### 7.7. Порядок интерсепторов Dio

1. `AuthHeaderInterceptor` — Bearer-токен на всех защищённых запросах.
2. `IdempotencyKeyInterceptor` — UUIDv7 на 16 мутациях; повторное использование ключа из `extra['idempotency_key']`.
3. `AuthRefreshInterceptor` — single-flight refresh, ротация, `force_logout`.
4. `ErrorCatalogMapperInterceptor` — `ErrorResponse` + `X-Request-Id` → `AppFailure`.

### 7.8. Речь

- `SpeechSynthesizer`: ML Kit GenAI TTS (`MethodChannel`) → fallback `flutter_tts`.
- `SpeechRecognizer`: ML Kit GenAI Speech Recognition → fallback `speech_to_text`.
- Проверка доступности ML Kit при старте; при отсутствии — прозрачный fallback без падения.
- Локальная оценка произношения — `DamerauLevenshteinMatcher`; сервер принимает `accuracy_score` и решает, засчитан ли ответ.

### 7.9. Границы серверной авторитетности

Клиент **никогда** не коммитит как истину:
- XP, кристаллы, сердца, серию, Elo, CEFR-результат placement;
- награды урока, квестов, лиги;
- расписание SRS (онлайн — сервер; офлайн — локальная модель, затем CRDT);
- состояние FSM урока и факт завершения.

Клиент **может**:
- отображать кэш и оптимистичные локальные статусы;
- рассчитывать офлайн-интервал SRS для словаря;
- показывать countdown сердец;
- выполнять локальную проверку опечаток только как превью (не как истину).

В UI не выводятся: `elo_rating`, `elo_delta`, `current_estimated_elo`, `current_target_difficulty`, `stability`, `difficulty_fsrs`, `retrievability`, `scheduled_interval_days`, `idempotency_key`, `trace_id` (последний — только в логах).

### 7.10. Готовность контракта и необходимые расширения

Сверка текущего каталога с `ExerciseSummary` выявила пробелы, которые блокируют часть механик. Их нужно закрыть до Phase 2 (placement) и Phase 3 (урок). Источники для сверки: схема `ExerciseSummary` в `contracts/openapi.yaml`, сборка ответа в `backend/app/application/__init__.py::build_exercise_summary`, seeded-данные в `contracts/schema_yazykoved.sql`.

| ID | Проблема | Что есть сейчас | Требуемое изменение | Блокирует |
| :--- | :--- | :--- | :--- | :--- |
| G1 | `multiple_choice`: нет верного варианта | `distractors` содержит только неверные варианты | Добавить `options` — полный перемешанный набор, включая верный; клиент не знает, какой верный | Placement, урок |
| G2 | `matching_pairs`: нет наборов для сопоставления | `question` + неверные пары в `distractors` | Добавить `matching: { left: string[], right: string[] }`; определить формат `user_answer` (структурированный JSON или документированная строка) | Placement, урок |
| G3 | `listening`: нет текста/аудио для воспроизведения | Только инструкция в `question` | Добавить `audio_text` для локального TTS или `audio_url`; для TTS достаточно текста фразы | Placement, урок |
| G4 | `feedback` — свободный английский текст | `feedback: "Expected: drinks"` / `"Correct!"` | Добавить структурированные `expected_answer`, `matched_answer`, `message_key`; UI показывает локализованную оболочку + ответ | Урок |
| G5 | Награды квестов не начисляются | `reward_claimed` всегда `false`, endpoint получения отсутствует, `quest_reward` не создаётся | Автоначисление при завершении или `POST /economy/quests/{id}/claim` с UUIDv7 | Лига |
| G6 | Освоение тем не обновляется автоматически | `PUT /lessons/grammar/{topic_code}` — единственный путь; урок не пишет mastery | Серверное обновление mastery после урока или документированная клиентская политика с PUT | Learn, профиль |
| G7 | Нет места для `placement_session_id` | 12 таблиц не содержат поля/таблицы | Добавить `active_placement_session_id` в `local_user_profile` (12 таблиц сохраняются) или разрешить начинать тест заново | Placement |
| G8 | Локальный кэш упражнений не хранит данные для G1–G3 | `distractors_json` и `question` | Добавить `options_json`, `matching_json`, `audio_text` в `cached_exercises` и `local_lesson_session_items` | Офлайн-восстановление урока |
| G9 | Английская локализация серверных сообщений | `error_catalog.ui_message_ru`, `feedback` на английском | ARB-ключи по коду ошибки для `en`; fallback на `ui_message_ru`; `feedback` не показывать как основной текст | Локализация |
| G10 | Нет endpoint для смены цели XP и интересов | Только поля в профиле | В MVP: цель XP — локально, интересы — только просмотр; иначе добавить `PATCH /auth/me` | Профиль |

**Предлагаемое расширение `ExerciseSummary` (концептуально):**

```json
{
  "id": "0190...",
  "exercise_type": "multiple_choice",
  "topic": "daily",
  "question": "She ___ coffee every morning before work.",
  "distractors": ["drink", "drinking", "drank"],
  "difficulty_elo": 780,
  "cefr_level": "A1",
  "interaction": {
    "kind": "multiple_choice",
    "options": ["drinks", "drink", "drinking", "drank"]
  }
}
```

Для `matching_pairs` — `interaction.kind = "matching_pairs"`, `left`, `right`; для `listening` — `interaction.kind = "listening"`, `audio_text`; для остальных типов `interaction` может отсутствовать. Ответ рекомендуется сделать структурированным (`answer: { kind, value }`), но допускается документированная строка для обратной совместимости.

До закрытия G1–G3 запрещено считать соответствующие механики принятыми: UI не может быть реализован без данных, а подстановка ответа на клиенте нарушает server authority.

---

## 8. Локальное хранилище, офлайн и синхронизация

### 8.1. Разделение хранилищ

| Хранилище | Что хранит | Ограничения |
| :--- | :--- | :--- |
| Drift SQLite 3 WAL | Кэш профиля, словарь, темы, упражнения, сессии, квесты, лига, CRDT-счётчики, outbox | 12 таблиц, схема 1:1 с `contracts/client_sqlite_schema.sql` |
| `FlutterSecureStorage` | `access_token`, `refresh_token`, `device_fingerprint` | Ровно 3 ключа; токены и пароли не попадают в SQLite, логи и SharedPreferences |

### 8.2. 12 таблиц

| № | Таблица | Назначение |
| :--- | :--- | :--- |
| 1 | `local_user_profile` | Кэш профиля, уровня, сердец, кристаллов, XP, серии, цели, интересов |
| 2 | `local_vocab_items` | Личный словарь и SRS-состояние; dirty-флаг для офлайна |
| 3 | `cached_knowledge_nodes` | 10 грамматических тем |
| 4 | `cached_knowledge_prerequisites` | 14 связей пререквизитов |
| 5 | `local_knowledge_mastery` | Освоение тем и weak-подсказки |
| 6 | `cached_exercises` | Кэш упражнений |
| 7 | `local_lesson_sessions` | Активная сессия урока |
| 8 | `local_lesson_session_items` | 7 слотов урока |
| 9 | `cached_quests` | Ежедневные задания |
| 10 | `cached_league_snapshot` | Снимок лиги и участников |
| 11 | `local_crdt_counters` | Неотрицательные дельты XP и кристаллов |
| 12 | `offline_mutation_outbox` | Очередь идемпотентных мутаций |

### 8.3. Состояния outbox и retry

```text
[idle]
  |-- enqueue / сеть / возврат в приложение --> [draining]
[draining]
  |-- очередь пуста -------------------------> [idle]
  |-- transient / 409 IN_FLIGHT / 503 -------> [backing_off]
  |-- 401 AUTH_TOKEN_EXPIRED ----------------> [auth_paused]
  |-- нет сети -------------------------------> [offline_paused]
[backing_off]
  |-- таймер истёк ---------------------------> [draining]
  |-- сеть пропала ---------------------------> [offline_paused]
[auth_paused]
  |-- refresh успешен ------------------------> [draining]
  |-- force_logout ---------------------------> wipe -> [idle]
[offline_paused]
  |-- сеть появилась / ручной retry ----------> [draining]
```

Backoff: `base = min(2^retry_count, 300)` секунд; `delay = random() * base`; `max_retries` по умолчанию 8. Голова очереди блокирует следующие строки.

### 8.4. CRDT-контракт

- `device_id` — `device_fingerprint`.
- `xp_g_counter` / `gems_g_counter` — `{ device_id: non_negative_int }`; только сложение.
- `vocab_updates` — поля `word`, `translation`, `stability`, `difficulty_fsrs`, `easiness_factor`, `interval_days`, `repetition`, `lapse_count`, `consecutive_failures`, `is_leech`, `last_reviewed_at`, `next_review_at`, `updated_at`.
- Сервер: G-Counter → одна запись `crdt_offline_sync` в ledger; vocab → LWW, `is_leech = local || remote`, `lapse_count = max`.
- Клиент после `200`: обновить `local_user_profile` из `balance`, обнулить отправленные дельты, снять dirty-флаги.
- `hearts` в CRDT не передаются и не суммируются.

### 8.5. Политика офлайна по операциям

| Операция | Офлайн | Механизм |
| :--- | :--- | :--- |
| Просмотр профиля, тем, словаря, квестов, лиги | Да | Кэш Drift |
| Добавление слова | Да | Outbox `vocab_create` |
| Повторение слова | Да | Локальный SRS + dirty-флаг + G-Counter; позже CRDT |
| Обновление mastery | Да, если принята клиентская политика | Outbox `grammar_mastery_update` |
| Урок: генерация, ответ, next, refill | Нет | Требуется сервер; кэш только для восстановления |
| Покупка сердец/заморозки | Нет (кроме retry после обрыва) | Онлайн-запрос; при сетевой ошибке — outbox с тем же ключом |
| Удаление аккаунта | Нет | Только онлайн; после успеха wipe |
| Выход | Нет | Только онлайн; после успеха wipe |

### 8.6. Конфликты и ошибки

- `409 CRDT_SYNC_CONFLICT` — перезагрузить баланс и словарь, очистить некорректные дельты, баннер.
- `409 INSUFFICIENT_GEMS` при покупке — `failed_permanent`, баннер, обновить баланс.
- `422 VALIDATION_ERROR` в outbox — `failed_permanent`, лог `trace_id`, разблокировать очередь.
- `409 IDEMPOTENCY_KEY_PAYLOAD_MISMATCH` — `failed_permanent`, не повторять.
- Любая ошибка не должна приводить к потере уже подтверждённых сервером данных.

---

## 9. UI/UX и дизайн-система

### 9.1. Навигация

| Индекс | Маршрут | Подпись | Назначение |
| :---: | :--- | :--- | :--- |
| 0 | `/learn` | «Обучение» | Статус, урок, темы и грамматика |
| 1 | `/vocab` | «Словарь» | Слова, фильтры, повторение |
| 2 | `/league` | «Лига и квесты» | Задания, лига, магазин |
| 3 | `/profile` | «Профиль» | Уровень, серия, кристаллы, аккаунт |

Полноэкранные маршруты: `/auth`, `/placement`, `/lesson/:lessonId`, `/vocab/review`, `/profile/ledger`.

### 9.2. Композиция экранов

| Экран | Ключевые элементы |
| :--- | :--- |
| `/auth` | Сегменты «Вход / Регистрация», поля, чипы интересов, inline-ошибки |
| `/placement` | Прогресс «Вопрос N из 15», задание, «Ответить», итоговый бейдж |
| `/learn` | 4 индикатора, карточка урока, список 10 тем с mastery |
| `/lesson/:id` | Прогресс 7 шагов, сердца, combo, механика, панель обратной связи |
| `/vocab` | Фильтры, карточка «Повторить сейчас», список слов, `+` |
| `/vocab/review` | Прогресс, карточка, «Показать перевод», 4 оценки |
| `/league` | 3 задания, таблица лиги, магазин |
| `/profile` | Карточка, уровень, серия, история кристаллов, цель XP, интересы, аккаунт |
| `/profile/ledger` | Баланс, список операций, пагинация |

### 9.3. Цветовые токены

| Токен | Hex | Назначение |
| :--- | :--- | :--- |
| `canvas` | `#F7F6F2` | Фон всех экранов |
| `surfacePrimary` | `#FFFFFF` | Карточки, нижняя панель, диалоги |
| `surfaceSecondary` | `#EFECE5` | Поля, треки, выделение своей строки |
| `borderHairline` | `#E3E0D7` | Границы 1 dp, разделители |
| `inkPrimary` | `#141413` | Основной текст и CTA |
| `inkSecondary` | `#5E5C56` | Подзаголовки и метаданные |
| `inkTertiary` | `#8A877F` | Плейсхолдеры и прошедшие даты |
| `accentCrimson` | `#C81E32` | Сердца, бренд-акцент |
| `success` / `successTint` | `#158068` / `#ECFDF5` | Верно, «Закреплено», повышение |
| `warning` / `warningTint` | `#B45309` / `#FEF3C7` | Опечатка, «Сложное», офлайн |
| `danger` / `dangerTint` | `#B91C1C` / `#FEF2F2` | Ошибки, понижение, списание |
| `gems` / `gemsTint` | `#2563EB` / `#EFF6FF` | Кристаллы |

### 9.4. Типографика

Шрифт `Onest` (400, 500, 600, 700), локально встроенный. Все числа — `tabularFigures()`.

| Токен | Размер | Вес | Высота | Применение |
| :--- | ---: | ---: | ---: | :--- |
| `display` | 28 | 700 | 34 | Итоговый уровень, результат урока |
| `headline` | 22 | 700 | 28 | Заголовки экранов |
| `sectionTitle` | 17 | 600 | 22 | Заголовки секций |
| `body` | 15 | 400 | 21 | Основной текст |
| `bodyStrong` | 15 | 600 | 21 | Кнопки, строки, слова |
| `caption` | 13 | 400 | 18 | Переводы, даты, ошибки |
| `micro` | 11 | 600 | 14 | Подписи вкладок, бейджи |

### 9.5. Геометрия и компоненты

- Сетка 4 dp; боковые поля 16 dp; карточки radius 16 dp.
- Минимальная область касания 48×48 dp.
- Разделители 1 dp `#E3E0D7`; вложенные карточки запрещены.
- `FilterChip` / `ChoiceChip` — `showCheckmark: false`.
- Иконки — только `phosphor_flutter`; `Icons.*` и эмодзи запрещены.
- Нижняя панель: `#FFFFFF`, верхняя линия 1 dp, без тени.

### 9.6. Запрещённые визуальные эффекты

- `Brightness.dark`, тёмная тема.
- `BoxShadow` на статических карточках.
- `LinearGradient`, `RadialGradient`, `BackdropFilter` на карточках.
- Декоративные размытые пятна.
- Вложенные карточки.
- Системные эмодзи вместо иконок.

### 9.7. Локализация

- `app_ru.arb` — шаблон, `app_en.arb` — английский.
- Все строки, включая пустые состояния, ошибки, даты и плюрализацию, — только в ARB.
- В коде — `context.l10n.<key>`; хардкод запрещён.
- `AppLocalizations` с `nullable-getter: false`; оператор `!` не использовать.
- Ошибки API: ключ по `error_code`; fallback на `ui_message_ru`.
- Даты и числа — через `RuFormatters`; сырой ISO не показывать.

### 9.8. Доступность

- Контраст текста не ниже WCAG AA (4.5:1).
- Все интерактивные элементы доступны с TalkBack; семантические подписи для иконок.
- Баннер ошибки — `Semantics(liveRegion: true)`.
- Поддержка увеличения шрифта до 1.3× без обрезки текста и перекрытия кнопок.
- Фокус и порядок обхода логичны; нет ловушек фокуса.

### 9.9. Состояния экранов

| Состояние | Правило |
| :--- | :--- |
| Загрузка | Нейтральный индикатор или скелетон; без фиктивных данных |
| Пусто | Спокойный текст и одно действие |
| Ошибка | Баннер/инлайн по `client_action`; кэш остаётся доступным |
| Офлайн | Только индикатор в профиле и на экранах, где есть очередь |
| Синхронизация | «Отправляем сохранённый прогресс…»; без блокировки навигации |

---

## 10. Архитектура и технологический стек

### 10.1. Стек

| Компонент | Требование |
| :--- | :--- |
| Язык | Dart `>=3.14.0 <4.0.0` |
| Фреймворк | Flutter `>=3.50.0` |
| Платформа | Android API 26+ (ML Kit GenAI TTS), Impeller |
| State management | `flutter_bloc` |
| Навигация | `go_router` `StatefulShellRoute.indexedStack` |
| HTTP | `dio` |
| БД | `drift` + `sqlite3_flutter_libs`, WAL |
| Секреты | `flutter_secure_storage` |
| Иконки | `phosphor_flutter` |
| UUID | `uuid` (v7) |
| Речь | `google_mlkit_genai_speech_recognition`, `flutter_tts`, `speech_to_text` |
| Ядро | `lingua_math_core` по пути `../packages/lingua_math_core` |
| Тесты | `flutter_test`, `bloc_test`, `glados`, `sqlite3` |

### 10.2. Слои и границы импортов

- `features/<name>/domain/**`: без Flutter, Dio, Drift, secure storage, go_router, data и presentation.
- `features/<name>/data/**`: реализует domain-интерфейсы; без `flutter/material.dart`, `flutter_bloc`, presentation.
- `features/<name>/presentation/**`: без Dio, Drift, sqlite3, secure storage, database, network, security и data.
- Композиция — только в `core/di/app_dependencies.dart`, `app.dart`, `main.dart`.
- Нарушения ловятся `scripts/verify_mobile_gates.py`.

### 10.3. DI и состояние

- Ручной constructor DI; `get_it` и `riverpod` запрещены.
- `AppDependencies` создаёт инфраструктуру и репозитории один раз, закрывает ресурсы в `dispose()`.
- Каждая feature — Cubit/BLoC с `sealed` состояниями и exhaustive `switch`.
- `fromJson` возвращает `Result<T, AppFailure>`; исключения не выходят наружу.

### 10.4. Кодогенерация и сгенерированные файлы

- `build_runner` — только для Drift в `lib/core/database/**`.
- `flutter gen-l10n` — для ARB.
- `*.g.dart`, `*.drift.dart`, `lib/l10n/generated/**` запрещено читать и редактировать.
- После изменения схемы/ARB — `make verify-mobile-codegen`.

### 10.5. Запрещённые пакеты и приёмы

- Пакеты: `freezed`, `json_serializable`, `sqflite`, `hive`, `isar`, `objectbox`, `mockito`, `mocktail`, `riverpod`, `get_it`, `import_lint`, `flutter_map`, `geolocator`, `health`, `pedometer`.
- `// ignore:` и `// ignore_for_file:`.
- Комментарии и docstring в Dart-коде.
- `dynamic` в `lib/` и `test/`; `!` в `lib/`.
- `ScaffoldMessenger.showSnackBar` для ошибок.
- Тёмная тема, тени, градиенты, эмодзи, `Icons.*`.
- Desktop/web-раннеры.

### 10.6. Речь и разрешения

- `RECORD_AUDIO` в AndroidManifest.
- Runtime-запрос микрофона с понятным объяснением; при отказе — текстовый fallback и подсказка.
- ML Kit GenAI проверять при старте; при недоступности — системный TTS/STT.
- В debug — триггер тишины для эмулятора.

---

## 11. Нефункциональные требования

| ID | Требование | Целевое значение |
| :--- | :--- | :--- |
| NFR-PERF-01 | Холодный старт release на референсном устройстве (Android 10+, 4 ГБ RAM) | ≤ 3 с до интерактивного экрана |
| NFR-PERF-02 | Переход между вкладками с кэшем | ≤ 300 мс |
| NFR-PERF-03 | Плавность списков и урока | ≥ 60 fps, без длинных блокировок UI-потока |
| NFR-PERF-04 | Сетевые таймауты | connect 10 с, receive 20 с |
| NFR-REL-01 | Crash-free sessions | ≥ 99.5% |
| NFR-REL-02 | Process death во время урока | Сессия восстанавливается без потери подтверждённых ответов |
| NFR-REL-03 | Outbox после перезапуска | Все строки сохраняются, FIFO не нарушается |
| NFR-SEC-01 | Токены | Только `FlutterSecureStorage`; не в SQLite, логах, SharedPreferences |
| NFR-SEC-02 | Транспорт | HTTPS в release; cleartext только debug |
| NFR-SEC-03 | Логи | Без токенов, паролей, email и полного payload |
| NFR-SEC-04 | Идемпотентность | UUIDv7 на 16 мутаций; повтор с тем же ключом |
| NFR-SEC-05 | Очистка | Logout, force_logout, delete account → полный wipe |
| NFR-COMP-01 | Android | API 26+; портретная ориентация; телефоны и компактные планшеты |
| NFR-L10N-01 | Локализация | ru/en; 100% строк в ARB; ICU plural |
| NFR-A11Y-01 | Доступность | 48 dp, контраст AA, TalkBack, liveRegion |
| NFR-OBS-01 | Диагностика | `trace_id` в логах; без PII |
| NFR-PRIV-01 | Приватность | Минимизация данных; удаление аккаунта очищает всё |
| NFR-SIZE-01 | Размер APK | Контролировать; ML Kit GenAI не должен добавлять тяжёлые модели в APK |

Значения NFR-PERF и NFR-REL — целевые ориентиры для приёмки; они не являются контрактными константами backend и уточняются на референсном устройстве.

---

## 12. Тестирование и приёмка

### 12.1. Уровни тестирования

| Уровень | Что проверяется |
| :--- | :--- |
| Drift DB | 12 таблиц, FK-каскады, CHECK, wipe, outbox FIFO, CRDT-счётчики |
| BLoC/Cubit | Переходы состояний с ручными fake-репозиториями |
| PBT (`glados`) | `WireMappers`, UUIDv7, `fromJson`, CRDT-инварианты |
| Widget | 4 вкладки, `ErrorBannerPresenter`, отсутствие жаргона, ключевые экраны |
| E2E smoke | Реальный backend в Docker, Android-эмулятор/устройство |

### 12.2. Обязательные сценарии приёмки

| ID | Сценарий | Ожидаемый результат |
| :--- | :--- | :--- |
| AC-01 | Регистрация → placement → `/learn` | Уровень A1–C2, профиль создан, токены сохранены |
| AC-02 | Вход с неверным паролем | Inline-ошибка, форма не сбрасывается |
| AC-03 | Истёк access-токен | Один refresh, запрос повторён, пользователь не выброшен |
| AC-04 | Повторное использование refresh | Wipe, `/auth`, баннер |
| AC-05 | Урок: верный ответ | Зелёная панель, XP, «Дальше» |
| AC-06 | Урок: опечатка | «Почти точно…», ответ засчитан, показано правильное написание |
| AC-07 | Урок: ошибка | Красная панель, правильный ответ, сердце списано |
| AC-08 | Speaking: тишина | Сердце не списано, повторная запись |
| AC-09 | 0 сердец → refill | 100 кристаллов, 5 сердец, продолжение с того же задания |
| AC-10 | Завершение урока | XP, +25 кристаллов, точность; обновлены квесты и лига |
| AC-11 | Двойной тап по завершению/покупке | Нет дубля награды/списания |
| AC-12 | Добавление дубликата слова | Inline-ошибка `VOCAB_ALREADY_EXISTS` |
| AC-13 | Офлайн-повторение → сеть | Локальный интервал, затем CRDT, баланс и словарь согласованы |
| AC-14 | Магазин: недостаточно кристаллов | Баннер, баланс не изменён |
| AC-15 | Лига: своя строка и зоны | Подсветка, корректные зоны, обратный отсчёт |
| AC-16 | Выход/удаление аккаунта | Полный wipe, `/auth`, БД пуста |
| AC-17 | Process death в уроке | Сессия восстановлена, прогресс не потерян |
| AC-18 | Проверка UI | Нет жаргона, нет хардкода строк, ровно 4 вкладки |

### 12.3. Обязательные проверки

```bash
make verify-contracts
make verify-core-tests
make verify-mobile-codegen
make verify-mobile-gates
make verify-mobile-static
make verify-mobile-tests
```

Дополнительно:
- `flutter test` на Windows требует `sqlite3.dll` через `test/database/sqlite_test_bootstrap.dart`.
- E2E: `docker compose up -d`, `adb reverse tcp:8000 tcp:8000` или `10.0.2.2:8000`.

### 12.4. Definition of Done MVP

- Все 8 модулей реализованы: auth, placement, learn, lesson, vocab, league, profile, sync.
- Все 7 механик работают на реальном backend.
- 18 сценариев приёмки пройдены.
- `make verify-*` зелёные, zero warnings.
- Нет запрещённого жаргона и хардкода строк.
- Нет дублей наград при повторных запросах.
- Офлайн-повторение и CRDT-синхронизация работают.
- Wipe полностью очищает 12 таблиц и secure storage.
- Приложение собирается в release APK и запускается на устройстве.

---

## 13. Этапы работ и результаты

| Этап | Содержание | Результат |
| :--- | :--- | :--- |
| Phase 0 | Bootstrap Android, `pubspec.yaml`, ARB, Onest, Drift codegen, DB smoke, permissions | Собираемый скелет, зелёные codegen/gates |
| Phase 1 | `core/**`: тема, ошибки, сеть, роутер, DI, речь, wipe, outbox | Замороженный core, тесты DB/PBT/widget |
| Phase 2 | Auth и placement | Вход/регистрация, 15 вопросов, CEFR-бейдж |
| Phase 3 | Learn и lesson | Статус, генерация урока, 7 механик, feedback, game over, completion |
| Phase 4 | Vocab и sync | Словарь, повторение, офлайн, CRDT, индикатор |
| Phase 5 | League, profile, ledger, E2E | Полный продукт на реальном backend |
| Phase 6 | Release hardening | Подпись, R8/ProGuard, Data safety, privacy policy, финальный smoke |

Зависимости: Phase 2 и 3 блокируются пробелами G1–G3 (§7.10); Phase 5 — G5; Phase 3/профиль — G6; Phase 2 — G7.

---

## 14. Риски и ограничения

| Риск | Влияние | Митигация |
| :--- | :--- | :--- |
| `ExerciseSummary` не содержит данных для 3 механик | Блокирует placement и урок | Закрыть G1–G3 до Phase 2/3; не подменять ответами на клиенте |
| Мало упражнений (21) для коридора уровня | `LESSON_INSUFFICIENT_EXERCISES` | Расширить каталог или смягчить коридор; понятный баннер |
| ML Kit GenAI доступен не на всех устройствах | Нет TTS/STT | Fallback на системные сервисы; проверка при старте |
| Эмулятор без микрофона | Нельзя проверить speaking | Debug-триггер тишины; тесты с fake-распознаванием |
| Офлайн-синхронизация CRDT | Потеря или дубль прогресса | Строгий FIFO, идемпотентность, PBT, E2E |
| Часы устройства переведены вперёд | `CLOCK_TAMPERING_DETECTED` | Не отправлять `client_timestamp`; использовать серверное время |
| Награды квестов не начисляются | Пользователь не получает кристаллы | G5: автоначисление или claim-endpoint |
| Mastery не обновляется | Прогресс тем всегда 0% | G6: серверная политика |
| Локализация серверных сообщений | Английский текст в ru-UI | G9: ARB по коду ошибки + fallback |
| Нет аналитики и push | Нельзя измерить удержание | Отдельное решение после MVP; не блокирует запуск |
| Ведущие версии Flutter/Dart | Несовместимость зависимостей | Зафиксировать версии, проверять на CI |
| Android-фрагментация | Разный UX TTS/STT | Референсные устройства, fallback, тесты |

---

## 15. Открытые вопросы

1. Когда планируется iOS и нужна ли уже сейчас iPad-верстка?
2. Нужны ли push-напоминания и какой контракт для них?
3. Какой SDK аналитики и crash-reporting согласован?
4. Нужен ли платёжный сценарий подписки или `subscription_tier` остаётся только для отображения?
5. Кто и когда реализует G1–G3 в контракте? Без этого Phase 2/3 не могут быть приняты.
6. Как начисляются награды квестов: автоматически или через claim-endpoint?
7. Обновляется ли mastery автоматически после урока или клиент должен вызывать `PUT`?
8. Можно ли добавить `active_placement_session_id` в `local_user_profile` (12 таблиц сохраняются)?
9. Нужна ли смена интересов и дневной цели на сервере или достаточно локального хранения?
10. Какие visual assets (логотип, иллюстрации, пустые состояния) предоставляет дизайн-команда?
11. Нужны ли офлайн-уроки в будущем или уроки навсегда остаются онлайн?
12. Какие требования магазина приложений (Data safety, privacy policy, возрастной рейтинг) применяются?

---

## Приложение A. Трассировка требований

| Модуль | FR | Основные endpoints | Локальные таблицы |
| :--- | :--- | :--- | :--- |
| Auth | FR-AUTH-01…06 | `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout`, `/auth/me` | `local_user_profile` |
| Placement | FR-PLACE-01…04 | `/placement/start`, `/placement/{id}`, `/placement/{id}/answer` | `local_user_profile` (после G7), `cached_exercises` |
| Learn | FR-LEARN-01…05 | `/auth/me`, `/economy/balance`, `/economy/hearts/regen`, `/lessons/grammar`, `/lessons/generate` | `local_user_profile`, `cached_knowledge_nodes`, `cached_knowledge_prerequisites`, `local_knowledge_mastery` |
| Lesson | FR-LESSON-01…08 | `/lessons/{id}`, `/lessons/{id}/answer`, `/lessons/{id}/pronunciation`, `/lessons/{id}/next`, `/lessons/{id}/refill` | `local_lesson_sessions`, `local_lesson_session_items`, `cached_exercises` |
| Vocab | FR-VOCAB-01…04 | `/vocab`, `/vocab/{id}/review` | `local_vocab_items`, `local_crdt_counters`, `offline_mutation_outbox` |
| League | FR-LEAGUE-01…03 | `/economy/quests`, `/economy/league`, `/economy/shop/hearts`, `/economy/shop/streak-freeze` | `cached_quests`, `cached_league_snapshot`, `local_user_profile` |
| Profile | FR-PROFILE-01…06 | `/auth/me`, `/economy/ledger`, `/auth/logout`, `DELETE /auth/me` | `local_user_profile` |
| Sync | FR-SYNC-01…07 | `/sync/crdt` | `local_crdt_counters`, `local_vocab_items`, `offline_mutation_outbox` |
| Cross-cutting | FR-X-01…05 | Все защищённые | Все 12 таблиц |
