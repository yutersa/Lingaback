import 'package:flutter_test/flutter_test.dart';
import 'package:glados/glados.dart' hide expect, group, setUp, test;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';

Map<String, Object?> _exerciseJson({
  String id = 'ex-1',
  String exerciseType = 'multiple_choice',
}) => <String, Object?>{
  'id': id,
  'exercise_type': exerciseType,
  'topic': 'basics',
  'question': 'Choose translation',
  'distractors': const <Object?>['книга', 'стол'],
  'difficulty_elo': 1150,
  'cefr_level': 'A2',
};

Map<String, Object?> _lessonSessionJson({
  String state = 'in_progress',
  int remainingHearts = 5,
  int correctCount = 0,
  double accuracyRatio = 0.0,
}) => <String, Object?>{
  'id': 'lesson-1',
  'user_id': 'user-1',
  'state': state,
  'current_index': 0,
  'remaining_hearts': remainingHearts,
  'combo_streak': 0,
  'correct_count': correctCount,
  'has_used_silence_forgiveness': false,
  'freeze_expires_at': null,
  'accuracy_ratio': accuracyRatio,
  'xp_earned': 30,
  'hearts_lost': 0,
  'exercises': <Object?>[_exerciseJson()],
  'started_at': '2026-05-01T10:00:00Z',
  'completed_at': state == 'completed' ? '2026-05-01T10:05:00Z' : null,
};

Map<String, Object?> _toStringKeyMap(Map<Object?, Object?> raw) => {
  for (final entry in raw.entries)
    if (entry.key case final String k) k: entry.value,
};

