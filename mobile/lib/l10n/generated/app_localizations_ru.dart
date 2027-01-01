// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Языковед';

  @override
  String get navLearn => 'Обучение';

  @override
  String get navVocab => 'Словарь';

  @override
  String get navLeague => 'Лига и квесты';

  @override
  String get navProfile => 'Профиль';

  @override
  String get authTitle => 'Вход и регистрация';

  @override
  String get authSubtitle =>
      'Войдите или создайте аккаунт, чтобы сохранять прогресс';

  @override
  String get placementTitle => 'Тест на определение уровня';

  @override
  String get placementSubtitle => 'Быстрый подбор заданий под ваши знания';

  @override
  String get learnTitle => 'Обучение';

  @override
  String get learnSubtitle => 'Ежедневные уроки и темы грамматики';

  @override
  String get lessonTitle => 'Ежедневный урок';

  @override
  String get lessonSubtitle => '7 заданий по вашему уровню';

  @override
  String get vocabTitle => 'Словарь';

  @override
  String get vocabSubtitle => 'Личный словарь и интервальное повторение слов';

  @override
  String get vocabReviewTitle => 'Повторение слов';

  @override
  String get vocabReviewSubtitle => 'Карточки для закрепления изученных слов';

  @override
  String get leagueTitle => 'Лига и квесты';

  @override
  String get leagueSubtitle => 'Ежедневные задания, недельная лига и магазин';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profileSubtitle => 'Уровень владения, ударный режим и настройки';

  @override
  String get profileLedgerTitle => 'История кристаллов';

  @override
  String get profileLedgerSubtitle => 'Все начисления и списания кристаллов';

  @override
  String get actionClose => 'Закрыть';

  @override
  String get actionRetry => 'Повторить';

  @override
  String get offlineBannerText =>
      'Нет сети · прогресс сохраняется на устройстве';

  @override
  String get syncingBannerText => 'Отправляем сохранённый прогресс…';

  @override
  String get errorGeneric => 'Не удалось выполнить запрос. Попробуйте ещё раз.';

  @override
  String get errorNetworkOffline =>
      'Нет подключения к интернету. Проверьте сеть.';

  @override
  String get errorSessionExpired =>
      'Сессия завершена. Войдите в аккаунт снова.';

  @override
  String get dateToday => 'Сегодня';

  @override
  String get dateTomorrow => 'Завтра';

  @override
  String get dateYesterday => 'Вчера';

  @override
  String dateInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Через $count дней',
      many: 'Через $count дней',
      few: 'Через $count дня',
      one: 'Через $count день',
    );
    return '$_temp0';
  }

  @override
  String countdownMinutes(String time) {
    return '+1 через $time';
  }

  @override
  String get authTabLogin => 'Вход';

  @override
  String get authTabRegister => 'Регистрация';

  @override
  String get authEmailLabel => 'Электронная почта';

  @override
  String get authEmailHint => 'name@example.com';

  @override
  String get authPasswordLabel => 'Пароль';

  @override
  String get authPasswordHint => 'Минимум 8 символов';

  @override
  String get authShowPassword => 'Показать пароль';

  @override
  String get authHidePassword => 'Скрыть пароль';

  @override
  String get authDisplayNameLabel => 'Имя';

  @override
  String get authDisplayNameHint => 'Как к вам обращаться';

  @override
  String get authInterestsTitle => 'Интересные темы';

  @override
  String get authInterestDaily => 'Повседневное общение';

  @override
  String get authInterestTravel => 'Путешествия';

  @override
  String get authInterestBusiness => 'Работа и бизнес';

  @override
  String get authInterestCulture => 'Культура';

  @override
  String get authInterestScience => 'Наука и технологии';

  @override
  String get authSubmitLogin => 'Войти';

  @override
  String get authSubmitRegister => 'Создать аккаунт';

  @override
  String get authSocialDivider => 'или';

  @override
  String get authContinueWithGoogle => 'Продолжить с Google';

  @override
  String get authContinueWithVk => 'Войти через VK';

  @override
  String get authValidationEmailEmpty => 'Введите электронную почту.';

  @override
  String get authValidationEmailInvalid =>
      'Проверьте формат электронной почты.';

  @override
  String get authValidationPasswordLength =>
      'Пароль должен содержать от 8 до 128 символов.';

  @override
  String get authValidationDisplayNameEmpty => 'Введите ваше имя.';

  @override
  String get authValidationDisplayNameLength =>
      'Имя не должно превышать 120 символов.';

  @override
  String get authOnboardingTitle => 'Аккаунт создан';

  @override
  String get authOnboardingSubtitle =>
      'Пройдите короткий тест, чтобы подобрать задания под ваш уровень, или начните с базового уровня A1.';

  @override
  String get authOnboardingStartPlacement => 'Определить уровень';

  @override
  String get authOnboardingSkipToA1 => 'Начать с A1';

  @override
  String get placementIntroTitle => 'Подберём уровень под ваши знания';

  @override
  String get placementIntroBody =>
      'Короткий тест из 15 вопросов поможет определить ваш текущий уровень и подобрать подходящие задания.';

  @override
  String get placementStartButton => 'Начать тест';

  @override
  String get placementSkipButton => 'Пропустить';

  @override
  String get placementCloseTooltip => 'Выйти из теста';

  @override
  String get placementExitDialogTitle => 'Выйти из теста?';

  @override
  String get placementExitDialogBody =>
      'Текущий прогресс теста не будет завершён. Вы сможете вернуться позже из профиля.';

  @override
  String get placementExitStay => 'Остаться';

  @override
  String get placementExitLeave => 'Выйти';

  @override
  String placementProgressLabel(int current, int total) {
    return 'Вопрос $current из $total';
  }

  @override
  String get exerciseTypeMultipleChoice => 'Выберите перевод';

  @override
  String get exerciseTypeWordOrder => 'Составьте фразу';

  @override
  String get exerciseTypeMatchingPairs => 'Сопоставьте пары';

  @override
  String get exerciseTypeFillBlank => 'Заполните пропуск';

  @override
  String get exerciseTypeListening => 'Прослушайте и ответьте';

  @override
  String get exerciseTypeTranslation => 'Переведите фразу';

  @override
  String get exerciseTypeSpeaking => 'Произнесите вслух';

  @override
  String get placementPlayAudio => 'Прослушать';

  @override
  String get placementReplayAudio => 'Повторить запись';

  @override
  String get placementMicListen => 'Нажмите и произнесите';

  @override
  String get placementMicStop => 'Остановить запись';

  @override
  String get placementMicListeningStatus => 'Слушаем… произнесите фразу';

  @override
  String get placementMicUnavailableStatus =>
      'Микрофон недоступен — введите ответ текстом';

  @override
  String get placementMicRetryHint =>
      'Не удалось расслышать — попробуйте ещё раз или введите ответ ниже';

  @override
  String get placementSpeakingFallbackHint => 'Или введите фразу текстом';

  @override
  String get placementAnswerInputHint => 'Введите ваш ответ';

  @override
  String get placementWordOrderSelectedHint =>
      'Нажимайте на слова ниже, чтобы собрать фразу';

  @override
  String get placementMatchingPairsHint => 'Выберите пару по порядку';

  @override
  String get placementSubmitAnswer => 'Ответить';

  @override
  String get placementValidationAnswerEmpty => 'Введите или выберите ответ.';

  @override
  String get placementValidationAnswerTooLong =>
      'Ответ не должен превышать 500 символов.';

  @override
  String get placementCompletedTitle => 'Ваш стартовый уровень';

  @override
  String get placementCompletedSubtitle =>
      'Программа обучения настроена под ваши результаты.';

  @override
  String placementCompletedCountSummary(int count, int total) {
    return 'Отвечено на $count из $total';
  }

  @override
  String get placementCefrA1Title => 'A1 · Начальный';

  @override
  String get placementCefrA1Description =>
      'Знакомые базовые фразы и простые диалоги в повседневных ситуациях.';

  @override
  String get placementCefrA2Title => 'A2 · Элементарный';

  @override
  String get placementCefrA2Description =>
      'Понимание частых выражений и простое общение на знакомые темы.';

  @override
  String get placementCefrB1Title => 'B1 · Уверенный базовый';

  @override
  String get placementCefrB1Description =>
      'Понимаете главные мысли в повседневных темах и можете поддержать разговор.';

  @override
  String get placementCefrB2Title => 'B2 · Выше среднего';

  @override
  String get placementCefrB2Description =>
      'Свободное общение и понимание сложных текстов и аргументов.';

  @override
  String get placementCefrC1Title => 'C1 · Продвинутый';

  @override
  String get placementCefrC1Description =>
      'Гибкое и точное владение языком в работе, учёбе и сложных обсуждениях.';

  @override
  String get placementCefrC2Title => 'C2 · Профессиональный';

  @override
  String get placementCefrC2Description =>
      'Свободное понимание практически любого устного и письменного материала.';

  @override
  String get placementGoToLearn => 'Перейти к обучению';

  @override
  String get placementErrorTitle => 'Не удалось загрузить тест';

  @override
  String get learnStartLesson => 'Начать урок';

  @override
  String get learnHeartsEmptyTitle => 'Сердца закончились';

  @override
  String learnHeartsEmptyCountdown(String time) {
    return 'Следующее сердце через $time';
  }

  @override
  String get learnRefillHeartsButton => 'Восстановить за 100 кристаллов';

  @override
  String get learnGrammarSectionTitle => 'Темы и грамматика';

  @override
  String get learnGrammarEmpty =>
      'Темы грамматики появятся после загрузки программы.';

  @override
  String learnRefreshTopicHint(String topicTitle) {
    return 'Сначала лучше освежить: $topicTitle';
  }

  @override
  String get learnErrorTitle => 'Не удалось загрузить обучение';

  @override
  String learnHeartsValue(int current, int max) {
    return '$current/$max';
  }

  @override
  String learnStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дней',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String learnGemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кристаллов',
      many: '$count кристаллов',
      few: '$count кристалла',
      one: '$count кристалл',
    );
    return '$_temp0';
  }

  @override
  String get learnGemsLedgerTooltip => 'История кристаллов';

  @override
  String learnDailyGoalLabel(int earned, int goal) {
    return 'Цель дня: $earned из $goal XP';
  }

  @override
  String get lessonCloseTooltip => 'Выйти из урока';

  @override
  String get lessonExitDialogTitle => 'Выйти из урока?';

  @override
  String get lessonExitDialogBody =>
      'Текущий урок будет прерван. Вы сможете вернуться к нему позже.';

  @override
  String get lessonExitStay => 'Остаться';

  @override
  String get lessonExitLeave => 'Выйти';

  @override
  String get lessonErrorTitle => 'Не удалось загрузить урок';

  @override
  String lessonProgressLabel(int current, int total) {
    return 'Задание $current из $total';
  }

  @override
  String lessonComboBadge(int count) {
    return 'Серия $count';
  }

  @override
  String get lessonCheckAnswer => 'Проверить';

  @override
  String get lessonNextButton => 'Дальше';

  @override
  String get lessonContinueButton => 'Продолжить';

  @override
  String get lessonBackToLearn => 'Вернуться на главную';

  @override
  String get lessonFeedbackCorrect => 'Верно!';

  @override
  String get lessonTypoAcceptedHint =>
      'Почти точно — небольшая опечатка, ответ засчитан';

  @override
  String get lessonFeedbackWrong => 'Неверный ответ';

  @override
  String lessonCorrectAnswerLabel(String answer) {
    return 'Правильный ответ: $answer';
  }

  @override
  String lessonXpAwarded(int xp) {
    return '+$xp XP';
  }

  @override
  String get lessonSilenceRetryHint =>
      'Не удалось расслышать — попробуйте произнести ещё раз';

  @override
  String get lessonPlayAudioNormal => 'Прослушать';

  @override
  String get lessonPlayAudioSlow => 'Медленно';

  @override
  String get lessonMicRecord => 'Произнести';

  @override
  String get lessonMicStop => 'Остановить запись';

  @override
  String get lessonMicListeningStatus => 'Слушаем… произнесите фразу';

  @override
  String get lessonMicUnavailableStatus =>
      'Микрофон недоступен — введите ответ текстом';

  @override
  String get lessonSpeakingFallbackHint => 'Или введите фразу текстом';

  @override
  String get lessonDebugSilenceButton => 'Проверить тишину';

  @override
  String get lessonAnswerInputHint => 'Введите ваш ответ';

  @override
  String get lessonWordOrderHint =>
      'Нажимайте на слова ниже, чтобы собрать фразу';

  @override
  String get lessonWordOrderClear => 'Очистить';

  @override
  String get lessonMatchingPairsHint =>
      'Сопоставьте пары из левого и правого столбцов';

  @override
  String lessonMatchingPairsProgress(int matched, int total) {
    return 'Сопоставлено $matched из $total';
  }

  @override
  String get lessonFillBlankHint => 'Заполните пропуск или выберите вариант';

  @override
  String get lessonValidationAnswerEmpty => 'Введите или выберите ответ.';

  @override
  String get lessonValidationAnswerTooLong =>
      'Ответ не должен превышать 500 символов.';

  @override
  String get lessonGameOverTitle => 'Сердца закончились';

  @override
  String get lessonGameOverBody =>
      'Восстановите сердца за кристаллы, чтобы продолжить урок сейчас, или дождитесь восстановления.';

  @override
  String get lessonGameOverRefillButton =>
      'Восстановить 5 сердец за 100 кристаллов';

  @override
  String lessonGameOverCountdown(String time) {
    return 'Бесплатное продолжение через $time';
  }

  @override
  String get lessonGameOverContinueFree => 'Продолжить бесплатно';

  @override
  String get lessonCompletedTitle => 'Урок завершён';

  @override
  String get lessonCompletedSubtitle => 'Отличная работа! Прогресс сохранён.';

  @override
  String get lessonCompletedXpLabel => 'Опыт';

  @override
  String get lessonCompletedGemsLabel => 'Кристаллы';

  @override
  String get lessonCompletedAccuracyLabel => 'Точность';

  @override
  String lessonCompletedXpValue(int count) {
    return '+$count XP';
  }

  @override
  String lessonCompletedGemsValue(int count) {
    return '+$count';
  }

  @override
  String lessonCompletedAccuracyValue(int percent) {
    return '$percent%';
  }

  @override
  String get vocabFilterDue => 'К повторению';

  @override
  String get vocabFilterAll => 'Все';

  @override
  String get vocabFilterHard => 'Сложные';

  @override
  String get vocabAddWordTooltip => 'Добавить слово';

  @override
  String get vocabAddWordTitle => 'Добавить слово';

  @override
  String get vocabWordLabel => 'Слово на английском';

  @override
  String get vocabWordHint => 'Например, journey';

  @override
  String get vocabTranslationLabel => 'Перевод';

  @override
  String get vocabTranslationHint => 'Например, путешествие';

  @override
  String get vocabSaveButton => 'Сохранить';

  @override
  String get vocabValidationWordEmpty => 'Введите слово.';

  @override
  String get vocabValidationWordTooLong =>
      'Слово не должно превышать 120 символов.';

  @override
  String get vocabValidationTranslationEmpty => 'Введите перевод.';

  @override
  String get vocabValidationTranslationTooLong =>
      'Перевод не должен превышать 200 символов.';

  @override
  String vocabReviewNowCta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Повторить сейчас ($count слов)',
      many: 'Повторить сейчас ($count слов)',
      few: 'Повторить сейчас ($count слова)',
      one: 'Повторить сейчас ($count слово)',
    );
    return '$_temp0';
  }

  @override
  String get vocabStatusHard => 'Сложное';

  @override
  String get vocabStatusNew => 'Новое';

  @override
  String get vocabStatusMastered => 'Закреплено';

  @override
  String get vocabStatusLearning => 'Повторяется';

  @override
  String get vocabEmptyAll =>
      'Словарь пока пуст. Добавьте первое слово, чтобы начать повторение.';

  @override
  String get vocabEmptyDue => 'Все слова повторены на сегодня.';

  @override
  String get vocabEmptyHard => 'Сложных слов пока нет.';

  @override
  String get vocabErrorTitle => 'Не удалось загрузить словарь';

  @override
  String get vocabReviewCloseTooltip => 'Закрыть повторение';

  @override
  String vocabReviewProgress(int current, int total) {
    return '$current из $total';
  }

  @override
  String get vocabReviewShowTranslation => 'Показать перевод';

  @override
  String get vocabReviewRateAgain => 'Не помню';

  @override
  String get vocabReviewRateHard => 'Трудно';

  @override
  String get vocabReviewRateGood => 'Хорошо';

  @override
  String get vocabReviewRateEasy => 'Легко';

  @override
  String get vocabReviewCompletedTitle => 'Повторение завершено';

  @override
  String vocabReviewCompletedSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Повторено $count слов',
      many: 'Повторено $count слов',
      few: 'Повторено $count слова',
      one: 'Повторено $count слово',
    );
    return '$_temp0';
  }

  @override
  String get vocabReviewBackToVocab => 'Вернуться в словарь';

  @override
  String get vocabReviewEmptyTitle => 'На сегодня всё повторено';

  @override
  String get vocabReviewEmptyBody =>
      'Новые слова для повторения появятся по расписанию.';

  @override
  String get leagueQuestsSectionTitle => 'Ежедневные задания';

  @override
  String get leagueQuestsEmpty => 'На сегодня заданий пока нет.';

  @override
  String questEarnXp(int target) {
    return 'Заработать $target XP';
  }

  @override
  String questCompleteLessons(int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: 'Пройти $target уроков',
      many: 'Пройти $target уроков',
      few: 'Пройти $target урока',
      one: 'Пройти $target урок',
    );
    return '$_temp0';
  }

  @override
  String questPerfectAnswers(int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: 'Дать $target точных ответов',
      many: 'Дать $target точных ответов',
      few: 'Дать $target точных ответа',
      one: 'Дать $target точный ответ',
    );
    return '$_temp0';
  }

  @override
  String questSpeakWords(int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: 'Выполнить $target устных заданий',
      many: 'Выполнить $target устных заданий',
      few: 'Выполнить $target устных задания',
      one: 'Выполнить $target устное задание',
    );
    return '$_temp0';
  }

  @override
  String questProgressCount(int current, int target) {
    return '$current из $target';
  }

  @override
  String get questCompletedBadge => 'Выполнено';

  @override
  String get leagueSectionTitle => 'Недельная лига';

  @override
  String get leagueTierBronze => 'Бронзовая лига';

  @override
  String get leagueTierSilver => 'Серебряная лига';

  @override
  String get leagueTierGold => 'Золотая лига';

  @override
  String get leagueTierSapphire => 'Сапфировая лига';

  @override
  String get leagueTierRuby => 'Рубиновая лига';

  @override
  String get leagueTierEmerald => 'Изумрудная лига';

  @override
  String get leagueTierAmethyst => 'Аметистовая лига';

  @override
  String get leagueTierPearl => 'Жемчужная лига';

  @override
  String get leagueTierObsidian => 'Обсидиановая лига';

  @override
  String get leagueTierDiamond => 'Алмазная лига';

  @override
  String leagueEndsInDaysHours(int days, int hours) {
    return 'До конца недели: $days д $hours ч';
  }

  @override
  String leagueEndsInHoursMinutes(int hours, int minutes) {
    return 'До конца недели: $hours ч $minutes мин';
  }

  @override
  String get leagueEndedLabel => 'Недельный цикл завершается';

  @override
  String get leagueZonePromotion => 'Зона повышения';

  @override
  String get leagueZoneSafe => 'Сохранение лиги';

  @override
  String get leagueZoneRelegation => 'Зона понижения';

  @override
  String get leagueUnavailableMessage =>
      'Пройдите первый урок на этой неделе, чтобы попасть в таблицу лиги.';

  @override
  String leagueXpValue(String xp) {
    return '$xp XP';
  }

  @override
  String get leagueShopSectionTitle => 'Магазин';

  @override
  String get leagueShopHeartsTitle => 'Восстановить 5 сердец';

  @override
  String get leagueShopHeartsSubtitle => 'Пополнить запас сердец до максимума';

  @override
  String get leagueShopHeartsFull => 'Запас полон';

  @override
  String get leagueShopFreezeTitle => 'Заморозка ударного режима';

  @override
  String leagueShopFreezeSubtitle(int count) {
    return 'Сохранит серию дней, если вы пропустите день (в запасе: $count из 2)';
  }

  @override
  String get leagueShopFreezeMax => 'Максимум 2';

  @override
  String get leagueErrorTitle => 'Не удалось загрузить лигу и задания';

  @override
  String get profileDirectionLabel => 'Русский → Английский';

  @override
  String get profileLevelSectionTitle => 'Уровень владения';

  @override
  String profileLevelBandProgress(String nextLevel) {
    return 'До уровня $nextLevel';
  }

  @override
  String get profileLevelMaxReached => 'Максимальный уровень достигнут';

  @override
  String get profileRetakePlacement => 'Пройти тест уровня заново';

  @override
  String get profileCurrentStreakLabel => 'Текущая серия';

  @override
  String get profileLongestStreakLabel => 'Лучший результат';

  @override
  String get profileFreezesLabel => 'Заморозки';

  @override
  String profileFreezesValue(int count) {
    return '$count из 2';
  }

  @override
  String get profileSettingsSectionTitle => 'Кристаллы и настройки';

  @override
  String get profileDailyGoalTitle => 'Дневная цель XP';

  @override
  String profileDailyGoalOption(int xp) {
    return '$xp XP';
  }

  @override
  String get profileInterestsTitle => 'Темы интересов';

  @override
  String get profileInterestsEmpty => 'Темы не выбраны';

  @override
  String get profileAccountSectionTitle => 'Аккаунт';

  @override
  String get profileLogoutAction => 'Выйти из аккаунта';

  @override
  String get profileLogoutDialogTitle => 'Выйти из аккаунта?';

  @override
  String get profileLogoutDialogBody =>
      'Локальные данные на этом устройстве будут очищены. Вы сможете снова войти позже.';

  @override
  String get profileLogoutConfirm => 'Выйти';

  @override
  String get profileDeleteAction => 'Удалить аккаунт';

  @override
  String get profileDeleteDialogTitle => 'Удалить аккаунт навсегда?';

  @override
  String get profileDeleteDialogBody =>
      'Весь прогресс, словарь и история будут безвозвратно удалены. Это действие нельзя отменить.';

  @override
  String get profileDeleteConfirm => 'Удалить';

  @override
  String get profileCancelAction => 'Отмена';

  @override
  String get profileErrorTitle => 'Не удалось загрузить профиль';

  @override
  String get ledgerBalanceLabel => 'Текущий баланс';

  @override
  String get ledgerEmptyMessage => 'Операций с кристаллами пока нет.';

  @override
  String get ledgerLoadMore => 'Показать ещё';

  @override
  String get ledgerErrorTitle => 'Не удалось загрузить историю';

  @override
  String get ledgerOpLessonReward => 'Награда за урок';

  @override
  String get ledgerOpQuestReward => 'Награда за ежедневное задание';

  @override
  String get ledgerOpShopHeartRefill => 'Восстановление сердец';

  @override
  String get ledgerOpShopStreakFreeze => 'Заморозка ударного режима';

  @override
  String get ledgerOpStreakFreezeConsumed => 'Сработала заморозка серии';

  @override
  String get ledgerOpOfflineSync => 'Синхронизация офлайн-прогресса';

  @override
  String get ledgerOpAdminAdjustment => 'Корректировка баланса';

  @override
  String ledgerDateWithTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String lessonFeedbackTypoDetail(String matched) {
    return 'Засчитано с опечаткой. Правильный вариант: $matched';
  }

  @override
  String lessonFeedbackExpectedAnswer(String expected) {
    return 'Правильный ответ: $expected';
  }

  @override
  String get lessonFeedbackPronunciationAccepted => 'Произношение засчитано!';

  @override
  String lessonFeedbackPronunciationBelow(String expected) {
    return 'Произнесите чётче: $expected';
  }

  @override
  String get learnHeartsUnlimited => 'Безлимит';

  @override
  String get learnPresetsSectionTitle => 'Подборки по темам';

  @override
  String learnPresetDurationMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get learnLongReadingCardTitle => 'Углублённое чтение';

  @override
  String get learnLongReadingCardSubtitle =>
      'Длинные тексты на английском с вопросами и разбором ответов.';

  @override
  String get learnLongReadingCardButton => 'Выбрать текст';

  @override
  String get questClaimedBadge => 'Получено';

  @override
  String leagueQuestClaimButton(int gems) {
    return 'Забрать +$gems';
  }

  @override
  String get profileSessionModeTitle => 'Формат занятий';

  @override
  String get profileSessionModeAuto => 'Автовыбор';

  @override
  String get profileSessionModeMicro => 'Короткие уроки';

  @override
  String get profileSessionModeReading => 'Длинное чтение';

  @override
  String ledgerXpDelta(String delta) {
    return '$delta XP';
  }

  @override
  String ledgerFreezeDelta(String delta) {
    return 'Заморозка: $delta';
  }

  @override
  String get readingListTitle => 'Чтение текстов';

  @override
  String get readingListEmpty => 'Тексты по выбранной теме пока недоступны.';

  @override
  String get readingListErrorTitle => 'Не удалось загрузить тексты';

  @override
  String readingPassageMeta(int minutes, int words, int questions) {
    String _temp0 = intl.Intl.pluralLogic(
      words,
      locale: localeName,
      other: '$words слов',
      many: '$words слов',
      few: '$words слова',
      one: '$words слово',
    );
    String _temp1 = intl.Intl.pluralLogic(
      questions,
      locale: localeName,
      other: '$questions вопросов',
      many: '$questions вопросов',
      few: '$questions вопроса',
      one: '$questions вопрос',
    );
    return '$minutes мин · $_temp0 · $_temp1';
  }

  @override
  String get readingStartButton => 'Начать чтение';

  @override
  String get readingTabPassage => 'Текст';

  @override
  String get readingTabQuestions => 'Вопросы';

  @override
  String get readingSubmitButton => 'Проверить ответы';

  @override
  String get readingSubmittedTitle => 'Чтение завершено';

  @override
  String readingScoreSummary(int correct, int total) {
    return 'Верно: $correct из $total';
  }

  @override
  String readingRewardsSummary(int xp, int gems) {
    return '+$xp XP · +$gems кристаллов';
  }

  @override
  String get readingAnswerHint => 'Введите ответ';

  @override
  String readingCorrectAnswerLabel(String answer) {
    return 'Верный ответ: $answer';
  }

  @override
  String get readingExplanationLabel => 'Пояснение';

  @override
  String readingLocationLabel(String location) {
    return 'Фрагмент: $location';
  }

  @override
  String get readingFilterAll => 'Все темы';

  @override
  String get readingDoneButton => 'Готово';

  @override
  String get readingErrorTitle => 'Не удалось открыть текст';

  @override
  String get readingBackTooltip => 'Назад';

  @override
  String readingAnsweredCount(int answered, int total) {
    return '$answered из $total';
  }

  @override
  String get authInterestTechnology => 'Технологии';

  @override
  String get vocabReviewGuideTitle => 'Как повторять слова';

  @override
  String get vocabReviewGuideTapBody =>
      'Нажмите на карточку, чтобы открыть перевод и пример в контексте.';

  @override
  String get vocabReviewGuideRateBody =>
      'Оцените, насколько легко вспомнили слово, или свайпните карточку влево (не помню) и вправо (помню) — так расписание подстроится под вас.';

  @override
  String get vocabReviewGuideClose => 'Понятно';

  @override
  String get vocabReviewHelpTooltip => 'Подсказка';

  @override
  String get profileDeleteDisclaimer =>
      'Аккаунт и весь прогресс будут удалены без возможности восстановления.';

  @override
  String get weekDayMon => 'Пн';

  @override
  String get weekDayTue => 'Вт';

  @override
  String get weekDayWed => 'Ср';

  @override
  String get weekDayThu => 'Чт';

  @override
  String get weekDayFri => 'Пт';

  @override
  String get weekDaySat => 'Сб';

  @override
  String get weekDaySun => 'Вс';

  @override
  String get learnHeroHeadlinePrefix => 'Ежедневный ';

  @override
  String get learnHeroHeadlineAccent => 'урок';

  @override
  String learnStreakDaysSuffix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'дней',
      many: 'дней',
      few: 'дня',
      one: 'день',
    );
    return '$_temp0';
  }

  @override
  String get leagueRotatingLine1 => 'задания на сегодня';

  @override
  String get leagueRotatingLine2 => 'гонка недели';

  @override
  String get leagueRotatingLine3 => 'награды и запасы';

  @override
  String get vocabNoContextHint => 'Пример появится после повторения в уроке';

  @override
  String get onboardingSlide1Title => 'Учи язык в своём\nритме';

  @override
  String get onboardingSlide1Subtitle =>
      'Подбираем слова и грамматику под ваш уровень и интересы';

  @override
  String get onboardingSlide2Title => 'Видимый прогресс\nкаждый день';

  @override
  String get onboardingSlide2Subtitle =>
      'Короткие уроки, повторение слов и углублённое чтение';

  @override
  String get onboardingSlide3Title => 'Живая речь\nи понимание';

  @override
  String get onboardingSlide3Subtitle =>
      'Тренируйте аудирование, произношение и живой контекст';

  @override
  String get onboardingNextButton => 'Далее';

  @override
  String get onboardingStartButton => 'Начать';

  @override
  String get onboardingSkipButton => 'Пропустить';

  @override
  String get onboardingHaveAccountPrompt => 'Уже есть аккаунт?';

  @override
  String get onboardingSignInAction => 'Войти';

  @override
  String get learnHabitPromoTitle => 'Привычка без перегрузки';

  @override
  String get learnHabitPromoBody =>
      'Один короткий урок в день собирает устойчивый ритм и укрепляет память.';

  @override
  String get learnHabitPromoCta => 'Заниматься сейчас';

  @override
  String get learnRecentSectionTitle => 'Недавние уроки';

  @override
  String learnRecentLessonMeta(String when, int xp) {
    return '$when · +$xp XP';
  }

  @override
  String get learnRecentLessonFallbackTitle => 'Ежедневный урок';

  @override
  String get readingStatusInProgress => 'В процессе';

  @override
  String readingStatusCompleted(int percent) {
    return 'Пройдено · $percent%';
  }

  @override
  String get readingContinueButton => 'Продолжить чтение';

  @override
  String get readingRetryButton => 'Пройти снова';

  @override
  String get learnShareProgress => 'Поделиться';

  @override
  String get learnShareCopied => 'Прогресс скопирован';

  @override
  String get leagueAmbientBubble1 => 'Так держать!';

  @override
  String get leagueAmbientBubble2 => 'Отличная серия';

  @override
  String get leagueAmbientBubble3 => 'Вперёд к цели';

  @override
  String get startupConfigErrorTitle => 'Не удалось запустить приложение';

  @override
  String get startupConfigErrorBody =>
      'Сборка не настроена для подключения к серверу. Переустановите официальную версию или свяжитесь с поддержкой.';

  @override
  String get lessonMicPermissionDeniedHint =>
      'Разрешите доступ к микрофону, чтобы записать произношение. Вы также можете ввести фразу вручную ниже.';

  @override
  String get lessonMicPermissionPermanentlyDeniedHint =>
      'Доступ к микрофону отключён в настройках устройства. Откройте настройки приложения или введите фразу вручную.';

  @override
  String get lessonMicOpenSettingsButton => 'Открыть настройки';

  @override
  String get lessonCantSpeakNow => 'Не могу сейчас говорить';

  @override
  String get lessonCantListenNow => 'Не могу сейчас слушать';

  @override
  String get lessonShowAudioText => 'Показать текст';

  @override
  String get placementSkipTypeDialogTitle => 'Лучше пройти тест целиком';

  @override
  String get placementSkipTypeSpeakingBody =>
      'Входной тест точнее определяет уровень, когда вы отвечаете голосом. Если сейчас неудобно говорить, мы заменим задания с микрофоном до конца теста.';

  @override
  String get placementSkipTypeListeningBody =>
      'Входной тест точнее определяет уровень, когда в нём есть аудирование. Если сейчас неудобно слушать, мы заменим задания со звуком до конца теста.';

  @override
  String get placementSkipTypeCancel => 'Оставить';

  @override
  String get placementSkipTypeConfirm => 'Заменить задания';

  @override
  String placementSkipTypeConfirmCountdown(int seconds) {
    return 'Заменить ($seconds с)';
  }

  @override
  String get ttsModelSystemShort => 'Android TTS';

  @override
  String get ttsModelNeuralShort => 'Phonon 31M';

  @override
  String ttsModelDownloading(int percent) {
    return 'Загрузка модели · $percent%';
  }

  @override
  String get ttsModelUnavailable =>
      'Не удалось загрузить или запустить нейросеть озвучки';

  @override
  String get lessonReadAloudHeading => 'Прочитайте вслух';

  @override
  String get lessonArrangeWordsHeading => 'Составьте фразу из слов';

  @override
  String get lessonPlayAudioSlowSpeed => '0.6×';

  @override
  String get profileHapticsTitle => 'Виброотклик';

  @override
  String get vocabSpeakTooltip => 'Озвучить слово';

  @override
  String get learnRefillConfirmTitle => 'Восстановить сердца?';

  @override
  String get learnRefillConfirmBody =>
      'Будет списано 100 кристаллов. Запас сердец пополнится до 5.';

  @override
  String get learnRefillConfirmAction => 'Восстановить';

  @override
  String get learnRefillCancelAction => 'Отмена';

  @override
  String get learnPracticeVocabForHeart => 'Повторить словарь (+1 сердце)';

  @override
  String learnGrammarLessonTitle(String title) {
    return 'Тренировка темы: $title';
  }

  @override
  String get learnGrammarTapHint => 'Нажмите, чтобы отработать тему';

  @override
  String get vocabReviewSuggestedBadge => 'Подходит по времени';

  @override
  String get vocabReviewRequeuedNotice => 'Вернём эту карточку в конце сессии';

  @override
  String vocabReviewXpEarned(int xp) {
    return '+$xp XP за повторение';
  }

  @override
  String get vocabReviewHeartRestored =>
      '+1 сердце восстановлено за практику словаря!';

  @override
  String vocabReviewHeartProgress(int done, int target) {
    return 'До +1 сердца: $done из $target';
  }

  @override
  String get vocabContextLabel => 'Контекст';

  @override
  String get vocabContextPlaceholder => 'Предложение из текста (необязательно)';

  @override
  String get readingTapWordHint =>
      'Нажмите на любое слово в тексте, чтобы сохранить его в словарь';

  @override
  String get readingSaveWordTitle => 'Сохранить слово';

  @override
  String readingWordSavedNotice(String word) {
    return 'Слово «$word» добавлено в словарь';
  }

  @override
  String get readingPlayParagraph => 'Озвучить абзац';

  @override
  String get readingStopAudio => 'Остановить озвучку';

  @override
  String get readingOfflineBadge => 'Доступно оффлайн';

  @override
  String get readingOfflineSubmittedNotice =>
      'Результат сохранён локально и синхронизируется при появлении сети';

  @override
  String get profileVoiceSectionTitle => 'Озвучка и оффлайн-голос';

  @override
  String profileVoiceStatusReady(String sizeMb) {
    return 'Оффлайн-голос готов ($sizeMb МБ)';
  }

  @override
  String get profileVoiceStatusMissing =>
      'Оффлайн-голос не загружен (используется системный)';

  @override
  String profileVoiceStatusDownloading(int percent) {
    return 'Загрузка голоса: $percent%';
  }

  @override
  String get profileVoiceWifiOnlyTitle => 'Загружать голос только по Wi-Fi';

  @override
  String get profileVoiceDownloadAction => 'Скачать голос';

  @override
  String get profileVoiceDeleteAction => 'Удалить кеш голоса';

  @override
  String get profileOfflineSectionTitle => 'Оффлайн-режим';

  @override
  String profileOfflinePackSummary(int exercises, int passages) {
    return 'Сохранено локально: $exercises заданий, $passages текстов';
  }

  @override
  String get profileOfflinePackRefresh => 'Обновить оффлайн-пак';

  @override
  String get profileOfflinePackUpdating => 'Загружаем оффлайн-пак…';

  @override
  String get profileOfflinePackUpdated => 'Оффлайн-пак обновлён';

  @override
  String get profileNotificationsTitle => 'Напоминания о занятиях';

  @override
  String get profileNotificationsSubtitle =>
      'Уведомления о серии и словах к повторению';

  @override
  String get profileOfflineAudioTitle => 'Озвучка и оффлайн';

  @override
  String get profileOfflineAudioReady => 'Готово';

  @override
  String get lessonOfflineBanner =>
      'Оффлайн-урок: прогресс синхронизируется при появлении сети';

  @override
  String syncOfflinePackAvailable(int exercises, int passages) {
    return 'Без сети · доступно $exercises заданий и $passages текстов';
  }

  @override
  String get vocabSuggestionsTitle => 'Варианты перевода';

  @override
  String get vocabSuggestionsSearching => 'Подбираем значения…';

  @override
  String get vocabSuggestionsMoreOnline => 'Найти ещё онлайн';

  @override
  String get vocabSuggestionsEmpty =>
      'Не нашли готовых вариантов — введите свой перевод';

  @override
  String vocabSuggestionsLemmaHint(String lemma) {
    return 'Базовая форма: $lemma';
  }

  @override
  String get vocabPosNoun => 'сущ.';

  @override
  String get vocabPosVerb => 'гл.';

  @override
  String get vocabPosAdj => 'прил.';

  @override
  String get vocabPosAdv => 'нареч.';

  @override
  String get vocabPosPrep => 'предл.';

  @override
  String get vocabPosConj => 'союз';

  @override
  String get vocabPosPron => 'мест.';

  @override
  String get vocabPosPhrase => 'фраза';

  @override
  String get vocabSearchHint => 'Поиск по словам и переводу';

  @override
  String get vocabSearchEmpty => 'По запросу ничего не найдено';

  @override
  String get vocabEditAction => 'Изменить';

  @override
  String get vocabEditWordTitle => 'Редактировать слово';

  @override
  String get vocabDeleteAction => 'Удалить';

  @override
  String get vocabDeleteConfirmTitle => 'Удалить слово?';

  @override
  String vocabDeleteConfirmBody(String word) {
    return 'Слово «$word» и его история повторений будут удалены.';
  }

  @override
  String get readingEmptySubmitTitle => 'Отправить без ответов?';

  @override
  String get readingEmptySubmitBody =>
      'Вы пока не ответили ни на один вопрос. Всё равно завершить проверку?';

  @override
  String get readingEmptySubmitConfirm => 'Отправить';

  @override
  String readingReviewYourAnswer(String answer) {
    return 'Ваш ответ: $answer';
  }

  @override
  String get readingReviewNoAnswer => 'Нет ответа';

  @override
  String readingReviewExpectedAnswer(String answer) {
    return 'Правильный ответ: $answer';
  }

  @override
  String get readingCustomImportCardTitle => 'Свой текст';

  @override
  String get readingCustomImportCardSubtitle =>
      'Вставьте статью, письмо или песню — тапайте по словам и слушайте абзацы';

  @override
  String get readingCustomPageTitle => 'Свой текст';

  @override
  String get readingCustomTitleHint => 'Название текста (необязательно)';

  @override
  String get readingCustomBodyHint =>
      'Вставьте английский текст сюда или отправьте его через «Поделиться» из любого приложения…';

  @override
  String get readingCustomPasteButton => 'Вставить';

  @override
  String get readingCustomClearButton => 'Очистить';

  @override
  String get readingCustomStartReadingButton => 'Открыть для чтения';

  @override
  String get readingCustomEditButton => 'Изменить текст';

  @override
  String get readingCustomRecentTitle => 'Недавние тексты';

  @override
  String get readingCustomEmptyTextError =>
      'Введите или вставьте текст на английском';

  @override
  String readingCustomWordCount(int count) {
    return '$count слов';
  }

  @override
  String get readingCustomUntitled => 'Без названия';

  @override
  String get readingCustomDeleteAction => 'Удалить текст';

  @override
  String get vocabPacksRowTitle => 'Наборы слов';

  @override
  String get vocabPacksRowSubtitle => 'Готовые подборки по темам в один тап';

  @override
  String get vocabPacksPageTitle => 'Наборы слов';

  @override
  String get vocabPacksPageSubtitle =>
      'Выберите тему и отметьте слова, которые хотите выучить';

  @override
  String vocabPacksWordCount(int count) {
    return '$count слов';
  }

  @override
  String get vocabPacksSelectAll => 'Выбрать все';

  @override
  String get vocabPacksDeselectAll => 'Снять выбор';

  @override
  String get vocabPacksAlreadySaved => 'Уже в словаре';

  @override
  String vocabPacksAddSelectedAction(int count) {
    return 'Добавить в словарь ($count)';
  }

  @override
  String get vocabPacksAllSavedLabel => 'Все слова уже в словаре';

  @override
  String vocabPacksAddedNotice(int count) {
    return 'Добавлено в словарь: $count';
  }

  @override
  String get vocabPackTravelTitle => 'Аэропорт и путешествия';

  @override
  String get vocabPackTravelDesc =>
      'Билеты, пересадки, отель и общение в поездке';

  @override
  String get vocabPackItTitle => 'IT и собеседование';

  @override
  String get vocabPackItDesc => 'Рабочие задачи, обсуждение решений и интервью';

  @override
  String get vocabPackPhrasalTitle => 'Повседневные фразовые глаголы';

  @override
  String get vocabPackPhrasalDesc =>
      'Живые связки, которые звучат в речи каждый день';

  @override
  String get vocabPackFalseFriendsTitle => 'Ложные друзья переводчика';

  @override
  String get vocabPackFalseFriendsDesc =>
      'Знакомые на вид слова с неожиданным значением';

  @override
  String get vocabPackWorkTitle => 'Работа и переписка';

  @override
  String get vocabPackWorkDesc =>
      'Деловые письма, созвоны, дедлайны и договорённости';

  @override
  String get vocabPackSpokenTitle => 'Живая разговорная речь';

  @override
  String get vocabPackSpokenDesc =>
      'Реакции, связки и точные выражения для свободной речи';

  @override
  String get profileStatsRowTitle => 'Мой прогресс';

  @override
  String profileStatsRowSubtitle(String level, int streak, int words) {
    return '$level · серия $streak дн. · $words слов';
  }

  @override
  String get progressStatsTitle => 'Мой прогресс';

  @override
  String get progressStatsPeriod30d => '30 дн';

  @override
  String get progressStatsPeriod90d => '90 дн';

  @override
  String get progressStatsPeriodAll => 'Всё';

  @override
  String get progressStatsLevelLabel => 'Текущий уровень';

  @override
  String get progressStatsTotalXpLabel => 'Всего XP';

  @override
  String get progressStatsCurrentStreakLabel => 'Текущая серия';

  @override
  String get progressStatsBestStreakLabel => 'Лучшая серия';

  @override
  String get progressStatsHeatmapTitle => 'Активность';

  @override
  String progressStatsHeatmapSubtitle(int days) {
    return 'Активных дней: $days';
  }

  @override
  String get progressStatsHeatmapLess => 'Меньше';

  @override
  String get progressStatsHeatmapMore => 'Больше';

  @override
  String get progressStatsVocabTitle => 'Рост словаря';

  @override
  String progressStatsVocabTotal(int count) {
    return '$count слов';
  }

  @override
  String get progressStatsVocabMastered => 'Закреплено';

  @override
  String get progressStatsVocabLearning => 'В повторении';

  @override
  String get progressStatsVocabNew => 'Новые';

  @override
  String progressStatsVocabDue(int count) {
    return 'К повторению сегодня: $count';
  }

  @override
  String get progressStatsSkillsTitle => 'Карта навыков';

  @override
  String get progressStatsSkillGrammar => 'Грамматика';

  @override
  String get progressStatsSkillVocab => 'Словарь';

  @override
  String get progressStatsSkillReading => 'Чтение';

  @override
  String get progressStatsSkillListening => 'Аудирование';

  @override
  String get progressStatsSkillSpeaking => 'Речь';

  @override
  String get progressStatsEmptyHint =>
      'Пройдите первый урок или добавьте слова, чтобы здесь появилась динамика';

  @override
  String get profileWidgetRowTitle => 'Виджет на главный экран';

  @override
  String get profileWidgetRowSubtitle =>
      'Серия, дневная цель и быстрый старт урока';

  @override
  String get profileWidgetPinnedNotice =>
      'Запрос на добавление виджета отправлен';

  @override
  String get profileWidgetUnsupportedNotice =>
      'Добавьте виджет «Языковед» через меню виджетов на рабочем столе';

  @override
  String externalWordsSyncedNotice(int count) {
    return 'Добавлено из меню выделения: $count';
  }

  @override
  String get authTryGuestLessonButton => 'Попробовать урок без регистрации';

  @override
  String authGuestTrialCompletedBanner(int xp, String level) {
    return 'Пробный урок пройден (+$xp XP, ориентир $level). Войдите, чтобы сохранить результат.';
  }

  @override
  String get trialBadgeLabel => 'ПРОБНЫЙ УРОК';

  @override
  String trialStepCounter(int current, int total) {
    return 'Задание $current из $total';
  }

  @override
  String get trialCheckAction => 'Проверить';

  @override
  String get trialContinueAction => 'Далее';

  @override
  String get trialCorrectTitle => 'Верно!';

  @override
  String get trialTypoTitle => 'Почти идеально — есть небольшая опечатка';

  @override
  String get trialIncorrectTitle => 'Не совсем так';

  @override
  String trialCorrectAnswerLabel(String answer) {
    return 'Правильный вариант: $answer';
  }

  @override
  String get trialCompletedTitle => 'Отличное начало';

  @override
  String get trialCompletedSubtitle =>
      'Вы прошли пробный урок. Войдите в аккаунт, чтобы продолжить обучение и не потерять прогресс.';

  @override
  String get trialAccuracyMetric => 'Точность';

  @override
  String get trialEstimatedLevelMetric => 'Ориентир';

  @override
  String get trialXpMetric => 'Опыт';

  @override
  String get trialSaveProgressCta => 'Сохранить прогресс';

  @override
  String get trialBackToAuthAction => 'Вернуться ко входу';

  @override
  String get vocabExportTooltip => 'Экспорт словаря';

  @override
  String get vocabExportSheetTitle => 'Экспорт словаря';

  @override
  String vocabExportSheetSubtitle(int count) {
    return 'Сохраните $count слов в удобном формате';
  }

  @override
  String get vocabExportCsvTitle => 'Таблица CSV';

  @override
  String get vocabExportCsvSubtitle =>
      'Открывается в Excel, Google Sheets и Numbers';

  @override
  String get vocabExportAnkiTitle => 'Колода Anki (.tsv)';

  @override
  String get vocabExportAnkiSubtitle =>
      'Готовый файл для импорта в Anki и AnkiDroid';

  @override
  String get vocabExportSuccessNotice => 'Файл готов к отправке';

  @override
  String get vocabExportFailedNotice => 'Не удалось экспортировать словарь';

  @override
  String get reportContentTooltip => 'Сообщить об ошибке';

  @override
  String get reportContentSheetTitle => 'Сообщить об ошибке';

  @override
  String get reportContentSheetSubtitle =>
      'Подскажите, что не так с этим заданием — мы исправим';

  @override
  String get reportReasonTypo => 'Опечатка в тексте';

  @override
  String get reportReasonWrongAnswer => 'Неверный правильный ответ';

  @override
  String get reportReasonAudio => 'Проблема с озвучкой';

  @override
  String get reportReasonUnclear => 'Непонятная формулировка';

  @override
  String get reportReasonOther => 'Другое';

  @override
  String get reportCommentHint => 'Комментарий (необязательно)';

  @override
  String get reportSubmitAction => 'Отправить';

  @override
  String get reportSubmittedNotice => 'Спасибо! Сообщение отправлено';
}
