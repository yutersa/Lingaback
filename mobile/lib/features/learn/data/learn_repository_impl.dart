import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/outbox_dispatcher.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_local_data_source.dart';
import 'package:yazykoved_mobile/features/learn/data/learn_remote_data_source.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_repository.dart';

final class LearnRepositoryImpl(
  final LearnRemoteDataSource _remote,
  final LearnLocalDataSource _local, {
  OutboxDispatcher? outboxDispatcher,
  UuidV7? uuidV7,
  HeartRegenEngine? heartRegenEngine,
  DateTime Function()? nowUtcProvider,
}) implements LearnRepository {
  final OutboxDispatcher? _outboxDispatcher = outboxDispatcher;
  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final HeartRegenEngine _heartRegenEngine =
      heartRegenEngine ?? const HeartRegenEngine();
  final DateTime Function() _nowUtcProvider = nowUtcProvider ?? _defaultNowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  @override
  Future<Result<LearnDashboardData, AppFailure>> loadDashboard({
    required String regenIdempotencyKey,
  }) async {
    final nowUtc = _nowUtcProvider().toUtc();
    final profileResult = await _remote.fetchProfileWithSessionMode();
    var isFromCache = false;
    late UserDomainModel user;
    var preferredSessionMode = UserSessionMode.microLesson;

    switch (profileResult) {
      case Ok(:final value):
        await _local.upsertProfile(
          value.user,
          preferredSessionMode: value.preferredSessionMode,
        );
        user = await _local.readCachedProfile() ?? value.user;
        preferredSessionMode = await _local.readPreferredSessionMode(
          userId: user.id,
        );
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout ||
            failure.clientAction == ClientAction.refreshToken) {
          return Err(failure);
        }
        final cachedUser = await _local.readCachedProfile();
        if (cachedUser == null) {
          return Err(failure);
        }
        user = cachedUser;
        preferredSessionMode = await _local.readPreferredSessionMode(
          userId: user.id,
        );
        isFromCache = true;
    }

    final grammarResult = await _remote.fetchGrammarGraph();
    late final GrammarGraphSnapshot grammar;
    switch (grammarResult) {
      case Ok(:final value):
        await _local.saveGrammarGraph(user.id, value);
        grammar = value;
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout ||
            failure.clientAction == ClientAction.refreshToken) {
          return Err(failure);
        }
        final cachedGraph = await _local.readCachedGrammarGraph(user.id);
        if (cachedGraph.nodes.isNotEmpty || isFromCache) {
          grammar = cachedGraph;
          isFromCache = true;
        } else {
          return Err(failure);
        }
    }

    final presetsResult = await _remote.fetchPresets();
    var presets = const <SessionPreset>[];
    switch (presetsResult) {
      case Ok(:final value):
        presets = value;
        await _local.savePresets(value);
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout ||
            failure.clientAction == ClientAction.refreshToken) {
          return Err(failure);
        }
        presets = await _local.readCachedPresets(userLevel: user.currentLevel);
    }

    DateTime? nextHeartTargetUtc;
    if (!user.isPremium && user.hearts < _heartRegenEngine.maxHearts) {
      final effectiveRegenKey = regenIdempotencyKey.isEmpty
          ? _uuidV7.generate()
          : regenIdempotencyKey;
      final regenResult = await _remote.evaluateHeartRegen(
        effectiveRegenKey,
        nowUtc,
      );
      switch (regenResult) {
        case Ok(value: final regen):
          await _local.applyHeartRegen(regen, userId: user.id);
          user = user.copyWith(
            hearts: regen.hearts,
            lastHeartRegenTimeUtc: regen.lastHeartRegenAtUtc,
            clearLastHeartRegenTimeUtc: regen.lastHeartRegenAtUtc == null,
          );
          if (user.hearts < _heartRegenEngine.maxHearts) {
            final receivedAtUtc = _nowUtcProvider().toUtc();
            final nextInSeconds = regen.nextHeartInSeconds;
            final regenAtUtc = regen.lastHeartRegenAtUtc;
            if (nextInSeconds != null) {
              nextHeartTargetUtc = receivedAtUtc.add(
                Duration(seconds: nextInSeconds),
              );
            } else if (regenAtUtc != null) {
              nextHeartTargetUtc = regenAtUtc.add(
                _heartRegenEngine.regenInterval,
              );
            } else {
              nextHeartTargetUtc = _fallbackNextHeartTargetUtc(user);
            }
          }
        case Err(:final failure):
          if (failure.clientAction == ClientAction.forceLogout ||
              failure.clientAction == ClientAction.refreshToken) {
            return Err(failure);
          }
          nextHeartTargetUtc = _fallbackNextHeartTargetUtc(user);
      }
    }

    final weeklyActivity = await _local.readWeeklyActivityMask(
      user.id,
      _nowUtcProvider().toLocal(),
    );
    final recentLessons = await _local.readRecentCompletedLessons(user.id);

    return Ok(
      LearnDashboardData(
        user: user,
        grammar: grammar,
        nextHeartTargetUtc: nextHeartTargetUtc,
        isFromCache: isFromCache,
        preferredSessionMode: preferredSessionMode,
        presets: presets,
        weeklyActivity: weeklyActivity,
        recentLessons: recentLessons,
      ),
    );
  }

  @override
  Future<Result<HeartRegenStatus, AppFailure>> refreshHeartRegen({
    required String idempotencyKey,
  }) async {
    final result = await _remote.evaluateHeartRegen(
      idempotencyKey,
      _nowUtcProvider().toUtc(),
    );
    if (result case Ok(:final value)) {
      await _local.applyHeartRegen(value);
    }
    return result;
  }

  @override
  Future<Result<EconomyBalanceSnapshot, AppFailure>> refillHeartsFromShop({
    required String idempotencyKey,
  }) async {
    final result = await _remote.purchaseHeartRefill(idempotencyKey);
    if (result case Ok(:final value)) {
      await _local.applyEconomyBalance(value);
    }
    return result;
  }

  @override
  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery({
    required String topicCode,
    required double mastery,
    required String idempotencyKey,
  }) async {
    final safeMastery = mastery.clamp(0.0, 1.0);
    final result = await _remote.updateGrammarMastery(
      topicCode,
      safeMastery,
      idempotencyKey,
    );
    switch (result) {
      case Ok(:final value):
        final cachedUser = await _local.readCachedProfile();
        if (cachedUser != null) {
          await _local.upsertSyncedGrammarNode(cachedUser.id, value);
        }
        return Ok(value);
      case Err(:final failure):
        if (failure.clientAction == ClientAction.queueRetry ||
            failure.errorCode == 'NETWORK_OFFLINE') {
          final cachedUser = await _local.readCachedProfile();
          if (cachedUser != null) {
            await _local.markGrammarMasteryPending(
              cachedUser.id,
              topicCode,
              safeMastery,
            );
          }
          final dispatcher = _outboxDispatcher;
          if (dispatcher != null) {
            await dispatcher.enqueue(
              operationType: OutboxOperationType.grammarMasteryUpdate,
              httpMethod: 'PUT',
              endpointPath:
                  '/api/v1/lessons/grammar/${Uri.encodeComponent(topicCode)}',
              idempotencyKey: idempotencyKey,
              payload: {'mastery': safeMastery},
            );
            if (cachedUser != null) {
              final updatedNode = await _local.readCachedGrammarNodeByCode(
                cachedUser.id,
                topicCode,
              );
              if (updatedNode != null) {
                return Ok(updatedNode);
              }
            }
          }
        }
        return Err(failure);
    }
  }

  DateTime? _fallbackNextHeartTargetUtc(UserDomainModel user) {
    if (user.hearts >= _heartRegenEngine.maxHearts) {
      return null;
    }
    final lastRegen = user.lastHeartRegenTimeUtc;
    if (lastRegen == null) {
      return null;
    }
    return lastRegen.add(_heartRegenEngine.regenInterval);
  }
}
