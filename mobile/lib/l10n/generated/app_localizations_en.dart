// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Yazykoved';

  @override
  String get navLearn => 'Learn';

  @override
  String get navVocab => 'Vocabulary';

  @override
  String get navLeague => 'League & Quests';

  @override
  String get navProfile => 'Profile';

  @override
  String get authTitle => 'Sign in & Registration';

  @override
  String get authSubtitle =>
      'Sign in or create an account to save your progress';

  @override
  String get placementTitle => 'Level Placement Test';

  @override
  String get placementSubtitle => 'A quick check to tailor your learning plan';

  @override
  String get learnTitle => 'Learn';

  @override
  String get learnSubtitle => 'Daily lessons and grammar topics';

  @override
  String get lessonTitle => 'Daily Lesson';

  @override
  String get lessonSubtitle => '7 exercises tailored to your level';

  @override
  String get vocabTitle => 'Vocabulary';

  @override
  String get vocabSubtitle => 'Personal dictionary and spaced word review';

  @override
  String get vocabReviewTitle => 'Word Review';

  @override
  String get vocabReviewSubtitle =>
      'Flashcards to reinforce words you have learned';

  @override
  String get leagueTitle => 'League & Quests';

  @override
  String get leagueSubtitle => 'Daily quests, weekly league, and bonus shop';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileSubtitle =>
      'Proficiency level, streak, and account settings';

  @override
  String get profileLedgerTitle => 'Gem History';

  @override
  String get profileLedgerSubtitle => 'All gem rewards and purchases';

  @override
  String get actionClose => 'Close';

  @override
  String get actionRetry => 'Retry';

  @override
  String get offlineBannerText => 'Offline · progress is saved on your device';

  @override
  String get syncingBannerText => 'Sending saved progress…';

  @override
  String get errorGeneric =>
      'Could not complete the request. Please try again.';

  @override
  String get errorNetworkOffline =>
      'No internet connection. Please check your network.';

  @override
  String get errorSessionExpired => 'Session expired. Please sign in again.';

  @override
  String get dateToday => 'Today';

  @override
  String get dateTomorrow => 'Tomorrow';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String dateInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'In $count day',
    );
    return '$_temp0';
  }

  @override
  String countdownMinutes(String time) {
    return '+1 in $time';
  }

  @override
  String get authTabLogin => 'Sign in';

  @override
  String get authTabRegister => 'Register';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authEmailHint => 'name@example.com';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authPasswordHint => 'At least 8 characters';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authDisplayNameLabel => 'Name';

  @override
  String get authDisplayNameHint => 'How should we address you';

  @override
  String get authInterestsTitle => 'Topics of interest';

  @override
  String get authInterestDaily => 'Everyday life';

  @override
  String get authInterestTravel => 'Travel';

  @override
  String get authInterestBusiness => 'Work & Business';

  @override
  String get authInterestCulture => 'Culture';

  @override
  String get authInterestScience => 'Science & Technology';

  @override
  String get authSubmitLogin => 'Sign in';

  @override
  String get authSubmitRegister => 'Create account';

  @override
  String get authSocialDivider => 'or';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueWithVk => 'Sign in with VK';

  @override
  String get authValidationEmailEmpty => 'Enter your email address.';

  @override
  String get authValidationEmailInvalid => 'Check your email address format.';

  @override
  String get authValidationPasswordLength =>
      'Password must be between 8 and 128 characters.';

  @override
  String get authValidationDisplayNameEmpty => 'Enter your name.';

  @override
  String get authValidationDisplayNameLength =>
      'Name must be 120 characters or fewer.';

  @override
  String get authOnboardingTitle => 'Account created';

  @override
  String get authOnboardingSubtitle =>
      'Take a short test to tailor lessons to your level, or start from beginner level A1.';

  @override
  String get authOnboardingStartPlacement => 'Determine my level';

  @override
  String get authOnboardingSkipToA1 => 'Start from A1';

  @override
  String get placementIntroTitle => 'Let\'s find your starting level';

  @override
  String get placementIntroBody =>
      'A short 15-question test will help determine your current level and tailor exercises for you.';

  @override
  String get placementStartButton => 'Start test';

  @override
  String get placementSkipButton => 'Skip';

  @override
  String get placementCloseTooltip => 'Exit test';

  @override
  String get placementExitDialogTitle => 'Exit placement test?';

  @override
  String get placementExitDialogBody =>
      'Your current test progress will not be completed. You can return later from your profile.';

  @override
  String get placementExitStay => 'Stay';

  @override
  String get placementExitLeave => 'Exit';

  @override
  String placementProgressLabel(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String get exerciseTypeMultipleChoice => 'Choose the translation';

  @override
  String get exerciseTypeWordOrder => 'Build the phrase';

  @override
  String get exerciseTypeMatchingPairs => 'Match the pairs';

  @override
  String get exerciseTypeFillBlank => 'Fill in the blank';

  @override
  String get exerciseTypeListening => 'Listen and answer';

  @override
  String get exerciseTypeTranslation => 'Translate the phrase';

  @override
  String get exerciseTypeSpeaking => 'Speak aloud';

  @override
  String get placementPlayAudio => 'Play audio';

  @override
  String get placementReplayAudio => 'Replay audio';

  @override
  String get placementMicListen => 'Tap and speak';

  @override
  String get placementMicStop => 'Stop recording';

  @override
  String get placementMicListeningStatus => 'Listening… say the phrase';

  @override
  String get placementMicUnavailableStatus =>
      'Microphone unavailable — type your answer';

  @override
  String get placementMicRetryHint =>
      'Could not hear clearly — try again or type your answer below';

  @override
  String get placementSpeakingFallbackHint => 'Or type the phrase';

  @override
  String get placementAnswerInputHint => 'Enter your answer';

  @override
  String get placementWordOrderSelectedHint =>
      'Tap words below to build the phrase';

  @override
  String get placementMatchingPairsHint => 'Select matching pairs';

  @override
  String get placementSubmitAnswer => 'Submit answer';

  @override
  String get placementValidationAnswerEmpty => 'Enter or select an answer.';

  @override
  String get placementValidationAnswerTooLong =>
      'Answer must be 500 characters or fewer.';

  @override
  String get placementCompletedTitle => 'Your starting level';

  @override
  String get placementCompletedSubtitle =>
      'Your learning program is tailored to your results.';

  @override
  String placementCompletedCountSummary(int count, int total) {
    return 'Answered $count of $total';
  }

  @override
  String get placementCefrA1Title => 'A1 · Beginner';

  @override
  String get placementCefrA1Description =>
      'Familiar basic phrases and simple everyday expressions.';

  @override
  String get placementCefrA2Title => 'A2 · Elementary';

  @override
  String get placementCefrA2Description =>
      'Understanding frequent expressions and simple communication on familiar topics.';

  @override
  String get placementCefrB1Title => 'B1 · Intermediate';

  @override
  String get placementCefrB1Description =>
      'You understand the main points on familiar matters and can hold everyday conversations.';

  @override
  String get placementCefrB2Title => 'B2 · Upper-Intermediate';

  @override
  String get placementCefrB2Description =>
      'Fluent interaction and understanding of complex texts and arguments.';

  @override
  String get placementCefrC1Title => 'C1 · Advanced';

  @override
  String get placementCefrC1Description =>
      'Flexible and precise language use in work, study, and complex discussions.';

  @override
  String get placementCefrC2Title => 'C2 · Mastery';

  @override
  String get placementCefrC2Description =>
      'Effortless understanding of virtually everything heard or read.';

  @override
  String get placementGoToLearn => 'Go to learning';

  @override
  String get placementErrorTitle => 'Could not load test';

  @override
  String get learnStartLesson => 'Start lesson';

  @override
  String get learnHeartsEmptyTitle => 'Out of hearts';

  @override
  String learnHeartsEmptyCountdown(String time) {
    return 'Next heart in $time';
  }

  @override
  String get learnRefillHeartsButton => 'Restore for 100 gems';

  @override
  String get learnGrammarSectionTitle => 'Topics and grammar';

  @override
  String get learnGrammarEmpty =>
      'Grammar topics will appear once the curriculum loads.';

  @override
  String learnRefreshTopicHint(String topicTitle) {
    return 'Better to review first: $topicTitle';
  }

  @override
  String get learnErrorTitle => 'Could not load learning';

  @override
  String learnHeartsValue(int current, int max) {
    return '$current/$max';
  }

  @override
  String learnStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String learnGemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gems',
      one: '$count gem',
    );
    return '$_temp0';
  }

  @override
  String get learnGemsLedgerTooltip => 'Gem history';

  @override
  String learnDailyGoalLabel(int earned, int goal) {
    return 'Daily goal: $earned of $goal XP';
  }

  @override
  String get lessonCloseTooltip => 'Exit lesson';

  @override
  String get lessonExitDialogTitle => 'Exit lesson?';

  @override
  String get lessonExitDialogBody =>
      'Your current lesson will be paused. You can return to it later.';

  @override
  String get lessonExitStay => 'Stay';

  @override
  String get lessonExitLeave => 'Exit';

  @override
  String get lessonErrorTitle => 'Could not load lesson';

  @override
  String lessonProgressLabel(int current, int total) {
    return 'Exercise $current of $total';
  }

  @override
  String lessonComboBadge(int count) {
    return 'Streak $count';
  }

  @override
  String get lessonCheckAnswer => 'Check';

  @override
  String get lessonNextButton => 'Next';

  @override
  String get lessonContinueButton => 'Continue';

  @override
  String get lessonBackToLearn => 'Back to home';

  @override
  String get lessonFeedbackCorrect => 'Correct!';

  @override
  String get lessonTypoAcceptedHint =>
      'Almost exact — minor typo, answer accepted';

  @override
  String get lessonFeedbackWrong => 'Incorrect answer';

  @override
  String lessonCorrectAnswerLabel(String answer) {
    return 'Correct answer: $answer';
  }

  @override
  String lessonXpAwarded(int xp) {
    return '+$xp XP';
  }

  @override
  String get lessonSilenceRetryHint =>
      'Could not hear clearly — try speaking again';

  @override
  String get lessonPlayAudioNormal => 'Play audio';

  @override
  String get lessonPlayAudioSlow => 'Slow';

  @override
  String get lessonMicRecord => 'Speak';

  @override
  String get lessonMicStop => 'Stop recording';

  @override
  String get lessonMicListeningStatus => 'Listening… say the phrase';

  @override
  String get lessonMicUnavailableStatus =>
      'Microphone unavailable — type your answer';

  @override
  String get lessonSpeakingFallbackHint => 'Or type the phrase';

  @override
  String get lessonDebugSilenceButton => 'Simulate silence';

  @override
  String get lessonAnswerInputHint => 'Enter your answer';

  @override
  String get lessonWordOrderHint => 'Tap words below to build the phrase';

  @override
  String get lessonWordOrderClear => 'Clear';

  @override
  String get lessonMatchingPairsHint =>
      'Match pairs from the left and right columns';

  @override
  String lessonMatchingPairsProgress(int matched, int total) {
    return 'Matched $matched of $total';
  }

  @override
  String get lessonFillBlankHint => 'Fill in the blank or choose an option';

  @override
  String get lessonValidationAnswerEmpty => 'Enter or select an answer.';

  @override
  String get lessonValidationAnswerTooLong =>
      'Answer must be 500 characters or fewer.';

  @override
  String get lessonGameOverTitle => 'Out of hearts';

  @override
  String get lessonGameOverBody =>
      'Restore hearts with gems to continue now, or wait for them to regenerate.';

  @override
  String get lessonGameOverRefillButton => 'Restore 5 hearts for 100 gems';

  @override
  String lessonGameOverCountdown(String time) {
    return 'Free continue in $time';
  }

  @override
  String get lessonGameOverContinueFree => 'Continue for free';

  @override
  String get lessonCompletedTitle => 'Lesson complete';

  @override
  String get lessonCompletedSubtitle =>
      'Great work! Your progress has been saved.';

  @override
  String get lessonCompletedXpLabel => 'XP earned';

  @override
  String get lessonCompletedGemsLabel => 'Gems';

  @override
  String get lessonCompletedAccuracyLabel => 'Accuracy';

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
  String get vocabFilterDue => 'Due';

  @override
  String get vocabFilterAll => 'All';

  @override
  String get vocabFilterHard => 'Hard';

  @override
  String get vocabAddWordTooltip => 'Add word';

  @override
  String get vocabAddWordTitle => 'Add word';

  @override
  String get vocabWordLabel => 'English word';

  @override
  String get vocabWordHint => 'For example, journey';

  @override
  String get vocabTranslationLabel => 'Translation';

  @override
  String get vocabTranslationHint => 'For example, journey';

  @override
  String get vocabSaveButton => 'Save';

  @override
  String get vocabValidationWordEmpty => 'Enter a word.';

  @override
  String get vocabValidationWordTooLong =>
      'Word must be 120 characters or fewer.';

  @override
  String get vocabValidationTranslationEmpty => 'Enter a translation.';

  @override
  String get vocabValidationTranslationTooLong =>
      'Translation must be 200 characters or fewer.';

  @override
  String vocabReviewNowCta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Review now ($count words)',
      one: 'Review now ($count word)',
    );
    return '$_temp0';
  }

  @override
  String get vocabStatusHard => 'Hard';

  @override
  String get vocabStatusNew => 'New';

  @override
  String get vocabStatusMastered => 'Mastered';

  @override
  String get vocabStatusLearning => 'Learning';

  @override
  String get vocabEmptyAll =>
      'Your vocabulary is empty. Add your first word to start reviewing.';

  @override
  String get vocabEmptyDue => 'All words are reviewed for today.';

  @override
  String get vocabEmptyHard => 'No hard words right now.';

  @override
  String get vocabErrorTitle => 'Could not load vocabulary';

  @override
  String get vocabReviewCloseTooltip => 'Close review';

  @override
  String vocabReviewProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String get vocabReviewShowTranslation => 'Show translation';

  @override
  String get vocabReviewRateAgain => 'Again';

  @override
  String get vocabReviewRateHard => 'Hard';

  @override
  String get vocabReviewRateGood => 'Good';

  @override
  String get vocabReviewRateEasy => 'Easy';

  @override
  String get vocabReviewCompletedTitle => 'Review complete';

  @override
  String vocabReviewCompletedSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reviewed $count words',
      one: 'Reviewed $count word',
    );
    return '$_temp0';
  }

  @override
  String get vocabReviewBackToVocab => 'Back to vocabulary';

  @override
  String get vocabReviewEmptyTitle => 'All caught up for today';

  @override
  String get vocabReviewEmptyBody =>
      'Words due for review will appear here on schedule.';

  @override
  String get leagueQuestsSectionTitle => 'Daily quests';

  @override
  String get leagueQuestsEmpty => 'No daily quests right now.';

  @override
  String questEarnXp(int target) {
    return 'Earn $target XP';
  }

  @override
  String questCompleteLessons(int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: 'Complete $target lessons',
      one: 'Complete $target lesson',
    );
    return '$_temp0';
  }

  @override
  String questPerfectAnswers(int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: 'Give $target exact answers',
      one: 'Give $target exact answer',
    );
    return '$_temp0';
  }

  @override
  String questSpeakWords(int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: 'Complete $target speaking exercises',
      one: 'Complete $target speaking exercise',
    );
    return '$_temp0';
  }

  @override
  String questProgressCount(int current, int target) {
    return '$current of $target';
  }

  @override
  String get questCompletedBadge => 'Completed';

  @override
  String get leagueSectionTitle => 'Weekly league';

  @override
  String get leagueTierBronze => 'Bronze League';

  @override
  String get leagueTierSilver => 'Silver League';

  @override
  String get leagueTierGold => 'Gold League';

  @override
  String get leagueTierSapphire => 'Sapphire League';

  @override
  String get leagueTierRuby => 'Ruby League';

  @override
  String get leagueTierEmerald => 'Emerald League';

  @override
  String get leagueTierAmethyst => 'Amethyst League';

  @override
  String get leagueTierPearl => 'Pearl League';

  @override
  String get leagueTierObsidian => 'Obsidian League';

  @override
  String get leagueTierDiamond => 'Diamond League';

  @override
  String leagueEndsInDaysHours(int days, int hours) {
    return 'Ends in: ${days}d ${hours}h';
  }

  @override
  String leagueEndsInHoursMinutes(int hours, int minutes) {
    return 'Ends in: ${hours}h ${minutes}m';
  }

  @override
  String get leagueEndedLabel => 'Weekly cycle ending';

  @override
  String get leagueZonePromotion => 'Promotion zone';

  @override
  String get leagueZoneSafe => 'Safe zone';

  @override
  String get leagueZoneRelegation => 'Relegation zone';

  @override
  String get leagueUnavailableMessage =>
      'Complete your first lesson this week to join the leaderboard.';

  @override
  String leagueXpValue(String xp) {
    return '$xp XP';
  }

  @override
  String get leagueShopSectionTitle => 'Shop';

  @override
  String get leagueShopHeartsTitle => 'Restore 5 hearts';

  @override
  String get leagueShopHeartsSubtitle => 'Refill hearts to full capacity';

  @override
  String get leagueShopHeartsFull => 'Full';

  @override
  String get leagueShopFreezeTitle => 'Streak freeze';

  @override
  String leagueShopFreezeSubtitle(int count) {
    return 'Protects your streak if you miss a day (stored: $count of 2)';
  }

  @override
  String get leagueShopFreezeMax => 'Max 2';

  @override
  String get leagueErrorTitle => 'Could not load league and quests';

  @override
  String get profileDirectionLabel => 'Russian → English';

  @override
  String get profileLevelSectionTitle => 'Proficiency level';

  @override
  String profileLevelBandProgress(String nextLevel) {
    return 'Progress to $nextLevel';
  }

  @override
  String get profileLevelMaxReached => 'Highest level reached';

  @override
  String get profileRetakePlacement => 'Retake level test';

  @override
  String get profileCurrentStreakLabel => 'Current streak';

  @override
  String get profileLongestStreakLabel => 'Best streak';

  @override
  String get profileFreezesLabel => 'Freezes';

  @override
  String profileFreezesValue(int count) {
    return '$count of 2';
  }

  @override
  String get profileSettingsSectionTitle => 'Gems and settings';

  @override
  String get profileDailyGoalTitle => 'Daily XP goal';

  @override
  String profileDailyGoalOption(int xp) {
    return '$xp XP';
  }

  @override
  String get profileInterestsTitle => 'Topics of interest';

  @override
  String get profileInterestsEmpty => 'No topics selected';

  @override
  String get profileAccountSectionTitle => 'Account';

  @override
  String get profileLogoutAction => 'Sign out';

  @override
  String get profileLogoutDialogTitle => 'Sign out?';

  @override
  String get profileLogoutDialogBody =>
      'Local data on this device will be cleared. You can sign in again anytime.';

  @override
  String get profileLogoutConfirm => 'Sign out';

  @override
  String get profileDeleteAction => 'Delete account';

  @override
  String get profileDeleteDialogTitle => 'Delete account permanently?';

  @override
  String get profileDeleteDialogBody =>
      'All progress, vocabulary, and history will be permanently deleted. This cannot be undone.';

  @override
  String get profileDeleteConfirm => 'Delete';

  @override
  String get profileCancelAction => 'Cancel';

  @override
  String get profileErrorTitle => 'Could not load profile';

  @override
  String get ledgerBalanceLabel => 'Current balance';

  @override
  String get ledgerEmptyMessage => 'No gem transactions yet.';

  @override
  String get ledgerLoadMore => 'Load more';

  @override
  String get ledgerErrorTitle => 'Could not load history';

  @override
  String get ledgerOpLessonReward => 'Lesson reward';

  @override
  String get ledgerOpQuestReward => 'Daily quest reward';

  @override
  String get ledgerOpShopHeartRefill => 'Heart refill';

  @override
  String get ledgerOpShopStreakFreeze => 'Streak freeze';

  @override
  String get ledgerOpStreakFreezeConsumed => 'Streak freeze used';

  @override
  String get ledgerOpOfflineSync => 'Offline progress sync';

  @override
  String get ledgerOpAdminAdjustment => 'Balance adjustment';

  @override
  String ledgerDateWithTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String lessonFeedbackTypoDetail(String matched) {
    return 'Accepted with a typo. Expected: $matched';
  }

  @override
  String lessonFeedbackExpectedAnswer(String expected) {
    return 'Correct answer: $expected';
  }

  @override
  String get lessonFeedbackPronunciationAccepted => 'Pronunciation accepted!';

  @override
  String lessonFeedbackPronunciationBelow(String expected) {
    return 'Try speaking clearer: $expected';
  }

  @override
  String get learnHeartsUnlimited => 'Unlimited';

  @override
  String get learnPresetsSectionTitle => 'Topic presets';

  @override
  String learnPresetDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get learnLongReadingCardTitle => 'Extended reading';

  @override
  String get learnLongReadingCardSubtitle =>
      'Long English passages with comprehension questions and explanations.';

  @override
  String get learnLongReadingCardButton => 'Browse passages';

  @override
  String get questClaimedBadge => 'Claimed';

  @override
  String leagueQuestClaimButton(int gems) {
    return 'Claim +$gems';
  }

  @override
  String get profileSessionModeTitle => 'Session format';

  @override
  String get profileSessionModeAuto => 'Auto';

  @override
  String get profileSessionModeMicro => 'Micro lessons';

  @override
  String get profileSessionModeReading => 'Long reading';

  @override
  String ledgerXpDelta(String delta) {
    return '$delta XP';
  }

  @override
  String ledgerFreezeDelta(String delta) {
    return 'Freezes: $delta';
  }

  @override
  String get readingListTitle => 'Reading passages';

  @override
  String get readingListEmpty =>
      'No reading passages available for this topic yet.';

  @override
  String get readingListErrorTitle => 'Could not load passages';

  @override
  String readingPassageMeta(int minutes, int words, int questions) {
    String _temp0 = intl.Intl.pluralLogic(
      words,
      locale: localeName,
      other: '$words words',
      one: '$words word',
    );
    String _temp1 = intl.Intl.pluralLogic(
      questions,
      locale: localeName,
      other: '$questions questions',
      one: '$questions question',
    );
    return '$minutes min · $_temp0 · $_temp1';
  }

  @override
  String get readingStartButton => 'Start reading';

  @override
  String get readingTabPassage => 'Passage';

  @override
  String get readingTabQuestions => 'Questions';

  @override
  String get readingSubmitButton => 'Check answers';

  @override
  String get readingSubmittedTitle => 'Reading complete';

  @override
  String readingScoreSummary(int correct, int total) {
    return 'Score: $correct of $total';
  }

  @override
  String readingRewardsSummary(int xp, int gems) {
    return '+$xp XP · +$gems gems';
  }

  @override
  String get readingAnswerHint => 'Type your answer';

  @override
  String readingCorrectAnswerLabel(String answer) {
    return 'Correct answer: $answer';
  }

  @override
  String get readingExplanationLabel => 'Explanation';

  @override
  String readingLocationLabel(String location) {
    return 'Passage ref: $location';
  }

  @override
  String get readingFilterAll => 'All topics';

  @override
  String get readingDoneButton => 'Done';

  @override
  String get readingErrorTitle => 'Could not open passage';

  @override
  String get readingBackTooltip => 'Back';

  @override
  String readingAnsweredCount(int answered, int total) {
    return '$answered of $total';
  }

  @override
  String get authInterestTechnology => 'Technology';

  @override
  String get vocabReviewGuideTitle => 'How to review words';

  @override
  String get vocabReviewGuideTapBody =>
      'Tap the card to reveal the translation and context sentence.';

  @override
  String get vocabReviewGuideRateBody =>
      'Rate how easily you recalled the word, or swipe left (forgot) and right (remembered), so your review schedule adapts.';

  @override
  String get vocabReviewGuideClose => 'Got it';

  @override
  String get vocabReviewHelpTooltip => 'Quick guide';

  @override
  String get profileDeleteDisclaimer =>
      'Your account and all progress will be permanently deleted.';

  @override
  String get weekDayMon => 'Mon';

  @override
  String get weekDayTue => 'Tue';

  @override
  String get weekDayWed => 'Wed';

  @override
  String get weekDayThu => 'Thu';

  @override
  String get weekDayFri => 'Fri';

  @override
  String get weekDaySat => 'Sat';

  @override
  String get weekDaySun => 'Sun';

  @override
  String get learnHeroHeadlinePrefix => 'Daily ';

  @override
  String get learnHeroHeadlineAccent => 'lesson';

  @override
  String learnStreakDaysSuffix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return '$_temp0';
  }

  @override
  String get leagueRotatingLine1 => 'today\'s quests';

  @override
  String get leagueRotatingLine2 => 'weekly race';

  @override
  String get leagueRotatingLine3 => 'rewards and boosts';

  @override
  String get vocabNoContextHint =>
      'An example will appear after a lesson review';

  @override
  String get onboardingSlide1Title => 'Learn languages\nat your own pace';

  @override
  String get onboardingSlide1Subtitle =>
      'Vocabulary and grammar tailored to your level and interests';

  @override
  String get onboardingSlide2Title => 'Visible progress\nevery day';

  @override
  String get onboardingSlide2Subtitle =>
      'Short lessons, spaced word review, and deep reading';

  @override
  String get onboardingSlide3Title => 'Natural speech\nand comprehension';

  @override
  String get onboardingSlide3Subtitle =>
      'Practice listening, speaking, and real-world context';

  @override
  String get onboardingNextButton => 'Next';

  @override
  String get onboardingStartButton => 'Get started';

  @override
  String get onboardingSkipButton => 'Skip';

  @override
  String get onboardingHaveAccountPrompt => 'Already have an account?';

  @override
  String get onboardingSignInAction => 'Sign in';

  @override
  String get learnHabitPromoTitle => 'A habit without burnout';

  @override
  String get learnHabitPromoBody =>
      'One short lesson a day builds steady rhythm and lasting recall.';

  @override
  String get learnHabitPromoCta => 'Practice now';

  @override
  String get learnRecentSectionTitle => 'Recent lessons';

  @override
  String learnRecentLessonMeta(String when, int xp) {
    return '$when · +$xp XP';
  }

  @override
  String get learnRecentLessonFallbackTitle => 'Daily lesson';

  @override
  String get readingStatusInProgress => 'In progress';

  @override
  String readingStatusCompleted(int percent) {
    return 'Completed · $percent%';
  }

  @override
  String get readingContinueButton => 'Continue reading';

  @override
  String get readingRetryButton => 'Read again';

  @override
  String get learnShareProgress => 'Share';

  @override
  String get learnShareCopied => 'Progress copied';

  @override
  String get leagueAmbientBubble1 => 'Keep it up!';

  @override
  String get leagueAmbientBubble2 => 'Great streak';

  @override
  String get leagueAmbientBubble3 => 'Onward!';

  @override
  String get startupConfigErrorTitle => 'Unable to start app';

  @override
  String get startupConfigErrorBody =>
      'This build is missing a valid server address. Reinstall the official release or contact support.';

  @override
  String get lessonMicPermissionDeniedHint =>
      'Allow microphone access to record pronunciation, or type the phrase below.';

  @override
  String get lessonMicPermissionPermanentlyDeniedHint =>
      'Microphone access is disabled in system settings. Open app settings or type the phrase below.';

  @override
  String get lessonMicOpenSettingsButton => 'Open settings';

  @override
  String get lessonCantSpeakNow => 'Can\'t speak right now';

  @override
  String get lessonCantListenNow => 'Can\'t listen right now';

  @override
  String get lessonShowAudioText => 'Show text';

  @override
  String get placementSkipTypeDialogTitle => 'Best taken with all formats';

  @override
  String get placementSkipTypeSpeakingBody =>
      'The placement test measures your level more accurately with speaking tasks. If you can\'t speak right now, we\'ll replace microphone tasks for the rest of this test.';

  @override
  String get placementSkipTypeListeningBody =>
      'The placement test measures your level more accurately with listening tasks. If you can\'t listen right now, we\'ll replace audio tasks for the rest of this test.';

  @override
  String get placementSkipTypeCancel => 'Keep';

  @override
  String get placementSkipTypeConfirm => 'Replace tasks';

  @override
  String placementSkipTypeConfirmCountdown(int seconds) {
    return 'Replace (${seconds}s)';
  }

  @override
  String get ttsModelSystemShort => 'Android TTS';

  @override
  String get ttsModelNeuralShort => 'Phonon 31M';

  @override
  String ttsModelDownloading(int percent) {
    return 'Downloading model · $percent%';
  }

  @override
  String get ttsModelUnavailable =>
      'Could not download or run the neural voice model';

  @override
  String get lessonReadAloudHeading => 'Read aloud';

  @override
  String get lessonArrangeWordsHeading => 'Arrange the words';

  @override
  String get lessonPlayAudioSlowSpeed => '0.6×';

  @override
  String get profileHapticsTitle => 'Haptic feedback';

  @override
  String get vocabSpeakTooltip => 'Pronounce word';

  @override
  String get learnRefillConfirmTitle => 'Restore hearts?';

  @override
  String get learnRefillConfirmBody =>
      'This will spend 100 gems and refill your hearts to 5.';

  @override
  String get learnRefillConfirmAction => 'Restore';

  @override
  String get learnRefillCancelAction => 'Cancel';

  @override
  String get learnPracticeVocabForHeart => 'Practice vocabulary (+1 heart)';

  @override
  String learnGrammarLessonTitle(String title) {
    return 'Practice topic: $title';
  }

  @override
  String get learnGrammarTapHint => 'Tap to practice this topic';

  @override
  String get vocabReviewSuggestedBadge => 'Good pace match';

  @override
  String get vocabReviewRequeuedNotice =>
      'We will bring this card back at the end';

  @override
  String vocabReviewXpEarned(int xp) {
    return '+$xp XP for review';
  }

  @override
  String get vocabReviewHeartRestored =>
      '+1 heart restored from vocabulary practice!';

  @override
  String vocabReviewHeartProgress(int done, int target) {
    return 'To +1 heart: $done of $target';
  }

  @override
  String get vocabContextLabel => 'Context';

  @override
  String get vocabContextPlaceholder => 'Sentence from text (optional)';

  @override
  String get readingTapWordHint =>
      'Tap any word in the text to save it to your vocabulary';

  @override
  String get readingSaveWordTitle => 'Save word';

  @override
  String readingWordSavedNotice(String word) {
    return 'Saved \"$word\" to vocabulary';
  }

  @override
  String get readingPlayParagraph => 'Read paragraph aloud';

  @override
  String get readingStopAudio => 'Stop audio';

  @override
  String get readingOfflineBadge => 'Available offline';

  @override
  String get readingOfflineSubmittedNotice =>
      'Saved locally and will sync when back online';

  @override
  String get profileVoiceSectionTitle => 'Voice & offline audio';

  @override
  String profileVoiceStatusReady(String sizeMb) {
    return 'Offline voice ready ($sizeMb MB)';
  }

  @override
  String get profileVoiceStatusMissing =>
      'Offline voice not downloaded (using system voice)';

  @override
  String profileVoiceStatusDownloading(int percent) {
    return 'Downloading voice: $percent%';
  }

  @override
  String get profileVoiceWifiOnlyTitle => 'Download voice on Wi-Fi only';

  @override
  String get profileVoiceDownloadAction => 'Download voice';

  @override
  String get profileVoiceDeleteAction => 'Delete voice cache';

  @override
  String get profileOfflineSectionTitle => 'Offline mode';

  @override
  String profileOfflinePackSummary(int exercises, int passages) {
    return 'Saved locally: $exercises exercises, $passages passages';
  }

  @override
  String get profileOfflinePackRefresh => 'Update offline pack';

  @override
  String get profileOfflinePackUpdating => 'Downloading offline pack…';

  @override
  String get profileOfflinePackUpdated => 'Offline pack updated';

  @override
  String get profileNotificationsTitle => 'Study reminders';

  @override
  String get profileNotificationsSubtitle =>
      'Alerts for streak protection and due words';

  @override
  String get profileOfflineAudioTitle => 'Voice & offline';

  @override
  String get profileOfflineAudioReady => 'Ready';

  @override
  String get lessonOfflineBanner =>
      'Offline lesson: progress will sync when online';

  @override
  String syncOfflinePackAvailable(int exercises, int passages) {
    return 'Offline · $exercises exercises and $passages passages ready';
  }

  @override
  String get vocabSuggestionsTitle => 'Translation suggestions';

  @override
  String get vocabSuggestionsSearching => 'Looking up meanings…';

  @override
  String get vocabSuggestionsMoreOnline => 'Find more online';

  @override
  String get vocabSuggestionsEmpty =>
      'No suggestions found — enter your own translation';

  @override
  String vocabSuggestionsLemmaHint(String lemma) {
    return 'Base form: $lemma';
  }

  @override
  String get vocabPosNoun => 'n.';

  @override
  String get vocabPosVerb => 'v.';

  @override
  String get vocabPosAdj => 'adj.';

  @override
  String get vocabPosAdv => 'adv.';

  @override
  String get vocabPosPrep => 'prep.';

  @override
  String get vocabPosConj => 'conj.';

  @override
  String get vocabPosPron => 'pron.';

  @override
  String get vocabPosPhrase => 'phr.';

  @override
  String get vocabSearchHint => 'Search words and translations';

  @override
  String get vocabSearchEmpty => 'No matching words found';

  @override
  String get vocabEditAction => 'Edit';

  @override
  String get vocabEditWordTitle => 'Edit word';

  @override
  String get vocabDeleteAction => 'Delete';

  @override
  String get vocabDeleteConfirmTitle => 'Delete word?';

  @override
  String vocabDeleteConfirmBody(String word) {
    return '“$word” and its review history will be deleted.';
  }

  @override
  String get readingEmptySubmitTitle => 'Submit without answers?';

  @override
  String get readingEmptySubmitBody =>
      'You haven\'t answered any questions yet. Submit anyway?';

  @override
  String get readingEmptySubmitConfirm => 'Submit anyway';

  @override
  String readingReviewYourAnswer(String answer) {
    return 'Your answer: $answer';
  }

  @override
  String get readingReviewNoAnswer => 'No answer';

  @override
  String readingReviewExpectedAnswer(String answer) {
    return 'Correct answer: $answer';
  }

  @override
  String get readingCustomImportCardTitle => 'Your own text';

  @override
  String get readingCustomImportCardSubtitle =>
      'Paste an article, email, or song — tap words to save and listen aloud';

  @override
  String get readingCustomPageTitle => 'Mini Reader';

  @override
  String get readingCustomTitleHint => 'Title (optional)';

  @override
  String get readingCustomBodyHint =>
      'Paste English text here or send it via Share from any app…';

  @override
  String get readingCustomPasteButton => 'Paste';

  @override
  String get readingCustomClearButton => 'Clear';

  @override
  String get readingCustomStartReadingButton => 'Open reader';

  @override
  String get readingCustomEditButton => 'Edit text';

  @override
  String get readingCustomRecentTitle => 'Recent texts';

  @override
  String get readingCustomEmptyTextError => 'Enter or paste some English text';

  @override
  String readingCustomWordCount(int count) {
    return '$count words';
  }

  @override
  String get readingCustomUntitled => 'Untitled';

  @override
  String get readingCustomDeleteAction => 'Delete text';

  @override
  String get vocabPacksRowTitle => 'Word packs';

  @override
  String get vocabPacksRowSubtitle => 'Curated topic bundles in one tap';

  @override
  String get vocabPacksPageTitle => 'Word packs';

  @override
  String get vocabPacksPageSubtitle =>
      'Pick a topic and select the words you want to learn';

  @override
  String vocabPacksWordCount(int count) {
    return '$count words';
  }

  @override
  String get vocabPacksSelectAll => 'Select all';

  @override
  String get vocabPacksDeselectAll => 'Deselect all';

  @override
  String get vocabPacksAlreadySaved => 'In vocabulary';

  @override
  String vocabPacksAddSelectedAction(int count) {
    return 'Add to vocabulary ($count)';
  }

  @override
  String get vocabPacksAllSavedLabel => 'All words already saved';

  @override
  String vocabPacksAddedNotice(int count) {
    return 'Added to vocabulary: $count';
  }

  @override
  String get vocabPackTravelTitle => 'Airport & Travel';

  @override
  String get vocabPackTravelDesc =>
      'Flights, layovers, hotels, and getting around';

  @override
  String get vocabPackItTitle => 'Tech & Interviews';

  @override
  String get vocabPackItDesc =>
      'Engineering discussions, projects, and interviews';

  @override
  String get vocabPackPhrasalTitle => 'Everyday Phrasal Verbs';

  @override
  String get vocabPackPhrasalDesc =>
      'Natural verb combinations used in daily speech';

  @override
  String get vocabPackFalseFriendsTitle => 'False Friends';

  @override
  String get vocabPackFalseFriendsDesc =>
      'Familiar-looking words with surprising meanings';

  @override
  String get vocabPackWorkTitle => 'Work & Email';

  @override
  String get vocabPackWorkDesc => 'Emails, calls, deadlines, and agreements';

  @override
  String get vocabPackSpokenTitle => 'Natural Conversation';

  @override
  String get vocabPackSpokenDesc =>
      'Reactions, transitions, and natural everyday idioms';

  @override
  String get profileStatsRowTitle => 'My progress';

  @override
  String profileStatsRowSubtitle(String level, int streak, int words) {
    return '$level · $streak-day streak · $words words';
  }

  @override
  String get progressStatsTitle => 'My progress';

  @override
  String get progressStatsPeriod30d => '30d';

  @override
  String get progressStatsPeriod90d => '90d';

  @override
  String get progressStatsPeriodAll => 'All';

  @override
  String get progressStatsLevelLabel => 'Current level';

  @override
  String get progressStatsTotalXpLabel => 'Total XP';

  @override
  String get progressStatsCurrentStreakLabel => 'Current streak';

  @override
  String get progressStatsBestStreakLabel => 'Best streak';

  @override
  String get progressStatsHeatmapTitle => 'Activity';

  @override
  String progressStatsHeatmapSubtitle(int days) {
    return 'Active days: $days';
  }

  @override
  String get progressStatsHeatmapLess => 'Less';

  @override
  String get progressStatsHeatmapMore => 'More';

  @override
  String get progressStatsVocabTitle => 'Vocabulary growth';

  @override
  String progressStatsVocabTotal(int count) {
    return '$count words';
  }

  @override
  String get progressStatsVocabMastered => 'Mastered';

  @override
  String get progressStatsVocabLearning => 'In review';

  @override
  String get progressStatsVocabNew => 'New';

  @override
  String progressStatsVocabDue(int count) {
    return 'Due today: $count';
  }

  @override
  String get progressStatsSkillsTitle => 'Skills overview';

  @override
  String get progressStatsSkillGrammar => 'Grammar';

  @override
  String get progressStatsSkillVocab => 'Vocabulary';

  @override
  String get progressStatsSkillReading => 'Reading';

  @override
  String get progressStatsSkillListening => 'Listening';

  @override
  String get progressStatsSkillSpeaking => 'Speaking';

  @override
  String get progressStatsEmptyHint =>
      'Complete your first lesson or add words to see your progress here';

  @override
  String get profileWidgetRowTitle => 'Home screen widget';

  @override
  String get profileWidgetRowSubtitle =>
      'Streak, daily goal, and quick lesson start';

  @override
  String get profileWidgetPinnedNotice => 'Widget pin request sent';

  @override
  String get profileWidgetUnsupportedNotice =>
      'Add the Yazykoved widget from your home screen widget picker';

  @override
  String externalWordsSyncedNotice(int count) {
    return 'Saved from text selection: $count';
  }

  @override
  String get authTryGuestLessonButton => 'Try a lesson without signing up';

  @override
  String authGuestTrialCompletedBanner(int xp, String level) {
    return 'Trial lesson finished (+$xp XP, est. $level). Sign in to save your progress.';
  }

  @override
  String get trialBadgeLabel => 'TRIAL LESSON';

  @override
  String trialStepCounter(int current, int total) {
    return 'Exercise $current of $total';
  }

  @override
  String get trialCheckAction => 'Check';

  @override
  String get trialContinueAction => 'Continue';

  @override
  String get trialCorrectTitle => 'Correct!';

  @override
  String get trialTypoTitle => 'Almost exact — tiny typo';

  @override
  String get trialIncorrectTitle => 'Not quite';

  @override
  String trialCorrectAnswerLabel(String answer) {
    return 'Correct answer: $answer';
  }

  @override
  String get trialCompletedTitle => 'Great start';

  @override
  String get trialCompletedSubtitle =>
      'You finished the trial lesson. Sign in to continue learning and keep your progress.';

  @override
  String get trialAccuracyMetric => 'Accuracy';

  @override
  String get trialEstimatedLevelMetric => 'Starting level';

  @override
  String get trialXpMetric => 'XP earned';

  @override
  String get trialSaveProgressCta => 'Save progress';

  @override
  String get trialBackToAuthAction => 'Back to sign in';

  @override
  String get vocabExportTooltip => 'Export vocabulary';

  @override
  String get vocabExportSheetTitle => 'Export vocabulary';

  @override
  String vocabExportSheetSubtitle(int count) {
    return 'Save $count words in your preferred format';
  }

  @override
  String get vocabExportCsvTitle => 'CSV spreadsheet';

  @override
  String get vocabExportCsvSubtitle =>
      'Opens in Excel, Google Sheets, and Numbers';

  @override
  String get vocabExportAnkiTitle => 'Anki deck (.tsv)';

  @override
  String get vocabExportAnkiSubtitle =>
      'Ready to import into Anki and AnkiDroid';

  @override
  String get vocabExportSuccessNotice => 'Export file ready to share';

  @override
  String get vocabExportFailedNotice => 'Could not export vocabulary';

  @override
  String get reportContentTooltip => 'Report an issue';

  @override
  String get reportContentSheetTitle => 'Report an issue';

  @override
  String get reportContentSheetSubtitle =>
      'Tell us what went wrong with this item so we can fix it';

  @override
  String get reportReasonTypo => 'Typo in text';

  @override
  String get reportReasonWrongAnswer => 'Wrong answer key';

  @override
  String get reportReasonAudio => 'Audio issue';

  @override
  String get reportReasonUnclear => 'Unclear prompt';

  @override
  String get reportReasonOther => 'Other';

  @override
  String get reportCommentHint => 'Comment (optional)';

  @override
  String get reportSubmitAction => 'Send report';

  @override
  String get reportSubmittedNotice => 'Thanks! Report submitted';
}
