# Сравнение экранов: «Языковед» и референсы Duolingo

Текущие рендеры приложения «Языковед» выполнены с реальными виджетами, локализацией (`ru`), темой OLED Editorial Minimalism (`AppTheme.dark`, [`../lib/DESIGN.md`](../lib/DESIGN.md)), шрифтами `SourceSerif4` и `Inter`, и иконками `Phosphor` (`393×852`, `2.0x`).
Для каждого раздела ниже приведено сопоставление текущих экранов (`./*.png`) и референсных скриншотов из [`duolongo_templates/`](./duolongo_templates/) (`52` экрана). В строках разделов, которых пока нет в «Языковеде», поле текущего рендера оставлено пустым.

---

## 1. Приветствие и авторизация (Welcome & Auth)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Сплэш-экран (ленточная анимация) | ![00_onboarding_splash](./00_onboarding_splash.png) | |
| Приветственный экран (лендинг) | | ![welcome_landing](./duolongo_templates/welcome_landing.jpg) |
| Политика конфиденциальности (модальное окно) | | ![welcome_privacy_policy_modal](./duolongo_templates/welcome_privacy_policy_modal.jpg) |
| Вход в аккаунт | ![01_auth_login](./01_auth_login.png) | |
| Регистрация (в «Языковеде» — с выбором тем интересов; в Duolingo — выбор способа) | ![02_auth_register](./02_auth_register.png) | ![auth_register_method_selection](./duolongo_templates/auth_register_method_selection.jpg) |
| Регистрация — ввод возраста | | ![auth_register_age_input](./duolongo_templates/auth_register_age_input.jpg) |
| Регистрация — ввод имени и ошибка валидации | | ![auth_register_name_validation_error](./duolongo_templates/auth_register_name_validation_error.jpg) |

---

## 2. Онбординг и определение уровня (Onboarding & Placement)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Онбординг — слайд 1 (адаптация под уровень и интересы) | ![00a_onboarding_slide1](./00a_onboarding_slide1.png) | |
| Онбординг — слайд 2 (прогресс по дням) | ![00b_onboarding_slide2](./00b_onboarding_slide2.png) | |
| Онбординг — слайд 3 (живая речь и понимание) | ![00c_onboarding_slide3](./00c_onboarding_slide3.png) | |
| Приветствие маскота | | ![onboarding_intro_greeting](./duolongo_templates/onboarding_intro_greeting.jpg) |
| Анонс вопросов онбординга | | ![onboarding_intro_questions_prompt](./duolongo_templates/onboarding_intro_questions_prompt.jpg) |
| Выбор языка / курса | | ![onboarding_course_selection](./duolongo_templates/onboarding_course_selection.jpg) |
| Самооценка уровня владения | | ![onboarding_proficiency_level](./duolongo_templates/onboarding_proficiency_level.jpg) |
| Мотивация и цели изучения | | ![onboarding_learning_motivation](./duolongo_templates/onboarding_learning_motivation.jpg) |
| Ежедневная цель по времени | | ![onboarding_daily_goal](./duolongo_templates/onboarding_daily_goal.jpg) |
| Запрос разрешения на уведомления (в онбординге) | | ![onboarding_notification_prompt](./duolongo_templates/onboarding_notification_prompt.jpg) |
| Предложение виджета для главного экрана | | ![onboarding_home_widget_prompt](./duolongo_templates/onboarding_home_widget_prompt.jpg) |
| Прогноз результатов за 3 месяца | | ![onboarding_three_month_outcomes](./duolongo_templates/onboarding_three_month_outcomes.jpg) |
| Определение стартового уровня — вводный экран | ![03_placement_intro](./03_placement_intro.png) | ![onboarding_starting_point](./duolongo_templates/onboarding_starting_point.jpg) |
| Тест уровня — активный вопрос | ![04_placement_question](./04_placement_question.png) | |
| Тест уровня — итоговый результат | ![04b_placement_completed](./04b_placement_completed.png) | |
| Итоговая стартовая оценка курса (шкала `0–160`) | | ![onboarding_starting_score_gauge](./duolongo_templates/onboarding_starting_score_gauge.jpg) |
| Выбор цели ударного режима | | ![onboarding_streak_goal_selection](./duolongo_templates/onboarding_streak_goal_selection.jpg) |
| Призыв создать профиль для сохранения прогресса | | ![onboarding_create_profile_prompt](./duolongo_templates/onboarding_create_profile_prompt.jpg) |
| Запрос синхронизации контактов (поиск друзей) | | ![onboarding_contacts_sync_prompt](./duolongo_templates/onboarding_contacts_sync_prompt.jpg) |
| Переход к следующему уроку после регистрации | | ![onboarding_ready_for_lesson](./duolongo_templates/onboarding_ready_for_lesson.jpg) |

