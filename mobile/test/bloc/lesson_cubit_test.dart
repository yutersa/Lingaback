import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_cubit.dart';
import 'package:yazykoved_mobile/features/lesson/presentation/lesson_state.dart';

List<ExerciseDomainModel> _sevenTypeExercises() => const <ExerciseDomainModel>[
  ExerciseDomainModel(
    id: 'ex-1',
    type: ExerciseType.matchingPairs,
    question: 'Match the pairs',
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
    question: 'Choose translation',
    correctAnswer: 'книга',
    acceptableAnswers: <String>[],
    options: <String>['книга', 'стол', 'окно'],
    topic: 'objects',
    level: CefrLevel.a1,
    difficulty: 950,
  ),
  ExerciseDomainModel(
    id: 'ex-3',
    type: ExerciseType.wordOrder,
    question: 'Order the words',
    correctAnswer: 'I read books',
    acceptableAnswers: <String>[],
    shuffledWords: <String>['books', 'I', 'read'],
    topic: 'syntax',
    level: CefrLevel.a1,
    difficulty: 1000,
  ),
  ExerciseDomainModel(
    id: 'ex-4',
    type: ExerciseType.fillBlank,
    question: 'Fill in the blank',
    correctAnswer: 'goes',
    acceptableAnswers: <String>[],
    sentence: 'She ___ to work every morning.',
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
    topic: 'greetings',
    level: CefrLevel.a1,
    difficulty: 1000,
  ),
  ExerciseDomainModel(
    id: 'ex-6',
    type: ExerciseType.translation,
    question: 'Translate: Я изучаю английский',
    correctAnswer: 'I study English',
    acceptableAnswers: <String>[],
    topic: 'education',
    level: CefrLevel.a2,
    difficulty: 1100,
  ),
  ExerciseDomainModel(
    id: 'ex-7',
    type: ExerciseType.speaking,
    question: 'Read aloud: Beautiful morning',
    correctAnswer: 'Beautiful morning',
    acceptableAnswers: <String>['A beautiful morning'],
    expectedText: 'Beautiful morning',
    topic: 'pronunciation',
    level: CefrLevel.a2,
    difficulty: 1120,
  ),
];

