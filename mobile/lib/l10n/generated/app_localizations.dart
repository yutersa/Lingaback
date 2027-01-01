import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// Название приложения
  ///
  /// In ru, this message translates to:
  /// **'Языковед'**
  String get appTitle;

  /// No description provided for @navLearn.
  ///
  /// In ru, this message translates to:
  /// **'Обучение'**
  String get navLearn;

  /// No description provided for @navVocab.
  ///
  /// In ru, this message translates to:
  /// **'Словарь'**
  String get navVocab;

  /// No description provided for @navLeague.
  ///
  /// In ru, this message translates to:
  /// **'Лига и квесты'**
  String get navLeague;

  /// No description provided for @navProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get navProfile;

  /// No description provided for @authTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход и регистрация'**
  String get authTitle;

  /// No description provided for @authSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Войдите или создайте аккаунт, чтобы сохранять прогресс'**
  String get authSubtitle;

  /// No description provided for @placementTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тест на определение уровня'**
  String get placementTitle;

  /// No description provided for @placementSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Быстрый подбор заданий под ваши знания'**
  String get placementSubtitle;

  /// No description provided for @learnTitle.
  ///
  /// In ru, this message translates to:
  /// **'Обучение'**
  String get learnTitle;

  /// No description provided for @learnSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневные уроки и темы грамматики'**
  String get learnSubtitle;

  /// No description provided for @lessonTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневный урок'**
  String get lessonTitle;

  /// No description provided for @lessonSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'7 заданий по вашему уровню'**
  String get lessonSubtitle;

  /// No description provided for @vocabTitle.
  ///
  /// In ru, this message translates to:
  /// **'Словарь'**
  String get vocabTitle;

  /// No description provided for @vocabSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Личный словарь и интервальное повторение слов'**
  String get vocabSubtitle;

  /// No description provided for @vocabReviewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Повторение слов'**
  String get vocabReviewTitle;

  /// No description provided for @vocabReviewSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Карточки для закрепления изученных слов'**
  String get vocabReviewSubtitle;

  /// No description provided for @leagueTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лига и квесты'**
  String get leagueTitle;

  /// No description provided for @leagueSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневные задания, недельная лига и магазин'**
  String get leagueSubtitle;

  /// No description provided for @profileTitle.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Уровень владения, ударный режим и настройки'**
  String get profileSubtitle;

  /// No description provided for @profileLedgerTitle.
  ///
  /// In ru, this message translates to:
  /// **'История кристаллов'**
  String get profileLedgerTitle;

  /// No description provided for @profileLedgerSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Все начисления и списания кристаллов'**
  String get profileLedgerSubtitle;

  /// No description provided for @actionClose.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get actionClose;

  /// No description provided for @actionRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get actionRetry;

  /// No description provided for @offlineBannerText.
  ///
  /// In ru, this message translates to:
  /// **'Нет сети · прогресс сохраняется на устройстве'**
  String get offlineBannerText;

  /// No description provided for @syncingBannerText.
  ///
  /// In ru, this message translates to:
  /// **'Отправляем сохранённый прогресс…'**
  String get syncingBannerText;

  /// No description provided for @errorGeneric.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось выполнить запрос. Попробуйте ещё раз.'**
  String get errorGeneric;

  /// No description provided for @errorNetworkOffline.
  ///
  /// In ru, this message translates to:
  /// **'Нет подключения к интернету. Проверьте сеть.'**
  String get errorNetworkOffline;

  /// No description provided for @errorSessionExpired.
  ///
  /// In ru, this message translates to:
  /// **'Сессия завершена. Войдите в аккаунт снова.'**
  String get errorSessionExpired;

  /// No description provided for @dateToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get dateToday;

  /// No description provided for @dateTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get dateTomorrow;

  /// No description provided for @dateYesterday.
  ///
  /// In ru, this message translates to:
  /// **'Вчера'**
  String get dateYesterday;

  /// No description provided for @dateInDays.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Через {count} день} few{Через {count} дня} many{Через {count} дней} other{Через {count} дней}}'**
  String dateInDays(int count);

  /// No description provided for @countdownMinutes.
  ///
  /// In ru, this message translates to:
  /// **'+1 через {time}'**
  String countdownMinutes(String time);

  /// No description provided for @authTabLogin.
  ///
  /// In ru, this message translates to:
  /// **'Вход'**
  String get authTabLogin;

  /// No description provided for @authTabRegister.
  ///
  /// In ru, this message translates to:
  /// **'Регистрация'**
  String get authTabRegister;

  /// No description provided for @authEmailLabel.
  ///
  /// In ru, this message translates to:
  /// **'Электронная почта'**
  String get authEmailLabel;

  /// No description provided for @authEmailHint.
  ///
  /// In ru, this message translates to:
  /// **'name@example.com'**
  String get authEmailHint;

  /// No description provided for @authPasswordLabel.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordHint.
  ///
  /// In ru, this message translates to:
  /// **'Минимум 8 символов'**
  String get authPasswordHint;

  /// No description provided for @authShowPassword.
  ///
  /// In ru, this message translates to:
  /// **'Показать пароль'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть пароль'**
  String get authHidePassword;

  /// No description provided for @authDisplayNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get authDisplayNameLabel;

  /// No description provided for @authDisplayNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Как к вам обращаться'**
  String get authDisplayNameHint;

  /// No description provided for @authInterestsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Интересные темы'**
  String get authInterestsTitle;

  /// No description provided for @authInterestDaily.
  ///
  /// In ru, this message translates to:
  /// **'Повседневное общение'**
  String get authInterestDaily;

  /// No description provided for @authInterestTravel.
  ///
  /// In ru, this message translates to:
  /// **'Путешествия'**
  String get authInterestTravel;

  /// No description provided for @authInterestBusiness.
  ///
  /// In ru, this message translates to:
  /// **'Работа и бизнес'**
  String get authInterestBusiness;

  /// No description provided for @authInterestCulture.
  ///
  /// In ru, this message translates to:
  /// **'Культура'**
  String get authInterestCulture;

  /// No description provided for @authInterestScience.
  ///
  /// In ru, this message translates to:
  /// **'Наука и технологии'**
  String get authInterestScience;

  /// No description provided for @authSubmitLogin.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get authSubmitLogin;

  /// No description provided for @authSubmitRegister.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get authSubmitRegister;

  /// No description provided for @authSocialDivider.
  ///
  /// In ru, this message translates to:
  /// **'или'**
  String get authSocialDivider;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueWithVk.
  ///
  /// In ru, this message translates to:
  /// **'Войти через VK'**
  String get authContinueWithVk;

  /// No description provided for @authValidationEmailEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Введите электронную почту.'**
  String get authValidationEmailEmpty;

  /// No description provided for @authValidationEmailInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте формат электронной почты.'**
  String get authValidationEmailInvalid;

  /// No description provided for @authValidationPasswordLength.
  ///
  /// In ru, this message translates to:
  /// **'Пароль должен содержать от 8 до 128 символов.'**
  String get authValidationPasswordLength;

  /// No description provided for @authValidationDisplayNameEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Введите ваше имя.'**
  String get authValidationDisplayNameEmpty;

  /// No description provided for @authValidationDisplayNameLength.
  ///
  /// In ru, this message translates to:
  /// **'Имя не должно превышать 120 символов.'**
  String get authValidationDisplayNameLength;

  /// No description provided for @authOnboardingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт создан'**
  String get authOnboardingTitle;

  /// No description provided for @authOnboardingSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Пройдите короткий тест, чтобы подобрать задания под ваш уровень, или начните с базового уровня A1.'**
  String get authOnboardingSubtitle;

  /// No description provided for @authOnboardingStartPlacement.
  ///
  /// In ru, this message translates to:
  /// **'Определить уровень'**
  String get authOnboardingStartPlacement;

  /// No description provided for @authOnboardingSkipToA1.
  ///
  /// In ru, this message translates to:
  /// **'Начать с A1'**
  String get authOnboardingSkipToA1;

  /// No description provided for @placementIntroTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подберём уровень под ваши знания'**
  String get placementIntroTitle;

  /// No description provided for @placementIntroBody.
  ///
  /// In ru, this message translates to:
  /// **'Короткий тест из 15 вопросов поможет определить ваш текущий уровень и подобрать подходящие задания.'**
  String get placementIntroBody;

  /// No description provided for @placementStartButton.
  ///
  /// In ru, this message translates to:
  /// **'Начать тест'**
  String get placementStartButton;

  /// No description provided for @placementSkipButton.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить'**
  String get placementSkipButton;

  /// No description provided for @placementCloseTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из теста'**
  String get placementCloseTooltip;

  /// No description provided for @placementExitDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из теста?'**
  String get placementExitDialogTitle;

  /// No description provided for @placementExitDialogBody.
  ///
  /// In ru, this message translates to:
  /// **'Текущий прогресс теста не будет завершён. Вы сможете вернуться позже из профиля.'**
  String get placementExitDialogBody;

  /// No description provided for @placementExitStay.
  ///
  /// In ru, this message translates to:
  /// **'Остаться'**
  String get placementExitStay;

  /// No description provided for @placementExitLeave.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get placementExitLeave;

  /// No description provided for @placementProgressLabel.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос {current} из {total}'**
  String placementProgressLabel(int current, int total);

  /// No description provided for @exerciseTypeMultipleChoice.
  ///
  /// In ru, this message translates to:
  /// **'Выберите перевод'**
  String get exerciseTypeMultipleChoice;

  /// No description provided for @exerciseTypeWordOrder.
  ///
  /// In ru, this message translates to:
  /// **'Составьте фразу'**
  String get exerciseTypeWordOrder;

  /// No description provided for @exerciseTypeMatchingPairs.
  ///
  /// In ru, this message translates to:
  /// **'Сопоставьте пары'**
  String get exerciseTypeMatchingPairs;

  /// No description provided for @exerciseTypeFillBlank.
  ///
  /// In ru, this message translates to:
  /// **'Заполните пропуск'**
  String get exerciseTypeFillBlank;

  /// No description provided for @exerciseTypeListening.
  ///
  /// In ru, this message translates to:
  /// **'Прослушайте и ответьте'**
  String get exerciseTypeListening;

  /// No description provided for @exerciseTypeTranslation.
  ///
  /// In ru, this message translates to:
  /// **'Переведите фразу'**
  String get exerciseTypeTranslation;

  /// No description provided for @exerciseTypeSpeaking.
  ///
  /// In ru, this message translates to:
  /// **'Произнесите вслух'**
  String get exerciseTypeSpeaking;

  /// No description provided for @placementPlayAudio.
  ///
  /// In ru, this message translates to:
  /// **'Прослушать'**
  String get placementPlayAudio;

  /// No description provided for @placementReplayAudio.
  ///
  /// In ru, this message translates to:
  /// **'Повторить запись'**
  String get placementReplayAudio;

  /// No description provided for @placementMicListen.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите и произнесите'**
  String get placementMicListen;

  /// No description provided for @placementMicStop.
  ///
  /// In ru, this message translates to:
  /// **'Остановить запись'**
  String get placementMicStop;

  /// No description provided for @placementMicListeningStatus.
  ///
  /// In ru, this message translates to:
  /// **'Слушаем… произнесите фразу'**
  String get placementMicListeningStatus;

  /// No description provided for @placementMicUnavailableStatus.
  ///
  /// In ru, this message translates to:
  /// **'Микрофон недоступен — введите ответ текстом'**
  String get placementMicUnavailableStatus;

  /// No description provided for @placementMicRetryHint.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось расслышать — попробуйте ещё раз или введите ответ ниже'**
  String get placementMicRetryHint;

  /// No description provided for @placementSpeakingFallbackHint.
  ///
  /// In ru, this message translates to:
  /// **'Или введите фразу текстом'**
  String get placementSpeakingFallbackHint;

  /// No description provided for @placementAnswerInputHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите ваш ответ'**
  String get placementAnswerInputHint;

  /// No description provided for @placementWordOrderSelectedHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажимайте на слова ниже, чтобы собрать фразу'**
  String get placementWordOrderSelectedHint;

  /// No description provided for @placementMatchingPairsHint.
  ///
  /// In ru, this message translates to:
  /// **'Выберите пару по порядку'**
  String get placementMatchingPairsHint;

  /// No description provided for @placementSubmitAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Ответить'**
  String get placementSubmitAnswer;

  /// No description provided for @placementValidationAnswerEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Введите или выберите ответ.'**
  String get placementValidationAnswerEmpty;

  /// No description provided for @placementValidationAnswerTooLong.
  ///
  /// In ru, this message translates to:
  /// **'Ответ не должен превышать 500 символов.'**
  String get placementValidationAnswerTooLong;

  /// No description provided for @placementCompletedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ваш стартовый уровень'**
  String get placementCompletedTitle;

  /// No description provided for @placementCompletedSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Программа обучения настроена под ваши результаты.'**
  String get placementCompletedSubtitle;

  /// No description provided for @placementCompletedCountSummary.
  ///
  /// In ru, this message translates to:
  /// **'Отвечено на {count} из {total}'**
  String placementCompletedCountSummary(int count, int total);

  /// No description provided for @placementCefrA1Title.
  ///
  /// In ru, this message translates to:
  /// **'A1 · Начальный'**
  String get placementCefrA1Title;

  /// No description provided for @placementCefrA1Description.
  ///
  /// In ru, this message translates to:
  /// **'Знакомые базовые фразы и простые диалоги в повседневных ситуациях.'**
  String get placementCefrA1Description;

  /// No description provided for @placementCefrA2Title.
  ///
  /// In ru, this message translates to:
  /// **'A2 · Элементарный'**
  String get placementCefrA2Title;

  /// No description provided for @placementCefrA2Description.
  ///
  /// In ru, this message translates to:
  /// **'Понимание частых выражений и простое общение на знакомые темы.'**
  String get placementCefrA2Description;

  /// No description provided for @placementCefrB1Title.
  ///
  /// In ru, this message translates to:
  /// **'B1 · Уверенный базовый'**
  String get placementCefrB1Title;

  /// No description provided for @placementCefrB1Description.
  ///
  /// In ru, this message translates to:
  /// **'Понимаете главные мысли в повседневных темах и можете поддержать разговор.'**
  String get placementCefrB1Description;

  /// No description provided for @placementCefrB2Title.
  ///
  /// In ru, this message translates to:
  /// **'B2 · Выше среднего'**
  String get placementCefrB2Title;

  /// No description provided for @placementCefrB2Description.
  ///
  /// In ru, this message translates to:
  /// **'Свободное общение и понимание сложных текстов и аргументов.'**
  String get placementCefrB2Description;

  /// No description provided for @placementCefrC1Title.
  ///
  /// In ru, this message translates to:
  /// **'C1 · Продвинутый'**
  String get placementCefrC1Title;

  /// No description provided for @placementCefrC1Description.
  ///
  /// In ru, this message translates to:
  /// **'Гибкое и точное владение языком в работе, учёбе и сложных обсуждениях.'**
  String get placementCefrC1Description;

  /// No description provided for @placementCefrC2Title.
  ///
  /// In ru, this message translates to:
  /// **'C2 · Профессиональный'**
  String get placementCefrC2Title;

  /// No description provided for @placementCefrC2Description.
  ///
  /// In ru, this message translates to:
  /// **'Свободное понимание практически любого устного и письменного материала.'**
  String get placementCefrC2Description;

  /// No description provided for @placementGoToLearn.
  ///
  /// In ru, this message translates to:
  /// **'Перейти к обучению'**
  String get placementGoToLearn;

  /// No description provided for @placementErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить тест'**
  String get placementErrorTitle;

  /// No description provided for @learnStartLesson.
  ///
  /// In ru, this message translates to:
  /// **'Начать урок'**
  String get learnStartLesson;

  /// No description provided for @learnHeartsEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сердца закончились'**
  String get learnHeartsEmptyTitle;

  /// No description provided for @learnHeartsEmptyCountdown.
  ///
  /// In ru, this message translates to:
  /// **'Следующее сердце через {time}'**
  String learnHeartsEmptyCountdown(String time);

  /// No description provided for @learnRefillHeartsButton.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить за 100 кристаллов'**
  String get learnRefillHeartsButton;

  /// No description provided for @learnGrammarSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Темы и грамматика'**
  String get learnGrammarSectionTitle;

  /// No description provided for @learnGrammarEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Темы грамматики появятся после загрузки программы.'**
  String get learnGrammarEmpty;

  /// No description provided for @learnRefreshTopicHint.
  ///
  /// In ru, this message translates to:
  /// **'Сначала лучше освежить: {topicTitle}'**
  String learnRefreshTopicHint(String topicTitle);

  /// No description provided for @learnErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить обучение'**
  String get learnErrorTitle;

  /// No description provided for @learnHeartsValue.
  ///
  /// In ru, this message translates to:
  /// **'{current}/{max}'**
  String learnHeartsValue(int current, int max);

  /// No description provided for @learnStreakDays.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} день} few{{count} дня} many{{count} дней} other{{count} дней}}'**
  String learnStreakDays(int count);

  /// No description provided for @learnGemsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} кристалл} few{{count} кристалла} many{{count} кристаллов} other{{count} кристаллов}}'**
  String learnGemsCount(int count);

  /// No description provided for @learnGemsLedgerTooltip.
  ///
  /// In ru, this message translates to:
  /// **'История кристаллов'**
  String get learnGemsLedgerTooltip;

  /// No description provided for @learnDailyGoalLabel.
  ///
  /// In ru, this message translates to:
  /// **'Цель дня: {earned} из {goal} XP'**
  String learnDailyGoalLabel(int earned, int goal);

  /// No description provided for @lessonCloseTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из урока'**
  String get lessonCloseTooltip;

  /// No description provided for @lessonExitDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из урока?'**
  String get lessonExitDialogTitle;

  /// No description provided for @lessonExitDialogBody.
  ///
  /// In ru, this message translates to:
  /// **'Текущий урок будет прерван. Вы сможете вернуться к нему позже.'**
  String get lessonExitDialogBody;

  /// No description provided for @lessonExitStay.
  ///
  /// In ru, this message translates to:
  /// **'Остаться'**
  String get lessonExitStay;

  /// No description provided for @lessonExitLeave.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get lessonExitLeave;

  /// No description provided for @lessonErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить урок'**
  String get lessonErrorTitle;

  /// No description provided for @lessonProgressLabel.
  ///
  /// In ru, this message translates to:
  /// **'Задание {current} из {total}'**
  String lessonProgressLabel(int current, int total);

  /// No description provided for @lessonComboBadge.
  ///
  /// In ru, this message translates to:
  /// **'Серия {count}'**
  String lessonComboBadge(int count);

  /// No description provided for @lessonCheckAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Проверить'**
  String get lessonCheckAnswer;

  /// No description provided for @lessonNextButton.
  ///
  /// In ru, this message translates to:
  /// **'Дальше'**
  String get lessonNextButton;

  /// No description provided for @lessonContinueButton.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get lessonContinueButton;

  /// No description provided for @lessonBackToLearn.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться на главную'**
  String get lessonBackToLearn;

  /// No description provided for @lessonFeedbackCorrect.
  ///
  /// In ru, this message translates to:
  /// **'Верно!'**
  String get lessonFeedbackCorrect;

  /// No description provided for @lessonTypoAcceptedHint.
  ///
  /// In ru, this message translates to:
  /// **'Почти точно — небольшая опечатка, ответ засчитан'**
  String get lessonTypoAcceptedHint;

  /// No description provided for @lessonFeedbackWrong.
  ///
  /// In ru, this message translates to:
  /// **'Неверный ответ'**
  String get lessonFeedbackWrong;

  /// No description provided for @lessonCorrectAnswerLabel.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ: {answer}'**
  String lessonCorrectAnswerLabel(String answer);

  /// No description provided for @lessonXpAwarded.
  ///
  /// In ru, this message translates to:
  /// **'+{xp} XP'**
  String lessonXpAwarded(int xp);

  /// No description provided for @lessonSilenceRetryHint.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось расслышать — попробуйте произнести ещё раз'**
  String get lessonSilenceRetryHint;

  /// No description provided for @lessonPlayAudioNormal.
  ///
  /// In ru, this message translates to:
  /// **'Прослушать'**
  String get lessonPlayAudioNormal;

  /// No description provided for @lessonPlayAudioSlow.
  ///
  /// In ru, this message translates to:
  /// **'Медленно'**
  String get lessonPlayAudioSlow;

  /// No description provided for @lessonMicRecord.
  ///
  /// In ru, this message translates to:
  /// **'Произнести'**
  String get lessonMicRecord;

  /// No description provided for @lessonMicStop.
  ///
  /// In ru, this message translates to:
  /// **'Остановить запись'**
  String get lessonMicStop;

  /// No description provided for @lessonMicListeningStatus.
  ///
  /// In ru, this message translates to:
  /// **'Слушаем… произнесите фразу'**
  String get lessonMicListeningStatus;

  /// No description provided for @lessonMicUnavailableStatus.
  ///
  /// In ru, this message translates to:
  /// **'Микрофон недоступен — введите ответ текстом'**
  String get lessonMicUnavailableStatus;

  /// No description provided for @lessonSpeakingFallbackHint.
  ///
  /// In ru, this message translates to:
  /// **'Или введите фразу текстом'**
  String get lessonSpeakingFallbackHint;

  /// No description provided for @lessonDebugSilenceButton.
  ///
  /// In ru, this message translates to:
  /// **'Проверить тишину'**
  String get lessonDebugSilenceButton;

  /// No description provided for @lessonAnswerInputHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите ваш ответ'**
  String get lessonAnswerInputHint;

  /// No description provided for @lessonWordOrderHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажимайте на слова ниже, чтобы собрать фразу'**
  String get lessonWordOrderHint;

  /// No description provided for @lessonWordOrderClear.
  ///
  /// In ru, this message translates to:
  /// **'Очистить'**
  String get lessonWordOrderClear;

  /// No description provided for @lessonMatchingPairsHint.
  ///
  /// In ru, this message translates to:
  /// **'Сопоставьте пары из левого и правого столбцов'**
  String get lessonMatchingPairsHint;

  /// No description provided for @lessonMatchingPairsProgress.
  ///
  /// In ru, this message translates to:
  /// **'Сопоставлено {matched} из {total}'**
  String lessonMatchingPairsProgress(int matched, int total);

  /// No description provided for @lessonFillBlankHint.
  ///
  /// In ru, this message translates to:
  /// **'Заполните пропуск или выберите вариант'**
  String get lessonFillBlankHint;

  /// No description provided for @lessonValidationAnswerEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Введите или выберите ответ.'**
  String get lessonValidationAnswerEmpty;

  /// No description provided for @lessonValidationAnswerTooLong.
  ///
  /// In ru, this message translates to:
  /// **'Ответ не должен превышать 500 символов.'**
  String get lessonValidationAnswerTooLong;

  /// No description provided for @lessonGameOverTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сердца закончились'**
  String get lessonGameOverTitle;

  /// No description provided for @lessonGameOverBody.
  ///
  /// In ru, this message translates to:
  /// **'Восстановите сердца за кристаллы, чтобы продолжить урок сейчас, или дождитесь восстановления.'**
  String get lessonGameOverBody;

  /// No description provided for @lessonGameOverRefillButton.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить 5 сердец за 100 кристаллов'**
  String get lessonGameOverRefillButton;

  /// No description provided for @lessonGameOverCountdown.
  ///
  /// In ru, this message translates to:
  /// **'Бесплатное продолжение через {time}'**
  String lessonGameOverCountdown(String time);

  /// No description provided for @lessonGameOverContinueFree.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить бесплатно'**
  String get lessonGameOverContinueFree;

  /// No description provided for @lessonCompletedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Урок завершён'**
  String get lessonCompletedTitle;

  /// No description provided for @lessonCompletedSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Отличная работа! Прогресс сохранён.'**
  String get lessonCompletedSubtitle;

  /// No description provided for @lessonCompletedXpLabel.
  ///
  /// In ru, this message translates to:
  /// **'Опыт'**
  String get lessonCompletedXpLabel;

  /// No description provided for @lessonCompletedGemsLabel.
  ///
  /// In ru, this message translates to:
  /// **'Кристаллы'**
  String get lessonCompletedGemsLabel;

  /// No description provided for @lessonCompletedAccuracyLabel.
  ///
  /// In ru, this message translates to:
  /// **'Точность'**
  String get lessonCompletedAccuracyLabel;

  /// No description provided for @lessonCompletedXpValue.
  ///
  /// In ru, this message translates to:
  /// **'+{count} XP'**
  String lessonCompletedXpValue(int count);

  /// No description provided for @lessonCompletedGemsValue.
  ///
  /// In ru, this message translates to:
  /// **'+{count}'**
  String lessonCompletedGemsValue(int count);

  /// No description provided for @lessonCompletedAccuracyValue.
  ///
  /// In ru, this message translates to:
  /// **'{percent}%'**
  String lessonCompletedAccuracyValue(int percent);

  /// No description provided for @vocabFilterDue.
  ///
  /// In ru, this message translates to:
  /// **'К повторению'**
  String get vocabFilterDue;

  /// No description provided for @vocabFilterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get vocabFilterAll;

  /// No description provided for @vocabFilterHard.
  ///
  /// In ru, this message translates to:
  /// **'Сложные'**
  String get vocabFilterHard;

  /// No description provided for @vocabAddWordTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Добавить слово'**
  String get vocabAddWordTooltip;

  /// No description provided for @vocabAddWordTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить слово'**
  String get vocabAddWordTitle;

  /// No description provided for @vocabWordLabel.
  ///
  /// In ru, this message translates to:
  /// **'Слово на английском'**
  String get vocabWordLabel;

  /// No description provided for @vocabWordHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, journey'**
  String get vocabWordHint;

  /// No description provided for @vocabTranslationLabel.
  ///
  /// In ru, this message translates to:
  /// **'Перевод'**
  String get vocabTranslationLabel;

  /// No description provided for @vocabTranslationHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, путешествие'**
  String get vocabTranslationHint;

  /// No description provided for @vocabSaveButton.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get vocabSaveButton;

  /// No description provided for @vocabValidationWordEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Введите слово.'**
  String get vocabValidationWordEmpty;

  /// No description provided for @vocabValidationWordTooLong.
  ///
  /// In ru, this message translates to:
  /// **'Слово не должно превышать 120 символов.'**
  String get vocabValidationWordTooLong;

  /// No description provided for @vocabValidationTranslationEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Введите перевод.'**
  String get vocabValidationTranslationEmpty;

  /// No description provided for @vocabValidationTranslationTooLong.
  ///
  /// In ru, this message translates to:
  /// **'Перевод не должен превышать 200 символов.'**
  String get vocabValidationTranslationTooLong;

  /// No description provided for @vocabReviewNowCta.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Повторить сейчас ({count} слово)} few{Повторить сейчас ({count} слова)} many{Повторить сейчас ({count} слов)} other{Повторить сейчас ({count} слов)}}'**
  String vocabReviewNowCta(int count);

  /// No description provided for @vocabStatusHard.
  ///
  /// In ru, this message translates to:
  /// **'Сложное'**
  String get vocabStatusHard;

  /// No description provided for @vocabStatusNew.
  ///
  /// In ru, this message translates to:
  /// **'Новое'**
  String get vocabStatusNew;

  /// No description provided for @vocabStatusMastered.
  ///
  /// In ru, this message translates to:
  /// **'Закреплено'**
  String get vocabStatusMastered;

  /// No description provided for @vocabStatusLearning.
  ///
  /// In ru, this message translates to:
  /// **'Повторяется'**
  String get vocabStatusLearning;

  /// No description provided for @vocabEmptyAll.
  ///
  /// In ru, this message translates to:
  /// **'Словарь пока пуст. Добавьте первое слово, чтобы начать повторение.'**
  String get vocabEmptyAll;

  /// No description provided for @vocabEmptyDue.
  ///
  /// In ru, this message translates to:
  /// **'Все слова повторены на сегодня.'**
  String get vocabEmptyDue;

  /// No description provided for @vocabEmptyHard.
  ///
  /// In ru, this message translates to:
  /// **'Сложных слов пока нет.'**
  String get vocabEmptyHard;

  /// No description provided for @vocabErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить словарь'**
  String get vocabErrorTitle;

  /// No description provided for @vocabReviewCloseTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть повторение'**
  String get vocabReviewCloseTooltip;

  /// No description provided for @vocabReviewProgress.
  ///
  /// In ru, this message translates to:
  /// **'{current} из {total}'**
  String vocabReviewProgress(int current, int total);

  /// No description provided for @vocabReviewShowTranslation.
  ///
  /// In ru, this message translates to:
  /// **'Показать перевод'**
  String get vocabReviewShowTranslation;

  /// No description provided for @vocabReviewRateAgain.
  ///
  /// In ru, this message translates to:
  /// **'Не помню'**
  String get vocabReviewRateAgain;

  /// No description provided for @vocabReviewRateHard.
  ///
  /// In ru, this message translates to:
  /// **'Трудно'**
  String get vocabReviewRateHard;

  /// No description provided for @vocabReviewRateGood.
  ///
  /// In ru, this message translates to:
  /// **'Хорошо'**
  String get vocabReviewRateGood;

  /// No description provided for @vocabReviewRateEasy.
  ///
  /// In ru, this message translates to:
  /// **'Легко'**
  String get vocabReviewRateEasy;

  /// No description provided for @vocabReviewCompletedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Повторение завершено'**
  String get vocabReviewCompletedTitle;

  /// No description provided for @vocabReviewCompletedSummary.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Повторено {count} слово} few{Повторено {count} слова} many{Повторено {count} слов} other{Повторено {count} слов}}'**
  String vocabReviewCompletedSummary(int count);

  /// No description provided for @vocabReviewBackToVocab.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться в словарь'**
  String get vocabReviewBackToVocab;

  /// No description provided for @vocabReviewEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'На сегодня всё повторено'**
  String get vocabReviewEmptyTitle;

  /// No description provided for @vocabReviewEmptyBody.
  ///
  /// In ru, this message translates to:
  /// **'Новые слова для повторения появятся по расписанию.'**
  String get vocabReviewEmptyBody;

  /// No description provided for @leagueQuestsSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневные задания'**
  String get leagueQuestsSectionTitle;

  /// No description provided for @leagueQuestsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'На сегодня заданий пока нет.'**
  String get leagueQuestsEmpty;

  /// No description provided for @questEarnXp.
  ///
  /// In ru, this message translates to:
  /// **'Заработать {target} XP'**
  String questEarnXp(int target);

  /// No description provided for @questCompleteLessons.
  ///
  /// In ru, this message translates to:
  /// **'{target, plural, one{Пройти {target} урок} few{Пройти {target} урока} many{Пройти {target} уроков} other{Пройти {target} уроков}}'**
  String questCompleteLessons(int target);

  /// No description provided for @questPerfectAnswers.
  ///
  /// In ru, this message translates to:
  /// **'{target, plural, one{Дать {target} точный ответ} few{Дать {target} точных ответа} many{Дать {target} точных ответов} other{Дать {target} точных ответов}}'**
  String questPerfectAnswers(int target);

  /// No description provided for @questSpeakWords.
  ///
  /// In ru, this message translates to:
  /// **'{target, plural, one{Выполнить {target} устное задание} few{Выполнить {target} устных задания} many{Выполнить {target} устных заданий} other{Выполнить {target} устных заданий}}'**
  String questSpeakWords(int target);

  /// No description provided for @questProgressCount.
  ///
  /// In ru, this message translates to:
  /// **'{current} из {target}'**
  String questProgressCount(int current, int target);

  /// No description provided for @questCompletedBadge.
  ///
  /// In ru, this message translates to:
  /// **'Выполнено'**
  String get questCompletedBadge;

  /// No description provided for @leagueSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Недельная лига'**
  String get leagueSectionTitle;

  /// No description provided for @leagueTierBronze.
  ///
  /// In ru, this message translates to:
  /// **'Бронзовая лига'**
  String get leagueTierBronze;

  /// No description provided for @leagueTierSilver.
  ///
  /// In ru, this message translates to:
  /// **'Серебряная лига'**
  String get leagueTierSilver;

  /// No description provided for @leagueTierGold.
  ///
  /// In ru, this message translates to:
  /// **'Золотая лига'**
  String get leagueTierGold;

  /// No description provided for @leagueTierSapphire.
  ///
  /// In ru, this message translates to:
  /// **'Сапфировая лига'**
  String get leagueTierSapphire;

  /// No description provided for @leagueTierRuby.
  ///
  /// In ru, this message translates to:
  /// **'Рубиновая лига'**
  String get leagueTierRuby;

  /// No description provided for @leagueTierEmerald.
  ///
  /// In ru, this message translates to:
  /// **'Изумрудная лига'**
  String get leagueTierEmerald;

  /// No description provided for @leagueTierAmethyst.
  ///
  /// In ru, this message translates to:
  /// **'Аметистовая лига'**
  String get leagueTierAmethyst;

  /// No description provided for @leagueTierPearl.
  ///
  /// In ru, this message translates to:
  /// **'Жемчужная лига'**
  String get leagueTierPearl;

  /// No description provided for @leagueTierObsidian.
  ///
  /// In ru, this message translates to:
  /// **'Обсидиановая лига'**
  String get leagueTierObsidian;

  /// No description provided for @leagueTierDiamond.
  ///
  /// In ru, this message translates to:
  /// **'Алмазная лига'**
  String get leagueTierDiamond;

  /// No description provided for @leagueEndsInDaysHours.
  ///
  /// In ru, this message translates to:
  /// **'До конца недели: {days} д {hours} ч'**
  String leagueEndsInDaysHours(int days, int hours);

  /// No description provided for @leagueEndsInHoursMinutes.
  ///
  /// In ru, this message translates to:
  /// **'До конца недели: {hours} ч {minutes} мин'**
  String leagueEndsInHoursMinutes(int hours, int minutes);

  /// No description provided for @leagueEndedLabel.
  ///
  /// In ru, this message translates to:
  /// **'Недельный цикл завершается'**
  String get leagueEndedLabel;

  /// No description provided for @leagueZonePromotion.
  ///
  /// In ru, this message translates to:
  /// **'Зона повышения'**
  String get leagueZonePromotion;

  /// No description provided for @leagueZoneSafe.
  ///
  /// In ru, this message translates to:
  /// **'Сохранение лиги'**
  String get leagueZoneSafe;

  /// No description provided for @leagueZoneRelegation.
  ///
  /// In ru, this message translates to:
  /// **'Зона понижения'**
  String get leagueZoneRelegation;

  /// No description provided for @leagueUnavailableMessage.
  ///
  /// In ru, this message translates to:
  /// **'Пройдите первый урок на этой неделе, чтобы попасть в таблицу лиги.'**
  String get leagueUnavailableMessage;

  /// No description provided for @leagueXpValue.
  ///
  /// In ru, this message translates to:
  /// **'{xp} XP'**
  String leagueXpValue(String xp);

  /// No description provided for @leagueShopSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Магазин'**
  String get leagueShopSectionTitle;

  /// No description provided for @leagueShopHeartsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить 5 сердец'**
  String get leagueShopHeartsTitle;

  /// No description provided for @leagueShopHeartsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Пополнить запас сердец до максимума'**
  String get leagueShopHeartsSubtitle;

  /// No description provided for @leagueShopHeartsFull.
  ///
  /// In ru, this message translates to:
  /// **'Запас полон'**
  String get leagueShopHeartsFull;

  /// No description provided for @leagueShopFreezeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заморозка ударного режима'**
  String get leagueShopFreezeTitle;

  /// No description provided for @leagueShopFreezeSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Сохранит серию дней, если вы пропустите день (в запасе: {count} из 2)'**
  String leagueShopFreezeSubtitle(int count);

  /// No description provided for @leagueShopFreezeMax.
  ///
  /// In ru, this message translates to:
  /// **'Максимум 2'**
  String get leagueShopFreezeMax;

  /// No description provided for @leagueErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить лигу и задания'**
  String get leagueErrorTitle;

  /// No description provided for @profileDirectionLabel.
  ///
  /// In ru, this message translates to:
  /// **'Русский → Английский'**
  String get profileDirectionLabel;

  /// No description provided for @profileLevelSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уровень владения'**
  String get profileLevelSectionTitle;

  /// No description provided for @profileLevelBandProgress.
  ///
  /// In ru, this message translates to:
  /// **'До уровня {nextLevel}'**
  String profileLevelBandProgress(String nextLevel);

  /// No description provided for @profileLevelMaxReached.
  ///
  /// In ru, this message translates to:
  /// **'Максимальный уровень достигнут'**
  String get profileLevelMaxReached;

  /// No description provided for @profileRetakePlacement.
  ///
  /// In ru, this message translates to:
  /// **'Пройти тест уровня заново'**
  String get profileRetakePlacement;

  /// No description provided for @profileCurrentStreakLabel.
  ///
  /// In ru, this message translates to:
  /// **'Текущая серия'**
  String get profileCurrentStreakLabel;

  /// No description provided for @profileLongestStreakLabel.
  ///
  /// In ru, this message translates to:
  /// **'Лучший результат'**
  String get profileLongestStreakLabel;

  /// No description provided for @profileFreezesLabel.
  ///
  /// In ru, this message translates to:
  /// **'Заморозки'**
  String get profileFreezesLabel;

  /// No description provided for @profileFreezesValue.
  ///
  /// In ru, this message translates to:
  /// **'{count} из 2'**
  String profileFreezesValue(int count);

  /// No description provided for @profileSettingsSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Кристаллы и настройки'**
  String get profileSettingsSectionTitle;

  /// No description provided for @profileDailyGoalTitle.
  ///
  /// In ru, this message translates to:
  /// **'Дневная цель XP'**
  String get profileDailyGoalTitle;

  /// No description provided for @profileDailyGoalOption.
  ///
  /// In ru, this message translates to:
  /// **'{xp} XP'**
  String profileDailyGoalOption(int xp);

  /// No description provided for @profileInterestsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Темы интересов'**
  String get profileInterestsTitle;

  /// No description provided for @profileInterestsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Темы не выбраны'**
  String get profileInterestsEmpty;

  /// No description provided for @profileAccountSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт'**
  String get profileAccountSectionTitle;

  /// No description provided for @profileLogoutAction.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта'**
  String get profileLogoutAction;

  /// No description provided for @profileLogoutDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта?'**
  String get profileLogoutDialogTitle;

  /// No description provided for @profileLogoutDialogBody.
  ///
  /// In ru, this message translates to:
  /// **'Локальные данные на этом устройстве будут очищены. Вы сможете снова войти позже.'**
  String get profileLogoutDialogBody;

  /// No description provided for @profileLogoutConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get profileLogoutConfirm;

  /// No description provided for @profileDeleteAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить аккаунт'**
  String get profileDeleteAction;

  /// No description provided for @profileDeleteDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить аккаунт навсегда?'**
  String get profileDeleteDialogTitle;

  /// No description provided for @profileDeleteDialogBody.
  ///
  /// In ru, this message translates to:
  /// **'Весь прогресс, словарь и история будут безвозвратно удалены. Это действие нельзя отменить.'**
  String get profileDeleteDialogBody;

  /// No description provided for @profileDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get profileDeleteConfirm;

  /// No description provided for @profileCancelAction.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get profileCancelAction;

  /// No description provided for @profileErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить профиль'**
  String get profileErrorTitle;

  /// No description provided for @ledgerBalanceLabel.
  ///
  /// In ru, this message translates to:
  /// **'Текущий баланс'**
  String get ledgerBalanceLabel;

  /// No description provided for @ledgerEmptyMessage.
  ///
  /// In ru, this message translates to:
  /// **'Операций с кристаллами пока нет.'**
  String get ledgerEmptyMessage;

  /// No description provided for @ledgerLoadMore.
  ///
  /// In ru, this message translates to:
  /// **'Показать ещё'**
  String get ledgerLoadMore;

  /// No description provided for @ledgerErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить историю'**
  String get ledgerErrorTitle;

  /// No description provided for @ledgerOpLessonReward.
  ///
  /// In ru, this message translates to:
  /// **'Награда за урок'**
  String get ledgerOpLessonReward;

  /// No description provided for @ledgerOpQuestReward.
  ///
  /// In ru, this message translates to:
  /// **'Награда за ежедневное задание'**
  String get ledgerOpQuestReward;

  /// No description provided for @ledgerOpShopHeartRefill.
  ///
  /// In ru, this message translates to:
  /// **'Восстановление сердец'**
  String get ledgerOpShopHeartRefill;

  /// No description provided for @ledgerOpShopStreakFreeze.
  ///
  /// In ru, this message translates to:
  /// **'Заморозка ударного режима'**
  String get ledgerOpShopStreakFreeze;

  /// No description provided for @ledgerOpStreakFreezeConsumed.
  ///
  /// In ru, this message translates to:
  /// **'Сработала заморозка серии'**
  String get ledgerOpStreakFreezeConsumed;

  /// No description provided for @ledgerOpOfflineSync.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация офлайн-прогресса'**
  String get ledgerOpOfflineSync;

  /// No description provided for @ledgerOpAdminAdjustment.
  ///
  /// In ru, this message translates to:
  /// **'Корректировка баланса'**
  String get ledgerOpAdminAdjustment;

  /// No description provided for @ledgerDateWithTime.
  ///
  /// In ru, this message translates to:
  /// **'{day}, {time}'**
  String ledgerDateWithTime(String day, String time);

  /// No description provided for @lessonFeedbackTypoDetail.
  ///
  /// In ru, this message translates to:
  /// **'Засчитано с опечаткой. Правильный вариант: {matched}'**
  String lessonFeedbackTypoDetail(String matched);

  /// No description provided for @lessonFeedbackExpectedAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ: {expected}'**
  String lessonFeedbackExpectedAnswer(String expected);

  /// No description provided for @lessonFeedbackPronunciationAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Произношение засчитано!'**
  String get lessonFeedbackPronunciationAccepted;

  /// No description provided for @lessonFeedbackPronunciationBelow.
  ///
  /// In ru, this message translates to:
  /// **'Произнесите чётче: {expected}'**
  String lessonFeedbackPronunciationBelow(String expected);

  /// No description provided for @learnHeartsUnlimited.
  ///
  /// In ru, this message translates to:
  /// **'Безлимит'**
  String get learnHeartsUnlimited;

  /// No description provided for @learnPresetsSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подборки по темам'**
  String get learnPresetsSectionTitle;

  /// No description provided for @learnPresetDurationMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин'**
  String learnPresetDurationMinutes(int minutes);

  /// No description provided for @learnLongReadingCardTitle.
  ///
  /// In ru, this message translates to:
  /// **'Углублённое чтение'**
  String get learnLongReadingCardTitle;

  /// No description provided for @learnLongReadingCardSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Длинные тексты на английском с вопросами и разбором ответов.'**
  String get learnLongReadingCardSubtitle;

  /// No description provided for @learnLongReadingCardButton.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать текст'**
  String get learnLongReadingCardButton;

  /// No description provided for @questClaimedBadge.
  ///
  /// In ru, this message translates to:
  /// **'Получено'**
  String get questClaimedBadge;

  /// No description provided for @leagueQuestClaimButton.
  ///
  /// In ru, this message translates to:
  /// **'Забрать +{gems}'**
  String leagueQuestClaimButton(int gems);

  /// No description provided for @profileSessionModeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Формат занятий'**
  String get profileSessionModeTitle;

  /// No description provided for @profileSessionModeAuto.
  ///
  /// In ru, this message translates to:
  /// **'Автовыбор'**
  String get profileSessionModeAuto;

  /// No description provided for @profileSessionModeMicro.
  ///
  /// In ru, this message translates to:
  /// **'Короткие уроки'**
  String get profileSessionModeMicro;

  /// No description provided for @profileSessionModeReading.
  ///
  /// In ru, this message translates to:
  /// **'Длинное чтение'**
  String get profileSessionModeReading;

  /// No description provided for @ledgerXpDelta.
  ///
  /// In ru, this message translates to:
  /// **'{delta} XP'**
  String ledgerXpDelta(String delta);

  /// No description provided for @ledgerFreezeDelta.
  ///
  /// In ru, this message translates to:
  /// **'Заморозка: {delta}'**
  String ledgerFreezeDelta(String delta);

  /// No description provided for @readingListTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чтение текстов'**
  String get readingListTitle;

  /// No description provided for @readingListEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Тексты по выбранной теме пока недоступны.'**
  String get readingListEmpty;

  /// No description provided for @readingListErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить тексты'**
  String get readingListErrorTitle;

  /// No description provided for @readingPassageMeta.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин · {words, plural, one{{words} слово} few{{words} слова} many{{words} слов} other{{words} слов}} · {questions, plural, one{{questions} вопрос} few{{questions} вопроса} many{{questions} вопросов} other{{questions} вопросов}}'**
  String readingPassageMeta(int minutes, int words, int questions);

  /// No description provided for @readingStartButton.
  ///
  /// In ru, this message translates to:
  /// **'Начать чтение'**
  String get readingStartButton;

  /// No description provided for @readingTabPassage.
  ///
  /// In ru, this message translates to:
  /// **'Текст'**
  String get readingTabPassage;

  /// No description provided for @readingTabQuestions.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы'**
  String get readingTabQuestions;

  /// No description provided for @readingSubmitButton.
  ///
  /// In ru, this message translates to:
  /// **'Проверить ответы'**
  String get readingSubmitButton;

  /// No description provided for @readingSubmittedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чтение завершено'**
  String get readingSubmittedTitle;

  /// No description provided for @readingScoreSummary.
  ///
  /// In ru, this message translates to:
  /// **'Верно: {correct} из {total}'**
  String readingScoreSummary(int correct, int total);

  /// No description provided for @readingRewardsSummary.
  ///
  /// In ru, this message translates to:
  /// **'+{xp} XP · +{gems} кристаллов'**
  String readingRewardsSummary(int xp, int gems);

  /// No description provided for @readingAnswerHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите ответ'**
  String get readingAnswerHint;

  /// No description provided for @readingCorrectAnswerLabel.
  ///
  /// In ru, this message translates to:
  /// **'Верный ответ: {answer}'**
  String readingCorrectAnswerLabel(String answer);

  /// No description provided for @readingExplanationLabel.
  ///
  /// In ru, this message translates to:
  /// **'Пояснение'**
  String get readingExplanationLabel;

  /// No description provided for @readingLocationLabel.
  ///
  /// In ru, this message translates to:
  /// **'Фрагмент: {location}'**
  String readingLocationLabel(String location);

  /// No description provided for @readingFilterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все темы'**
  String get readingFilterAll;

  /// No description provided for @readingDoneButton.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get readingDoneButton;

  /// No description provided for @readingErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть текст'**
  String get readingErrorTitle;

  /// No description provided for @readingBackTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get readingBackTooltip;

  /// No description provided for @readingAnsweredCount.
  ///
  /// In ru, this message translates to:
  /// **'{answered} из {total}'**
  String readingAnsweredCount(int answered, int total);

  /// No description provided for @authInterestTechnology.
  ///
  /// In ru, this message translates to:
  /// **'Технологии'**
  String get authInterestTechnology;

  /// No description provided for @vocabReviewGuideTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как повторять слова'**
  String get vocabReviewGuideTitle;

  /// No description provided for @vocabReviewGuideTapBody.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на карточку, чтобы открыть перевод и пример в контексте.'**
  String get vocabReviewGuideTapBody;

  /// No description provided for @vocabReviewGuideRateBody.
  ///
  /// In ru, this message translates to:
  /// **'Оцените, насколько легко вспомнили слово, или свайпните карточку влево (не помню) и вправо (помню) — так расписание подстроится под вас.'**
  String get vocabReviewGuideRateBody;

  /// No description provided for @vocabReviewGuideClose.
  ///
  /// In ru, this message translates to:
  /// **'Понятно'**
  String get vocabReviewGuideClose;

  /// No description provided for @vocabReviewHelpTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Подсказка'**
  String get vocabReviewHelpTooltip;

  /// No description provided for @profileDeleteDisclaimer.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт и весь прогресс будут удалены без возможности восстановления.'**
  String get profileDeleteDisclaimer;

  /// No description provided for @weekDayMon.
  ///
  /// In ru, this message translates to:
  /// **'Пн'**
  String get weekDayMon;

  /// No description provided for @weekDayTue.
  ///
  /// In ru, this message translates to:
  /// **'Вт'**
  String get weekDayTue;

  /// No description provided for @weekDayWed.
  ///
  /// In ru, this message translates to:
  /// **'Ср'**
  String get weekDayWed;

  /// No description provided for @weekDayThu.
  ///
  /// In ru, this message translates to:
  /// **'Чт'**
  String get weekDayThu;

  /// No description provided for @weekDayFri.
  ///
  /// In ru, this message translates to:
  /// **'Пт'**
  String get weekDayFri;

  /// No description provided for @weekDaySat.
  ///
  /// In ru, this message translates to:
  /// **'Сб'**
  String get weekDaySat;

  /// No description provided for @weekDaySun.
  ///
  /// In ru, this message translates to:
  /// **'Вс'**
  String get weekDaySun;

  /// No description provided for @learnHeroHeadlinePrefix.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневный '**
  String get learnHeroHeadlinePrefix;

  /// No description provided for @learnHeroHeadlineAccent.
  ///
  /// In ru, this message translates to:
  /// **'урок'**
  String get learnHeroHeadlineAccent;

  /// No description provided for @learnStreakDaysSuffix.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{день} few{дня} many{дней} other{дней}}'**
  String learnStreakDaysSuffix(int count);

  /// No description provided for @leagueRotatingLine1.
  ///
  /// In ru, this message translates to:
  /// **'задания на сегодня'**
  String get leagueRotatingLine1;

  /// No description provided for @leagueRotatingLine2.
  ///
  /// In ru, this message translates to:
  /// **'гонка недели'**
  String get leagueRotatingLine2;

  /// No description provided for @leagueRotatingLine3.
  ///
  /// In ru, this message translates to:
  /// **'награды и запасы'**
  String get leagueRotatingLine3;

  /// No description provided for @vocabNoContextHint.
  ///
  /// In ru, this message translates to:
  /// **'Пример появится после повторения в уроке'**
  String get vocabNoContextHint;

  /// No description provided for @onboardingSlide1Title.
  ///
  /// In ru, this message translates to:
  /// **'Учи язык в своём\nритме'**
  String get onboardingSlide1Title;

  /// No description provided for @onboardingSlide1Subtitle.
  ///
  /// In ru, this message translates to:
  /// **'Подбираем слова и грамматику под ваш уровень и интересы'**
  String get onboardingSlide1Subtitle;

  /// No description provided for @onboardingSlide2Title.
  ///
  /// In ru, this message translates to:
  /// **'Видимый прогресс\nкаждый день'**
  String get onboardingSlide2Title;

  /// No description provided for @onboardingSlide2Subtitle.
  ///
  /// In ru, this message translates to:
  /// **'Короткие уроки, повторение слов и углублённое чтение'**
  String get onboardingSlide2Subtitle;

  /// No description provided for @onboardingSlide3Title.
  ///
  /// In ru, this message translates to:
  /// **'Живая речь\nи понимание'**
  String get onboardingSlide3Title;

  /// No description provided for @onboardingSlide3Subtitle.
  ///
  /// In ru, this message translates to:
  /// **'Тренируйте аудирование, произношение и живой контекст'**
  String get onboardingSlide3Subtitle;

  /// No description provided for @onboardingNextButton.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get onboardingNextButton;

  /// No description provided for @onboardingStartButton.
  ///
  /// In ru, this message translates to:
  /// **'Начать'**
  String get onboardingStartButton;

  /// No description provided for @onboardingSkipButton.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить'**
  String get onboardingSkipButton;

  /// No description provided for @onboardingHaveAccountPrompt.
  ///
  /// In ru, this message translates to:
  /// **'Уже есть аккаунт?'**
  String get onboardingHaveAccountPrompt;

  /// No description provided for @onboardingSignInAction.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get onboardingSignInAction;

  /// No description provided for @learnHabitPromoTitle.
  ///
  /// In ru, this message translates to:
  /// **'Привычка без перегрузки'**
  String get learnHabitPromoTitle;

  /// No description provided for @learnHabitPromoBody.
  ///
  /// In ru, this message translates to:
  /// **'Один короткий урок в день собирает устойчивый ритм и укрепляет память.'**
  String get learnHabitPromoBody;

  /// No description provided for @learnHabitPromoCta.
  ///
  /// In ru, this message translates to:
  /// **'Заниматься сейчас'**
  String get learnHabitPromoCta;

  /// No description provided for @learnRecentSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Недавние уроки'**
  String get learnRecentSectionTitle;

  /// No description provided for @learnRecentLessonMeta.
  ///
  /// In ru, this message translates to:
  /// **'{when} · +{xp} XP'**
  String learnRecentLessonMeta(String when, int xp);

  /// No description provided for @learnRecentLessonFallbackTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневный урок'**
  String get learnRecentLessonFallbackTitle;

  /// No description provided for @readingStatusInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В процессе'**
  String get readingStatusInProgress;

  /// No description provided for @readingStatusCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Пройдено · {percent}%'**
  String readingStatusCompleted(int percent);

  /// No description provided for @readingContinueButton.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить чтение'**
  String get readingContinueButton;

  /// No description provided for @readingRetryButton.
  ///
  /// In ru, this message translates to:
  /// **'Пройти снова'**
  String get readingRetryButton;

  /// No description provided for @learnShareProgress.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться'**
  String get learnShareProgress;

  /// No description provided for @learnShareCopied.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс скопирован'**
  String get learnShareCopied;

  /// No description provided for @leagueAmbientBubble1.
  ///
  /// In ru, this message translates to:
  /// **'Так держать!'**
  String get leagueAmbientBubble1;

  /// No description provided for @leagueAmbientBubble2.
  ///
  /// In ru, this message translates to:
  /// **'Отличная серия'**
  String get leagueAmbientBubble2;

  /// No description provided for @leagueAmbientBubble3.
  ///
  /// In ru, this message translates to:
  /// **'Вперёд к цели'**
  String get leagueAmbientBubble3;

  /// No description provided for @startupConfigErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось запустить приложение'**
  String get startupConfigErrorTitle;

  /// No description provided for @startupConfigErrorBody.
  ///
  /// In ru, this message translates to:
  /// **'Сборка не настроена для подключения к серверу. Переустановите официальную версию или свяжитесь с поддержкой.'**
  String get startupConfigErrorBody;

  /// No description provided for @lessonMicPermissionDeniedHint.
  ///
  /// In ru, this message translates to:
  /// **'Разрешите доступ к микрофону, чтобы записать произношение. Вы также можете ввести фразу вручную ниже.'**
  String get lessonMicPermissionDeniedHint;

  /// No description provided for @lessonMicPermissionPermanentlyDeniedHint.
  ///
  /// In ru, this message translates to:
  /// **'Доступ к микрофону отключён в настройках устройства. Откройте настройки приложения или введите фразу вручную.'**
  String get lessonMicPermissionPermanentlyDeniedHint;

  /// No description provided for @lessonMicOpenSettingsButton.
  ///
  /// In ru, this message translates to:
  /// **'Открыть настройки'**
  String get lessonMicOpenSettingsButton;

  /// No description provided for @lessonCantSpeakNow.
  ///
  /// In ru, this message translates to:
  /// **'Не могу сейчас говорить'**
  String get lessonCantSpeakNow;

  /// No description provided for @lessonCantListenNow.
  ///
  /// In ru, this message translates to:
  /// **'Не могу сейчас слушать'**
  String get lessonCantListenNow;

  /// No description provided for @lessonShowAudioText.
  ///
  /// In ru, this message translates to:
  /// **'Показать текст'**
  String get lessonShowAudioText;

  /// No description provided for @placementSkipTypeDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лучше пройти тест целиком'**
  String get placementSkipTypeDialogTitle;

  /// No description provided for @placementSkipTypeSpeakingBody.
  ///
  /// In ru, this message translates to:
  /// **'Входной тест точнее определяет уровень, когда вы отвечаете голосом. Если сейчас неудобно говорить, мы заменим задания с микрофоном до конца теста.'**
  String get placementSkipTypeSpeakingBody;

  /// No description provided for @placementSkipTypeListeningBody.
  ///
  /// In ru, this message translates to:
  /// **'Входной тест точнее определяет уровень, когда в нём есть аудирование. Если сейчас неудобно слушать, мы заменим задания со звуком до конца теста.'**
  String get placementSkipTypeListeningBody;

  /// No description provided for @placementSkipTypeCancel.
  ///
  /// In ru, this message translates to:
  /// **'Оставить'**
  String get placementSkipTypeCancel;

  /// No description provided for @placementSkipTypeConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Заменить задания'**
  String get placementSkipTypeConfirm;

  /// No description provided for @placementSkipTypeConfirmCountdown.
  ///
  /// In ru, this message translates to:
  /// **'Заменить ({seconds} с)'**
  String placementSkipTypeConfirmCountdown(int seconds);

  /// No description provided for @ttsModelSystemShort.
  ///
  /// In ru, this message translates to:
  /// **'Android TTS'**
  String get ttsModelSystemShort;

  /// No description provided for @ttsModelNeuralShort.
  ///
  /// In ru, this message translates to:
  /// **'Phonon 31M'**
  String get ttsModelNeuralShort;

  /// No description provided for @ttsModelDownloading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка модели · {percent}%'**
  String ttsModelDownloading(int percent);

  /// No description provided for @ttsModelUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить или запустить нейросеть озвучки'**
  String get ttsModelUnavailable;

  /// No description provided for @lessonReadAloudHeading.
  ///
  /// In ru, this message translates to:
  /// **'Прочитайте вслух'**
  String get lessonReadAloudHeading;

  /// No description provided for @lessonArrangeWordsHeading.
  ///
  /// In ru, this message translates to:
  /// **'Составьте фразу из слов'**
  String get lessonArrangeWordsHeading;

  /// No description provided for @lessonPlayAudioSlowSpeed.
  ///
  /// In ru, this message translates to:
  /// **'0.6×'**
  String get lessonPlayAudioSlowSpeed;

  /// No description provided for @profileHapticsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Виброотклик'**
  String get profileHapticsTitle;

  /// No description provided for @vocabSpeakTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Озвучить слово'**
  String get vocabSpeakTooltip;

  /// No description provided for @learnRefillConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить сердца?'**
  String get learnRefillConfirmTitle;

  /// No description provided for @learnRefillConfirmBody.
  ///
  /// In ru, this message translates to:
  /// **'Будет списано 100 кристаллов. Запас сердец пополнится до 5.'**
  String get learnRefillConfirmBody;

  /// No description provided for @learnRefillConfirmAction.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get learnRefillConfirmAction;

  /// No description provided for @learnRefillCancelAction.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get learnRefillCancelAction;

  /// No description provided for @learnPracticeVocabForHeart.
  ///
  /// In ru, this message translates to:
  /// **'Повторить словарь (+1 сердце)'**
  String get learnPracticeVocabForHeart;

  /// No description provided for @learnGrammarLessonTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тренировка темы: {title}'**
  String learnGrammarLessonTitle(String title);

  /// No description provided for @learnGrammarTapHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите, чтобы отработать тему'**
  String get learnGrammarTapHint;

  /// No description provided for @vocabReviewSuggestedBadge.
  ///
  /// In ru, this message translates to:
  /// **'Подходит по времени'**
  String get vocabReviewSuggestedBadge;

  /// No description provided for @vocabReviewRequeuedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Вернём эту карточку в конце сессии'**
  String get vocabReviewRequeuedNotice;

  /// No description provided for @vocabReviewXpEarned.
  ///
  /// In ru, this message translates to:
  /// **'+{xp} XP за повторение'**
  String vocabReviewXpEarned(int xp);

  /// No description provided for @vocabReviewHeartRestored.
  ///
  /// In ru, this message translates to:
  /// **'+1 сердце восстановлено за практику словаря!'**
  String get vocabReviewHeartRestored;

  /// No description provided for @vocabReviewHeartProgress.
  ///
  /// In ru, this message translates to:
  /// **'До +1 сердца: {done} из {target}'**
  String vocabReviewHeartProgress(int done, int target);

  /// No description provided for @vocabContextLabel.
  ///
  /// In ru, this message translates to:
  /// **'Контекст'**
  String get vocabContextLabel;

  /// No description provided for @vocabContextPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Предложение из текста (необязательно)'**
  String get vocabContextPlaceholder;

  /// No description provided for @readingTapWordHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на любое слово в тексте, чтобы сохранить его в словарь'**
  String get readingTapWordHint;

  /// No description provided for @readingSaveWordTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить слово'**
  String get readingSaveWordTitle;

  /// No description provided for @readingWordSavedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Слово «{word}» добавлено в словарь'**
  String readingWordSavedNotice(String word);

  /// No description provided for @readingPlayParagraph.
  ///
  /// In ru, this message translates to:
  /// **'Озвучить абзац'**
  String get readingPlayParagraph;

  /// No description provided for @readingStopAudio.
  ///
  /// In ru, this message translates to:
  /// **'Остановить озвучку'**
  String get readingStopAudio;

  /// No description provided for @readingOfflineBadge.
  ///
  /// In ru, this message translates to:
  /// **'Доступно оффлайн'**
  String get readingOfflineBadge;

  /// No description provided for @readingOfflineSubmittedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Результат сохранён локально и синхронизируется при появлении сети'**
  String get readingOfflineSubmittedNotice;

  /// No description provided for @profileVoiceSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Озвучка и оффлайн-голос'**
  String get profileVoiceSectionTitle;

  /// No description provided for @profileVoiceStatusReady.
  ///
  /// In ru, this message translates to:
  /// **'Оффлайн-голос готов ({sizeMb} МБ)'**
  String profileVoiceStatusReady(String sizeMb);

  /// No description provided for @profileVoiceStatusMissing.
  ///
  /// In ru, this message translates to:
  /// **'Оффлайн-голос не загружен (используется системный)'**
  String get profileVoiceStatusMissing;

  /// No description provided for @profileVoiceStatusDownloading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка голоса: {percent}%'**
  String profileVoiceStatusDownloading(int percent);

  /// No description provided for @profileVoiceWifiOnlyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Загружать голос только по Wi-Fi'**
  String get profileVoiceWifiOnlyTitle;

  /// No description provided for @profileVoiceDownloadAction.
  ///
  /// In ru, this message translates to:
  /// **'Скачать голос'**
  String get profileVoiceDownloadAction;

  /// No description provided for @profileVoiceDeleteAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить кеш голоса'**
  String get profileVoiceDeleteAction;

  /// No description provided for @profileOfflineSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оффлайн-режим'**
  String get profileOfflineSectionTitle;

  /// No description provided for @profileOfflinePackSummary.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено локально: {exercises} заданий, {passages} текстов'**
  String profileOfflinePackSummary(int exercises, int passages);

  /// No description provided for @profileOfflinePackRefresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить оффлайн-пак'**
  String get profileOfflinePackRefresh;

  /// No description provided for @profileOfflinePackUpdating.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем оффлайн-пак…'**
  String get profileOfflinePackUpdating;

  /// No description provided for @profileOfflinePackUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Оффлайн-пак обновлён'**
  String get profileOfflinePackUpdated;

  /// No description provided for @profileNotificationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания о занятиях'**
  String get profileNotificationsTitle;

  /// No description provided for @profileNotificationsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления о серии и словах к повторению'**
  String get profileNotificationsSubtitle;

  /// No description provided for @profileOfflineAudioTitle.
  ///
  /// In ru, this message translates to:
  /// **'Озвучка и оффлайн'**
  String get profileOfflineAudioTitle;

  /// No description provided for @profileOfflineAudioReady.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get profileOfflineAudioReady;

  /// No description provided for @lessonOfflineBanner.
  ///
  /// In ru, this message translates to:
  /// **'Оффлайн-урок: прогресс синхронизируется при появлении сети'**
  String get lessonOfflineBanner;

  /// No description provided for @syncOfflinePackAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Без сети · доступно {exercises} заданий и {passages} текстов'**
  String syncOfflinePackAvailable(int exercises, int passages);

  /// No description provided for @vocabSuggestionsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Варианты перевода'**
  String get vocabSuggestionsTitle;

  /// No description provided for @vocabSuggestionsSearching.
  ///
  /// In ru, this message translates to:
  /// **'Подбираем значения…'**
  String get vocabSuggestionsSearching;

  /// No description provided for @vocabSuggestionsMoreOnline.
  ///
  /// In ru, this message translates to:
  /// **'Найти ещё онлайн'**
  String get vocabSuggestionsMoreOnline;

  /// No description provided for @vocabSuggestionsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Не нашли готовых вариантов — введите свой перевод'**
  String get vocabSuggestionsEmpty;

  /// No description provided for @vocabSuggestionsLemmaHint.
  ///
  /// In ru, this message translates to:
  /// **'Базовая форма: {lemma}'**
  String vocabSuggestionsLemmaHint(String lemma);

  /// No description provided for @vocabPosNoun.
  ///
  /// In ru, this message translates to:
  /// **'сущ.'**
  String get vocabPosNoun;

  /// No description provided for @vocabPosVerb.
  ///
  /// In ru, this message translates to:
  /// **'гл.'**
  String get vocabPosVerb;

  /// No description provided for @vocabPosAdj.
  ///
  /// In ru, this message translates to:
  /// **'прил.'**
  String get vocabPosAdj;

  /// No description provided for @vocabPosAdv.
  ///
  /// In ru, this message translates to:
  /// **'нареч.'**
  String get vocabPosAdv;

  /// No description provided for @vocabPosPrep.
  ///
  /// In ru, this message translates to:
  /// **'предл.'**
  String get vocabPosPrep;

  /// No description provided for @vocabPosConj.
  ///
  /// In ru, this message translates to:
  /// **'союз'**
  String get vocabPosConj;

  /// No description provided for @vocabPosPron.
  ///
  /// In ru, this message translates to:
  /// **'мест.'**
  String get vocabPosPron;

  /// No description provided for @vocabPosPhrase.
  ///
  /// In ru, this message translates to:
  /// **'фраза'**
  String get vocabPosPhrase;

  /// No description provided for @vocabSearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по словам и переводу'**
  String get vocabSearchHint;

  /// No description provided for @vocabSearchEmpty.
  ///
  /// In ru, this message translates to:
  /// **'По запросу ничего не найдено'**
  String get vocabSearchEmpty;

  /// No description provided for @vocabEditAction.
  ///
  /// In ru, this message translates to:
  /// **'Изменить'**
  String get vocabEditAction;

  /// No description provided for @vocabEditWordTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать слово'**
  String get vocabEditWordTitle;

  /// No description provided for @vocabDeleteAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get vocabDeleteAction;

  /// No description provided for @vocabDeleteConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить слово?'**
  String get vocabDeleteConfirmTitle;

  /// No description provided for @vocabDeleteConfirmBody.
  ///
  /// In ru, this message translates to:
  /// **'Слово «{word}» и его история повторений будут удалены.'**
  String vocabDeleteConfirmBody(String word);

  /// No description provided for @readingEmptySubmitTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отправить без ответов?'**
  String get readingEmptySubmitTitle;

  /// No description provided for @readingEmptySubmitBody.
  ///
  /// In ru, this message translates to:
  /// **'Вы пока не ответили ни на один вопрос. Всё равно завершить проверку?'**
  String get readingEmptySubmitBody;

  /// No description provided for @readingEmptySubmitConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get readingEmptySubmitConfirm;

  /// No description provided for @readingReviewYourAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Ваш ответ: {answer}'**
  String readingReviewYourAnswer(String answer);

  /// No description provided for @readingReviewNoAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Нет ответа'**
  String get readingReviewNoAnswer;

  /// No description provided for @readingReviewExpectedAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ: {answer}'**
  String readingReviewExpectedAnswer(String answer);

  /// No description provided for @readingCustomImportCardTitle.
  ///
  /// In ru, this message translates to:
  /// **'Свой текст'**
  String get readingCustomImportCardTitle;

  /// No description provided for @readingCustomImportCardSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Вставьте статью, письмо или песню — тапайте по словам и слушайте абзацы'**
  String get readingCustomImportCardSubtitle;

  /// No description provided for @readingCustomPageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Свой текст'**
  String get readingCustomPageTitle;

  /// No description provided for @readingCustomTitleHint.
  ///
  /// In ru, this message translates to:
  /// **'Название текста (необязательно)'**
  String get readingCustomTitleHint;

  /// No description provided for @readingCustomBodyHint.
  ///
  /// In ru, this message translates to:
  /// **'Вставьте английский текст сюда или отправьте его через «Поделиться» из любого приложения…'**
  String get readingCustomBodyHint;

  /// No description provided for @readingCustomPasteButton.
  ///
  /// In ru, this message translates to:
  /// **'Вставить'**
  String get readingCustomPasteButton;

  /// No description provided for @readingCustomClearButton.
  ///
  /// In ru, this message translates to:
  /// **'Очистить'**
  String get readingCustomClearButton;

  /// No description provided for @readingCustomStartReadingButton.
  ///
  /// In ru, this message translates to:
  /// **'Открыть для чтения'**
  String get readingCustomStartReadingButton;

  /// No description provided for @readingCustomEditButton.
  ///
  /// In ru, this message translates to:
  /// **'Изменить текст'**
  String get readingCustomEditButton;

  /// No description provided for @readingCustomRecentTitle.
  ///
  /// In ru, this message translates to:
  /// **'Недавние тексты'**
  String get readingCustomRecentTitle;

  /// No description provided for @readingCustomEmptyTextError.
  ///
  /// In ru, this message translates to:
  /// **'Введите или вставьте текст на английском'**
  String get readingCustomEmptyTextError;

  /// No description provided for @readingCustomWordCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} слов'**
  String readingCustomWordCount(int count);

  /// No description provided for @readingCustomUntitled.
  ///
  /// In ru, this message translates to:
  /// **'Без названия'**
  String get readingCustomUntitled;

  /// No description provided for @readingCustomDeleteAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить текст'**
  String get readingCustomDeleteAction;

  /// No description provided for @vocabPacksRowTitle.
  ///
  /// In ru, this message translates to:
  /// **'Наборы слов'**
  String get vocabPacksRowTitle;

  /// No description provided for @vocabPacksRowSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Готовые подборки по темам в один тап'**
  String get vocabPacksRowSubtitle;

  /// No description provided for @vocabPacksPageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Наборы слов'**
  String get vocabPacksPageTitle;

  /// No description provided for @vocabPacksPageSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите тему и отметьте слова, которые хотите выучить'**
  String get vocabPacksPageSubtitle;

  /// No description provided for @vocabPacksWordCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} слов'**
  String vocabPacksWordCount(int count);

  /// No description provided for @vocabPacksSelectAll.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать все'**
  String get vocabPacksSelectAll;

  /// No description provided for @vocabPacksDeselectAll.
  ///
  /// In ru, this message translates to:
  /// **'Снять выбор'**
  String get vocabPacksDeselectAll;

  /// No description provided for @vocabPacksAlreadySaved.
  ///
  /// In ru, this message translates to:
  /// **'Уже в словаре'**
  String get vocabPacksAlreadySaved;

  /// No description provided for @vocabPacksAddSelectedAction.
  ///
  /// In ru, this message translates to:
  /// **'Добавить в словарь ({count})'**
  String vocabPacksAddSelectedAction(int count);

  /// No description provided for @vocabPacksAllSavedLabel.
  ///
  /// In ru, this message translates to:
  /// **'Все слова уже в словаре'**
  String get vocabPacksAllSavedLabel;

  /// No description provided for @vocabPacksAddedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено в словарь: {count}'**
  String vocabPacksAddedNotice(int count);

  /// No description provided for @vocabPackTravelTitle.
  ///
  /// In ru, this message translates to:
  /// **'Аэропорт и путешествия'**
  String get vocabPackTravelTitle;

  /// No description provided for @vocabPackTravelDesc.
  ///
  /// In ru, this message translates to:
  /// **'Билеты, пересадки, отель и общение в поездке'**
  String get vocabPackTravelDesc;

  /// No description provided for @vocabPackItTitle.
  ///
  /// In ru, this message translates to:
  /// **'IT и собеседование'**
  String get vocabPackItTitle;

  /// No description provided for @vocabPackItDesc.
  ///
  /// In ru, this message translates to:
  /// **'Рабочие задачи, обсуждение решений и интервью'**
  String get vocabPackItDesc;

  /// No description provided for @vocabPackPhrasalTitle.
  ///
  /// In ru, this message translates to:
  /// **'Повседневные фразовые глаголы'**
  String get vocabPackPhrasalTitle;

  /// No description provided for @vocabPackPhrasalDesc.
  ///
  /// In ru, this message translates to:
  /// **'Живые связки, которые звучат в речи каждый день'**
  String get vocabPackPhrasalDesc;

  /// No description provided for @vocabPackFalseFriendsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ложные друзья переводчика'**
  String get vocabPackFalseFriendsTitle;

  /// No description provided for @vocabPackFalseFriendsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Знакомые на вид слова с неожиданным значением'**
  String get vocabPackFalseFriendsDesc;

  /// No description provided for @vocabPackWorkTitle.
  ///
  /// In ru, this message translates to:
  /// **'Работа и переписка'**
  String get vocabPackWorkTitle;

  /// No description provided for @vocabPackWorkDesc.
  ///
  /// In ru, this message translates to:
  /// **'Деловые письма, созвоны, дедлайны и договорённости'**
  String get vocabPackWorkDesc;

  /// No description provided for @vocabPackSpokenTitle.
  ///
  /// In ru, this message translates to:
  /// **'Живая разговорная речь'**
  String get vocabPackSpokenTitle;

  /// No description provided for @vocabPackSpokenDesc.
  ///
  /// In ru, this message translates to:
  /// **'Реакции, связки и точные выражения для свободной речи'**
  String get vocabPackSpokenDesc;

  /// No description provided for @profileStatsRowTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мой прогресс'**
  String get profileStatsRowTitle;

  /// No description provided for @profileStatsRowSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{level} · серия {streak} дн. · {words} слов'**
  String profileStatsRowSubtitle(String level, int streak, int words);

  /// No description provided for @progressStatsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мой прогресс'**
  String get progressStatsTitle;

  /// No description provided for @progressStatsPeriod30d.
  ///
  /// In ru, this message translates to:
  /// **'30 дн'**
  String get progressStatsPeriod30d;

  /// No description provided for @progressStatsPeriod90d.
  ///
  /// In ru, this message translates to:
  /// **'90 дн'**
  String get progressStatsPeriod90d;

  /// No description provided for @progressStatsPeriodAll.
  ///
  /// In ru, this message translates to:
  /// **'Всё'**
  String get progressStatsPeriodAll;

  /// No description provided for @progressStatsLevelLabel.
  ///
  /// In ru, this message translates to:
  /// **'Текущий уровень'**
  String get progressStatsLevelLabel;

  /// No description provided for @progressStatsTotalXpLabel.
  ///
  /// In ru, this message translates to:
  /// **'Всего XP'**
  String get progressStatsTotalXpLabel;

  /// No description provided for @progressStatsCurrentStreakLabel.
  ///
  /// In ru, this message translates to:
  /// **'Текущая серия'**
  String get progressStatsCurrentStreakLabel;

  /// No description provided for @progressStatsBestStreakLabel.
  ///
  /// In ru, this message translates to:
  /// **'Лучшая серия'**
  String get progressStatsBestStreakLabel;

  /// No description provided for @progressStatsHeatmapTitle.
  ///
  /// In ru, this message translates to:
  /// **'Активность'**
  String get progressStatsHeatmapTitle;

  /// No description provided for @progressStatsHeatmapSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Активных дней: {days}'**
  String progressStatsHeatmapSubtitle(int days);

  /// No description provided for @progressStatsHeatmapLess.
  ///
  /// In ru, this message translates to:
  /// **'Меньше'**
  String get progressStatsHeatmapLess;

  /// No description provided for @progressStatsHeatmapMore.
  ///
  /// In ru, this message translates to:
  /// **'Больше'**
  String get progressStatsHeatmapMore;

  /// No description provided for @progressStatsVocabTitle.
  ///
  /// In ru, this message translates to:
  /// **'Рост словаря'**
  String get progressStatsVocabTitle;

  /// No description provided for @progressStatsVocabTotal.
  ///
  /// In ru, this message translates to:
  /// **'{count} слов'**
  String progressStatsVocabTotal(int count);

  /// No description provided for @progressStatsVocabMastered.
  ///
  /// In ru, this message translates to:
  /// **'Закреплено'**
  String get progressStatsVocabMastered;

  /// No description provided for @progressStatsVocabLearning.
  ///
  /// In ru, this message translates to:
  /// **'В повторении'**
  String get progressStatsVocabLearning;

  /// No description provided for @progressStatsVocabNew.
  ///
  /// In ru, this message translates to:
  /// **'Новые'**
  String get progressStatsVocabNew;

  /// No description provided for @progressStatsVocabDue.
  ///
  /// In ru, this message translates to:
  /// **'К повторению сегодня: {count}'**
  String progressStatsVocabDue(int count);

  /// No description provided for @progressStatsSkillsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Карта навыков'**
  String get progressStatsSkillsTitle;

  /// No description provided for @progressStatsSkillGrammar.
  ///
  /// In ru, this message translates to:
  /// **'Грамматика'**
  String get progressStatsSkillGrammar;

  /// No description provided for @progressStatsSkillVocab.
  ///
  /// In ru, this message translates to:
  /// **'Словарь'**
  String get progressStatsSkillVocab;

  /// No description provided for @progressStatsSkillReading.
  ///
  /// In ru, this message translates to:
  /// **'Чтение'**
  String get progressStatsSkillReading;

  /// No description provided for @progressStatsSkillListening.
  ///
  /// In ru, this message translates to:
  /// **'Аудирование'**
  String get progressStatsSkillListening;

  /// No description provided for @progressStatsSkillSpeaking.
  ///
  /// In ru, this message translates to:
  /// **'Речь'**
  String get progressStatsSkillSpeaking;

  /// No description provided for @progressStatsEmptyHint.
  ///
  /// In ru, this message translates to:
  /// **'Пройдите первый урок или добавьте слова, чтобы здесь появилась динамика'**
  String get progressStatsEmptyHint;

  /// No description provided for @profileWidgetRowTitle.
  ///
  /// In ru, this message translates to:
  /// **'Виджет на главный экран'**
  String get profileWidgetRowTitle;

  /// No description provided for @profileWidgetRowSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Серия, дневная цель и быстрый старт урока'**
  String get profileWidgetRowSubtitle;

  /// No description provided for @profileWidgetPinnedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Запрос на добавление виджета отправлен'**
  String get profileWidgetPinnedNotice;

  /// No description provided for @profileWidgetUnsupportedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте виджет «Языковед» через меню виджетов на рабочем столе'**
  String get profileWidgetUnsupportedNotice;

  /// No description provided for @externalWordsSyncedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено из меню выделения: {count}'**
  String externalWordsSyncedNotice(int count);

  /// No description provided for @authTryGuestLessonButton.
  ///
  /// In ru, this message translates to:
  /// **'Попробовать урок без регистрации'**
  String get authTryGuestLessonButton;

  /// No description provided for @authGuestTrialCompletedBanner.
  ///
  /// In ru, this message translates to:
  /// **'Пробный урок пройден (+{xp} XP, ориентир {level}). Войдите, чтобы сохранить результат.'**
  String authGuestTrialCompletedBanner(int xp, String level);

  /// No description provided for @trialBadgeLabel.
  ///
  /// In ru, this message translates to:
  /// **'ПРОБНЫЙ УРОК'**
  String get trialBadgeLabel;

  /// No description provided for @trialStepCounter.
  ///
  /// In ru, this message translates to:
  /// **'Задание {current} из {total}'**
  String trialStepCounter(int current, int total);

  /// No description provided for @trialCheckAction.
  ///
  /// In ru, this message translates to:
  /// **'Проверить'**
  String get trialCheckAction;

  /// No description provided for @trialContinueAction.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get trialContinueAction;

  /// No description provided for @trialCorrectTitle.
  ///
  /// In ru, this message translates to:
  /// **'Верно!'**
  String get trialCorrectTitle;

  /// No description provided for @trialTypoTitle.
  ///
  /// In ru, this message translates to:
  /// **'Почти идеально — есть небольшая опечатка'**
  String get trialTypoTitle;

  /// No description provided for @trialIncorrectTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не совсем так'**
  String get trialIncorrectTitle;

  /// No description provided for @trialCorrectAnswerLabel.
  ///
  /// In ru, this message translates to:
  /// **'Правильный вариант: {answer}'**
  String trialCorrectAnswerLabel(String answer);

  /// No description provided for @trialCompletedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отличное начало'**
  String get trialCompletedTitle;

  /// No description provided for @trialCompletedSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Вы прошли пробный урок. Войдите в аккаунт, чтобы продолжить обучение и не потерять прогресс.'**
  String get trialCompletedSubtitle;

  /// No description provided for @trialAccuracyMetric.
  ///
  /// In ru, this message translates to:
  /// **'Точность'**
  String get trialAccuracyMetric;

  /// No description provided for @trialEstimatedLevelMetric.
  ///
  /// In ru, this message translates to:
  /// **'Ориентир'**
  String get trialEstimatedLevelMetric;

  /// No description provided for @trialXpMetric.
  ///
  /// In ru, this message translates to:
  /// **'Опыт'**
  String get trialXpMetric;

  /// No description provided for @trialSaveProgressCta.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить прогресс'**
  String get trialSaveProgressCta;

  /// No description provided for @trialBackToAuthAction.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться ко входу'**
  String get trialBackToAuthAction;

  /// No description provided for @vocabExportTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт словаря'**
  String get vocabExportTooltip;

  /// No description provided for @vocabExportSheetTitle.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт словаря'**
  String get vocabExportSheetTitle;

  /// No description provided for @vocabExportSheetSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Сохраните {count} слов в удобном формате'**
  String vocabExportSheetSubtitle(int count);

  /// No description provided for @vocabExportCsvTitle.
  ///
  /// In ru, this message translates to:
  /// **'Таблица CSV'**
  String get vocabExportCsvTitle;

  /// No description provided for @vocabExportCsvSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Открывается в Excel, Google Sheets и Numbers'**
  String get vocabExportCsvSubtitle;

  /// No description provided for @vocabExportAnkiTitle.
  ///
  /// In ru, this message translates to:
  /// **'Колода Anki (.tsv)'**
  String get vocabExportAnkiTitle;

  /// No description provided for @vocabExportAnkiSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Готовый файл для импорта в Anki и AnkiDroid'**
  String get vocabExportAnkiSubtitle;

  /// No description provided for @vocabExportSuccessNotice.
  ///
  /// In ru, this message translates to:
  /// **'Файл готов к отправке'**
  String get vocabExportSuccessNotice;

  /// No description provided for @vocabExportFailedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось экспортировать словарь'**
  String get vocabExportFailedNotice;

  /// No description provided for @reportContentTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Сообщить об ошибке'**
  String get reportContentTooltip;

  /// No description provided for @reportContentSheetTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сообщить об ошибке'**
  String get reportContentSheetTitle;

  /// No description provided for @reportContentSheetSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Подскажите, что не так с этим заданием — мы исправим'**
  String get reportContentSheetSubtitle;

  /// No description provided for @reportReasonTypo.
  ///
  /// In ru, this message translates to:
  /// **'Опечатка в тексте'**
  String get reportReasonTypo;

  /// No description provided for @reportReasonWrongAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Неверный правильный ответ'**
  String get reportReasonWrongAnswer;

  /// No description provided for @reportReasonAudio.
  ///
  /// In ru, this message translates to:
  /// **'Проблема с озвучкой'**
  String get reportReasonAudio;

  /// No description provided for @reportReasonUnclear.
  ///
  /// In ru, this message translates to:
  /// **'Непонятная формулировка'**
  String get reportReasonUnclear;

  /// No description provided for @reportReasonOther.
  ///
  /// In ru, this message translates to:
  /// **'Другое'**
  String get reportReasonOther;

  /// No description provided for @reportCommentHint.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий (необязательно)'**
  String get reportCommentHint;

  /// No description provided for @reportSubmitAction.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get reportSubmitAction;

  /// No description provided for @reportSubmittedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Спасибо! Сообщение отправлено'**
  String get reportSubmittedNotice;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
