import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/app.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/widgets/lesson_exercise_input.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _FakeSpeechSynthesizer() implements SpeechSynthesizer {
  final List<({String text, double rate})> spokenCalls = [];
  int stopCalls = 0;
  int disposeCalls = 0;

  @override
  Future<void> dispose() async {
    disposeCalls += 1;
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {
    spokenCalls.add((text: text, rate: rate));
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
  }
}

final class _FakeSpeechRecognizer() implements SpeechRecognizer {
  bool available = true;
  int stopCalls = 0;
  int disposeCalls = 0;
  SpeechCaptureResult nextCapture = const SpeechCaptureResult(
    transcript: '',
    isSilentOrNoise: true,
  );

  @override
  Future<void> dispose() async {
    disposeCalls += 1;
  }

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<SpeechCaptureResult> listen({
    String locale = 'en-US',
    Duration timeout = const Duration(seconds: 8),
  }) async => nextCapture;

  @override
  SpeechCaptureResult simulateSilence() =>
      const SpeechCaptureResult(transcript: '', isSilentOrNoise: true);

  @override
  Future<void> stop() async {
    stopCalls += 1;
  }
}

final class _FakeLearnRepository() implements LearnRepository {
  int loadCalls = 0;
  Future<Result<LearnDashboardData, AppFailure>> Function()? onLoad;
  Future<Result<EconomyBalanceSnapshot, AppFailure>> Function()? onRefill;

  void configure({
    Future<Result<LearnDashboardData, AppFailure>> Function()? onLoad,
    Future<Result<EconomyBalanceSnapshot, AppFailure>> Function()? onRefill,
  }) {
    if (onLoad != null) {
      this.onLoad = onLoad;
    }
    if (onRefill != null) {
      this.onRefill = onRefill;
    }
  }

  @override
  Future<Result<LearnDashboardData, AppFailure>> loadDashboard({
    required String regenIdempotencyKey,
  }) {
    loadCalls += 1;
    final handler = onLoad;
    if (handler != null) {
      return handler();
    }
    return Future<Result<LearnDashboardData, AppFailure>>.value(
      Ok(
        LearnDashboardData(
          user:
              UserDomainModel.createNew(
                id: 'user-1',
                email: 'anna@example.com',
                displayName: 'Анна',
                nativeLanguage: 'ru',
                targetLanguage: 'en',
                eloRating: 1350,
              ).copyWith(
                currentLevel: CefrLevel.b1,
                hearts: 3,
                gems: 140,
                currentStreak: 7,
                dailyXpEarned: 20,
              ),
          grammar: const GrammarGraphSnapshot(
            nodes: <GrammarNode>[
              GrammarNode(
                id: 'n1',
                code: 'present_simple',
                title: 'Present Simple',
                cefrLevel: CefrLevel.a1,
                mastery: 0.45,
              ),
              GrammarNode(
                id: 'n2',
                code: 'past_simple',
                title: 'Past Simple',
                cefrLevel: CefrLevel.a2,
                mastery: 0.85,
                prerequisiteCodes: <String>['present_simple'],
                weakPrerequisiteCodes: <String>['present_simple'],
              ),
            ],
          ),
          nextHeartTargetUtc: DateTime.timestamp().add(
            const Duration(minutes: 15),
          ),
        ),
      ),
    );
  }

  @override
  Future<Result<EconomyBalanceSnapshot, AppFailure>> refillHeartsFromShop({
    required String idempotencyKey,
  }) {
    final handler = onRefill;
    if (handler != null) {
      return handler();
    }
    return Future<Result<EconomyBalanceSnapshot, AppFailure>>.value(
      const Ok(
        EconomyBalanceSnapshot(
          gems: 40,
          totalXp: 100,
          dailyXpEarned: 20,
          dailyGoalXp: 50,
          hearts: 5,
          currentStreak: 7,
          longestStreak: 10,
          streakFreezes: 0,
          subscriptionTier: SubscriptionTier.free,
        ),
      ),
    );
  }

  @override
  Future<Result<HeartRegenStatus, AppFailure>> refreshHeartRegen({
    required String idempotencyKey,
  }) async => const Ok(HeartRegenStatus(hearts: 4, heartsRestored: 1));

  @override
  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery({
    required String topicCode,
    required double mastery,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());
}

final class _FakeLessonRepository() implements LessonRepository {
  final List<String> submittedAnswers = <String>[];
  final List<({int accuracyScore, bool? isSilentOrNoise})> submittedSpeech = [];
  final List<String?> generatedGrammarTopics = <String?>[];

  Future<Result<LessonSessionSnapshot, AppFailure>> Function()? onGenerate;
  Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
  onLoad;
  Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
    String lessonId,
    String answer,
  )?
  onSubmitAnswer;
  Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
    String lessonId,
    int accuracy,
    bool? isSilent,
  )?
  onSubmitPronunciation;
  Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
  onAdvance;
  Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
  onRefill;

  void configure({
    Future<Result<LessonSessionSnapshot, AppFailure>> Function()? onGenerate,
    Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
    onLoad,
    Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
      String lessonId,
      String answer,
    )?
    onSubmitAnswer,
    Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
      String lessonId,
      int accuracy,
      bool? isSilent,
    )?
    onSubmitPronunciation,
    Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
    onAdvance,
    Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
    onRefill,
  }) {
    if (onGenerate != null) {
      this.onGenerate = onGenerate;
    }
    if (onLoad != null) {
      this.onLoad = onLoad;
    }
    if (onSubmitAnswer != null) {
      this.onSubmitAnswer = onSubmitAnswer;
    }
    if (onSubmitPronunciation != null) {
      this.onSubmitPronunciation = onSubmitPronunciation;
    }
    if (onAdvance != null) {
      this.onAdvance = onAdvance;
    }
    if (onRefill != null) {
      this.onRefill = onRefill;
    }
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) {
    generatedGrammarTopics.add(grammarTopicCode);
    return onGenerate!();
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) => onLoad!(lessonId);

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  }) {
    submittedAnswers.add(userAnswer);
    return onSubmitAnswer!(lessonId, userAnswer);
  }

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitPronunciation({
    required String lessonId,
    required int accuracyScore,
    List<String> mispronouncedPhonemes = const [],
    bool? isSilentOrNoise,
    String? transcript,
    required String idempotencyKey,
  }) {
    submittedSpeech.add((
      accuracyScore: accuracyScore,
      isSilentOrNoise: isSilentOrNoise,
    ));
    return onSubmitPronunciation!(lessonId, accuracyScore, isSilentOrNoise);
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) => onAdvance!(lessonId);

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) => onRefill!(lessonId);

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) async => Err(AppFailure.unexpected());

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) async =>
      const LessonCompletionContext();
}

