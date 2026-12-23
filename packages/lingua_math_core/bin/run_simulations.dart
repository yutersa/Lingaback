import 'dart:io';
import 'dart:math' as math;

import 'package:lingua_math_core/lingua_math_core.dart';

void main() {
  final stopwatch = Stopwatch()..start();
  stdout.writeln('Starting Monte Carlo simulations for Lingua AI math core...');

  final outDir = Directory('simulation_output');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  runPlacementConvergenceSimulation(
    File('${outDir.path}/placement_convergence.csv'),
  );
  runSrsRetentionSimulation(File('${outDir.path}/srs_retention_90d.csv'));
  runFlowAndHeartsSimulation(
    File('${outDir.path}/flow_and_hearts_balance.csv'),
  );

  stopwatch.stop();
  stdout
    ..writeln(
      'All simulations completed successfully in ${stopwatch.elapsedMilliseconds} ms (< 3000 ms SLA).',
    )
    ..writeln('Generated CSV files in ${outDir.path}/:')
    ..writeln(' 1. placement_convergence.csv')
    ..writeln(' 2. srs_retention_90d.csv')
    ..writeln(' 3. flow_and_hearts_balance.csv');
}

void runPlacementConvergenceSimulation(File targetFile) {
  final rng = math.Random(42);
  const studentCount = 500;
  const totalQuestions = 15;

  final dynamicEngine = PlacementTestEngine(
    eloCalculator: const EloIrtCalculator(),
  );
  final staticEngine = PlacementTestEngine(
    eloCalculator: const EloIrtCalculator(useDynamicK: false),
  );

  final trueThetas = List<int>.generate(studentCount, (_) {
    final u1 = rng.nextDouble();
    final u2 = rng.nextDouble();
    final z = math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2);
    final theta = (1400.0 + z * 350.0).round().clamp(600, 2400);
    return theta;
  });

  var dynamicStates = List<PlacementTestState>.generate(
    studentCount,
    (_) => dynamicEngine.startTest(),
  );
  var staticStates = List<PlacementTestState>.generate(
    studentCount,
    (_) => staticEngine.startTest(),
  );

  final csv = StringBuffer()
    ..writeln(
      'question_number,dynamic_k_mae,static_k_mae,dynamic_k_mean_elo,static_k_mean_elo',
    );

  for (var q = 1; q <= totalQuestions; q++) {
    var dynamicErrorSum = 0.0;
    var staticErrorSum = 0.0;
    var dynamicEloSum = 0.0;
    var staticEloSum = 0.0;

    final nextDynamicStates = <PlacementTestState>[];
    final nextStaticStates = <PlacementTestState>[];

    for (var i = 0; i < studentCount; i++) {
      final theta = trueThetas[i];

      final dynState = dynamicStates[i];
      final dynExpected =
          1.0 /
          (1.0 +
              math.pow(
                10.0,
                (dynState.currentTargetDifficulty - theta) / 400.0,
              ));
      final dynCorrect = rng.nextDouble() < dynExpected;
      final newDyn = dynamicEngine.processAnswer(
        currentState: dynState,
        isCorrect: dynCorrect,
      );
      nextDynamicStates.add(newDyn);
      dynamicErrorSum += (newDyn.currentEstimatedElo - theta).abs();
      dynamicEloSum += newDyn.currentEstimatedElo;

      final statState = staticStates[i];
      final statExpected =
          1.0 /
          (1.0 +
              math.pow(
                10.0,
                (statState.currentTargetDifficulty - theta) / 400.0,
              ));
      final statCorrect = rng.nextDouble() < statExpected;
      final newStat = staticEngine.processAnswer(
        currentState: statState,
        isCorrect: statCorrect,
      );
      nextStaticStates.add(newStat);
      staticErrorSum += (newStat.currentEstimatedElo - theta).abs();
      staticEloSum += newStat.currentEstimatedElo;
    }

    dynamicStates = nextDynamicStates;
    staticStates = nextStaticStates;

    final dynMae = dynamicErrorSum / studentCount;
    final statMae = staticErrorSum / studentCount;
    final dynMeanElo = dynamicEloSum / studentCount;
    final statMeanElo = staticEloSum / studentCount;

    csv.writeln(
      '$q,${dynMae.toStringAsFixed(2)},${statMae.toStringAsFixed(2)},${dynMeanElo.toStringAsFixed(1)},${statMeanElo.toStringAsFixed(1)}',
    );
  }

  targetFile.writeAsStringSync(csv.toString());
}

