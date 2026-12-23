# Совместимость reading-датасета IELTS с приложением «Языковед»

> **Версия:** 1.0 · **Дата:** 12.12.2026 · **Статус:** исследование и предложение по интеграции
> **Приложение:** `yazykoved_mobile` (`Lingaback/mobile`)
> **Нормативные источники:** [`specs/05-mobile-technical-assignment.md`](../../specs/05-mobile-technical-assignment.md), [`contracts/openapi.yaml`](../../contracts/openapi.yaml), [`contracts/client_sqlite_schema.sql`](../../contracts/client_sqlite_schema.sql), [`mobile/AGENTS.md`](../AGENTS.md)
> **Датасет:** внешний каталог `C:\Users\yutersa\Desktop\lab\7s\cur\parsed_tests`

---

## 1. Ссылки на датасет

| Артефакт | Ссылка |
| :--- | :--- |
| Корень `generated_tests` | [`file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests/generated_tests`](file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests/generated_tests) |
| Reading-тест | [`reading_14.json`](file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests/generated_tests/reading/reading_14.json) |
| Writing-тесты | [`writing/`](file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests/generated_tests/writing) |
| Схемы | [`schemas/`](file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests/generated_tests/schemas) |
| Верификатор | [`verify_and_manifest.py`](file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests/generated_tests/verify_and_manifest.py) |
| Манифест | [`manifest.json`](file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests/generated_tests/manifest.json) |
| Полный набор `parsed_tests` | [`file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests`](file:///C:/Users/yutersa/Desktop/lab/7s/cur/parsed_tests) |

Локальный путь без Markdown:

```text
C:\Users\yutersa\Desktop\lab\7s\cur\parsed_tests\generated_tests
C:\Users\yutersa\Desktop\lab\7s\cur\parsed_tests
```

Датасет находится вне репозитория `Lingaback`. Ссылки `file:///` работают на этой машине; при переносе датасета их нужно обновить.

---

## 2. Метод исследования

Полные JSON-файлы не читались целиком: структура изучена по верификатору, схемам и агрегатам. Проверены:

- `verify_and_manifest.py` — логика валидации и формирования манифеста;
- `schemas/reading_schema.json`, `schemas/writing_schema.json`;
- `manifest.json` и `README.md`;
- агрегированные counts по `reading/*.json` и `writing/*.json`;
- отдельные поля `reading_14.json` и `writing_11.json` для примеров.

Ограничение: верификатор проверяет верхнеуровневые обязательные поля и непрерывность номеров 1..40 для generated reading, но не валидирует типы всех вложенных полей, enum `question_type`, формат `correct_answer` и `options`. Поэтому «Verification SUCCESS» не означает полную схему-валидацию.

---

## 3. Что фактически лежит в датасете

### 3.1. `generated_tests`

| Файл | Состав |
| :--- | :--- |
| `reading/reading_14.json` | 3 passages, 40 questions, 60 minutes, 7 типов заданий |
| `writing/writing_11.json` … `writing_15.json` | 5 файлов × 2 tasks = 10 tasks, 150/250 words, model answers band 8.5–9.0 |
| `schemas/reading_schema.json` | Схема reading-теста |
| `schemas/writing_schema.json` | Схема writing-теста |
| `manifest.json` | 6 тестов: 1 reading + 5 writing |
| `verify_and_manifest.py` | Валидатор и генератор манифеста |

В `manifest.json` описание обещает «5 Reading tests, 5 Writing tests», но фактически в папке 1 reading и 5 writing. Это расхождение нужно исправить при переработке.

### 3.2. Полный `parsed_tests`

| Группа | Состав |
| :--- | :--- |
| `reading/*.json` | 10 тестов, 398 вопросов, 38–41 вопрос на тест, 13 типов заданий |
| `writing/*.json` | 10 тестов, 20 tasks, 6–7 типов заданий |
| `schemas/*.json` | Схемы reading и writing |
| `manifest.json`, `README.md` | Каталог на 20 тестов (10 reading + 10 writing) |

### 3.3. Типы заданий

**Reading (13 типов):** `multiple_choice`, `true_false_not_given`, `yes_no_not_given`, `matching_headings`, `matching_information`, `matching_features`, `matching_names`, `sentence_completion`, `summary_completion`, `notes_completion`, `table_completion`, `flowchart_completion`, `diagram_labelling`, `short_answer`.

**Writing:** `data_report`, `process_diagram`, `map_comparison`, `opinion_essay`, `discussion_essay`, `problem_solution_essay`, `two_part_question_essay`.

**Чего нет:** listening, speaking, аудиофайлов, изображений для `diagram_labelling` и writing Task 1. `visual_description` и `data_points` — текст, а не график.

### 3.4. Особенности данных

- `correct_answer` может быть строкой с альтернативами через `//` (например, `terraces // agricultural terraces`) или массивом.
- `options` встречаются на уровне группы и на уровне вопроса; нет единого правила.
- `question_range` — строка вида `1-6`; `question_number` — число, но приложение не должно зависеть от 1..40.
- `correct_answer`, `explanation`, `location_in_text` лежат в том же JSON, что и контент. Для клиента это утечка ответов.
- В writing есть `model_answer` с `band`, `word_count`, `examiner_comment`; приложение не умеет это оценивать и отображать.
- Пассаж в `reading_14` — около 6 тыс. символов; это слишком много для урока из 7 заданий на 5–10 минут.
- Нет `cefr_level`, `difficulty_elo`, `topic` на пассаж/вопрос; адаптивный генератор урока не сможет их использовать.
- Инструкции заданий — английский экзаменационный текст; для UI на русском это не ARB-ключи, а хардкод.

---

## 4. Ключевой вывод

**В текущем виде датасет не подходит приложению как ready-to-use контент.** Это IELTS Academic mock tests с answer key, а не passage bank для микроуроков.

При этом **reading-часть можно использовать**, если:

1. Приложение добавит полноценную модель `passage` + `question_group` + структурированный текстовый ответ.
2. Датасет уберёт writing и экзаменационные артефакты, разделит контент и ответы, приведёт типы к взаимодействиям приложения, добавит CEFR/Elo/topic и локализованные инструкции.

**Writing выносится за scope полностью.** Не нужно добавлять редактор эссе, band score, AI-оценку и изображения для Task 1. Это отдельный продукт, а не ещё один тип урока.

---

## 5. Претензия №1. К приложению «Языковед»

### 5.1. Предмет

В ТЗ заявлены текстовые задания и ввод ответа, но контракт, локальная схема и UI не описывают reading-сценарий: пассаж, группу вопросов, несколько пропусков и выбор для каждого пункта. Текстовый ввод есть только как `fill_blank`/`translation` с одной строкой на один плоский вопрос.

### 5.2. Разрывы

| № | Разрыв | Где | Почему блокирует |
| :--- | :--- | :--- | :--- |
| 1 | Нет `passage` и `paragraphs` | `ExerciseSummary` | Нельзя отдать текст, абзацы с ID и заголовок; `question` — плоская строка |
| 2 | Нет `question_group` и `instruction` | `ExerciseSummary`, `LessonResponse` | Нельзя показать групповую инструкцию и диапазон вопросов |
| 3 | Нет полного `options` для MC | Пробел G1 | В `distractors` только неверные варианты; клиент не покажет все варианты |
| 4 | Нет `select_for_each` для matching | Пробел G2, `matching_pairs` | `matching_headings/features` — выбор варианта для каждого пункта, а не две колонки пар |
| 5 | `user_answer` — одна строка | `LessonAnswerRequest`, maxLength 500 | Нельзя передать multi-blank, пары или структурированный ответ |
| 6 | Нет `accepted_answers`, `max_words`, нормализации | Контракт ответа | Нельзя проверить «NO MORE THAN TWO WORDS», регистр, артикли, альтернативы |
| 7 | Нет `expected_answer`/`explanation`/`location` | `LessonEvaluationResponse` | После ответа нечего показать, кроме свободного `feedback` |
| 8 | Нет passage в кэше | `cached_exercises`, 12 таблиц | Process death не восстановит текст и позицию |
| 9 | Нет reading-урока в API и UI | 30 операций, `/lesson` | Нельзя сгенерировать и отрисовать «1 текст + 7 вопросов» |
| 10 | Нет acceptance-критериев для текста | AC-01…18 | «Работа с текстом» не проверяется и не входит в DoD |

### 5.3. Что требуется

1. **Ввести `passage` как first-class сущность.**  
   `passage_id`, `title`, `paragraphs[]` (`id`, `text`), `cefr_level`, `difficulty_elo`, `topic`, `estimated_minutes`.  
   `question_group`: `group_id`, `instruction_key`, `questions[]`.

2. **Ввести `interaction`/`answer_format`.**  
   Минимум: `single_choice` (полные `options`, включая верный), `text` (один ответ), `text_multi` (несколько пропусков), `select_for_each` (вариант для каждого пункта).  
   `matching_pairs` оставить для пар, но не использовать для headings/features.

3. **Структурировать ответ.**  
   Либо `user_answer` как union (`{kind, value}`), либо новое поле `answers: string[]`/`object`.  
   Для `text_multi` — массив по пропускам; для `select_for_each` — map `{item_id: option_id}`.  
   Определить нормализацию: регистр, пунктуация, артикли, лимит слов, альтернативы.

4. **Структурировать обратную связь.**  
   После ответа сервер отдаёт `expected_answer`, `correct_option_id` или `correct_mapping`, `accepted_answers`, `explanation`, `location` (абзац/цитата).  
   Оболочка — русская, из ARB; английский остаётся только в учебном тексте.

5. **Добавить кэш пассажа.**  
   Либо `cached_passages`, либо `passage_json` в `cached_exercises` + `passage_id`.  
   Обновить 12-табличную схему, порядок wipe и тесты; ответы в кэш не класть.

6. **Добавить reading-урок.**  
   `POST /lessons/generate` с `lesson_type=reading` или отдельный endpoint: 1 пассаж + 7 вопросов, 10–15 минут.  
   Полный 60-минутный экзамен не обязателен; band score не нужен, достаточно CEFR/Elo.

7. **Добавить UI.**  
   Прокручиваемый текст, метки абзацев, групповая инструкция, 7 вопросов, поля для multi-blank, select-for-each.  
   Восстановление после process death: текст + текущий вопрос.

8. **Добавить приёмку.**  
   AC-19+: «reading-урок отображает пассаж и 7 вопросов», «multi-blank принимает 3–5 ответов», «select-for-each сохраняет соответствие», «до ответа в payload нет правильного ответа», «после ответа показывается разбор», «process death восстанавливает пассаж».

### 5.4. Критерии приемки приложения

- Reading-урок: 1 пассаж + 7 вопросов, 10–15 минут, без эссе.
- Поддержаны `single_choice`, `text`, `text_multi`, `select_for_each`.
- До отправки ответа клиент не получает `correct_answer`/`correct_option_id`.
- После ответа показываются правильный ответ и объяснение.
- Пассаж и позиция восстанавливаются после process death.
- `make verify-*` зелёные; строки — в ARB; жаргон не появляется.

---

## 6. Претензия №2. К датасету

### 6.1. Предмет

Датасет — это IELTS Academic mock tests (reading + writing) с answer key, а не passage bank для приложения. Writing не нужен; reading нужно переработать: убрать экзаменационные артефакты, разделить контент и ответы, привести типы к взаимодействиям приложения, добавить метаданные и локализацию.

### 6.2. Что убрать

| Что | Где | Причина |
| :--- | :--- | :--- |
| Writing целиком | `generated_tests/writing/*.json` (5 файлов), `parsed_tests/writing/*.json` (10) | Эссе вне scope; нет редактора, оценки, band score, изображений |
| Writing-схему | `schemas/writing_schema.json` | Не нужна для reading-only набора |
| Writing-поля | `model_answer`, `band`, `examiner_comment`, `min_words`, `task_type`, `time_recommended_minutes`, `visual_description`, `data_points` | Не поддержаны приложением; `visual_description` не заменяет график |
| Ответы в клиентском контенте | `correct_answer`, `explanation`, `location_in_text` | Утечка ответов; нарушает server authority |
| Экзаменационные артефакты | `question_range`, `question_number` как основа, `total_questions`, `time_allowed_minutes`, `source_file` | Приложению нужны `question_id`/`order` и урок на 7 вопросов, а не 60-минутный тест на 40 |
| Английские инструкции | `instruction` | Это UI-копирайт; должен быть в ARB/`instruction_key`, а не в контенте |
| Неподдерживаемые типы | `diagram_labelling`, `notes_completion` (нет данных), `flowchart_completion`/`table_completion` без текстового layout | Нельзя отрисовать без изображений/таблиц/нового interaction |
| Устаревшие файлы | `manifest.json` с неверными счётчиками, `README.md` про 20 тестов, `__pycache__` | Мешают планированию и импорту |

Writing лучше не удалять физически, а вынести в отдельный архив/репозиторий; в app-facing наборе его быть не должно.

### 6.3. Что переработать

| Аспект | Как |
| :--- | :--- |
| Структура | `test → passage → question_group → question`; `paragraphs` с ID; `instruction_key`; `passage_id`/`group_id`/`question_id` |
| Типы заданий | `multiple_choice` → `single_choice` с полными `options`; `true_false_not_given`/`yes_no_not_given` → `single_choice` с 3 фиксированными вариантами; `sentence/summary/short_answer/notes/table/flowchart` → `text`/`text_multi` + `max_words` + `accepted_answers`; `matching_*` → `select_for_each`; `diagram_labelling` убрать |
| Ответы | Отдельный `*.key.json` или серверная таблица: `correct_option_id`, `accepted_answers[]`, `correct_mapping`, `explanation_ru`, `location`. Убрать `//`; нормализовать регистр/пунктуацию/артикли/лимит слов |
| ID | Стабильные `reading_14_p1_g1_q1` или UUID; `order` для отображения; не полагаться на непрерывность 1..40; корректно обработать 38–41 вопрос |
| Тайминг | Разбить полный тест на пассажные наборы по 5–7 вопросов, 10–15 минут; добавить `estimated_minutes`; убрать 60-минутный таймер из app-facing |
| Длина текста | Сейчас пассаж ~6 тыс. символов — слишком много для 7-задачного урока; сократить до 800–2000 символов или явно добавить reading-режим 15–20 минут |
| Метаданные | Добавить `cefr_level`, `difficulty_elo`, `topic` (`daily/travel/business/culture/science`) на пассаж/вопрос; без них адаптивный генератор урока не сможет их использовать |
| Локализация | `instruction_key` → ARB (ru/en); `explanation_ru`; английский — только текст пассажа и вопросы, не UI-инструкции |
| Контент/ключи | `reading_14.content.json` без ответов + `reading_14.key.json` с ответами; клиент получает только content, сервер — key |
| Верификатор | Reading-only; валидировать вложенную схему, enum типов, `options`, `accepted_answers`, ID, отсутствие ответов в content; исправить manifest и убрать «100% IELTS» как маркетинговое утверждение |
| Покрытие | 10 reading-тестов × 3 пассажа = 30 пассажей — достаточно для MVP; writing/listening/speaking явно вне scope |

### 6.4. Целевой формат

```json
{
  "test_id": "reading_14",
  "passages": [{
    "passage_id": "p1",
    "title": "...",
    "cefr_level": "B2",
    "difficulty_elo": 1500,
    "topic": "science",
    "estimated_minutes": 10,
    "paragraphs": [{"id": "A", "text": "..."}],
    "question_groups": [{
      "group_id": "g1",
      "instruction_key": "reading.true_false_not_given",
      "question_type": "single_choice",
      "questions": [{
        "question_id": "q1",
        "order": 1,
        "prompt": "...",
        "options": ["True", "False", "Not Given"],
        "answer_format": "single_choice"
      }]
    }]
  }]
}
```

Ключ отдельно:

```json
{
  "question_id": "q1",
  "correct_option_id": "A",
  "explanation_ru": "...",
  "location": {"paragraph_id": "A", "quote": "..."}
}
```

### 6.5. Критерии приемки датасета

- В app-facing наборе нет writing-файлов и writing-полей.
- В content нет `correct_answer`, `explanation`, `location_in_text`.
- Каждый вопрос маппится в `single_choice`, `text`, `text_multi` или `select_for_each`; неподдерживаемых типов нет.
- У MC есть полные `options`; у text — `accepted_answers` и `max_words`; у select — `correct_mapping`.
- ID стабильны, есть `order`; нет зависимости от 1..40; 38–41 вопрос обрабатывается корректно.
- Есть `cefr_level`, `difficulty_elo`, `topic`; инструкции — через ARB-ключи.
- Пассаж и тайминг укладываются в reading-урок 7 вопросов / 10–15 минут.
- Верификатор проходит полную валидацию, manifest соответствует фактическим файлам.

---

## 7. Решение и следующие шаги

### 7.1. Принятое решение

- Reading и текстовый ввод — в scope.
- Essay writing — вне scope; writing-файлы не входят в app-facing набор.
- Формат урока: 1 пассаж + 7 вопросов, 10–15 минут.
- Полный 60-минутный IELTS-экзамен и band score не нужны.
- Ответы хранятся на сервере; клиент получает их только после ответа.

### 7.2. Порядок работ

1. Закрыть G1–G4 в контракте: `options`, `matching`/`select_for_each`, `expected_answer`, `explanation`.
2. Добавить `passage`/`question_group` в API и локальную схему; обновить wipe.
3. Добавить reading-урок в генератор, UI и acceptance-тесты.
4. Переработать датасет: убрать writing, разделить content/key, нормализовать типы, ID, ответы и метаданные.
5. Прогнать `make verify-contracts`, `make verify-mobile-codegen`, `make verify-mobile-gates`, `make verify-mobile-static`, `make verify-mobile-tests`.
6. Проверить E2E: reading-урок на реальном backend, process death, отсутствие ответов в payload.

### 7.3. Что не делать

- Не добавлять writing-редактор и AI-оценку эссе в этот этап.
- Не бандлить `correct_answer`/`model_answer` в приложение.
- Не использовать `matching_pairs` для `matching_headings`/`matching_features`.
- Не тащить английские экзаменационные инструкции в UI без ARB-ключей.
- Не считать полный 40-вопросный тест одним уроком.
