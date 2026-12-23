import 'package:flutter_test/flutter_test.dart';
import 'package:glados/glados.dart' hide expect, group, setUp, test;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';

Map<Object?, Object?> _validUserPayload({
  CefrLevel level = CefrLevel.a2,
  int eloRating = 1200,
}) => <Object?, Object?>{
  'id': 'u-1',
  'email': 'test@example.com',
  'display_name': 'Анна',
  'native_language': 'ru',
  'target_language': 'en',
  'current_level': cefrToWire(level),
  'elo_rating': eloRating,
  'calibration_exercises_completed': 3,
  'hearts': 5,
  'last_heart_regen_at': null,
  'gems': 10,
  'total_xp': 120,
  'daily_xp_earned': 20,
  'daily_goal_xp': 50,
  'current_streak': 2,
  'longest_streak': 4,
  'last_activity_date': '2026-05-01',
  'streak_freezes': 1,
  'subscription_tier': 'free',
  'interests': const <Object?>['daily', 'travel'],
};

Map<Object?, Object?> _validExercisePayload() => <Object?, Object?>{
  'id': 'ex-1',
  'exercise_type': 'multiple_choice',
  'topic': 'basics',
  'question': 'Choose translation',
  'distractors': const <Object?>['яблоко', 'груша'],
  'difficulty_elo': 1100,
  'cefr_level': 'A2',
};

void main() {
  final arbitraryMapGenerator = any.map<Object?, Object?>(
    any.choose<Object?>(<Object?>[
      null,
      123,
      'access_token',
      'refresh_token',
      'token_type',
      'expires_in_seconds',
      'user',
      'exercise_id',
      'is_correct',
      'response_time_seconds',
      'estimated_elo_after',
      'id',
      'user_id',
      'questions_completed',
      'total_questions',
      'current_estimated_elo',
      'current_target_difficulty',
      'estimated_cefr_level',
      'is_finished',
      'answers_history',
      'next_exercise',
      'started_at',
      'completed_at',
    ]),
    any.choose<Object?>(<Object?>[
      null,
      '',
      'bearer',
      'A1',
      -1,
      0,
      59,
      60,
      1.5,
      double.nan,
      double.infinity,
      true,
      false,
      '2026-05-01T10:00:00Z',
      <Object?>['a', 1],
      <Object?, Object?>{'k': 'v'},
    ]),
  );

  group('AuthSession.fromJson properties', () {
    Glados<Object?>(
      any.choose<Object?>(<Object?>[
        null,
        'string',
        42,
        <Object?>[1, 2],
        <Object?, Object?>{'access_token': 'a'},
      ]),
    ).test('never throws on arbitrary non-map or partial values', (raw) {
      expect(AuthSession.fromJson(raw), isA<Result<AuthSession, AppFailure>>());
    });

    Glados<Map<Object?, Object?>>(arbitraryMapGenerator)
        .test('never throws on arbitrary maps', (arbitraryMap) {
          expect(
            AuthSession.fromJson(arbitraryMap),
            isA<Result<AuthSession, AppFailure>>(),
          );
        });

    Glados2<int, bool>(any.intInRange(-100, 7200), any.bool).test(
      'validates expires_in_seconds >= 60 and non-empty bearer tokens',
      (expiresIn, upperCaseBearer) {
        final res = AuthSession.fromJson(<Object?, Object?>{
          'access_token': 'acc-1',
          'refresh_token': 'ref-1',
          'token_type': upperCaseBearer ? 'Bearer' : 'bearer',
          'expires_in_seconds': expiresIn,
          'user': _validUserPayload(),
        });
        if (expiresIn >= 60) {
          expect(res.isOk, isTrue);
        } else {
          expect(res.isErr, isTrue);
        }
      },
    );
  });

  group('PlacementAnswerRecord.fromJson properties', () {
    Glados<Map<Object?, Object?>>(arbitraryMapGenerator)
        .test('never throws on arbitrary maps', (arbitraryMap) {
          expect(
            PlacementAnswerRecord.fromJson(arbitraryMap),
            isA<Result<PlacementAnswerRecord, AppFailure>>(),
          );
        });

    Glados3<int, double, int>(
      any.intInRange(0, 600),
      any.doubleInRange(0.0, 600.0),
      any.intInRange(-500, 5000),
    ).test(
      'accepts int and double response_time_seconds and clamps estimated_elo_after to 100..3000',
      (intSeconds, doubleSeconds, rawElo) {
        final fromInt = PlacementAnswerRecord.fromJson(<Object?, Object?>{
          'exercise_id': 'ex-1',
          'is_correct': true,
          'response_time_seconds': intSeconds,
          'estimated_elo_after': rawElo,
        });
        switch (fromInt) {
          case Ok(:final value):
            expect(value.responseTimeSeconds, intSeconds.toDouble());
            expect(value.estimatedEloAfter, inInclusiveRange(100, 3000));
          case Err(:final failure):
            fail(
              'Expected Ok for int response_time_seconds: ${failure.errorCode}',
            );
        }

        final fromDouble = PlacementAnswerRecord.fromJson(<Object?, Object?>{
          'exercise_id': 'ex-1',
          'is_correct': false,
          'response_time_seconds': doubleSeconds,
          'estimated_elo_after': rawElo,
        });
        switch (fromDouble) {
          case Ok(:final value):
            expect(value.responseTimeSeconds, doubleSeconds);
            expect(value.estimatedEloAfter, inInclusiveRange(100, 3000));
          case Err(:final failure):
            fail(
              'Expected Ok for double response_time_seconds: ${failure.errorCode}',
            );
        }
      },
    );
  });

  group('PlacementSession.fromJson properties', () {
    Glados<Map<Object?, Object?>>(arbitraryMapGenerator)
        .test('never throws on arbitrary maps', (arbitraryMap) {
          expect(
            PlacementSession.fromJson(arbitraryMap),
            isA<Result<PlacementSession, AppFailure>>(),
          );
        });

    Glados3<bool, bool, int>(
      any.bool,
      any.bool,
      any.intInRange(-200, 5000),
    ).test(
      'enforces !isFinished => next_exercise != null and clamps Elo fields',
      (isFinished, includeNextExercise, rawElo) {
        final payload = <Object?, Object?>{
          'id': 'sess-1',
          'user_id': 'u-1',
          'questions_completed': 3,
          'total_questions': 15,
          'current_estimated_elo': rawElo,
          'current_target_difficulty': rawElo,
          'estimated_cefr_level': 'B1',
          'is_finished': isFinished,
          'answers_history': const <Object?>[
            <Object?, Object?>{
              'exercise_id': 'ex-0',
              'is_correct': true,
              'response_time_seconds': 4,
              'estimated_elo_after': 1250,
            },
          ],
          'next_exercise': includeNextExercise ? _validExercisePayload() : null,
          'started_at': '2026-05-01T10:00:00Z',
          'completed_at': isFinished ? '2026-05-01T10:05:00Z' : null,
        };

        final result = PlacementSession.fromJson(payload);
        if (!isFinished && !includeNextExercise) {
          expect(result.isErr, isTrue);
          return;
        }
        switch (result) {
          case Ok(:final value):
            expect(value.currentEstimatedElo, inInclusiveRange(100, 3000));
            expect(value.currentTargetDifficulty, inInclusiveRange(100, 3000));
            expect(value.estimatedCefrLevel, CefrLevel.b1);
            expect(value.answersHistory.length, 1);
          case Err(:final failure):
            fail('Expected Ok PlacementSession, got ${failure.errorCode}');
        }
      },
    );
  });
}