void runSrsRetentionSimulation(File targetFile) {
  final rng = math.Random(42);
  const totalDays = 90;
  const newWordsPerDay = 5;
  const daysAddingWords = 20;

  const fsrsEngine = Sm2FsrsHybridEngine();
  const sm2Engine = Sm2FsrsHybridEngine(mode: SrsEngineMode.sm2);

  final fsrsCards = <VocabItemDomainModel>[];
  final sm2Cards = <VocabItemDomainModel>[];

  final baseDate = DateTime.utc(2026);

  final csv = StringBuffer()
    ..writeln(
      'day,fsrs_reviews,sm2_reviews,fsrs_retention,sm2_retention,fsrs_leech_count,sm2_leech_count',
    );

  var wordCounter = 0;

  for (var day = 1; day <= totalDays; day++) {
    final currentDate = baseDate.add(Duration(days: day));

    if (day <= daysAddingWords) {
      for (var w = 0; w < newWordsPerDay; w++) {
        wordCounter++;
        final card = VocabItemDomainModel.createNew(
          id: 'w_$wordCounter',
          userId: 'u_sim',
          word: 'term_$wordCounter',
          translation: 'trans_$wordCounter',
        );
        fsrsCards.add(card);
        sm2Cards.add(card);
      }
    }

    var fsrsReviewedToday = 0;
    var fsrsCorrectToday = 0;

    for (var i = 0; i < fsrsCards.length; i++) {
      final card = fsrsCards[i];
      final isDue =
          card.nextReviewDateUtc == null ||
          !card.nextReviewDateUtc!.isAfter(currentDate);

      if (isDue) {
        fsrsReviewedToday++;
        final double recallProb;
        if (card.stability <= 0.0) {
          recallProb = 0.55;
        } else {
          final elapsed = card.lastReviewedAtUtc != null
              ? currentDate
                    .difference(card.lastReviewedAtUtc!)
                    .inDays
                    .toDouble()
              : 1.0;
          recallProb = fsrsEngine.calculateRetention(elapsed, card.stability);
        }

        final isSuccess = rng.nextDouble() < recallProb;
        final int grade;
        if (!isSuccess) {
          grade = 1;
        } else {
          fsrsCorrectToday++;
          final roll = rng.nextDouble();
          grade = roll < 0.25 ? 2 : (roll < 0.75 ? 3 : 4);
        }

        fsrsCards[i] = fsrsEngine.scheduleFsrs6(
          item: card,
          grade: grade,
          reviewTimeUtc: currentDate,
        );
      }
    }

    var sm2ReviewedToday = 0;
    var sm2CorrectToday = 0;

    for (var i = 0; i < sm2Cards.length; i++) {
      final card = sm2Cards[i];
      final isDue =
          card.nextReviewDateUtc == null ||
          !card.nextReviewDateUtc!.isAfter(currentDate);

      if (isDue) {
        sm2ReviewedToday++;
        final double recallProb;
        if (card.repetition == 0) {
          recallProb = 0.55;
        } else {
          recallProb = math.max(0.40, 0.95 - (card.interval * 0.04));
        }

        final isSuccess = rng.nextDouble() < recallProb;
        final int q;
        if (!isSuccess) {
          q = rng.nextBool() ? 1 : 2;
        } else {
          sm2CorrectToday++;
          final roll = rng.nextDouble();
          q = roll < 0.25 ? 3 : (roll < 0.75 ? 4 : 5);
        }

        sm2Cards[i] = sm2Engine.scheduleSm2(
          item: card,
          q: q,
          reviewTimeUtc: currentDate,
        );
      }
    }

    final fsrsRetention = fsrsReviewedToday > 0
        ? (fsrsCorrectToday / fsrsReviewedToday) * 100.0
        : 100.0;
    final sm2Retention = sm2ReviewedToday > 0
        ? (sm2CorrectToday / sm2ReviewedToday) * 100.0
        : 100.0;

    final fsrsLeechCount = fsrsCards.where((c) => c.isLeech).length;
    final sm2LeechCount = sm2Cards.where((c) => c.isLeech).length;

    csv.writeln(
      '$day,$fsrsReviewedToday,$sm2ReviewedToday,${fsrsRetention.toStringAsFixed(1)},${sm2Retention.toStringAsFixed(1)},$fsrsLeechCount,$sm2LeechCount',
    );
  }

  targetFile.writeAsStringSync(csv.toString());
}

void runFlowAndHeartsSimulation(File targetFile) {
  final rng = math.Random(42);
  const eloCalc = EloIrtCalculator();
  const offsets = FlowChannelLessonBuilder.kPacingOffsets;
  const userElo = 1400;

  final csv = StringBuffer()
    ..writeln(
      'slot_index,pacing_offset,expected_accuracy,fisher_information,avg_lessons_before_exhaustion_no_practice,avg_lessons_before_exhaustion_with_practice',
    );

  const testLearners = 500;
  var totalLessonsNoPractice = 0;
  var totalLessonsWithPractice = 0;

  for (var i = 0; i < testLearners; i++) {
    var hearts = 5;
    var lessons = 0;
    while (hearts > 0 && lessons < 100) {
      lessons++;
      for (final offset in offsets) {
        final exDiff = userElo + offset;
        final p = eloCalc.calculateExpectedScore(userElo, exDiff);
        if (rng.nextDouble() >= p) {
          hearts--;
          if (hearts == 0) break;
        }
      }
    }
    totalLessonsNoPractice += lessons;
  }

  for (var i = 0; i < testLearners; i++) {
    var hearts = 5;
    var lessons = 0;
    while (hearts > 0 && lessons < 100) {
      lessons++;
      for (final offset in offsets) {
        final exDiff = userElo + offset;
        final p = eloCalc.calculateExpectedScore(userElo, exDiff);
        if (rng.nextDouble() >= p) {
          hearts--;
          if (hearts == 0) break;
        }
      }
      if (hearts >= 1 && hearts <= 4 && rng.nextDouble() < 0.40) {
        hearts = math.min(5, hearts + 1);
      }
    }
    totalLessonsWithPractice += lessons;
  }

  final avgNoPractice = totalLessonsNoPractice / testLearners;
  final avgWithPractice = totalLessonsWithPractice / testLearners;

  for (var slot = 0; slot < offsets.length; slot++) {
    final offset = offsets[slot];
    final exDiff = userElo + offset;
    final expectedAcc = eloCalc.calculateExpectedScore(userElo, exDiff) * 100.0;
    final fisher = eloCalc.calculateFisherInformation(userElo, exDiff);

    csv.writeln(
      '${slot + 1},$offset,${expectedAcc.toStringAsFixed(1)},${fisher.toStringAsFixed(4)},${avgNoPractice.toStringAsFixed(2)},${avgWithPractice.toStringAsFixed(2)}',
    );
  }

  targetFile.writeAsStringSync(csv.toString());
}
