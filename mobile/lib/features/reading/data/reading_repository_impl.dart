import 'dart:math' as math;

import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_local_data_source.dart';
import 'package:yazykoved_mobile/features/reading/data/reading_remote_data_source.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';

final class ReadingRepositoryImpl(
  final ReadingRemoteDataSource _remote,
  final ReadingLocalDataSource _local, {
  UuidV7? uuidV7,
  DateTime Function()? nowUtcProvider,
  TokenStore? tokenStore,
}) implements ReadingRepository {
  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;
  final TokenStore? _tokenStore = tokenStore;
  final Map<String, ReadingSessionSnapshot> _offlineSessions =
      <String, ReadingSessionSnapshot>{};
  final Map<String, String> _sessionPassageIds = <String, String>{};
  String? _fallbackDeviceId;

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  static bool _isOfflineFailure(AppFailure failure) {
    if (failure.clientAction == ClientAction.forceLogout ||
        failure.clientAction == ClientAction.refreshToken) {
      return false;
    }
    return failure.clientAction == ClientAction.queueRetry ||
        failure.errorCode == 'NETWORK_OFFLINE' ||
        failure.errorCode == 'NETWORK_TIMEOUT' ||
        failure.errorCode == 'SERVICE_UNAVAILABLE';
  }

  static String _normalizeAnswer(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<String> _resolveDeviceId() async {
    if (_tokenStore case final store?) {
      return await store.getOrCreateDeviceFingerprint();
    }
    final known = await _local.readKnownDeviceId();
    if (known != null && known.length >= 4 && known.length <= 128) {
      return known;
    }
    return _fallbackDeviceId ??= _uuidV7.generate();
  }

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
        final offlineIds = await _local.loadOfflineAvailablePassageIds();
        return Ok(_mergeLocalProgress(value, progressById, offlineIds));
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
          final offlineIds = await _local.loadOfflineAvailablePassageIds();
          return Ok(_mergeLocalProgress(cached, progressById, offlineIds));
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
    switch (result) {
      case Ok(:final value):
        _sessionPassageIds[value.id] = value.passage.id;
        await _local.savePassageDetail(value.passage);
        return Ok(value);
      case Err(:final failure):
        if (!_isOfflineFailure(failure)) {
          return Err(failure);
        }
        final offlineSession = await _createOfflineSession(passageId);
        if (offlineSession != null) {
          return Ok(offlineSession);
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) async {
    if (_offlineSessions[sessionId] case final localSession?) {
      return Ok(localSession);
    }
    final result = await _remote.getSession(sessionId);
    switch (result) {
      case Ok(:final value):
        _sessionPassageIds[value.id] = value.passage.id;
        await _local.savePassageDetail(value.passage);
        return Ok(value);
      case Err(:final failure):
        if (!_isOfflineFailure(failure)) {
          return Err(failure);
        }
        final passageId =
            _sessionPassageIds[sessionId] ??
            await _local.findPassageIdByLocalSessionId(sessionId);
        if (passageId != null) {
          final offlineSession = await _createOfflineSession(
            passageId,
            sessionId: sessionId,
          );
          if (offlineSession != null) {
            return Ok(offlineSession);
          }
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async {
    if (_offlineSessions[sessionId] case final localSession?) {
      final graded = await _gradeAndEnqueueOffline(
        sessionId: sessionId,
        passage: localSession.passage,
        userId: localSession.userId,
        startedAtUtc: localSession.startedAtUtc,
        durationSeconds: durationSeconds,
        answers: answers,
        idempotencyKey: idempotencyKey,
      );
      if (graded != null) {
        _offlineSessions.remove(sessionId);
        return Ok(graded);
      }
    }

    final result = await _remote.submitAnswers(
      sessionId: sessionId,
      durationSeconds: durationSeconds,
      answers: answers,
      idempotencyKey: idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        _sessionPassageIds.remove(sessionId);
        await _local.savePassageDetail(value.passage);
        await _local.markPassageCompleted(
          passageId: value.passage.id,
          accuracyRatio: value.accuracyRatio,
          completedAtUtc: value.completedAtUtc ?? _nowUtcProvider(),
        );
        return Ok(value);
      case Err(:final failure):
        if (!_isOfflineFailure(failure)) {
          return Err(failure);
        }
        final passageId =
            _sessionPassageIds[sessionId] ??
            await _local.findPassageIdByLocalSessionId(sessionId);
        if (passageId == null) {
          return Err(failure);
        }
        final passage = await _local.loadCachedPassageDetail(passageId);
        if (passage == null) {
          return Err(failure);
        }
        final userId = await _local.readActiveUserId() ?? 'offline-user';
        final graded = await _gradeAndEnqueueOffline(
          sessionId: sessionId,
          passage: passage,
          userId: userId,
          startedAtUtc: _nowUtcProvider().subtract(
            Duration(seconds: durationSeconds.clamp(0, 7200)),
          ),
          durationSeconds: durationSeconds,
          answers: answers,
          idempotencyKey: idempotencyKey,
        );
        if (graded != null) {
          _offlineSessions.remove(sessionId);
          _sessionPassageIds.remove(sessionId);
          return Ok(graded);
        }
        return Err(failure);
    }
  }

  Future<ReadingSessionSnapshot?> _createOfflineSession(
    String passageId, {
    String? sessionId,
  }) async {
    final passage = await _local.loadCachedPassageDetail(passageId);
    if (passage == null) {
      return null;
    }
    final answerKeys = await _local.loadCachedPassageAnswerKeys(passageId);
    if (answerKeys.isEmpty) {
      return null;
    }
    var totalQuestions = 0;
    for (final group in passage.groups) {
      totalQuestions += group.questions.length;
    }
    if (totalQuestions < 1) {
      return null;
    }
    final resolvedSessionId = sessionId ?? _uuidV7.generate();
    final userId = await _local.readActiveUserId() ?? 'offline-user';
    final snapshot = ReadingSessionSnapshot(
      id: resolvedSessionId,
      userId: userId,
      status: ReadingSessionStatus.inProgress,
      totalQuestions: totalQuestions,
      correctCount: 0,
      accuracyRatio: 0.0,
      xpEarned: 0,
      gemsAwarded: 0,
      durationSeconds: 0,
      passage: passage,
      evaluations: const <ReadingAnswerEvaluation>[],
      startedAtUtc: _nowUtcProvider(),
      isOffline: true,
    );
    _offlineSessions[resolvedSessionId] = snapshot;
    _sessionPassageIds[resolvedSessionId] = passage.id;
    return snapshot;
  }

  Future<ReadingSessionSnapshot?> _gradeAndEnqueueOffline({
    required String sessionId,
    required ReadingPassage passage,
    required String userId,
    required DateTime startedAtUtc,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async {
    final answerKeys = await _local.loadCachedPassageAnswerKeys(passage.id);
    if (answerKeys.isEmpty) {
      return null;
    }

    final submissionsByQuestionId = <String, ReadingAnswerSubmission>{
      for (final item in answers) item.questionId: item,
    };

    final evaluations = <ReadingAnswerEvaluation>[];
    var correctCount = 0;

    for (final group in passage.groups) {
      final isMultiple = group.selectionMode == 'multiple';
      for (final question in group.questions) {
        final submission = submissionsByQuestionId[question.id];
        final userAnswers = _extractUserAnswers(
          submission,
          isMultiple: isMultiple,
        );
        final keyRecord = answerKeys[question.id];
        final expectedAnswers = keyRecord?.answers ?? const <String>[];
        final explanation = keyRecord?.explanation;
        final isCorrect = _evaluateQuestionAnswer(
          userAnswers: userAnswers,
          expectedAnswers: expectedAnswers,
          isMultiple: isMultiple,
        );
        if (isCorrect) {
          correctCount++;
        }
        final correctAnswerText = isMultiple
            ? expectedAnswers.join(', ')
            : (expectedAnswers.isNotEmpty ? expectedAnswers.first : '');
        evaluations.add(
          ReadingAnswerEvaluation(
            questionId: question.id,
            userAnswers: List<String>.unmodifiable(userAnswers),
            correctAnswer: correctAnswerText,
            correctAnswers: List<String>.unmodifiable(expectedAnswers),
            isCorrect: isCorrect,
            explanation: explanation,
          ),
        );
      }
    }

    final totalQuestions = math.max(1, evaluations.length);
    final accuracyRatio = (correctCount / totalQuestions).clamp(0.0, 1.0);
    final rawXp = (accuracyRatio * 50).round();
    final xpEarned = correctCount > 0 ? math.max(10, rawXp) : 0;
    final safeDuration = durationSeconds.clamp(0, 7200);
    final completedAtUtc = _nowUtcProvider();

    await _local.markPassageCompleted(
      passageId: passage.id,
      accuracyRatio: accuracyRatio,
      completedAtUtc: completedAtUtc,
    );

    final deviceId = await _resolveDeviceId();
    final effectiveKey = UuidV7.isValid(idempotencyKey)
        ? idempotencyKey
        : _uuidV7.generate();
    final wireSubmission = OfflineReadingSubmissionWire(
      sessionId: sessionId,
      passageId: passage.id,
      durationSeconds: safeDuration,
      answers: [
        for (final item in answers)
          OfflineReadingAnswerWire(
            questionId: item.questionId,
            answer: item.answer,
            answers: item.answers,
          ),
      ],
    );
    await _local.enqueueOfflineReadingSubmission(
      wireSubmission,
      deviceId: deviceId,
      idempotencyKey: effectiveKey,
    );

    return ReadingSessionSnapshot(
      id: sessionId,
      userId: userId,
      status: ReadingSessionStatus.completed,
      totalQuestions: totalQuestions,
      correctCount: correctCount,
      accuracyRatio: accuracyRatio,
      xpEarned: xpEarned,
      gemsAwarded: 0,
      durationSeconds: safeDuration,
      passage: passage,
      evaluations: List<ReadingAnswerEvaluation>.unmodifiable(evaluations),
      startedAtUtc: startedAtUtc,
      completedAtUtc: completedAtUtc,
      isOffline: true,
    );
  }

  static List<String> _extractUserAnswers(
    ReadingAnswerSubmission? submission, {
    required bool isMultiple,
  }) {
    if (submission == null) {
      return const <String>[];
    }
    final listAnswers = submission.answers;
    if (listAnswers != null && listAnswers.isNotEmpty) {
      return [
        for (final item in listAnswers)
          if (item.trim().isNotEmpty) item.trim(),
      ];
    }
    final trimmed = submission.answer.trim();
    if (trimmed.isEmpty) {
      return const <String>[];
    }
    if (isMultiple && trimmed.contains(',')) {
      return [
        for (final part in trimmed.split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ];
    }
    return <String>[trimmed];
  }

  static bool _evaluateQuestionAnswer({
    required List<String> userAnswers,
    required List<String> expectedAnswers,
    required bool isMultiple,
  }) {
    final normalizedExpected = [
      for (final item in expectedAnswers)
        if (_normalizeAnswer(item).isNotEmpty) _normalizeAnswer(item),
    ];
    final normalizedUser = [
      for (final item in userAnswers)
        if (_normalizeAnswer(item).isNotEmpty) _normalizeAnswer(item),
    ];
    if (normalizedUser.isEmpty || normalizedExpected.isEmpty) {
      return false;
    }
    if (isMultiple) {
      final expectedSet = normalizedExpected.toSet();
      final userSet = normalizedUser.toSet();
      return userSet.length == expectedSet.length &&
          userSet.containsAll(expectedSet);
    }
    return normalizedExpected.contains(normalizedUser.first);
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
    Set<String> offlineAvailableIds,
  ) => List<ReadingPassageSummary>.unmodifiable([
    for (final summary in summaries)
      if (progressById[summary.id] case final draft?)
        summary.copyWithLocalProgress(
          localStatus: draft.status,
          localLastAccuracyRatio: draft.lastAccuracyRatio,
          localElapsedSeconds: draft.elapsedSeconds,
          localAnsweredCount: draft.answeredCount,
          isOfflineAvailable:
              summary.isOfflineAvailable ||
              offlineAvailableIds.contains(summary.id),
        )
      else
        summary.copyWithLocalProgress(
          isOfflineAvailable:
              summary.isOfflineAvailable ||
              offlineAvailableIds.contains(summary.id),
        ),
  ]);
}
