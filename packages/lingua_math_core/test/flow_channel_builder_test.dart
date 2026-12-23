import 'dart:math' as math;

import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('FlowChannelLessonBuilder and Pacing Curve', () {
    const builder = FlowChannelLessonBuilder();

    final user = UserDomainModel.createNew(
      id: 'u1',
      email: 'student@example.com',
      displayName: 'Alex',
      nativeLanguage: 'ru',
      targetLanguage: 'en',
      eloRating: 1400,
      interests: const ['travel', 'it'],
    );

    List<ExerciseDomainModel> generateCandidatePool(int count) {
      final pool = <ExerciseDomainModel>[];
      const types = ExerciseType.values;
      final topics = ['general', 'travel', 'food', 'it', 'work'];

      for (var i = 0; i < count; i++) {
        final type = types[i % types.length];
        final topic = topics[i % topics.length];
        // Distribute difficulty around 1400 +/- 150
        final diff = 1250 + (i % 31) * 10;
        pool.add(
          ExerciseDomainModel(
            id: 'ex_$i',
            type: type,
            question: 'Question $i with keyword_${i % 10}',
            correctAnswer: 'Answer $i',
            acceptableAnswers: const [],
            topic: topic,
            level: CefrLevel.fromElo(diff),
            difficulty: diff,
          ),
        );
      }
      return pool;
    }

    test(
      'Assembles exactly 7 exercises adhering to Pacing Curve and corridor',
      () {
        final pool = generateCandidatePool(100);
        final lesson = builder.buildLesson(
          user: user,
          candidatePool: pool,
          random: math.Random(42),
        );

        expect(lesson.length, 7);

        for (final ex in lesson) {
          expect(ex.difficulty, greaterThanOrEqualTo(user.eloRating - 100));
          expect(ex.difficulty, lessThanOrEqualTo(user.eloRating + 100));
        }
      },
    );

    test(
      'Enforces at least 3 distinct exercise types and no 3 identical in a row',
      () {
        final pool = generateCandidatePool(200);
        final lesson = builder.buildLesson(
          user: user,
          candidatePool: pool,
          random: math.Random(123),
        );

        final types = lesson.map((e) => e.type).toSet();
        expect(types.length, greaterThanOrEqualTo(3));

        for (var i = 0; i < lesson.length - 2; i++) {
          final t1 = lesson[i].type;
          final t2 = lesson[i + 1].type;
          final t3 = lesson[i + 2].type;
          expect(
            t1 == t2 && t2 == t3,
            isFalse,
            reason: '3 consecutive exercises of type $t1 found at index $i',
          );
        }
      },
    );

    test(
      'Execution SLA: 500 candidates pool builds lesson faster than 5 ms',
      () {
        final pool = generateCandidatePool(500);

        // Warm-up run
        builder.buildLesson(user: user, candidatePool: pool);

        final sw = Stopwatch()..start();
        const iterations = 50;
        for (var i = 0; i < iterations; i++) {
          final lesson = builder.buildLesson(
            user: user,
            candidatePool: pool,
            random: math.Random(i),
          );
          expect(lesson.length, 7);
        }
        sw.stop();

        final avgMs = sw.elapsedMicroseconds / (iterations * 1000.0);
        expect(avgMs, lessThan(5.0));
      },
    );

    test('Prioritizes due vocabulary cards and user interests', () {
      final pool = generateCandidatePool(50);
      final dueVocab = [
        VocabItemDomainModel.createNew(
          id: 'v1',
          userId: 'u1',
          word: 'keyword_3',
          translation: 'ключ_3',
        ),
      ];

      final lesson = builder.buildLesson(
        user: user,
        candidatePool: pool,
        dueVocab: dueVocab,
        random: math.Random(42),
      );

      final hasDueWord = lesson.any((e) => e.question.contains('keyword_3'));
      expect(hasDueWord, isTrue);
    });
  });

  group('GrammarKnowledgeGraph DAG', () {
    test('Default curriculum contains prerequisite dependencies', () {
      final graph = GrammarKnowledgeGraph.defaultCurriculum();

      final pastPerfPrereqs = graph.getAllAncestors('past_perfect');
      expect(pastPerfPrereqs, contains('present_simple'));
      expect(pastPerfPrereqs, contains('past_simple'));
      expect(pastPerfPrereqs, contains('present_perfect'));
    });

    test('findWeakPrerequisites returns prerequisites with mastery < 0.75', () {
      final graph = GrammarKnowledgeGraph.defaultCurriculum();

      final mastery = {
        'present_simple': 0.90, // Mastered
        'past_simple': 0.60, // Weak (< 0.75)
        'present_perfect': 0.70, // Weak (< 0.75)
      };

      final weak = graph.findWeakPrerequisites('past_perfect', mastery);
      expect(weak, contains('past_simple'));
      expect(weak, contains('present_perfect'));
      expect(weak, isNot(contains('present_simple')));
    });
  });
}
