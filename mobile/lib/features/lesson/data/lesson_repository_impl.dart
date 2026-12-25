import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_local_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_remote_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';

final class LessonRepositoryImpl(
  final LessonRemoteDataSource _remote,
  final LessonLocalDataSource _local,
) implements LessonRepository {
  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
  }) async {
    final result = await _remote.generateLesson(
      idempotencyKey: idempotencyKey,
      corridorMargin: corridorMargin,
      presetId: presetId,
      focusInterest: focusInterest,
    );
    switch (result) {
      case Ok(:final value):
        await _persistSession(value);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) async {
    final result = await _remote.getLesson(lessonId);
    switch (result) {
      case Ok(:final value):
        await _persistSession(value);
        return Ok(value);
      case Err(:final failure):
        if (failure.errorCode == 'NETWORK_OFFLINE') {
          final cached = await _local.readCachedLessonSession(lessonId);
          if (cached != null) {
            return Ok(cached);
          }
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitAnswer({
    required String lessonId,
    required String userAnswer,
    required double responseTimeSeconds,
    required String idempotencyKey,
  }) async {
    final result = await _remote.submitAnswer(
      lessonId: lessonId,
      userAnswer: userAnswer,
      responseTimeSeconds: responseTimeSeconds,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        await _persistSession(value.session);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<LessonEvaluationSnapshot, AppFailure>> submitPronunciation({
    required String lessonId,
    required int accuracyScore,
    String? transcript,
    List<String> mispronouncedPhonemes = const [],
    bool? isSilentOrNoise,
    required String idempotencyKey,
  }) async {
    final result = await _remote.submitPronunciation(
      lessonId: lessonId,
      accuracyScore: accuracyScore,
      transcript: transcript,
      mispronouncedPhonemes: mispronouncedPhonemes,
      isSilentOrNoise: isSilentOrNoise,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        await _persistSession(value.session);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> advanceNext({
    required String lessonId,
    required String idempotencyKey,
  }) async {
    final result = await _remote.advanceNext(
      lessonId: lessonId,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        await _persistSession(value);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> refillHearts({
    required String lessonId,
    required String idempotencyKey,
  }) async {
    final result = await _remote.refillHearts(
      lessonId: lessonId,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        await _persistSession(value);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> skipExerciseType({
    required String lessonId,
    required List<String> excludedTypes,
    required String idempotencyKey,
  }) async {
    final result = await _remote.skipExerciseType(
      lessonId: lessonId,
      excludedTypes: excludedTypes,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        await _persistSession(value);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<LessonCompletionContext> loadCompletionContext(String userId) =>
      _local.readCompletionContext(userId);

  Future<void> _persistSession(LessonSessionSnapshot session) async {
    final existing = await _local.readCachedLessonSession(session.id);
    final shouldApplyRewards =
        session.status == LessonSessionStatus.completed &&
        existing?.status != LessonSessionStatus.completed;
    await _local.saveLessonSession(session);
    await _local.syncUserHeartsAndRewards(
      session,
      applyCompletionRewards: shouldApplyRewards,
    );
  }
}