final List<RegExp> _bannedJargonPatterns = <RegExp>[
  RegExp(r'\bFSRS\b', caseSensitive: false),
  RegExp(r'\bSM-2\b', caseSensitive: false),
  RegExp(r'R\(\s*t\s*,\s*S\s*\)', caseSensitive: false),
  RegExp(r'\bElo\b', caseSensitive: false),
  RegExp('эло', caseSensitive: false),
  RegExp(r'\bDAG\b', caseSensitive: false),
  RegExp('пререквизит', caseSensitive: false),
  RegExp('пиявк', caseSensitive: false),
  RegExp(r'\bleech\b', caseSensitive: false),
  RegExp('CAT-тест', caseSensitive: false),
  RegExp(r'Каскад\s*1', caseSensitive: false),
  RegExp(r'\bCRDT\b', caseSensitive: false),
  RegExp(r'\boutbox\b', caseSensitive: false),
  RegExp('economy_ledger', caseSensitive: false),
  RegExp(r'\bFSM\b', caseSensitive: false),
  RegExp(r'автомат\s+Мили', caseSensitive: false),
  RegExp('game_over', caseSensitive: false),
  RegExp('feedback_good', caseSensitive: false),
  RegExp('in_progress', caseSensitive: false),
];

void _assertFlatZeroJargonScreen(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.byType(SnackBar), findsNothing);

  for (final widget in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration) {
      expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);
    }
  }

  for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
    final iconData = icon.icon;
    if (iconData != null) {
      expect(iconData.fontFamily, isNot('MaterialIcons'));
    }
  }

  for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
    final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedJargonPatterns) {
      expect(pattern.hasMatch(data), isFalse, reason: 'Found jargon in: $data');
    }
  }
}

