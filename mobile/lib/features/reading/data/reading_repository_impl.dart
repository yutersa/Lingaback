import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_local_data_source.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_remote_data_source.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';

final class ReadingRepositoryImpl(
  final ReadingRemoteDataSource _remote,
  final ReadingLocalDataSource _local,
) implements ReadingRepository {
  @override
  Future<Result<List<ReadingPassageSummary>, AppFailure>> listPassages({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async {
    final result = await _remote.listPassages(
      interest: interest,
      cefrLevel: cefrLevel,
      excludeMissingMedia: excludeMissingMedia,
    );
    switch (result) {
      case Ok(:final value):
        await _local.saveSummaries(value);
        final progressById = await _local.readAllLocalProgress();
        return Ok(_mergeLocalProgress(value, progressById));
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout ||
            failure.clientAction == ClientAction.refreshToken) {
          return Err(failure);
        }
        final cached = await _local.readCachedSummaries(
          interest: interest,
          cefrLevel: cefrLevel,
          excludeMissingMedia: excludeMissingMedia,
        );
        if (cached.isNotEmpty) {
          final progressById = await _local.readAllLocalProgress();
          return Ok(_mergeLocalProgress(cached, progressById));
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> startSession({
    required String passageId,
    required String idempotencyKey,
  }) async {
    final result = await _remote.startSession(
      passageId: passageId,
      idempotencyKey: idempotencyKey,
    );
    if (result case Ok(:final value)) {
      await _local.savePassageDetail(value.passage);
    }
    return result;
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) async {
    final result = await _remote.getSession(sessionId);
    if (result case Ok(:final value)) {
      await _local.savePassageDetail(value.passage);
    }
    return result;
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async {
    final result = await _remote.submitAnswers(
      sessionId: sessionId,
      durationSeconds: durationSeconds,
      answers: answers,
      idempotencyKey: idempotencyKey,
    );
    if (result case Ok(:final value)) {
      await _local.savePassageDetail(value.passage);
      await _local.markPassageCompleted(
        passageId: value.passage.id,
        accuracyRatio: value.accuracyRatio,
        completedAtUtc: value.completedAtUtc ?? DateTime.timestamp(),
      );
    }
    return result;
  }

  @override
  Future<ReadingLocalDraft?> loadLocalDraft(String passageId) =>
      _local.readLocalDraft(passageId);

  @override
  Future<void> saveLocalDraft({
    required String passageId,
    required String sessionId,
    required Map<String, List<String>> answersByQuestionId,
    required int elapsedSeconds,
  }) => _local.saveLocalDraft(
    passageId: passageId,
    sessionId: sessionId,
    answersByQuestionId: answersByQuestionId,
    elapsedSeconds: elapsedSeconds,
  );

  @override
  Future<void> markPassageCompleted({
    required String passageId,
    required double accuracyRatio,
    required DateTime completedAtUtc,
  }) => _local.markPassageCompleted(
    passageId: passageId,
    accuracyRatio: accuracyRatio,
    completedAtUtc: completedAtUtc,
  );

  static List<ReadingPassageSummary> _mergeLocalProgress(
    List<ReadingPassageSummary> summaries,
    Map<String, ReadingLocalDraft> progressById,
  ) => List<ReadingPassageSummary>.unmodifiable([
    for (final summary in summaries)
      if (progressById[summary.id] case final draft?)
        summary.copyWithLocalProgress(
          localStatus: draft.status,
          localLastAccuracyRatio: draft.lastAccuracyRatio,
          localElapsedSeconds: draft.elapsedSeconds,
          localAnsweredCount: draft.answeredCount,
        )
      else
        summary,
  ]);
}
