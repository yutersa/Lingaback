import 'dart:convert';
import 'package:lingua_math_core/lingua_math_core.dart';

void main() {
  final t0 = DateTime.utc(2026, 10, 14, 12);

  final srsEngine = const Sm2FsrsHybridEngine();
  final srsOverdueEngine = const Sm2FsrsHybridEngine(enableOverdueBonus: true);

  final retentionGrid = <double>[
    for (var i = 0; i <= 10; i++) srsEngine.calculateRetention(i * 3.0, 5.2),
  ];
  final urgencyGrid = <double>[
    for (var i = 0; i <= 10; i++) srsEngine.calculateUrgency(i * 3.0, 5.2),
  ];
  final optimalIntervals = <int>[
    for (final s in [0.0, 0.5, 1.0, 2.3065, 5.5, 12.7, 30.0])
      srsEngine.calculateOptimalInterval(s),
  ];

  var fsrsCard = VocabItemDomainModel.createNew(
    id: 'v1',
    userId: 'u1',
    word: 'ephemeral',
    translation: 't',
  ).copyWith(
    stability: 1.0,
    difficultyFsrs: 5.0,
    easinessFactor: 2.5,
    nextReviewDateUtc: t0,
  );
  var sm2Card = fsrsCard;

  final srsTrace = <Map<String, Object?>>[];
  final steps = <({int grade, int q, int hours})>[
    (grade: 3, q: 4, hours: 0),
    (grade: 3, q: 4, hours: 3),
    (grade: 4, q: 5, hours: 48),
    (grade: 2, q: 3, hours: 120),
    (grade: 1, q: 1, hours: 240),
    (grade: 3, q: 4, hours: 264),
  ];
  var curTime = t0;
  for (final step in steps) {
    curTime = curTime.add(Duration(hours: step.hours));
    fsrsCard = srsEngine.scheduleFsrs6(item: fsrsCard, grade: step.grade, reviewTimeUtc: curTime);
    sm2Card = srsEngine.scheduleSm2(item: sm2Card, q: step.q, reviewTimeUtc: curTime);
    srsTrace.add({
      'fsrs_interval': fsrsCard.interval,
      'fsrs_stability': fsrsCard.stability,
      'fsrs_difficulty': fsrsCard.difficultyFsrs,
      'fsrs_rep': fsrsCard.repetition,
      'fsrs_lapses': fsrsCard.lapseCount,
      'fsrs_fail': fsrsCard.consecutiveFailures,
      'fsrs_leech': fsrsCard.isLeech,
      'sm2_interval': sm2Card.interval,
      'sm2_ef': sm2Card.easinessFactor,
      'sm2_rep': sm2Card.repetition,
      'sm2_lapses': sm2Card.lapseCount,
      'sm2_fail': sm2Card.consecutiveFailures,
      'sm2_leech': sm2Card.isLeech,
    });
  }

  var overdueSm2 = VocabItemDomainModel.createNew(
    id: 'v2',
    userId: 'u1',
    word: 'w',
    translation: 't',
  ).copyWith(
    repetition: 2,
    interval: 6,
    easinessFactor: 2.5,
    lastReviewedAtUtc: t0,
  );
  overdueSm2 = srsOverdueEngine.scheduleSm2(
    item: overdueSm2,
    q: 4,
    reviewTimeUtc: t0.add(const Duration(days: 16)),
  );

  var leechSm2 = sm2Card;
  var leechFsrs = fsrsCard;
  var lt = curTime;
  for (var i = 0; i < 6; i++) {
    lt = lt.add(const Duration(days: 1));
    leechSm2 = srsEngine.scheduleSm2(item: leechSm2, q: 1, reviewTimeUtc: lt);
    leechFsrs = srsEngine.scheduleFsrs6(item: leechFsrs, grade: 1, reviewTimeUtc: lt);
  }

  final grader = const ObjectiveQualityGrader();
  final graderCases = [
    grader.gradeRecall(isCorrect: false, normativeSeconds: 4.0, actualResponseSeconds: 2.0, isSilentOrNoise: true),
    grader.gradeRecall(isCorrect: false, normativeSeconds: 4.0, actualResponseSeconds: 2.0, usedHint: true),
    grader.gradeRecall(isCorrect: false, normativeSeconds: 4.0, actualResponseSeconds: 2.0),
    grader.gradeRecall(isCorrect: true, normativeSeconds: 4.0, actualResponseSeconds: 1.0, usedHint: true),
    grader.gradeRecall(isCorrect: true, normativeSeconds: 4.0, actualResponseSeconds: 1.0, hasMinorTypos: true),
    grader.gradeRecall(isCorrect: true, normativeSeconds: 4.0, actualResponseSeconds: 4.0),
    grader.gradeRecall(isCorrect: true, normativeSeconds: 4.0, actualResponseSeconds: 4.1),
  ].map((r) => {'q': r.q, 'grade': r.grade}).toList();

  final eloDyn = const EloIrtCalculator();
  final eloStat = const EloIrtCalculator(useDynamicK: false);
  final eloSamples = [
    eloDyn.calculateNewElo(currentUserElo: 1400, exerciseDifficulty: 1400, isCorrect: true, calibrationExercisesCompleted: 0),
    eloDyn.calculateNewElo(currentUserElo: 1400, exerciseDifficulty: 1400, isCorrect: false, calibrationExercisesCompleted: 3),
    eloStat.calculateNewElo(currentUserElo: 1400, exerciseDifficulty: 1550, isCorrect: true, calibrationExercisesCompleted: 0),
    eloDyn.calculateNewElo(currentUserElo: 105, exerciseDifficulty: 2800, isCorrect: false, calibrationExercisesCompleted: 0),
  ];

  final dummyUser = UserDomainModel.createNew(
    id: 'u1',
    email: 'u1@example.com',
    displayName: 'Test',
    nativeLanguage: 'ru',
    targetLanguage: 'en',
    eloRating: 1200,
  );
  final afterLessonLow = eloDyn.updateUserAfterLesson(user: dummyUser, averageExerciseDifficulty: 1200.5, accuracyRatio: 0.699);
  final afterLessonHigh = eloDyn.updateUserAfterLesson(user: dummyUser, averageExerciseDifficulty: 1200.5, accuracyRatio: 0.70);

  final est = const ExerciseDifficultyEstimator();
  final estSamples = [
    est.estimateDifficulty(
      level: CefrLevel.b1,
      type: ExerciseType.multipleChoice,
      questionText: 'Choose the correct preposition: She is interested ___ physics.',
      answerText: 'in',
    ),
    est.estimateDifficulty(
      level: CefrLevel.c1,
      type: ExerciseType.speaking,
      questionText: 'Although the committee had reviewed the proposal that the minister submitted before the recess they postponed',
      answerText: 'postponed',
      targetPhonemes: ['p0', 'p1', 'p2', 'p3'],
      clauseCount: 4,
    ),
  ];

  final pEngine = PlacementTestEngine();
  var pState = pEngine.startTest();
  final pAnswers = [true, false, true, true, false, true, false, false, true, true, true, false, true, false, true];
  final pTrace = <Map<String, Object?>>[];
  for (final ans in pAnswers) {
    pState = pEngine.processAnswer(currentState: pState, isCorrect: ans);
    pTrace.add({
      'q': pState.questionsCompleted,
      'elo': pState.currentEstimatedElo,
      'target': pState.currentTargetDifficulty,
      'level': pState.estimatedLevel.name,
      'finished': pState.isFinished,
    });
  }

  final dag = GrammarKnowledgeGraph.defaultCurriculum();
  final dagWeak = dag.findWeakPrerequisites('conditionals_second', {
    'present_simple': 0.90,
    'past_simple': 0.74,
    'conditionals_first': 0.75,
  });

  final normalizer = const TextNormalizer();
  final matcher = DamerauLevenshteinMatcher();
  final strSamples = [
    normalizer.normalize("Don’t `won't` I'm   finished!!  "),
    normalizer.normalize('Hello, world... how are you?'),
    DamerauLevenshteinMatcher.computeDistance('ca', 'abc'),
    DamerauLevenshteinMatcher.computeDistance('recieve', 'receive'),
    DamerauLevenshteinMatcher.computeDistance('cafe', 'café'),
  ];
  final matchCases = [
    matcher.match(userAnswer: 'recieve', correctAnswer: 'receive'),
    matcher.match(userAnswer: 'ab', correctAnswer: 'ac'),
    matcher.match(userAnswer: 'walk', correctAnswer: 'walked', requiredMorphemeSuffix: 'ed'),
    matcher.match(userAnswer: 'walked', correctAnswer: 'worked', requiredMorphemeSuffix: 'ed'),
    matcher.match(userAnswer: 'acept', correctAnswer: 'receive', acceptableAnswers: ['accept', 'admit']),
  ].map((m) => {
    'is_correct': m.isCorrect,
    'minor': m.hasMinorTypos,
    'acc': m.accuracyPercentage,
    'ai': m.needsSemanticAiCheck,
    'dist': m.editDistance,
    'matched': m.matchedAnswer,
  }).toList();

  final exList = [
    for (var i = 0; i < 4; i++)
      ExerciseDomainModel(
        id: 'f$i',
        type: i == 1 ? ExerciseType.speaking : ExerciseType.multipleChoice,
        question: 'Q$i',
        correctAnswer: 'ok',
        acceptableAnswers: const [],
        topic: 'daily',
        level: CefrLevel.b1,
        difficulty: 1300,
      ),
  ];
  final fsm = LessonStateMachine(exercises: exList, initialHearts: 2);
  final f0 = fsm.start(t0);
  final f1 = fsm.handleEvent(LessonSubmitAnswerEvent(answer: 'ok', responseSeconds: 3.0), t0.add(const Duration(seconds: 3)));
  final f2 = fsm.handleEvent(LessonNextExerciseEvent(), t0.add(const Duration(seconds: 4)));
  final f3 = fsm.handleEvent(LessonSubmitPronunciationEvent(result: PronunciationEvaluationResult.evaluate(accuracyScore: 0), responseSeconds: 2.0), t0.add(const Duration(seconds: 6)));
  final f4 = fsm.handleEvent(LessonSubmitPronunciationEvent(result: PronunciationEvaluationResult.evaluate(accuracyScore: 0), responseSeconds: 2.0), t0.add(const Duration(seconds: 8)));
  final f5 = fsm.handleEvent(LessonNextExerciseEvent(), t0.add(const Duration(seconds: 9)));
  final f6 = fsm.handleEvent(LessonSubmitAnswerEvent(answer: 'bad', responseSeconds: 5.0), t0.add(const Duration(seconds: 14)));
  final f7 = fsm.handleEvent(LessonNextExerciseEvent(), t0.add(const Duration(seconds: 15)));
  final f8 = fsm.handleEvent(LessonNextExerciseEvent(), t0.add(const Duration(minutes: 15, seconds: 15)));
  final f9 = fsm.handleEvent(LessonNextExerciseEvent(), t0.add(const Duration(minutes: 15, seconds: 16)));

  final validator = AntiCheatTimeValidator(initialServerUtc: t0, initialMonotonicMs: 10000);
  final snapOk = validator.evaluateTime(t0.add(const Duration(seconds: 120)), 10000);
  final snapTamper = validator.evaluateTime(t0.add(const Duration(seconds: 121)), 10000);
  final snapBack = validator.evaluateTime(t0.subtract(const Duration(seconds: 500)), 10000);

  final heartEng = const HeartRegenEngine();
  final hUser = dummyUser.copyWith(hearts: 2, lastHeartRegenTimeUtc: t0);
  final hRegen = heartEng.evaluateHeartRegeneration(hUser, t0.add(const Duration(hours: 9, minutes: 30)));

  final streakEval = const StreakEvaluator();
  final sUser = dummyUser.copyWith(currentStreak: 5, longestStreak: 10, streakFreezes: 1, lastPlayedDate: LocalDate(2026, 10, 14));
  final sPreserved = streakEval.evaluateOnLessonComplete(user: sUser, lessonDate: LocalDate(2026, 10, 16));
  final sBroken = streakEval.evaluateOnLessonComplete(user: sUser, lessonDate: LocalDate(2026, 10, 17));

  final merger = const CrdtStateMerger();
  final uLocal = dummyUser.copyWith(totalXp: 540, gems: 300, currentStreak: 11, calibrationExercisesCompleted: 10, interests: ['travel', 'business'], lastPlayedDate: LocalDate(2026, 10, 14));
  final uRemote = dummyUser.copyWith(totalXp: 500, gems: 100, currentStreak: 10, calibrationExercisesCompleted: 10, eloRating: 1600, interests: ['travel', 'science'], lastPlayedDate: LocalDate(2026, 10, 14));
  final uMerged = merger.mergeUserState(local: uLocal, remote: uRemote, xpDeltaFromOffline: 40, gemsDeltaFromOffline: -200);

  print(jsonEncode({
    'retention_grid': retentionGrid,
    'urgency_grid': urgencyGrid,
    'optimal_intervals': optimalIntervals,
    'srs_trace': srsTrace,
    'overdue_sm2_interval': overdueSm2.interval,
    'leech_sm2': {'interval': leechSm2.interval, 'ef': leechSm2.easinessFactor, 'leech': leechSm2.isLeech},
    'leech_fsrs': {'interval': leechFsrs.interval, 'leech': leechFsrs.isLeech, 'rep': leechFsrs.repetition},
    'grader_cases': graderCases,
    'elo_samples': eloSamples,
    'after_lesson': {'low_elo': afterLessonLow.eloRating, 'high_elo': afterLessonHigh.eloRating},
    'est_samples': estSamples,
    'placement_trace': pTrace,
    'dag_ancestors': dag.getAllAncestors('conditionals_second').toList(),
    'dag_weak': dagWeak,
    'str_samples': strSamples,
    'match_cases': matchCases,
    'fsm_trace': [
      f0.state.runtimeType.toString(),
      f1.state.runtimeType.toString(),
      f2.state.runtimeType.toString(),
      f3.state.runtimeType.toString(),
      f4.state.runtimeType.toString(),
      f5.state.runtimeType.toString(),
      f6.state.runtimeType.toString(),
      f7.state.runtimeType.toString(),
      f8.state.runtimeType.toString(),
      f9.state.runtimeType.toString(),
      fsm.totalXpEarned,
      fsm.remainingHearts,
    ],
    'anticheat': {
      'ok_tamper': snapOk.isClockTampered,
      'over_tamper': snapTamper.isClockTampered,
      'back_tamper': snapBack.isClockTampered,
      'ok_utc': snapOk.trustedUtc.toIso8601String(),
      'over_utc': snapTamper.trustedUtc.toIso8601String(),
    },
    'heart_regen': {'hearts': hRegen.hearts, 'anchor': hRegen.lastHeartRegenTimeUtc?.toIso8601String()},
    'streak_preserved': {'streak': sPreserved.newStreak, 'used': sPreserved.freezesUsed, 'freezes_left': sPreserved.updatedUser.streakFreezes},
    'streak_broken': {'streak': sBroken.newStreak, 'broken': sBroken.isStreakBroken, 'used': sBroken.freezesUsed, 'freezes_left': sBroken.updatedUser.streakFreezes},
    'crdt_merged': {'xp': uMerged.totalXp, 'gems': uMerged.gems, 'streak': uMerged.currentStreak, 'elo': uMerged.eloRating, 'interests': uMerged.interests},
  }));
}