void _configureSmallRuViewport(WidgetTester tester) {
  tester.platformDispatcher.localeTestValue = const Locale('ru');
  tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ru')];
  tester.view.physicalSize = const Size(360, 680);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

List<ExerciseDomainModel> _allSevenExercises() => const <ExerciseDomainModel>[
  ExerciseDomainModel(
    id: 'ex-1',
    type: ExerciseType.matchingPairs,
    question: 'Match the words',
    correctAnswer: 'cat:кошка,dog:собака',
    acceptableAnswers: <String>[],
    pairs: <String, String>{'cat': 'кошка', 'dog': 'собака'},
    topic: 'animals',
    level: CefrLevel.a1,
    difficulty: 900,
  ),
  ExerciseDomainModel(
    id: 'ex-2',
    type: ExerciseType.multipleChoice,
    question: 'Choose translation for "book"',
    correctAnswer: 'книга',
    acceptableAnswers: <String>[],
    options: <String>['книга', 'стол'],
    topic: 'objects',
    level: CefrLevel.a1,
    difficulty: 950,
  ),
  ExerciseDomainModel(
    id: 'ex-3',
    type: ExerciseType.wordOrder,
    question: 'Build sentence with duplicates',
    correctAnswer: 'the cat and the dog',
    acceptableAnswers: <String>[],
    shuffledWords: <String>['the', 'cat', 'the', 'dog'],
    topic: 'syntax',
    level: CefrLevel.a1,
    difficulty: 1000,
  ),
  ExerciseDomainModel(
    id: 'ex-4',
    type: ExerciseType.fillBlank,
    question: 'Complete the sentence',
    correctAnswer: 'goes',
    acceptableAnswers: <String>[],
    sentence: 'She ___ to work daily.',
    options: <String>['goes', 'go'],
    topic: 'present_simple',
    level: CefrLevel.a2,
    difficulty: 1050,
  ),
  ExerciseDomainModel(
    id: 'ex-5',
    type: ExerciseType.listening,
    question: 'Type what you hear',
    correctAnswer: 'Good morning',
    acceptableAnswers: <String>[],
    expectedText: 'Good morning',
    options: <String>['Good morning', 'Good night'],
    topic: 'greetings',
    level: CefrLevel.a1,
    difficulty: 1000,
  ),
  ExerciseDomainModel(
    id: 'ex-6',
    type: ExerciseType.translation,
    question: 'Translate: Я учу английский',
    correctAnswer: 'I learn English',
    acceptableAnswers: <String>[],
    topic: 'education',
    level: CefrLevel.a2,
    difficulty: 1100,
  ),
  ExerciseDomainModel(
    id: 'ex-7',
    type: ExerciseType.speaking,
    question: 'Read aloud: Hello world',
    correctAnswer: 'Hello world',
    acceptableAnswers: <String>[],
    expectedText: 'Hello world',
    topic: 'speaking',
    level: CefrLevel.a1,
    difficulty: 950,
  ),
];

LessonSessionSnapshot _sessionAt({
  String id = 'lesson-42',
  LessonSessionStatus status = LessonSessionStatus.inProgress,
  int currentIndex = 0,
  int remainingHearts = 5,
  int comboStreak = 0,
  int correctCount = 0,
  bool hasUsedSilenceForgiveness = false,
  DateTime? freezeExpiresAtUtc,
  double accuracyRatio = 0.0,
  int xpEarned = 0,
  List<ExerciseDomainModel>? exercises,
}) => LessonSessionSnapshot(
  id: id,
  userId: 'user-1',
  status: status,
  currentIndex: currentIndex,
  remainingHearts: remainingHearts,
  comboStreak: comboStreak,
  correctCount: correctCount,
  hasUsedSilenceForgiveness: hasUsedSilenceForgiveness,
  freezeExpiresAtUtc: freezeExpiresAtUtc,
  accuracyRatio: accuracyRatio,
  xpEarned: xpEarned,
  heartsLost: 5 - remainingHearts,
  exercises: exercises ?? _allSevenExercises(),
  startedAtUtc: DateTime.utc(2026, 5, 1, 10),
  completedAtUtc: status == LessonSessionStatus.completed
      ? DateTime.utc(2026, 5, 1, 10, 5)
      : null,
);

void main() {
  late ErrorCatalogRegistry catalog;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  testWidgets(
    '/learn renders status bar, grammar topics with recommendation, 0-heart refill + banner error, and navigates to /profile/ledger',
    (WidgetTester tester) async {
      _configureSmallRuViewport(tester);
      final learnRepo = _FakeLearnRepository();
      final lessonRepo = _FakeLessonRepository();
      var zeroHearts = false;
      learnRepo.configure(
        onLoad: () async => Ok(
          LearnDashboardData(
            user:
                UserDomainModel.createNew(
                  id: 'user-1',
                  email: 'anna@example.com',
                  displayName: 'Анна',
                  nativeLanguage: 'ru',
                  targetLanguage: 'en',
                  eloRating: 1350,
                ).copyWith(
                  currentLevel: CefrLevel.b1,
                  hearts: zeroHearts ? 0 : 3,
                  gems: 140,
                  currentStreak: 7,
                  dailyXpEarned: 20,
                ),
            grammar: const GrammarGraphSnapshot(
              nodes: <GrammarNode>[
                GrammarNode(
                  id: 'n1',
                  code: 'present_simple',
                  title: 'Present Simple',
                  cefrLevel: CefrLevel.a1,
                  mastery: 0.45,
                ),
                GrammarNode(
                  id: 'n2',
                  code: 'past_simple',
                  title: 'Past Simple',
                  cefrLevel: CefrLevel.a2,
                  mastery: 0.85,
                  prerequisiteCodes: <String>['present_simple'],
                  weakPrerequisiteCodes: <String>['present_simple'],
                ),
              ],
            ),
            presets: const <SessionPreset>[
              SessionPreset(
                id: 'interest_business',
                titleRu: 'Работа и экономика',
                titleEn: 'Work & Economics',
                sessionMode: PresetSessionMode.interestPreset,
                minCefrLevel: CefrLevel.a1,
                recommendedForLevels: <CefrLevel>[CefrLevel.b1],
                interestCodes: <String>['business'],
                targetDurationMinutes: 5,
                isRecommended: true,
              ),
              SessionPreset(
                id: 'interest_culture',
                titleRu: 'Культура и история',
                titleEn: 'Culture & History',
                sessionMode: PresetSessionMode.interestPreset,
                minCefrLevel: CefrLevel.a1,
                recommendedForLevels: <CefrLevel>[CefrLevel.b1],
                interestCodes: <String>['culture'],
                targetDurationMinutes: 5,
              ),
            ],
            nextHeartTargetUtc: DateTime.timestamp().add(
              const Duration(minutes: 15),
            ),
          ),
        ),
        onRefill: () async => const Err(
          AppFailure(
            errorCode: 'INSUFFICIENT_GEMS',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Недостаточно кристаллов для покупки.',
            httpStatus: 409,
          ),
        ),
      );

      final db = AppDatabase(NativeDatabase.memory());
      final deps = await AppDependencies.bootstrap(
        database: db,
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: catalog,
        speechSynthesizer: _FakeSpeechSynthesizer(),
        speechRecognizer: _FakeSpeechRecognizer(),
        learnRepository: learnRepo,
        lessonRepository: lessonRepo,
        startOutbox: false,
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('B1'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('3/5'), findsOneWidget);
      expect(find.text('140'), findsOneWidget);
      expect(find.textContaining('+1 через'), findsOneWidget);
      expect(find.text('Начать урок'), findsOneWidget);
      expect(find.byType(EditorialActionPresetPill), findsNWidgets(2));
      expect(find.byType(HabitMosaicPromoCard), findsOneWidget);
      expect(find.text('Привычка без перегрузки'), findsOneWidget);
      expect(find.text('Темы и грамматика'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.byType(GrammarMasteryEmblem), findsOneWidget);
      expect(find.text('45%'), findsOneWidget);
      expect(find.text('85%'), findsOneWidget);
      expect(
        find.text('Сначала лучше освежить: Present Simple'),
        findsOneWidget,
      );
      _assertFlatZeroJargonScreen(tester);

      zeroHearts = true;
      await tester.tap(find.text('140'));
      await tester.pumpAndSettle();
      expect(find.text('История кристаллов'), findsWidgets);
      deps.appRouter.router.pop();
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Сердца закончились'), findsOneWidget);
      expect(find.text('Восстановить за 100 кристаллов'), findsNWidgets(2));
      expect(find.text('Повторить словарь (+1 сердце)'), findsNWidgets(2));
      await tester.tap(find.text('Восстановить за 100 кристаллов').first);
      await tester.pumpAndSettle();
      expect(find.text('Восстановить сердца?'), findsOneWidget);
      await tester.tap(find.text('Восстановить'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Недостаточно кристаллов для покупки.'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.runAsync(deps.dispose);
    },
  );

  testWidgets(
    '/lesson/:lessonId renders all 7 mechanics, typo hint, speaking silence retry + debug trigger, stops speech without disposing, and refreshes /learn on completion',
    (WidgetTester tester) async {
      _configureSmallRuViewport(tester);
      final synth = _FakeSpeechSynthesizer();
      final recog = _FakeSpeechRecognizer()..available = true;
      final learnRepo = _FakeLearnRepository();
      final lessonRepo = _FakeLessonRepository();
      final exercises = _allSevenExercises();
      var currentSlot = 0;

      var speakingAttempts = 0;
      lessonRepo.configure(
        onGenerate: () async =>
            Ok(_sessionAt(id: 'lesson-7', exercises: exercises)),
        onLoad: (lessonId) async =>
            Ok(_sessionAt(id: lessonId, exercises: exercises)),
        onSubmitAnswer: (lessonId, answer) async {
          if (currentSlot == 1) {
            return Ok(
              LessonEvaluationSnapshot(
                isCorrect: true,
                isTypoAccepted: true,
                feedback: 'книга',
                xpAwarded: 12,
                eloDelta: 4,
                session: _sessionAt(
                  id: lessonId,
                  status: LessonSessionStatus.feedbackGood,
                  currentIndex: currentSlot,
                  comboStreak: 2,
                  correctCount: 2,
                  xpEarned: 27,
                  exercises: exercises,
                ),
              ),
            );
          }
          if (currentSlot == 2) {
            return Ok(
              LessonEvaluationSnapshot(
                isCorrect: false,
                isTypoAccepted: false,
                feedback: 'the cat the dog',
                xpAwarded: 0,
                eloDelta: -5,
                session: _sessionAt(
                  id: lessonId,
                  status: LessonSessionStatus.feedbackBad,
                  currentIndex: currentSlot,
                  remainingHearts: 4,
                  correctCount: 2,
                  xpEarned: 27,
                  exercises: exercises,
                ),
              ),
            );
          }
          return Ok(
            LessonEvaluationSnapshot(
              isCorrect: true,
              isTypoAccepted: false,
              feedback: '',
              xpAwarded: 15,
              eloDelta: 6,
              session: _sessionAt(
                id: lessonId,
                status: LessonSessionStatus.feedbackGood,
                currentIndex: currentSlot,
                comboStreak: 2,
                correctCount: currentSlot + 1,
                xpEarned: 15 * (currentSlot + 1),
                exercises: exercises,
              ),
            ),
          );
        },
        onSubmitPronunciation: (lessonId, accuracy, isSilent) async {
          speakingAttempts += 1;
          if (speakingAttempts == 1) {
            return Ok(
              LessonEvaluationSnapshot(
                isCorrect: false,
                isTypoAccepted: false,
                feedback: '',
                xpAwarded: 0,
                eloDelta: 0,
                session: _sessionAt(
                  id: lessonId,
                  currentIndex: 6,
                  remainingHearts: 4,
                  hasUsedSilenceForgiveness: true,
                  exercises: exercises,
                ),
              ),
            );
          }
          return Ok(
            LessonEvaluationSnapshot(
              isCorrect: true,
              isTypoAccepted: false,
              feedback: '',
              xpAwarded: 20,
              eloDelta: 8,
              session: _sessionAt(
                id: lessonId,
                status: LessonSessionStatus.feedbackGood,
                currentIndex: 6,
                remainingHearts: 4,
                correctCount: 6,
                xpEarned: 95,
                exercises: exercises,
              ),
            ),
          );
        },
        onAdvance: (lessonId) async {
          currentSlot += 1;
          if (currentSlot >= exercises.length) {
            return Ok(
              _sessionAt(
                id: lessonId,
                status: LessonSessionStatus.completed,
                currentIndex: 7,
                remainingHearts: 4,
                correctCount: 6,
                accuracyRatio: 0.86,
                xpEarned: 95,
                exercises: exercises,
              ),
            );
          }
          return Ok(
            _sessionAt(
              id: lessonId,
              currentIndex: currentSlot,
              remainingHearts: currentSlot >= 3 ? 4 : 5,
              exercises: exercises,
            ),
          );
        },
      );

      final db = AppDatabase(NativeDatabase.memory());
      final deps = await AppDependencies.bootstrap(
        database: db,
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: catalog,
        speechSynthesizer: synth,
        speechRecognizer: recog,
        learnRepository: learnRepo,
        lessonRepository: lessonRepo,
        startOutbox: false,
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      final initialLearnLoads = learnRepo.loadCalls;

      await tester.tap(find.text('Начать урок'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('cat'));
      await tester.tap(find.text('кошка'));
      await tester.tap(find.text('dog'));
      await tester.tap(find.text('собака'));
      await tester.pump();
      expect(find.text('Сопоставлено 2 из 2'), findsOneWidget);
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      expect(lessonRepo.submittedAnswers.last, 'cat:кошка,dog:собака');
      expect(find.text('Верно!'), findsOneWidget);
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('книга'));
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      expect(
        find.text('Почти точно — небольшая опечатка, ответ засчитан'),
        findsOneWidget,
      );
      final comboPillFinder = find.byType(StreakPillBadge);
      expect(comboPillFinder, findsOneWidget);
      expect(
        find.descendant(of: comboPillFinder, matching: find.text('2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: comboPillFinder, matching: find.text('СЕРИЯ')),
        findsOneWidget,
      );
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      final theChips = find.text('the');
      expect(theChips, findsNWidgets(2));
      await tester.tap(theChips.at(0));
      await tester.tap(find.text('cat'));
      await tester.tap(theChips.at(1));
      await tester.tap(find.text('dog'));
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      expect(lessonRepo.submittedAnswers.last, 'the cat the dog');
      expect(find.text('Неверный ответ'), findsOneWidget);
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      final chipFinder = find.byType(EditorialFilterChip);
      expect(chipFinder, findsNWidgets(2));
      expect(
        tester.widget<EditorialFilterChip>(chipFinder.first).selected,
        isFalse,
      );
      await tester.tap(find.text('goes'));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(FillBlankPromptText),
          matching: find.text('goes'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      expect(find.text('Прослушать'), findsOneWidget);
      expect(find.text('0.6×'), findsOneWidget);
      expect(find.text('Не могу сейчас слушать'), findsOneWidget);
      await tester.tap(find.text('Прослушать'));
      await tester.pump();
      await tester.tap(find.text('Медленно'));
      await tester.pump();
      expect(synth.spokenCalls, [
        (text: 'Good morning', rate: 1.0),
        (text: 'Good morning', rate: 0.6),
      ]);
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Good morning');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      final stopCallsOnAdvance = synth.stopCalls;
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();
      expect(synth.stopCalls, greaterThan(stopCallsOnAdvance));

      await tester.enterText(find.byType(TextField), 'I learn English');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      expect(find.text('Read aloud: Hello world'), findsNothing);
      expect(find.text('Прочитайте вслух'), findsOneWidget);
      expect(find.text('Hello world'), findsOneWidget);

      await tester.tap(find.text('Проверить тишину'));
      await tester.pumpAndSettle();
      expect(
        find.text('Не удалось расслышать — попробуйте произнести ещё раз'),
        findsOneWidget,
      );
      expect(lessonRepo.submittedSpeech.last.isSilentOrNoise, isTrue);

      recog.nextCapture = const SpeechCaptureResult(
        transcript: 'Hello world',
        isSilentOrNoise: false,
      );
      await tester.tap(find.text('Произнести'));
      await tester.pumpAndSettle();
      expect(lessonRepo.submittedSpeech.last.accuracyScore, 100);
      expect(find.text('Верно!'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester);

      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      expect(find.text('Урок завершён'), findsOneWidget);
      expect(find.text('+95 XP'), findsOneWidget);
      expect(find.text('+25'), findsOneWidget);
      expect(find.text('86%'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester);

      final synthStopBeforeExit = synth.stopCalls;
      final recogStopBeforeExit = recog.stopCalls;
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();

      expect(synth.stopCalls, greaterThan(synthStopBeforeExit));
      expect(recog.stopCalls, greaterThan(recogStopBeforeExit));
      expect(synth.disposeCalls, 0);
      expect(recog.disposeCalls, 0);
      expect(learnRepo.loadCalls, greaterThan(initialLearnLoads));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.runAsync(deps.dispose);
    },
  );

  testWidgets(
    '/lesson/:lessonId handles listening MCQ, reload mid-feedback, exit confirmation, and game_over refill',
    (WidgetTester tester) async {
      _configureSmallRuViewport(tester);
      final synth = _FakeSpeechSynthesizer();
      final recog = _FakeSpeechRecognizer()..available = false;
      final learnRepo = _FakeLearnRepository();
      final lessonRepo = _FakeLessonRepository();

      const listeningMcq = ExerciseDomainModel(
        id: 'ex-listen-mcq',
        type: ExerciseType.listening,
        question: 'Choose what you hear',
        correctAnswer: 'Apple',
        acceptableAnswers: <String>[],
        expectedText: 'Apple',
        options: <String>['Apple', 'Banana'],
        topic: 'food',
        level: CefrLevel.a1,
        difficulty: 900,
      );

      lessonRepo.configure(
        onLoad: (lessonId) async => Ok(
          _sessionAt(
            id: lessonId,
            status: LessonSessionStatus.feedbackGood,
            exercises: const <ExerciseDomainModel>[listeningMcq],
          ),
        ),
        onAdvance: (lessonId) async => Ok(
          _sessionAt(
            id: lessonId,
            status: LessonSessionStatus.gameOver,
            remainingHearts: 0,
            exercises: const <ExerciseDomainModel>[listeningMcq],
          ),
        ),
        onRefill: (lessonId) async => Ok(
          _sessionAt(
            id: lessonId,
            exercises: const <ExerciseDomainModel>[listeningMcq],
          ),
        ),
      );

      final db = AppDatabase(NativeDatabase.memory());
      final deps = await AppDependencies.bootstrap(
        database: db,
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: catalog,
        speechSynthesizer: synth,
        speechRecognizer: recog,
        learnRepository: learnRepo,
        lessonRepository: lessonRepo,
        startOutbox: false,
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pump(const Duration(milliseconds: 50));

      unawaited(deps.appRouter.router.push(AppRoutes.lessonPath('lesson-fb')));
      await tester.pumpAndSettle();

      expect(find.text('Apple'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Верно!'), findsOneWidget);
      expect(find.text('Дальше'), findsOneWidget);

      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      expect(find.text('Сердца закончились'), findsOneWidget);
      expect(
        find.text('Восстановить 5 сердец за 100 кристаллов'),
        findsOneWidget,
      );
      await tester.tap(find.text('Восстановить 5 сердец за 100 кристаллов'));
      await tester.pumpAndSettle();

      expect(find.text('5'), findsOneWidget);
      expect(find.text('Проверить'), findsOneWidget);

      await tester.tap(find.byTooltip('Выйти из урока'));
      await tester.pumpAndSettle();
      expect(find.text('Выйти из урока?'), findsOneWidget);
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      expect(find.text('Начать урок'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.runAsync(deps.dispose);
    },
  );

  testWidgets(
    'LessonExerciseInput equalizes matching pair tile heights when right label wraps',
    (WidgetTester tester) async {
      _configureSmallRuViewport(tester);
      final synth = _FakeSpeechSynthesizer();
      final recog = _FakeSpeechRecognizer();
      const longRight = 'посадочный талон для международного рейса';
      const pairsExercise = ExerciseDomainModel(
        id: 'ex-pairs-wrap',
        type: ExerciseType.matchingPairs,
        question: 'Match pairs',
        correctAnswer: '',
        acceptableAnswers: <String>[],
        pairs: <String, String>{'boarding pass': longRight, 'luggage': 'багаж'},
        topic: 'travel',
        level: CefrLevel.a1,
        difficulty: 950,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: LessonExerciseInput(
                exercise: pairsExercise,
                currentAnswer: '',
                isEnabled: true,
                isSilenceForgivenessActive: false,
                speechSynthesizer: synth,
                speechRecognizer: recog,
                onAnswerChanged: (_) {},
                onPronunciationCaptured: (_) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final leftRect = tester.getRect(
        find.ancestor(
          of: find.text('boarding pass'),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final rightRect = tester.getRect(
        find.ancestor(
          of: find.text(longRight),
          matching: find.byType(AnimatedContainer),
        ),
      );

      expect(leftRect.height, rightRect.height);
      expect(leftRect.height, greaterThan(54));
    },
  );

  testWidgets(
    '/learn grammar row tap triggers targeted grammarTopicCode and 0-heart rescue CTA renders alongside refill',
    (WidgetTester tester) async {
      _configureSmallRuViewport(tester);
      final learnRepo = _FakeLearnRepository();
      final lessonRepo = _FakeLessonRepository()
        ..configure(
          onGenerate: () async => Ok(
            _sessionAt(
              id: 'lesson-grammar',
              exercises: const <ExerciseDomainModel>[
                ExerciseDomainModel(
                  id: 'ex-g1',
                  type: ExerciseType.multipleChoice,
                  question: 'Choose past tense',
                  correctAnswer: 'went',
                  acceptableAnswers: <String>[],
                  options: <String>['went', 'go'],
                  topic: 'past_simple',
                  level: CefrLevel.a2,
                  difficulty: 1000,
                ),
              ],
            ),
          ),
          onLoad: (lessonId) async => Ok(
            LessonSessionSnapshot(
              id: lessonId,
              userId: 'user-1',
              status: LessonSessionStatus.inProgress,
              currentIndex: 0,
              remainingHearts: 3,
              comboStreak: 0,
              correctCount: 0,
              hasUsedSilenceForgiveness: false,
              accuracyRatio: 0,
              xpEarned: 0,
              heartsLost: 0,
              exercises: const <ExerciseDomainModel>[
                ExerciseDomainModel(
                  id: 'ex-g1',
                  type: ExerciseType.multipleChoice,
                  question: 'Choose past tense',
                  correctAnswer: 'went',
                  acceptableAnswers: <String>[],
                  options: <String>['went', 'go'],
                  topic: 'past_simple',
                  level: CefrLevel.a2,
                  difficulty: 1000,
                ),
              ],
              startedAtUtc: DateTime.utc(2026, 5, 1, 10),
              isOffline: true,
            ),
          ),
        );

      final db = AppDatabase(NativeDatabase.memory());
      final deps = await AppDependencies.bootstrap(
        database: db,
        tokenStore: InMemoryTokenStore(accessToken: 'jwt-1'),
        errorCatalogRegistry: catalog,
        speechSynthesizer: _FakeSpeechSynthesizer(),
        speechRecognizer: _FakeSpeechRecognizer(),
        learnRepository: learnRepo,
        lessonRepository: lessonRepo,
        startOutbox: false,
      );

      await tester.pumpWidget(YazykovedApp(dependencies: deps));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      await tester.scrollUntilVisible(
        find.text('Past Simple'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Past Simple'));
      await tester.pumpAndSettle();

      expect(lessonRepo.generatedGrammarTopics, <String?>['past_simple']);
      expect(
        find.text('Оффлайн-урок: прогресс синхронизируется при появлении сети'),
        findsOneWidget,
      );
      _assertFlatZeroJargonScreen(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.runAsync(deps.dispose);
    },
  );
}