LessonSessionSnapshot _makeSession({
  String id = 'lesson-1',
  LessonSessionStatus status = LessonSessionStatus.inProgress,
  int currentIndex = 0,
  int remainingHearts = 5,
  int comboStreak = 0,
  int correctCount = 0,
  bool hasUsedSilenceForgiveness = false,
  DateTime? freezeExpiresAtUtc,
  double accuracyRatio = 0.0,
  int xpEarned = 0,
  int heartsLost = 0,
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
  heartsLost: heartsLost,
  exercises: exercises ?? _sevenTypeExercises(),
  startedAtUtc: DateTime.utc(2026, 5, 1, 10),
  completedAtUtc: status == LessonSessionStatus.completed
      ? DateTime.utc(2026, 5, 1, 10, 5)
      : null,
);

final class _FakeLessonRepository() implements LessonRepository {
  final List<
    ({
      String lessonId,
      String userAnswer,
      double responseTimeSeconds,
      String idempotencyKey,
    })
  >
  submitAnswerCalls = [];
  final List<
    ({
      String lessonId,
      int accuracyScore,
      List<String> mispronouncedPhonemes,
      bool? isSilentOrNoise,
      String idempotencyKey,
    })
  >
  submitPronunciationCalls = [];
  final List<({String lessonId, String idempotencyKey})> nextCalls = [];
  final List<({String lessonId, String idempotencyKey})> refillCalls = [];
  final List<({String lessonId, List<String> excludedTypes, String idempotencyKey})>
  skipCalls = [];

  Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
  onLoad;
  Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
    String lessonId,
    String userAnswer,
    double responseTimeSeconds,
    String idempotencyKey,
  )?
  onSubmitAnswer;
  Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
    String lessonId,
    int accuracyScore,
    bool? isSilentOrNoise,
    String idempotencyKey,
  )?
  onSubmitPronunciation;
  Future<Result<LessonSessionSnapshot, AppFailure>> Function(
    String lessonId,
    String idempotencyKey,
  )?
  onAdvanceNext;
  Future<Result<LessonSessionSnapshot, AppFailure>> Function(
    String lessonId,
    String idempotencyKey,
  )?
  onRefill;
  Future<Result<LessonSessionSnapshot, AppFailure>> Function(
    String lessonId,
    List<String> excludedTypes,
    String idempotencyKey,
  )?
  onSkipType;

  void configure({
    Future<Result<LessonSessionSnapshot, AppFailure>> Function(String lessonId)?
    onLoad,
    Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
      String lessonId,
      String userAnswer,
      double responseTimeSeconds,
      String idempotencyKey,
    )?
    onSubmitAnswer,
    Future<Result<LessonEvaluationSnapshot, AppFailure>> Function(
      String lessonId,
      int accuracyScore,
      bool? isSilentOrNoise,
      String idempotencyKey,
    )?
    onSubmitPronunciation,
    Future<Result<LessonSessionSnapshot, AppFailure>> Function(
      String lessonId,
      String idempotencyKey,
    )?
    onAdvanceNext,
    Future<Result<LessonSessionSnapshot, AppFailure>> Function(
      String lessonId,
      String idempotencyKey,
    )?
    onRefill,
  }) {
    if (onLoad != null) {
      this.onLoad = onLoad;
    }
    if (onSubmitAnswer != null) {
      this.onSubmitAnswer = onSubmitAnswer;
    }
    if (onSubmitPronunciation != null) {
      this.onSubmitPronunciation = onSubmitPronunciation;
    }
    if (onAdvanceNext != null) {
      this.onAdvanceNext = onAdvanceNext;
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
  }) async => Ok(_makeSession());

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) {
    final handler = onLoad;
    if (handler != null) {
      return handler(lessonId);
    }
    return Future<Result<LessonSessionSnapshot, AppFailure>>.value(
      Ok(_makeSession(id: lessonId)),
    );
  }

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  }) {
    submitAnswerCalls.add((
      lessonId: lessonId,
      userAnswer: userAnswer,
      responseTimeSeconds: responseTimeSeconds,
      idempotencyKey: idempotencyKey,
    ));
    final handler = onSubmitAnswer;
    if (handler != null) {
      return handler(lessonId, userAnswer, responseTimeSeconds, idempotencyKey);
    }
    return Future<Result<LessonEvaluationSnapshot, AppFailure>>.value(
      Ok(
        LessonEvaluationSnapshot(
          isCorrect: true,
          isTypoAccepted: false,
          feedback: '',
          xpAwarded: 15,
          eloDelta: 8,
          session: _makeSession(
            id: lessonId,
            status: LessonSessionStatus.feedbackGood,
            correctCount: 1,
            comboStreak: 1,
            xpEarned: 15,
          ),
        ),
      ),
    );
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
    submitPronunciationCalls.add((
      lessonId: lessonId,
      accuracyScore: accuracyScore,
      mispronouncedPhonemes: mispronouncedPhonemes,
      isSilentOrNoise: isSilentOrNoise,
      idempotencyKey: idempotencyKey,
    ));
    final handler = onSubmitPronunciation;
    if (handler != null) {
      return handler(lessonId, accuracyScore, isSilentOrNoise, idempotencyKey);
    }
    return Future<Result<LessonEvaluationSnapshot, AppFailure>>.value(
      Ok(
        LessonEvaluationSnapshot(
          isCorrect: true,
          isTypoAccepted: false,
          feedback: '',
          xpAwarded: 20,
          eloDelta: 10,
          session: _makeSession(
            id: lessonId,
            status: LessonSessionStatus.feedbackGood,
            currentIndex: 6,
            correctCount: 7,
            xpEarned: 110,
          ),
        ),
      ),
    );
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) {
    nextCalls.add((lessonId: lessonId, idempotencyKey: idempotencyKey));
    final handler = onAdvanceNext;
    if (handler != null) {
      return handler(lessonId, idempotencyKey);
    }
    return Future<Result<LessonSessionSnapshot, AppFailure>>.value(
      Ok(_makeSession(id: lessonId, status: LessonSessionStatus.completed)),
    );
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) {
    refillCalls.add((lessonId: lessonId, idempotencyKey: idempotencyKey));
    final handler = onRefill;
    if (handler != null) {
      return handler(lessonId, idempotencyKey);
    }
    return Future<Result<LessonSessionSnapshot, AppFailure>>.value(
      Ok(_makeSession(id: lessonId)),
    );
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) async {
    skipCalls.add((
      lessonId: lessonId,
      excludedTypes: List<String>.unmodifiable(excludedTypes),
      idempotencyKey: idempotencyKey,
    ));
    final handler = onSkipType;
    if (handler != null) {
      return await handler(lessonId, excludedTypes, idempotencyKey);
    }
    return Ok(_makeSession(id: lessonId));
  }

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) async =>
      const LessonCompletionContext();
}