---

## 3. Главный путь обучения (Learn Path)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Вкладка обучения (карта модулей и уроков) | ![05_tab_learn](./05_tab_learn.png) | ![learn_path_home](./duolongo_templates/learn_path_home.jpg) |
| Вкладка обучения — прокрутка (мозаика привычки, недавние уроки, грамматика) | ![05b_tab_learn_lower](./05b_tab_learn_lower.png) | |
| Выпадающий переключатель курсов и оценка уровня | | ![learn_course_switcher_dropdown](./duolongo_templates/learn_course_switcher_dropdown.jpg) |

---

## 4. Активный урок и завершение (Lesson & Post-Lesson)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Активный урок — задание до проверки (выбор/заполнение пропуска) | ![06_lesson_active](./06_lesson_active.png) | ![lesson_fill_blank_unanswered](./duolongo_templates/lesson_fill_blank_unanswered.jpg) |
| Активный урок — обратная связь (верный ответ) | ![06b_lesson_feedback](./06b_lesson_feedback.png) | |
| Пропуск в предложении — верный ответ (баннер обратной связи) | | ![lesson_fill_blank_correct_feedback](./duolongo_templates/lesson_fill_blank_correct_feedback.jpg) |
| Несколько пропусков — заполнено и готово к проверке | | ![lesson_multi_blank_ready_to_check](./duolongo_templates/lesson_multi_blank_ready_to_check.jpg) |
| Аудирование — подтверждение отключения аудио на урок | | ![lesson_listening_disable_audio_sheet](./duolongo_templates/lesson_listening_disable_audio_sheet.jpg) |
| Говорение — подтверждение отключения микрофона на урок | | ![lesson_speaking_disable_mic_sheet](./duolongo_templates/lesson_speaking_disable_mic_sheet.jpg) |
| Завершение диалога — верный ответ | | ![lesson_dialogue_choice_correct_feedback](./duolongo_templates/lesson_dialogue_choice_correct_feedback.jpg) |
| Перевод предложения (RU → EN) — верный ответ | | ![lesson_translate_ru_to_en_correct_feedback](./duolongo_templates/lesson_translate_ru_to_en_correct_feedback.jpg) |
| Перевод предложения (EN → RU) — верный ответ | | ![lesson_translate_en_to_ru_correct_feedback](./duolongo_templates/lesson_translate_en_to_ru_correct_feedback.jpg) |
| Завершение урока — статистика (XP, точность, время) | ![07_lesson_completed](./07_lesson_completed.png) | ![lesson_complete_summary_stats](./duolongo_templates/lesson_complete_summary_stats.jpg) |
| Промежуточный экран закрепления ежедневной привычки | | ![lesson_post_daily_habit_interstitial](./duolongo_templates/lesson_post_daily_habit_interstitial.jpg) |
| Запрос напоминаний после первого урока | | ![lesson_post_notifications_pre_prompt](./duolongo_templates/lesson_post_notifications_pre_prompt.jpg) |

---