void main() {
  final arbitraryMapGenerator = any.map<Object?, Object?>(
    any.choose<Object?>(<Object?>[
      null,
      42,
      'id',
      'user_id',
      'code',
      'title',
      'cefr_level',
      'mastery',
      'prerequisite_codes',
      'weak_prerequisite_codes',
      'prerequisite_code',
      'target_code',
      'nodes',
      'edges',
      'hearts',
      'hearts_restored',
      'last_heart_regen_at',
      'next_heart_in_seconds',
      'gems',
      'total_xp',
      'daily_xp_earned',
      'daily_goal_xp',
      'current_streak',
      'longest_streak',
      'streak_freezes',
      'subscription_tier',
      'state',
      'current_index',
      'remaining_hearts',
      'combo_streak',
      'correct_count',
      'has_used_silence_forgiveness',
      'freeze_expires_at',
      'accuracy_ratio',
      'xp_earned',
      'hearts_lost',
      'exercises',
      'started_at',
      'completed_at',
      'is_correct',
      'is_typo_accepted',
      'feedback',
      'xp_awarded',
      'elo_delta',
      'session',
    ]),
    any.choose<Object?>(<Object?>[
      null,
      '',
      'A1',
      'in_progress',
      'free',
      -5,
      0,
      1,
      5,
      100,
      0.5,
      double.nan,
      double.infinity,
      true,
      false,
      '2026-05-01T10:00:00Z',
      'not-a-date',
      <Object?>['present_simple', 123],
      <Object?, Object?>{'id': 'nested'},
    ]),
  );

  group('Learn domain JSON decoders PBT', () {
    Glados<Map<Object?, Object?>>(arbitraryMapGenerator).test(
      'GrammarNode, GrammarEdge, GrammarGraphSnapshot, HeartRegenStatus, and EconomyBalanceSnapshot never throw on arbitrary maps',
      (raw) {
        final json = _toStringKeyMap(raw);
        expect(
          GrammarNode.fromJson(json),
          isA<Result<GrammarNode, AppFailure>>(),
        );
        expect(
          GrammarEdge.fromJson(json),
          isA<Result<GrammarEdge, AppFailure>>(),
        );
        expect(
          GrammarGraphSnapshot.fromJson(json),
          isA<Result<GrammarGraphSnapshot, AppFailure>>(),
        );
        expect(
          HeartRegenStatus.fromJson(json),
          isA<Result<HeartRegenStatus, AppFailure>>(),
        );
        expect(
          EconomyBalanceSnapshot.fromJson(json),
          isA<Result<EconomyBalanceSnapshot, AppFailure>>(),
        );
      },
    );

    Glados2<double, int>(
      any.doubleInRange(-2.0, 3.0),
      any.intInRange(-10, 20),
    ).test(
      'GrammarNode clamps mastery to 0..1 and HeartRegenStatus clamps hearts to 0..5',
      (rawMastery, rawHearts) {
        final nodeResult = GrammarNode.fromJson(<String, Object?>{
          'id': 'node-1',
          'code': 'present_simple',
          'title': 'Present Simple',
          'cefr_level': 'A1',
          'mastery': rawMastery,
        });
        switch (nodeResult) {
          case Ok(:final value):
            expect(value.mastery, inInclusiveRange(0.0, 1.0));
          case Err(:final failure):
            fail('Unexpected GrammarNode failure: ${failure.errorCode}');
        }

        final regenResult = HeartRegenStatus.fromJson(<String, Object?>{
          'hearts': rawHearts,
          'hearts_restored': rawHearts,
          'last_heart_regen_at': null,
          'next_heart_in_seconds': rawHearts,
        });
        switch (regenResult) {
          case Ok(:final value):
            expect(value.hearts, inInclusiveRange(0, 5));
            expect(value.heartsRestored, inInclusiveRange(0, 5));
            expect(value.nextHeartInSeconds, greaterThanOrEqualTo(0));
          case Err(:final failure):
            fail('Unexpected HeartRegenStatus failure: ${failure.errorCode}');
        }
      },
    );

    Glados2<double, double>(
      any.doubleInRange(0.0, 1.0),
      any.doubleInRange(0.0, 1.0),
    ).test(
      'GrammarGraphSnapshot recomputes weak prerequisites (< 0.75) and resolveFirstWeakTitle returns human title, never code',
      (baseMastery, advMastery) {
        final snapshot = GrammarGraphSnapshot(
          nodes: <GrammarNode>[
            GrammarNode(
              id: 'n1',
              code: 'code_base_a1',
              title: 'Базовая тема A1',
              cefrLevel: CefrLevel.a1,
              mastery: baseMastery,
            ),
            GrammarNode(
              id: 'n2',
              code: 'code_adv_a2',
              title: 'Продвинутая тема A2',
              cefrLevel: CefrLevel.a2,
              mastery: advMastery,
              prerequisiteCodes: const <String>['code_base_a1'],
            ),
          ],
        ).recomputeWeakPrerequisites();

        final adv = snapshot.nodes[1];
        final resolvedTitle = snapshot.resolveFirstWeakTitle(adv);
        if (baseMastery < 0.75) {
          expect(adv.weakPrerequisiteCodes, const <String>['code_base_a1']);
          expect(resolvedTitle, 'Базовая тема A1');
          expect(resolvedTitle, isNot('code_base_a1'));
        } else {
          expect(adv.weakPrerequisiteCodes, isEmpty);
          expect(resolvedTitle, isNull);
        }
      },
    );
  });

  group('Lesson domain JSON decoders PBT', () {
    Glados<Map<Object?, Object?>>(arbitraryMapGenerator).test(
      'LessonSessionSnapshot and LessonEvaluationSnapshot never throw on arbitrary maps',
      (raw) {
        final json = _toStringKeyMap(raw);
        expect(
          LessonSessionSnapshot.fromJson(json),
          isA<Result<LessonSessionSnapshot, AppFailure>>(),
        );
        expect(
          LessonEvaluationSnapshot.fromJson(json),
          isA<Result<LessonEvaluationSnapshot, AppFailure>>(),
        );
      },
    );

    Glados3<int, int, double>(
      any.intInRange(-5, 12),
      any.intInRange(0, 7),
      any.doubleInRange(-0.5, 1.5),
    ).test(
      'clamps remainingHearts and accuracyRatio and computes completionGemReward invariant',
      (rawHearts, correctCount, rawAccuracy) {
        final sessionResult = LessonSessionSnapshot.fromJson(
          _lessonSessionJson(
            state: 'completed',
            remainingHearts: rawHearts,
            correctCount: correctCount,
            accuracyRatio: rawAccuracy,
          ),
        );
        switch (sessionResult) {
          case Ok(:final value):
            expect(value.remainingHearts, inInclusiveRange(0, 5));
            expect(value.accuracyRatio, inInclusiveRange(0.0, 1.0));
            expect(value.completionGemReward, correctCount > 0 ? 25 : 0);
          case Err(:final failure):
            fail(
              'Unexpected LessonSessionSnapshot failure: ${failure.errorCode}',
            );
        }
      },
    );

    Glados2<bool, bool>(any.bool, any.bool).test(
      'LessonEvaluationSnapshot preserves isCorrect/isTypoAccepted and clamps negative xpAwarded',
      (isCorrect, isTypoAccepted) {
        final evalResult = LessonEvaluationSnapshot.fromJson(<String, Object?>{
          'is_correct': isCorrect,
          'is_typo_accepted': isTypoAccepted,
          'feedback': 'feedback',
          'xp_awarded': -10,
          'elo_delta': -4,
          'session': _lessonSessionJson(
            state: isCorrect ? 'feedback_good' : 'feedback_bad',
          ),
        });
        switch (evalResult) {
          case Ok(:final value):
            expect(value.isCorrect, isCorrect);
            expect(value.isTypoAccepted, isTypoAccepted);
            expect(value.xpAwarded, 0);
            expect(value.eloDelta, -4);
          case Err(:final failure):
            fail(
              'Unexpected LessonEvaluationSnapshot failure: ${failure.errorCode}',
            );
        }
      },
    );
  });
}