void main() {
  late _FakeLessonRepository repo;
  late DateTime nowUtc;
  late int uuidClockMs;
  late UuidV7 uuidV7;

  setUp(() {
    repo = _FakeLessonRepository();
    nowUtc = DateTime.utc(2026, 5, 1, 10);
    uuidClockMs = 1750000000000;
    uuidV7 = UuidV7(nowMsProvider: () => uuidClockMs++);
  });

  LessonCubit buildCubit() =>
      LessonCubit(repo, uuidV7, nowUtcProvider: () => nowUtc);

  group(
    'LessonCubit 7 exercise types, typo acceptance, and completion summary',
    () {
      test('walks through all 7 exercise types, handles typo acceptance, and reaches LessonCompleted with +25 or 0 gems', () async {
        final exercises = _sevenTypeExercises();
        var slot = 0;

        repo.configure(
          onSubmitAnswer: (lessonId, userAnswer, _, _) async {
            final isTypo = slot == 5;
            return Ok(
              LessonEvaluationSnapshot(
                isCorrect: true,
                isTypoAccepted: isTypo,
                feedback: isTypo ? 'I study English' : '',
                xpAwarded: 15,
                eloDelta: 6,
                session: _makeSession(
                  id: lessonId,
                  status: LessonSessionStatus.feedbackGood,
                  currentIndex: slot,
                  correctCount: slot + 1,
                  comboStreak: slot + 1,
                  xpEarned: (slot + 1) * 15,
                  exercises: exercises,
                ),
              ),
            );
          },
          onSubmitPronunciation: (lessonId, accuracyScore, _, _) async => Ok(
            LessonEvaluationSnapshot(
              isCorrect: true,
              isTypoAccepted: false,
              feedback: '',
              xpAwarded: 20,
              eloDelta: 8,
              session: _makeSession(
                id: lessonId,
                status: LessonSessionStatus.feedbackGood,
                currentIndex: 6,
                correctCount: 7,
                comboStreak: 7,
                xpEarned: 110,
                accuracyRatio: 1.0,
                exercises: exercises,
              ),
            ),
          ),
          onAdvanceNext: (lessonId, _) async {
            slot += 1;
            if (slot >= exercises.length) {
              return Ok(
                _makeSession(
                  id: lessonId,
                  status: LessonSessionStatus.completed,
                  currentIndex: 7,
                  correctCount: 7,
                  accuracyRatio: 1.0,
                  xpEarned: 110,
                  exercises: exercises,
                ),
              );
            }
            return Ok(
              _makeSession(
                id: lessonId,
                currentIndex: slot,
                correctCount: slot,
                comboStreak: slot,
                xpEarned: slot * 15,
                exercises: exercises,
              ),
            );
          },
        );

        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load('lesson-1');

        const textAnswers = <String>[
          'cat:кошка,dog:собака',
          'книга',
          'I read books',
          'goes',
          'Good morning',
          'I stduy English',
        ];

        for (var i = 0; i < 6; i++) {
          final active = cubit.state as LessonActive;
          expect(active.session.currentExercise?.type, exercises[i].type);
          nowUtc = nowUtc.add(const Duration(seconds: 2));
          cubit.updateAnswer(textAnswers[i]);
          final failure = await cubit.submitTextAnswer();
          expect(failure, isNull);

          final afterSubmit = cubit.state as LessonActive;
          expect(afterSubmit.evaluation?.isCorrect, isTrue);
          if (i == 5) {
            expect(afterSubmit.evaluation?.isTypoAccepted, isTrue);
            expect(afterSubmit.evaluation?.feedback, 'I study English');
          }
          await cubit.advanceNext();
        }

        final speakingState = cubit.state as LessonActive;
        expect(
          speakingState.session.currentExercise?.type,
          ExerciseType.speaking,
        );
        await cubit.submitPronunciationCapture(
          const SpeechCaptureResult(
            transcript: 'Beautiful mornnig',
            isSilentOrNoise: false,
          ),
        );
        expect(repo.submitPronunciationCalls.single.accuracyScore, 92);
        expect(repo.submitPronunciationCalls.single.isSilentOrNoise, isFalse);

        await cubit.advanceNext();
        final completed = cubit.state as LessonCompleted;
        expect(completed.session.completionGemReward, 25);

        repo.onLoad = (lessonId) async => Ok(
          _makeSession(id: lessonId, status: LessonSessionStatus.completed),
        );
        await cubit.load('lesson-zero');
        expect((cubit.state as LessonCompleted).session.completionGemReward, 0);
      });
    },
  );

  group('LessonCubit speaking silence forgiveness & matcher scoring', () {
    test('1st silent attempt sets isSilenceForgivenessActive with zero heart loss; 2nd silent attempt loses heart', () async {
      final speakingOnly = <ExerciseDomainModel>[_sevenTypeExercises().last];
      var pronCalls = 0;
      repo.configure(
        onLoad: (lessonId) async =>
            Ok(_makeSession(id: lessonId, exercises: speakingOnly)),
        onSubmitPronunciation: (lessonId, accuracyScore, isSilent, _) async {
          pronCalls += 1;
          if (pronCalls == 1) {
            return Ok(
              LessonEvaluationSnapshot(
                isCorrect: false,
                isTypoAccepted: false,
                feedback: '',
                xpAwarded: 0,
                eloDelta: 0,
                session: _makeSession(
                  id: lessonId,
                  hasUsedSilenceForgiveness: true,
                  exercises: speakingOnly,
                ),
              ),
            );
          }
          return Ok(
            LessonEvaluationSnapshot(
              isCorrect: false,
              isTypoAccepted: false,
              feedback: 'Beautiful morning',
              xpAwarded: 0,
              eloDelta: -10,
              session: _makeSession(
                id: lessonId,
                status: LessonSessionStatus.feedbackBad,
                remainingHearts: 4,
                heartsLost: 1,
                hasUsedSilenceForgiveness: true,
                exercises: speakingOnly,
              ),
            ),
          );
        },
      );

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.load('lesson-speak');

      await cubit.submitPronunciationCapture(
        const SpeechCaptureResult(transcript: '', isSilentOrNoise: true),
      );
      final afterFirstSilence = cubit.state as LessonActive;
      expect(afterFirstSilence.isSilenceForgivenessActive, isTrue);
      expect(afterFirstSilence.evaluation, isNull);
      expect(afterFirstSilence.session.remainingHearts, 5);
      expect(afterFirstSilence.session.hasUsedSilenceForgiveness, isTrue);
      expect(repo.submitPronunciationCalls.last.accuracyScore, 0);
      expect(repo.submitPronunciationCalls.last.isSilentOrNoise, isTrue);

      await cubit.submitPronunciationCapture(
        const SpeechCaptureResult(transcript: '  ', isSilentOrNoise: false),
      );
      final afterSecondSilence = cubit.state as LessonActive;
      expect(afterSecondSilence.isSilenceForgivenessActive, isFalse);
      expect(afterSecondSilence.evaluation?.isCorrect, isFalse);
      expect(afterSecondSilence.session.remainingHearts, 4);
    });

    test(
      'strips Read aloud prefix when expectedText and sentence are absent',
      () {
        const ex = ExerciseDomainModel(
          id: 'ex-read',
          type: ExerciseType.speaking,
          question: 'Read aloud: Good evening',
          correctAnswer: '',
          acceptableAnswers: <String>[],
          topic: 'greetings',
          level: CefrLevel.a1,
          difficulty: 900,
        );
        expect(LessonCubit.resolveExpectedSpeechPhrase(ex), 'Good evening');
      },
    );
  });

  group('LessonCubit reload mid-feedback, game_over, freeze timer, and idempotency', () {
    test('reload mid-feedback_good/feedback_bad locks input and allows advanceNext()', () async {
      repo.configure(
        onLoad: (lessonId) async => Ok(
          _makeSession(
            id: lessonId,
            status: LessonSessionStatus.feedbackBad,
            currentIndex: 1,
            remainingHearts: 4,
          ),
        ),
        onAdvanceNext: (lessonId, _) async =>
            Ok(_makeSession(id: lessonId, currentIndex: 2, remainingHearts: 4)),
      );

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.load('lesson-reloaded');

      final active = cubit.state as LessonActive;
      expect(active.evaluation, isNull);
      expect(active.session.status, LessonSessionStatus.feedbackBad);

      cubit.updateAnswer('ignored');
      expect((cubit.state as LessonActive).currentAnswer, '');
      await cubit.submitTextAnswer();
      expect(repo.submitAnswerCalls, isEmpty);

      await cubit.advanceNext();
      expect(repo.nextCalls.length, 1);
      final resumed = cubit.state as LessonActive;
      expect(resumed.session.status, LessonSessionStatus.inProgress);
      expect(resumed.session.currentIndex, 2);
    });

    test('game_over supports 100-gem refill with retry idempotency and INSUFFICIENT_GEMS handling', () async {
      repo.configure(
        onLoad: (lessonId) async => Ok(
          _makeSession(
            id: lessonId,
            status: LessonSessionStatus.gameOver,
            remainingHearts: 0,
            heartsLost: 5,
          ),
        ),
        onRefill: (_, _) async => const Err(
          AppFailure(
            errorCode: 'INSUFFICIENT_GEMS',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Недостаточно кристаллов.',
            httpStatus: 409,
          ),
        ),
      );

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.load('lesson-gameover');
      expect(cubit.state, isA<LessonGameOver>());

      final fail = await cubit.refillHearts();
      expect(fail?.errorCode, 'INSUFFICIENT_GEMS');
      expect(cubit.state, isA<LessonGameOver>());
      expect((cubit.state as LessonGameOver).isRefilling, isFalse);
      final firstKey = repo.refillCalls.single.idempotencyKey;
      expect(UuidV7.isValid(firstKey), isTrue);

      repo.onRefill = (lessonId, _) async => Ok(_makeSession(id: lessonId));
      final ok = await cubit.refillHearts();
      expect(ok, isNull);
      expect(repo.refillCalls.map((c) => c.idempotencyKey), [
        firstKey,
        firstKey,
      ]);
      final active = cubit.state as LessonActive;
      expect(active.session.remainingHearts, 5);
      expect(active.session.status, LessonSessionStatus.inProgress);
    });

    testWidgets(
      'game_over freeze timer blocks advanceNext before expiry and resumes after freeze expires',
      (WidgetTester tester) async {
        final freezeExpires = nowUtc.add(const Duration(seconds: 2));
        repo.configure(
          onLoad: (lessonId) async => Ok(
            _makeSession(
              id: lessonId,
              status: LessonSessionStatus.gameOver,
              remainingHearts: 0,
              freezeExpiresAtUtc: freezeExpires,
            ),
          ),
          onAdvanceNext: (lessonId, _) async => Ok(
            _makeSession(id: lessonId, currentIndex: 3, remainingHearts: 1),
          ),
        );

        final cubit = buildCubit();
        await cubit.load('lesson-freeze');

        final initial = cubit.state as LessonGameOver;
        expect(initial.canContinueFree, isFalse);
        expect(initial.freezeRemaining, const Duration(seconds: 2));

        await cubit.advanceNext();
        expect(repo.nextCalls, isEmpty);

        nowUtc = nowUtc.add(const Duration(seconds: 3));
        await tester.pump(const Duration(seconds: 3));
        final readyToResume = cubit.state as LessonGameOver;
        expect(readyToResume.canContinueFree, isTrue);
        expect(readyToResume.freezeRemaining, Duration.zero);

        await cubit.advanceNext();
        expect(repo.nextCalls.length, 1);
        final resumed = cubit.state as LessonActive;
        expect(resumed.session.status, LessonSessionStatus.inProgress);
        expect(resumed.session.currentIndex, 3);

        await cubit.close();
      },
    );

    test(
      'preserves submitAnswer and advanceNext idempotency keys across retries',
      () async {
        repo.onSubmitAnswer = (_, _, _, _) async => Err(
          AppFailure.networkOffline(clientAction: ClientAction.showBanner),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load('lesson-idem');

        cubit.updateAnswer('cat:кошка,dog:собака');
        final failSubmit = await cubit.submitTextAnswer();
        expect(failSubmit, isNotNull);
        final submitKey = repo.submitAnswerCalls.single.idempotencyKey;

        repo.onSubmitAnswer = (lessonId, _, _, _) async => Ok(
          LessonEvaluationSnapshot(
            isCorrect: true,
            isTypoAccepted: false,
            feedback: '',
            xpAwarded: 10,
            eloDelta: 5,
            session: _makeSession(
              id: lessonId,
              status: LessonSessionStatus.feedbackGood,
            ),
          ),
        );
        await cubit.submitTextAnswer();
        expect(repo.submitAnswerCalls.map((c) => c.idempotencyKey), [
          submitKey,
          submitKey,
        ]);

        repo.onAdvanceNext = (_, _) async => Err(
          AppFailure.networkOffline(clientAction: ClientAction.showBanner),
        );
        final failNext = await cubit.advanceNext();
        expect(failNext, isNotNull);
        final nextKey = repo.nextCalls.single.idempotencyKey;

        repo.onAdvanceNext = (lessonId, _) async =>
            Ok(_makeSession(id: lessonId, currentIndex: 1));
        await cubit.advanceNext();
        expect(repo.nextCalls.map((c) => c.idempotencyKey), [nextKey, nextKey]);
      },
    );

    test('pauseActiveTimer and resumeActiveTimer exclude paused duration from responseTimeSeconds', () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await cubit.load('lesson-timer');

      nowUtc = nowUtc.add(const Duration(seconds: 2));
      cubit.pauseActiveTimer();
      nowUtc = nowUtc.add(const Duration(seconds: 45));
      cubit.resumeActiveTimer();
      nowUtc = nowUtc.add(const Duration(seconds: 3));

      cubit.updateAnswer('cat:кошка,dog:собака');
      final failure = await cubit.submitTextAnswer();
      expect(failure, isNull);
      expect(repo.submitAnswerCalls.single.responseTimeSeconds, 5.0);
    });

    test('skipCurrentExerciseType accumulates excluded types and replaces current slot', () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);
      final base = _sevenTypeExercises();

      repo
        ..onLoad = ((lessonId) async => Ok(
          _makeSession(id: lessonId, currentIndex: 4),
        ))
        ..onSkipType = ((lessonId, excluded, _) async => Ok(
          _makeSession(
            id: lessonId,
            currentIndex: 4,
            exercises: <ExerciseDomainModel>[
              ...base.take(4),
              base[5],
              base[5],
              base[6],
            ],
          ),
        ));

      await cubit.load('lesson-skip');
      final firstSkip = await cubit.skipCurrentExerciseType();
      expect(firstSkip, isNull);
      expect(repo.skipCalls.single.excludedTypes, ['listening']);
      expect(
        (cubit.state as LessonActive).session.currentExercise?.type,
        ExerciseType.translation,
      );

      repo
        ..onLoad = ((lessonId) async => Ok(
          _makeSession(id: lessonId, currentIndex: 6),
        ))
        ..onSkipType = ((lessonId, excluded, _) async => Ok(
          _makeSession(
            id: lessonId,
            currentIndex: 6,
            exercises: <ExerciseDomainModel>[
              ...base.take(6),
              base[5],
            ],
          ),
        ));

      await cubit.load('lesson-skip');
      final secondSkip = await cubit.skipCurrentExerciseType();
      expect(secondSkip, isNull);
      expect(repo.skipCalls.last.excludedTypes, ['speaking']);
      expect(
        (cubit.state as LessonActive).session.currentExercise?.type,
        ExerciseType.translation,
      );
    });
  });
}
