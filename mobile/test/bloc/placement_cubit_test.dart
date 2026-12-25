import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_models.dart';
import 'package:yazykoved_mobile/features/placement/domain/placement_repository.dart';
import 'package:yazykoved_mobile/features/placement/presentation/placement_cubit.dart';
import 'package:yazykoved_mobile/features/placement/presentation/placement_state.dart';

ExerciseDomainModel _makeExercise({
  String id = 'ex-1',
  ExerciseType type = ExerciseType.multipleChoice,
  String question = 'Choose the correct translation',
  List<String>? options = const ['привет', 'пока', 'спасибо'],
}) => ExerciseDomainModel(
  id: id,
  type: type,
  question: question,
  correctAnswer: '',
  acceptableAnswers: const [],
  options: options,
  topic: 'greetings',
  level: CefrLevel.a1,
  difficulty: 950,
);

PlacementSession _makeSession({
  String id = 'placement-1',
  int questionsCompleted = 0,
  int totalQuestions = 15,
  CefrLevel level = CefrLevel.a1,
  bool isFinished = false,
  ExerciseDomainModel? nextExercise,
}) => PlacementSession(
  id: id,
  userId: 'user-1',
  questionsCompleted: questionsCompleted,
  totalQuestions: totalQuestions,
  currentEstimatedElo: 1050,
  currentTargetDifficulty: 1000,
  estimatedCefrLevel: level,
  isFinished: isFinished,
  answersHistory: const [],
  nextExercise: isFinished ? null : (nextExercise ?? _makeExercise()),
  startedAtUtc: DateTime.utc(2026, 5, 1, 10),
  completedAtUtc: isFinished ? DateTime.utc(2026, 5, 1, 10, 5) : null,
);

final class _FakePlacementRepository() implements PlacementRepository {
  final List<({int totalQuestions, String? idempotencyKey})> startCalls = [];
  final List<
    ({
      String sessionId,
      String exerciseId,
      String userAnswer,
      double responseTimeSeconds,
      String? idempotencyKey,
    })
  >
  submitCalls = [];

  Future<Result<PlacementSession, AppFailure>> Function({
    required int totalQuestions,
    required String? idempotencyKey,
  })?
  onStart;

  Future<Result<PlacementSession, AppFailure>> Function({
    required String sessionId,
    required String exerciseId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String? idempotencyKey,
  })?
  onSubmit;

  @override
  Future<Result<PlacementSession, AppFailure>> startPlacement({
    int totalQuestions = 15,
    String? idempotencyKey,
  }) {
    startCalls.add((
      totalQuestions: totalQuestions,
      idempotencyKey: idempotencyKey,
    ));
    final handler = onStart;
    if (handler != null) {
      return handler(
        totalQuestions: totalQuestions,
        idempotencyKey: idempotencyKey,
      );
    }
    return Future<Result<PlacementSession, AppFailure>>.value(
      Ok(_makeSession(totalQuestions: totalQuestions)),
    );
  }

  @override
  Future<String?> loadActivePlacementSessionId() async => null;

  @override
  Future<Result<PlacementSession, AppFailure>> getPlacementState(
    String sessionId,
  ) async => Ok(_makeSession(id: sessionId));

  final List<({String sessionId, String exerciseType, String? idempotencyKey})>
  skipCalls = [];
  Result<PlacementSession, AppFailure>? skipResult;

  @override
  Future<Result<PlacementSession, AppFailure>> skipExerciseType({
    required String sessionId,
    required String exerciseType,
    String? idempotencyKey,
  }) async {
    skipCalls.add((
      sessionId: sessionId,
      exerciseType: exerciseType,
      idempotencyKey: idempotencyKey,
    ));
    return skipResult ?? Ok(_makeSession(id: sessionId));
  }

  @override
  Future<Result<PlacementSession, AppFailure>> submitAnswer({
    required String sessionId,
    required String exerciseId,
    required String userAnswer,
    required double responseTimeSeconds,
    String? idempotencyKey,
  }) {
    submitCalls.add((
      sessionId: sessionId,
      exerciseId: exerciseId,
      userAnswer: userAnswer,
      responseTimeSeconds: responseTimeSeconds,
      idempotencyKey: idempotencyKey,
    ));
    final handler = onSubmit;
    if (handler != null) {
      return handler(
        sessionId: sessionId,
        exerciseId: exerciseId,
        userAnswer: userAnswer,
        responseTimeSeconds: responseTimeSeconds,
        idempotencyKey: idempotencyKey,
      );
    }
    return Future<Result<PlacementSession, AppFailure>>.value(
      Ok(
        _makeSession(
          id: sessionId,
          questionsCompleted: 1,
          nextExercise: _makeExercise(id: 'ex-2'),
        ),
      ),
    );
  }
}

