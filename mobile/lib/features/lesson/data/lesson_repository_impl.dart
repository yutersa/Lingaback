import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_local_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/lesson_remote_data_source.dart';
import 'package:yazykoved_mobile/features/lesson/data/offline_lesson_engine.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_models.dart';
import 'package:yazykoved_mobile/features/lesson/domain/lesson_repository.dart';

final class LessonRepositoryImpl(
  final LessonRemoteDataSource _remote,
  final LessonLocalDataSource _local, {
  FlowChannelLessonBuilder? lessonBuilder,
  DamerauLevenshteinMatcher? matcher,
  XpCalculator? xpCalculator,
  EloIrtCalculator? eloCalculator,
  TokenStore? tokenStore,
  UuidV7? uuidV7,
  DateTime Function()? nowUtcProvider,
}) implements LessonRepository {
  final FlowChannelLessonBuilder _lessonBuilder =
      lessonBuilder ?? const FlowChannelLessonBuilder();
  final DamerauLevenshteinMatcher _matcher =
      matcher ?? DamerauLevenshteinMatcher();
  final XpCalculator _xpCalculator = xpCalculator ?? const XpCalculator();
  final EloIrtCalculator _eloCalculator =
      eloCalculator ?? const EloIrtCalculator();
  final TokenStore? _tokenStore = tokenStore;
  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;

  final Map<String, OfflineLessonRuntime> _offlineRuntimes =
      <String, OfflineLessonRuntime>{};
  final Map<String, int> _enqueuedAnswerCounts = <String, int>{};

  static DateTime _defaultNowUtc() => DateTime.timestamp();

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> generateLesson({
    required String idempotencyKey,
    int corridorMargin = 100,
    String? presetId,
    String? focusInterest,
    String? grammarTopicCode,
  }) async {
    final result = await _remote.generateLesson(
      idempotencyKey: idempotencyKey,
      corridorMargin: corridorMargin,
      presetId: presetId,
      focusInterest: focusInterest,
      grammarTopicCode: grammarTopicCode,
    );
    switch (result) {
      case Ok(:final value):
        await _persistSession(value);
        return Ok(value);
      case Err(:final failure):
        if (_isOfflineFailure(failure)) {
          return await _generateOfflineLesson(
            fallbackFailure: failure,
            corridorMargin: corridorMargin,
            focusInterest: focusInterest,
            grammarTopicCode: grammarTopicCode,
          );
        }
        return Err(failure);
    }
  }

  @override
  Future<Result<LessonSessionSnapshot, AppFailure>> loadLesson(
    String lessonId,
  ) async {
    final cached = await _local.readCachedLessonSession(lessonId);
    if (cached != null && cached.isOffline) {
      return Ok(cached);
    }
    final result = await _remote.getLesson(lessonId);
    switch (result) {
      case Ok(:final value):
        await _persistSession(value);
        return Ok(value);
      case Err(:final failure):
        if (_isOfflineFailure(failure) && cached != null) {
          return Ok(cached);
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
    final offlineRuntime = await _resolveOfflineRuntime(lessonId);
    if (offlineRuntime != null) {
      return await _submitOfflineAnswer(
        runtime: offlineRuntime,
        userAnswer: userAnswer,
        responseTimeSeconds: responseTimeSeconds,
      );
    }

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
    final offlineRuntime = await _resolveOfflineRuntime(lessonId);
    if (offlineRuntime != null) {
      return await _submitOfflinePronunciation(
        runtime: offlineRuntime,
        accuracyScore: accuracyScore,
        transcript: transcript,
        mispronouncedPhonemes: mispronouncedPhonemes,
        isSilentOrNoise: isSilentOrNoise,
      );
    }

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
    final offlineRuntime = await _resolveOfflineRuntime(lessonId);
    if (offlineRuntime != null) {
      return await _advanceOfflineNext(offlineRuntime);
    }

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
    final offlineRuntime = await _resolveOfflineRuntime(lessonId);
    if (offlineRuntime != null) {
      return Err(
        AppFailure.networkOffline(clientAction: ClientAction.showBanner),
      );
    }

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
    final offlineRuntime = await _resolveOfflineRuntime(lessonId);
    if (offlineRuntime != null) {
      return await _skipOfflineExerciseType(
        runtime: offlineRuntime,
        excludedTypes: excludedTypes,
      );
    }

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

  Future<Result<LessonSessionSnapshot, AppFailure>> _generateOfflineLesson({
    required AppFailure fallbackFailure,
    required int corridorMargin,
    required String? focusInterest,
    required String? grammarTopicCode,
  }) async {
    final pool = await _local.loadPlayableCachedExercises();
    if (pool.isEmpty) {
      return Err(fallbackFailure);
    }
    final profile = await _local.loadLocalUserProfile();
    if (profile == null) {
      return Err(fallbackFailure);
    }
    if (!profile.isPremium && profile.hearts <= 0) {
      return const Err(
        AppFailure(
          errorCode: 'LESSON_HEARTS_EXHAUSTED',
          clientAction: ClientAction.showBanner,
          uiMessageRu:
              'Сердца закончились. Восстановите запас, чтобы продолжить урок.',
          uiMessageEn:
              'Out of hearts. Refill or wait for regeneration to continue.',
          httpStatus: 409,
        ),
      );
    }

    final nowUtc = _nowUtcProvider().toUtc();
    final vocabItems = await _local.loadLocalVocabItems(profile.id);
    final dueVocab = <VocabItemDomainModel>[
      for (final item in vocabItems)
        if (item.nextReviewDateUtc case final nextReview?)
          if (!nextReview.isAfter(nowUtc)) item else ...const []
        else
          item,
    ];

    final selected = _selectOfflineExercises(
      user: profile,
      pool: pool,
      dueVocab: dueVocab,
      corridorMargin: corridorMargin,
      focusInterest: focusInterest,
      grammarTopicCode: grammarTopicCode,
      seed: nowUtc.millisecondsSinceEpoch,
    );
    if (selected.isEmpty) {
      return Err(fallbackFailure);
    }

    final lessonId = _uuidV7.generate();
    final runtime = OfflineLessonRuntime(
      lessonId: lessonId,
      userId: profile.id,
      isPremium: profile.isPremium,
      initialHearts: profile.isPremium ? 5 : profile.hearts.clamp(0, 5),
      startedAtUtc: nowUtc,
      exercises: selected,
      matcher: _matcher,
      xpCalculator: _xpCalculator,
      eloCalculator: _eloCalculator,
      nowUtc: nowUtc,
    );
    _offlineRuntimes[lessonId] = runtime;
    _local.clearOfflineLessonAnswers(lessonId);

    final snapshot = runtime.toSnapshot();
    await _local.saveLessonSession(snapshot, syncStatus: 'pending');
    return Ok(snapshot);
  }

  List<ExerciseDomainModel> _selectOfflineExercises({
    required UserDomainModel user,
    required List<ExerciseDomainModel> pool,
    required List<VocabItemDomainModel> dueVocab,
    required int corridorMargin,
    required String? focusInterest,
    required String? grammarTopicCode,
    required int seed,
  }) {
    final normalizedGrammar = grammarTopicCode?.trim().toLowerCase();
    if (normalizedGrammar != null && normalizedGrammar.isNotEmpty) {
      final matching = [
        for (final item in pool)
          if (item.topic.trim().toLowerCase() == normalizedGrammar) item,
      ];
      if (matching.length >= FlowChannelLessonBuilder.kLessonExerciseCount) {
        return _lessonBuilder.buildLesson(
          user: user,
          candidatePool: matching,
          dueVocab: dueVocab,
          corridorMargin: corridorMargin,
          seed: seed,
        );
      }
      if (matching.isNotEmpty) {
        final matchedIds = {for (final item in matching) item.id};
        final rest = [
          for (final item in pool)
            if (!matchedIds.contains(item.id)) item,
        ];
        final targetCount =
            pool.length < FlowChannelLessonBuilder.kLessonExerciseCount
            ? pool.length
            : FlowChannelLessonBuilder.kLessonExerciseCount;
        final needed = targetCount - matching.length;
        if (needed <= 0 || rest.isEmpty) {
          return List<ExerciseDomainModel>.unmodifiable(matching);
        }
        final filler = _lessonBuilder.buildLesson(
          user: user,
          candidatePool: rest,
          dueVocab: dueVocab,
          corridorMargin: corridorMargin,
          seed: seed,
        );
        return List<ExerciseDomainModel>.unmodifiable([
          ...matching,
          ...filler.take(needed),
        ]);
      }
    }

    final normalizedFocus = focusInterest?.trim().toLowerCase();
    if (normalizedFocus != null && normalizedFocus.isNotEmpty) {
      final matching = [
        for (final item in pool)
          if (item.topic.trim().toLowerCase() == normalizedFocus ||
              item.interestCodes.any(
                (c) => c.trim().toLowerCase() == normalizedFocus,
              ))
            item,
      ];
      if (matching.length >= FlowChannelLessonBuilder.kLessonExerciseCount) {
        return _lessonBuilder.buildLesson(
          user: user,
          candidatePool: matching,
          dueVocab: dueVocab,
          corridorMargin: corridorMargin,
          focusInterest: normalizedFocus,
          seed: seed,
        );
      }
    }

    return _lessonBuilder.buildLesson(
      user: user,
      candidatePool: pool,
      dueVocab: dueVocab,
      corridorMargin: corridorMargin,
      focusInterest: focusInterest,
      seed: seed,
    );
  }

  Future<OfflineLessonRuntime?> _resolveOfflineRuntime(String lessonId) async {
    final existing = _offlineRuntimes[lessonId];
    if (existing != null) {
      return existing;
    }
    if (!await _local.isOfflineSession(lessonId)) {
      return null;
    }
    final cached = await _local.readCachedLessonSession(lessonId);
    if (cached == null || !cached.isOffline) {
      return null;
    }
    final profile = await _local.loadLocalUserProfile();
    final runtime = OfflineLessonRuntime.fromSnapshot(
      snapshot: cached,
      isPremium: profile?.isPremium ?? false,
      matcher: _matcher,
      xpCalculator: _xpCalculator,
      eloCalculator: _eloCalculator,
      nowUtc: _nowUtcProvider().toUtc(),
    );
    _offlineRuntimes[lessonId] = runtime;
    return runtime;
  }

  Future<Result<LessonEvaluationSnapshot, AppFailure>> _submitOfflineAnswer({
    required OfflineLessonRuntime runtime,
    required String userAnswer,
    required double responseTimeSeconds,
  }) async {
    final currentExercise = runtime.toSnapshot().currentExercise;
    final profile = await _local.loadLocalUserProfile();
    final outcomeResult = runtime.submitAnswer(
      userAnswer: userAnswer,
      responseTimeSeconds: responseTimeSeconds,
      userProfile: profile,
      nowUtc: _nowUtcProvider().toUtc(),
    );
    switch (outcomeResult) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        if (value.shouldRecordAnswer && currentExercise != null) {
          _local.saveOfflineLessonAnswer(
            runtime.lessonId,
            OfflineLessonAnswerWire(
              exerciseId: currentExercise.id,
              userAnswer: userAnswer,
              responseTimeSeconds: responseTimeSeconds,
            ),
          );
        }
        await _local.saveLessonSession(
          value.evaluation.session,
          syncStatus: 'pending',
        );
        if (value.updatedUser case final updatedUser?) {
          await _local.applyOfflineExerciseProgress(
            userId: updatedUser.id,
            eloRating: updatedUser.eloRating,
            currentLevel: updatedUser.currentLevel,
            calibrationExercisesCompleted:
                updatedUser.calibrationExercisesCompleted,
            remainingHearts: value.evaluation.session.remainingHearts,
            xpDelta: value.evaluation.xpAwarded,
          );
        } else {
          await _local.syncUserHeartsAndRewards(
            value.evaluation.session,
            applyCompletionRewards: false,
          );
        }
        return Ok(value.evaluation);
    }
  }

  Future<Result<LessonEvaluationSnapshot, AppFailure>>
  _submitOfflinePronunciation({
    required OfflineLessonRuntime runtime,
    required int accuracyScore,
    required String? transcript,
    required List<String> mispronouncedPhonemes,
    required bool? isSilentOrNoise,
  }) async {
    final currentExercise = runtime.toSnapshot().currentExercise;
    final profile = await _local.loadLocalUserProfile();
    final outcomeResult = runtime.submitPronunciation(
      accuracyScore: accuracyScore,
      mispronouncedPhonemes: mispronouncedPhonemes,
      isSilentOrNoise: isSilentOrNoise,
      userProfile: profile,
      nowUtc: _nowUtcProvider().toUtc(),
    );
    switch (outcomeResult) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        if (value.shouldRecordAnswer && currentExercise != null) {
          _local.saveOfflineLessonAnswer(
            runtime.lessonId,
            OfflineLessonAnswerWire(
              exerciseId: currentExercise.id,
              userAnswer: transcript ?? '',
              responseTimeSeconds: 0.0,
              isPronunciation: true,
              accuracyScore: accuracyScore,
            ),
          );
        }
        await _local.saveLessonSession(
          value.evaluation.session,
          syncStatus: 'pending',
        );
        if (value.updatedUser case final updatedUser?) {
          await _local.applyOfflineExerciseProgress(
            userId: updatedUser.id,
            eloRating: updatedUser.eloRating,
            currentLevel: updatedUser.currentLevel,
            calibrationExercisesCompleted:
                updatedUser.calibrationExercisesCompleted,
            remainingHearts: value.evaluation.session.remainingHearts,
            xpDelta: value.evaluation.xpAwarded,
          );
        } else {
          await _local.syncUserHeartsAndRewards(
            value.evaluation.session,
            applyCompletionRewards: false,
          );
        }
        return Ok(value.evaluation);
    }
  }

  Future<Result<LessonSessionSnapshot, AppFailure>> _advanceOfflineNext(
    OfflineLessonRuntime runtime,
  ) async {
    final nowUtc = _nowUtcProvider().toUtc();
    final outcomeResult = runtime.advanceNext(nowUtc: nowUtc);
    switch (outcomeResult) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        final session = value.session;
        await _local.saveLessonSession(session, syncStatus: 'pending');
        if (session.status == LessonSessionStatus.completed) {
          await _local.applyOfflineCompletionBonus(
            userId: session.userId,
            bonusXp: value.bonusXp,
            gemReward: 0,
            remainingHearts: session.remainingHearts,
          );
        } else {
          await _local.syncUserHeartsAndRewards(
            session,
            applyCompletionRewards: false,
          );
        }
        if (value.shouldEnqueueSubmission) {
          await _maybeEnqueueOfflineSubmission(
            runtime: runtime,
            completedAtUtc: session.completedAtUtc ?? nowUtc,
          );
        }
        return Ok(session);
    }
  }

  Future<Result<LessonSessionSnapshot, AppFailure>> _skipOfflineExerciseType({
    required OfflineLessonRuntime runtime,
    required List<String> excludedTypes,
  }) async {
    final nowUtc = _nowUtcProvider().toUtc();
    final excluded = <ExerciseType>{
      for (final wire in excludedTypes) ?exerciseTypeFromWire(wire),
    };
    final pool = await _local.loadPlayableCachedExercises();
    final prevXp = runtime.totalXpEarned;
    final skipResult = runtime.skipExerciseTypes(
      excludedTypes: excluded,
      cachedPool: pool,
      nowUtc: nowUtc,
    );
    switch (skipResult) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        await _local.saveLessonSession(value, syncStatus: 'pending');
        if (value.status == LessonSessionStatus.completed) {
          final bonusXp = value.xpEarned - prevXp;
          await _local.applyOfflineCompletionBonus(
            userId: value.userId,
            bonusXp: bonusXp > 0 ? bonusXp : 0,
            gemReward: 0,
            remainingHearts: value.remainingHearts,
          );
          await _maybeEnqueueOfflineSubmission(
            runtime: runtime,
            completedAtUtc: value.completedAtUtc ?? nowUtc,
          );
        }
        return Ok(value);
    }
  }

  Future<void> _maybeEnqueueOfflineSubmission({
    required OfflineLessonRuntime runtime,
    required DateTime completedAtUtc,
  }) async {
    final answers = _local.readOfflineLessonAnswers(runtime.lessonId);
    if (answers.isEmpty) {
      return;
    }
    final previousCount = _enqueuedAnswerCounts[runtime.lessonId] ?? 0;
    if (answers.length <= previousCount) {
      return;
    }
    final deviceId = _tokenStore != null
        ? await _tokenStore.getOrCreateDeviceFingerprint()
        : null;
    final submission = OfflineLessonSubmissionWire(
      lessonId: runtime.lessonId,
      startedAtUtc: runtime.startedAtUtc,
      completedAtUtc: completedAtUtc,
      answers: answers,
    );
    await _local.enqueueOfflineLessonSubmission(
      submission: submission,
      deviceId: deviceId,
    );
    _enqueuedAnswerCounts[runtime.lessonId] = answers.length;
  }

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

  static bool _isOfflineFailure(AppFailure failure) =>
      failure.errorCode == 'NETWORK_OFFLINE' ||
      (failure.httpStatus == null &&
          failure.clientAction == ClientAction.queueRetry);
}