## 5. Ударный режим (Streaks)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Первый день ударного режима (анимация появления) | | ![streak_day_one_intro_animation](./duolongo_templates/streak_day_one_intro_animation.jpg) |
| Первый день ударного режима (недельный трекер) | | ![streak_day_one_weekly_tracker](./duolongo_templates/streak_day_one_weekly_tracker.jpg) |
| Подробности ударного режима, календарь и цели | | ![streak_calendar_details](./duolongo_templates/streak_calendar_details.jpg) |

---

## 6. Словарь и тренировка (Vocabulary & Practice)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Вкладка словаря / центр тренировки навыков и слов | ![08_tab_vocab](./08_tab_vocab.png) | ![practice_training_hub](./duolongo_templates/practice_training_hub.jpg) |
| Словарь — шторка добавления слова | ![09_vocab_add_sheet](./09_vocab_add_sheet.png) | |
| Повторение слов — карточка (лицевая сторона) | ![10_vocab_review_front](./10_vocab_review_front.png) | |
| Повторение слов — ответ и оценка | ![11_vocab_review_revealed](./11_vocab_review_revealed.png) | |

---

## 7. Лига, задания и магазин (League, Quests & Shop)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Задания и квесты (в «Языковеде» объединено с магазином) | ![12_tab_league](./12_tab_league.png) | ![quests_daily_completed](./duolongo_templates/quests_daily_completed.jpg) |
| Таблица рейтинга / условие входа в лигу | ![13_tab_league_standings](./13_tab_league_standings.png) | ![league_locked_unlock_prompt](./duolongo_templates/league_locked_unlock_prompt.jpg) |
| Магазин (акции, заморозка ударного режима, промокод) | | ![shop_storefront_overview](./duolongo_templates/shop_storefront_overview.jpg) |
| Энергия — модальное окно пополнения | | ![shop_energy_refill_modal](./duolongo_templates/shop_energy_refill_modal.jpg) |

---

## 8. Лента новостей и друзья (Social Feed)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Лента новостей — пустое состояние и добавление друзей | | ![feed_empty_add_friends](./duolongo_templates/feed_empty_add_friends.jpg) |
| Лента новостей — активность и реакции друзей | | ![feed_friends_activity](./duolongo_templates/feed_friends_activity.jpg) |

---

## 9. Профиль и история кристаллов (Profile)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Профиль пользователя (обзор, статистика, достижения) | ![14_tab_profile](./14_tab_profile.png) | ![profile_overview](./duolongo_templates/profile_overview.jpg) |
| История кристаллов (леджер) | ![15_profile_ledger](./15_profile_ledger.png) | |
| Создание аватара (модальное окно) | | ![profile_avatar_creation_modal](./duolongo_templates/profile_avatar_creation_modal.jpg) |
| Достижения и личные рекорды | | ![profile_achievements_overview](./duolongo_templates/profile_achievements_overview.jpg) |

---

## 10. Настройки (Settings)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Главное меню настроек | | ![settings_main_menu](./duolongo_templates/settings_main_menu.jpg) |
| Параметры учебного процесса | | ![settings_learning_preferences](./duolongo_templates/settings_learning_preferences.jpg) |
| Редактирование данных профиля | | ![settings_edit_profile](./duolongo_templates/settings_edit_profile.jpg) |
| Меню настроек уведомлений | | ![settings_notifications_menu](./duolongo_templates/settings_notifications_menu.jpg) |
| Настройка напоминаний (каналы, время, события) | | ![settings_notification_reminders](./duolongo_templates/settings_notification_reminders.jpg) |
| Конфиденциальность | | ![settings_privacy_preferences](./duolongo_templates/settings_privacy_preferences.jpg) |

---

## 11. Углублённое чтение (Long Reading)

| Экран / состояние | Текущий рендер («Языковед») | Референс (Duolingo) |
| :--- | :---: | :---: |
| Список текстов (статусы «В процессе», «Пройдено», новый) | ![16_reading_list](./16_reading_list.png) | |
| Сессия чтения — вкладка текста | ![17_reading_session_text](./17_reading_session_text.png) | |
| Сессия чтения — вкладка вопросов | ![18_reading_session_questions](./18_reading_session_questions.png) | |