void main() {
  late _FakePlacementRepository repo;
  late int nowMs;
  late int uuidClockMs;
  late UuidV7 uuidV7;

  setUp(() {
    repo = _FakePlacementRepository();
    nowMs = 1750000000000;
    uuidClockMs = 1750000000000;
    uuidV7 = UuidV7(nowMsProvider: () => uuidClockMs++);
  });

  PlacementCubit buildCubit() =>
      PlacementCubit(repo, uuidV7: uuidV7, nowMsProvider: () => nowMs);

  group('PlacementCubit start and concurrency', () {
    test('mounts in PlacementIntro with zero network calls', () async {
      final cubit = buildCubit();
      expect(cubit.state, const PlacementIntro());
      expect(repo.startCalls, isEmpty);
      expect(repo.submitCalls, isEmpty);
      await cubit.close();
    });

    final firstSession = _makeSession();

    blocTest<PlacementCubit, PlacementState>(
      'startTest emits PlacementLoading then PlacementQuestionActive',
      build: () {
        repo.onStart = ({
          required totalQuestions,
          required idempotencyKey,
        }) async => Ok(firstSession);
        return buildCubit();
      },
      act: (cubit) => cubit.startTest(),
      expect: () => [
        const PlacementLoading(),
        PlacementQuestionActive(
          session: firstSession,
          exercise: firstSession.nextExercise!,
          questionDisplayedAtMs: nowMs,
        ),
      ],
      verify: (_) {
        expect(repo.startCalls.length, 1);
        expect(repo.startCalls.first.totalQuestions, 15);
        expect(
          UuidV7.isValid(repo.startCalls.first.idempotencyKey ?? ''),
          isTrue,
        );
      },
    );

    test('concurrent startTest is ignored and transient retry reuses pendingStartIdempotencyKey', () async {
      final startCompleter = Completer<Result<PlacementSession, AppFailure>>();
      repo.onStart = ({required totalQuestions, required idempotencyKey}) =>
          startCompleter.future;

      final cubit = buildCubit();
      addTearDown(cubit.close);

      final firstCall = cubit.startTest();
      final secondCall = cubit.startTest();
      expect(repo.startCalls.length, 1);

      const failure = AppFailure(
        errorCode: 'DATABASE_UNAVAILABLE',
        clientAction: ClientAction.queueRetry,
        uiMessageRu: 'База данных недоступна.',
        httpStatus: 503,
        retryable: true,
      );
      startCompleter.complete(const Err(failure));
      await Future.wait([firstCall, secondCall]);

      expect(
        cubit.state,
        const PlacementError(failure: failure, bannerFailure: failure),
      );
      final firstKey = repo.startCalls.first.idempotencyKey;
      expect(UuidV7.isValid(firstKey ?? ''), isTrue);

      cubit.clearBannerFailure();
      expect(cubit.state, const PlacementError(failure: failure));

      repo.onStart = ({
        required totalQuestions,
        required idempotencyKey,
      }) async => Ok(_makeSession());
      await cubit.startTest();

      expect(repo.startCalls.length, 2);
      expect(repo.startCalls[1].idempotencyKey, firstKey);
      expect(cubit.state, isA<PlacementQuestionActive>());
    });
  });

  group(
    'PlacementCubit answer validation, retry idempotency, and completion',
    () {
      test('validates empty and >500-char answers and computes deterministic responseTimeSeconds', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.startTest();

        await cubit.submitAnswer();
        expect(
          (cubit.state as PlacementQuestionActive).validationError,
          PlacementAnswerValidationError.empty,
        );
        expect(repo.submitCalls, isEmpty);

        cubit.updateAnswer('a' * 501);
        await cubit.submitAnswer();
        expect(
          (cubit.state as PlacementQuestionActive).validationError,
          PlacementAnswerValidationError.tooLong,
        );
        expect(repo.submitCalls, isEmpty);

        nowMs += 4250;
        cubit.updateAnswer('  привет  ');
        await cubit.submitAnswer();

        expect(repo.submitCalls.length, 1);
        expect(repo.submitCalls.first.userAnswer, 'привет');
        expect(repo.submitCalls.first.responseTimeSeconds, 4.25);
      });

      test('transient submitAnswer failure keeps state, preserves idempotency key on retry, and resets key on answer edit', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.startTest();

        final initialActive = cubit.state as PlacementQuestionActive;
        cubit.updateAnswer('привет');

        const bannerErr = AppFailure(
          errorCode: 'RATE_LIMIT_EXCEEDED',
          clientAction: ClientAction.showBanner,
          uiMessageRu: 'Слишком много запросов.',
          httpStatus: 429,
          retryable: true,
        );
        repo.onSubmit = ({
          required sessionId,
          required exerciseId,
          required userAnswer,
          required responseTimeSeconds,
          required idempotencyKey,
        }) async => const Err(bannerErr);

        nowMs += 2000;
        await cubit.submitAnswer();

        final afterFirstFail = cubit.state as PlacementQuestionActive;
        expect(afterFirstFail.isSubmitting, isFalse);
        expect(afterFirstFail.bannerFailure, bannerErr);
        expect(
          afterFirstFail.session.sameValues(initialActive.session),
          isTrue,
        );
        expect(afterFirstFail.currentAnswer, 'привет');
        expect(
          afterFirstFail.questionDisplayedAtMs,
          initialActive.questionDisplayedAtMs,
        );
        final retryKey = afterFirstFail.pendingAnswerIdempotencyKey;
        expect(UuidV7.isValid(retryKey ?? ''), isTrue);

        cubit.clearBannerFailure();
        expect((cubit.state as PlacementQuestionActive).bannerFailure, isNull);

        await cubit.submitAnswer();
        expect(repo.submitCalls.length, 2);
        expect(repo.submitCalls[1].idempotencyKey, retryKey);

        cubit.updateAnswer('пока');
        expect(
          (cubit.state as PlacementQuestionActive).pendingAnswerIdempotencyKey,
          isNull,
        );

        repo.onSubmit =
            ({
              required sessionId,
              required exerciseId,
              required userAnswer,
              required responseTimeSeconds,
              required idempotencyKey,
            }) async => Err(
              AppFailure.validation(
                details: const <ErrorDetail>[
                  ErrorDetail(field: 'user_answer', issue: 'Неверный формат'),
                ],
              ),
            );
        await cubit.submitAnswer();
        final inlineState = cubit.state as PlacementQuestionActive;
        expect(inlineState.serverValidationMessage, 'Неверный формат');
        expect(inlineState.bannerFailure, isNull);
        expect(repo.submitCalls[2].idempotencyKey, isNot(retryKey));
      });

      test('transitions to PlacementCompleted with CEFR level and guards emit after close', () async {
        final completedSession = _makeSession(
          questionsCompleted: 15,
          level: CefrLevel.b2,
          isFinished: true,
        );
        repo.onSubmit = ({
          required sessionId,
          required exerciseId,
          required userAnswer,
          required responseTimeSeconds,
          required idempotencyKey,
        }) async => Ok(completedSession);

        final cubit = buildCubit();
        await cubit.startTest();
        cubit.updateAnswer('привет');
        await cubit.submitAnswer();

        expect(cubit.state, PlacementCompleted(session: completedSession));
        expect(
          (cubit.state as PlacementCompleted).session.estimatedCefrLevel,
          CefrLevel.b2,
        );
        await cubit.close();

        final slowStartCompleter =
            Completer<Result<PlacementSession, AppFailure>>();
        final slowRepo = _FakePlacementRepository()
          ..onStart = ({required totalQuestions, required idempotencyKey}) =>
              slowStartCompleter.future;
        final closedOnStartCubit = PlacementCubit(slowRepo, uuidV7: uuidV7);
        final pendingStart = closedOnStartCubit.startTest();
        await closedOnStartCubit.close();
        slowStartCompleter.complete(Ok(_makeSession()));
        await pendingStart;

        final slowSubmitCompleter =
            Completer<Result<PlacementSession, AppFailure>>();
        final slowSubmitRepo = _FakePlacementRepository()
          ..onSubmit = ({
            required sessionId,
            required exerciseId,
            required userAnswer,
            required responseTimeSeconds,
            required idempotencyKey,
          }) => slowSubmitCompleter.future;
        final closedOnSubmitCubit = PlacementCubit(
          slowSubmitRepo,
          uuidV7: uuidV7,
        );
        await closedOnSubmitCubit.startTest();
        closedOnSubmitCubit.updateAnswer('ответ');
        final pendingSubmit = closedOnSubmitCubit.submitAnswer();
        await closedOnSubmitCubit.close();
        slowSubmitCompleter.complete(Ok(completedSession));
        await pendingSubmit;
      });

      test('pauseQuestionTimer and resumeQuestionTimer exclude paused duration from responseTimeSeconds', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.startTest();

        nowMs += 2000;
        cubit.pauseQuestionTimer();
        nowMs += 30000;
        cubit.resumeQuestionTimer();
        nowMs += 1500;

        cubit.updateAnswer('привет');
        await cubit.submitAnswer();

        expect(repo.submitCalls.single.responseTimeSeconds, 3.5);
      });

      test('skipCurrentExerciseType replaces speaking or listening without incrementing questionsCompleted', () async {
        const speakingExercise = ExerciseDomainModel(
          id: 'p-speak',
          type: ExerciseType.speaking,
          question: 'Read aloud',
          correctAnswer: 'Hello',
          acceptableAnswers: <String>[],
          expectedText: 'Hello',
          topic: 'greetings',
          level: CefrLevel.a1,
          difficulty: 1200,
        );
        const translationExercise = ExerciseDomainModel(
          id: 'p-trans',
          type: ExerciseType.translation,
          question: 'Translate',
          correctAnswer: 'Hello',
          acceptableAnswers: <String>[],
          topic: 'greetings',
          level: CefrLevel.a1,
          difficulty: 1200,
        );
        repo
          ..onStart = (({required totalQuestions, required idempotencyKey}) async =>
              Ok(_makeSession(nextExercise: speakingExercise)))
          ..skipResult = Ok(
            _makeSession(nextExercise: translationExercise),
          );

        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.startTest();
        await cubit.skipCurrentExerciseType();

        expect(repo.skipCalls.single.exerciseType, 'speaking');
        final active = cubit.state as PlacementQuestionActive;
        expect(active.session.questionsCompleted, 0);
        expect(active.exercise.type, ExerciseType.translation);
      });
    },
  );
}
