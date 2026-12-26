import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/outbox_transport.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';

enum OutboxFsmState() {
  idle,
  draining,
  backingOff,
  authPaused,
  offlinePaused,
}

enum OutboxOperationType(final String wireValue) {
  vocabCreate('vocab_create'),
  vocabReview('vocab_review'),
  grammarMasteryUpdate('grammar_mastery_update'),
  crdtSync('crdt_sync'),
  shopHeartRefill('shop_heart_refill'),
  shopStreakFreeze('shop_streak_freeze'),
  accountDelete('account_delete'),
  profileUpdate('profile_update'),
  questClaim('quest_claim');

  static OutboxOperationType? fromWire(String raw) => switch (raw) {
    'vocab_create' => OutboxOperationType.vocabCreate,
    'vocab_review' => OutboxOperationType.vocabReview,
    'grammar_mastery_update' => OutboxOperationType.grammarMasteryUpdate,
    'crdt_sync' => OutboxOperationType.crdtSync,
    'shop_heart_refill' => OutboxOperationType.shopHeartRefill,
    'shop_streak_freeze' => OutboxOperationType.shopStreakFreeze,
    'account_delete' => OutboxOperationType.accountDelete,
    'profile_update' => OutboxOperationType.profileUpdate,
    'quest_claim' => OutboxOperationType.questClaim,
    _ => null,
  };
}

final class OutboxDispatcher({
  required final AppDatabase db,
  required final OutboxTransport transport,
  UuidV7? uuidV7,
  final Future<void> Function()? onForceLogout,
  int Function()? nowMsProvider,
  Random? random,
  bool initialOnline = true,
}) {
  static final Object _drainOwnerKey = Object();

  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();
  final int Function() _nowMsProvider = nowMsProvider ?? _defaultNowMs;
  final Random _random = random ?? Random.secure();

  final StreamController<OutboxFsmState> _stateController =
      StreamController<OutboxFsmState>.broadcast();

  OutboxFsmState _currentState = initialOnline
      ? OutboxFsmState.idle
      : OutboxFsmState.offlinePaused;
  bool _isOnline = initialOnline;
  bool _stopped = false;
  bool _crashRecovered = false;
  Future<void>? _activeDrain;
  Timer? _backoffTimer;

  static int _defaultNowMs() => DateTime.timestamp().millisecondsSinceEpoch;

  Stream<OutboxFsmState> get stateStream => _stateController.stream;

  OutboxFsmState get currentState => _currentState;

  Future<void> start() async {
    _stopped = false;
    if (_currentState == OutboxFsmState.authPaused) {
      _setState(_isOnline ? OutboxFsmState.idle : OutboxFsmState.offlinePaused);
    }
    await drain();
  }

  Future<String> enqueue({
    required OutboxOperationType operationType,
    required String httpMethod,
    required String endpointPath,
    required Map<String, Object?> payload,
    String? idempotencyKey,
    int maxRetries = 8,
  }) async {
    final effectiveKey =
        idempotencyKey != null && UuidV7.isValid(idempotencyKey)
        ? idempotencyKey
        : _uuidV7.generate();
    final nowMs = _nowMsProvider();
    final payloadJson = jsonEncode(payload);
    final effectiveMaxRetries = maxRetries < 1 ? 1 : maxRetries;

    await db.customStatement(
      '''
      INSERT INTO offline_mutation_outbox (
        idempotency_key,
        operation_type,
        http_method,
        endpoint_path,
        payload_json,
        created_at_ms,
        retry_count,
        max_retries,
        next_retry_at_ms,
        status
      ) VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, 'pending')
      ON CONFLICT(idempotency_key) DO NOTHING;
      ''',
      [
        effectiveKey,
        operationType.wireValue,
        httpMethod.toUpperCase(),
        endpointPath,
        payloadJson,
        nowMs,
        effectiveMaxRetries,
        nowMs,
      ],
    );

    if (!_stateController.isClosed) {
      _stateController.add(_currentState);
    }

    if (!_stopped && _isOnline && _currentState != OutboxFsmState.authPaused) {
      unawaited(drain());
    }

    return effectiveKey;
  }

  void setOnline(bool online) {
    _isOnline = online;
    if (!online) {
      _backoffTimer?.cancel();
      _backoffTimer = null;
      if (_currentState != OutboxFsmState.authPaused) {
        _setState(OutboxFsmState.offlinePaused);
      }
      return;
    }
    if (_currentState == OutboxFsmState.offlinePaused && !_stopped) {
      unawaited(drain());
    }
  }

  void resumeAfterAuthRefresh() {
    if (_currentState != OutboxFsmState.authPaused) {
      return;
    }
    _setState(_isOnline ? OutboxFsmState.idle : OutboxFsmState.offlinePaused);
    if (!_stopped && _isOnline) {
      unawaited(drain());
    }
  }

  Future<void> drain() {
    final existing = _activeDrain;
    if (existing != null) {
      return existing;
    }
    final future = runZoned(_runDrain, zoneValues: {_drainOwnerKey: this})
        .whenComplete(() {
          _activeDrain = null;
        });
    _activeDrain = future;
    return future;
  }

  Future<void> stop() async {
    _stopped = true;
    _backoffTimer?.cancel();
    _backoffTimer = null;
    if (_currentState == OutboxFsmState.backingOff) {
      _setState(OutboxFsmState.idle);
    }
    if (Zone.current[_drainOwnerKey] == this) {
      return;
    }
    final active = _activeDrain;
    if (active != null) {
      await active;
    }
  }

  Future<void> dispose() async {
    await stop();
    await _stateController.close();
  }

  Future<void> _runDrain() async {
    if (_stopped) {
      return;
    }

    if (!_crashRecovered) {
      await db.customStatement(
        "UPDATE offline_mutation_outbox SET status = 'pending' WHERE status = 'in_flight';",
      );
      _crashRecovered = true;
    }

    while (!_stopped) {
      if (_currentState == OutboxFsmState.authPaused) {
        return;
      }
      if (!_isOnline) {
        _setState(OutboxFsmState.offlinePaused);
        return;
      }

      final rows = await db.customSelect('''
            SELECT
              outbox_id,
              idempotency_key,
              operation_type,
              http_method,
              endpoint_path,
              payload_json,
              retry_count,
              max_retries,
              next_retry_at_ms
            FROM offline_mutation_outbox
            WHERE status IN ('pending', 'in_flight')
            ORDER BY outbox_id ASC
            LIMIT 1;
            ''').get();

      if (_stopped) {
        _setState(OutboxFsmState.idle);
        return;
      }

      if (rows.isEmpty) {
        _setState(OutboxFsmState.idle);
        return;
      }

      final head = rows.first;
      final outboxId = head.read<int>('outbox_id');
      final idempotencyKey = head.read<String>('idempotency_key');
      final operationType = head.read<String>('operation_type');
      final httpMethod = head.read<String>('http_method');
      final endpointPath = head.read<String>('endpoint_path');
      final payloadJson = head.read<String>('payload_json');
      final retryCount = head.read<int>('retry_count');
      final maxRetries = head.read<int>('max_retries');
      final nextRetryAtMs = head.read<int>('next_retry_at_ms');

      final nowMs = _nowMsProvider();
      if (nextRetryAtMs > nowMs) {
        _scheduleBackoff(Duration(milliseconds: nextRetryAtMs - nowMs));
        _setState(OutboxFsmState.backingOff);
        return;
      }

      _backoffTimer?.cancel();
      _backoffTimer = null;
      _setState(OutboxFsmState.draining);

      final Map<String, Object?> payload;
      try {
        final decoded = jsonDecode(payloadJson);
        if (decoded is Map<Object?, Object?>) {
          payload = {
            for (final entry in decoded.entries)
              if (entry.key case final String k) k: entry.value,
          };
        } else {
          await _markFailedPermanent(outboxId, 'INVALID_PAYLOAD_JSON');
          continue;
        }
      } on FormatException {
        await _markFailedPermanent(outboxId, 'INVALID_PAYLOAD_JSON');
        continue;
      }

      await db.customStatement(
        "UPDATE offline_mutation_outbox SET status = 'in_flight' WHERE outbox_id = ?;",
        [outboxId],
      );

      if (_stopped) {
        await db.customStatement(
          "UPDATE offline_mutation_outbox SET status = 'pending' WHERE outbox_id = ?;",
          [outboxId],
        );
        _setState(OutboxFsmState.idle);
        return;
      }

      final sendResult = await transport.send(
        method: httpMethod,
        path: endpointPath,
        idempotencyKey: idempotencyKey,
        payload: payload,
      );

      switch (sendResult) {
        case OutboxSendSuccess(:final responseData):
          await db.transaction(() async {
            await db.customStatement(
              'DELETE FROM offline_mutation_outbox WHERE outbox_id = ?;',
              [outboxId],
            );
            await _reconcileDrainedMutation(
              operationType: operationType,
              endpointPath: endpointPath,
              payload: payload,
              responseData: responseData,
            );
          });
          if (_stopped) {
            _setState(OutboxFsmState.idle);
            return;
          }
        case OutboxSendFailure(:final failure):
          switch (failure.clientAction) {
            case ClientAction.refreshToken:
              await db.customStatement(
                "UPDATE offline_mutation_outbox SET status = 'pending', last_error_code = ? WHERE outbox_id = ?;",
                [failure.errorCode, outboxId],
              );
              if (_stopped) {
                _setState(OutboxFsmState.idle);
                return;
              }
              _setState(OutboxFsmState.authPaused);
              return;
            case ClientAction.forceLogout:
              await db.customStatement(
                "UPDATE offline_mutation_outbox SET status = 'pending', last_error_code = ? WHERE outbox_id = ?;",
                [failure.errorCode, outboxId],
              );
              _stopped = true;
              _backoffTimer?.cancel();
              _backoffTimer = null;
              _setState(OutboxFsmState.idle);
              await onForceLogout?.call();
              return;
            case ClientAction.queueRetry:
            case ClientAction.none:
            case ClientAction.showInline:
            case ClientAction.showBanner:
              if (failure.clientAction == ClientAction.queueRetry ||
                  failure.retryable) {
                final nextRetryCount = retryCount + 1;
                if (nextRetryCount >= maxRetries) {
                  await _markFailedPermanent(outboxId, failure.errorCode);
                  if (_stopped) {
                    _setState(OutboxFsmState.idle);
                    return;
                  }
                  continue;
                }
                final shift = retryCount.clamp(0, 9);
                final baseSeconds = min(1 << shift, 300);
                final jitterMs = (_random.nextDouble() * baseSeconds * 1000)
                    .round();
                final retryAfterMs = (failure.retryAfterSeconds ?? 0) * 1000;
                final delayMs = max(250, max(jitterMs, retryAfterMs));
                final nextRetryAt = _nowMsProvider() + delayMs;

                await db.customStatement(
                  "UPDATE offline_mutation_outbox SET status = 'pending', retry_count = ?, next_retry_at_ms = ?, last_error_code = ? WHERE outbox_id = ?;",
                  [nextRetryCount, nextRetryAt, failure.errorCode, outboxId],
                );

                if (_stopped) {
                  _setState(OutboxFsmState.idle);
                  return;
                }
                if (failure.errorCode == 'NETWORK_OFFLINE' || !_isOnline) {
                  _setState(OutboxFsmState.offlinePaused);
                  return;
                }
                _scheduleBackoff(Duration(milliseconds: delayMs));
                _setState(OutboxFsmState.backingOff);
                return;
              }
              await _markFailedPermanent(outboxId, failure.errorCode);
              if (_stopped) {
                _setState(OutboxFsmState.idle);
                return;
              }
          }
      }
    }

    if (_stopped) {
      _setState(OutboxFsmState.idle);
    }
  }

  Future<void> _reconcileDrainedMutation({
    required String operationType,
    required String endpointPath,
    required Map<String, Object?> payload,
    required Map<String, Object?>? responseData,
  }) async {
    final userRows = await db
        .customSelect(
          'SELECT user_id FROM local_user_profile ORDER BY updated_at_ms DESC LIMIT 1;',
        )
        .get();
    final activeUserId = userRows.isEmpty
        ? null
        : userRows.first.read<String>('user_id');

    if (operationType == 'vocab_create') {
      final serverId = responseData?['id'];
      final rawWord = responseData?['word'] ?? payload['word'];
      final targetUserId = switch (responseData?['user_id']) {
        final String uid when uid.isNotEmpty => uid,
        _ => activeUserId,
      };
      if (rawWord case final String word when word.trim().isNotEmpty) {
        if (serverId case final String canonicalId
            when canonicalId.isNotEmpty && targetUserId != null) {
          await db.customStatement(
            'DELETE FROM local_vocab_items WHERE user_id = ? AND id = ? AND LOWER(TRIM(word)) <> LOWER(TRIM(?));',
            [targetUserId, canonicalId, word],
          );
          await db.customStatement(
            "UPDATE local_vocab_items SET id = ?, sync_status = 'synced' WHERE user_id = ? AND LOWER(TRIM(word)) = LOWER(TRIM(?));",
            [canonicalId, targetUserId, word],
          );
        } else if (targetUserId != null) {
          await db.customStatement(
            "UPDATE local_vocab_items SET sync_status = 'synced' WHERE user_id = ? AND LOWER(TRIM(word)) = LOWER(TRIM(?)) AND sync_status = 'pending';",
            [targetUserId, word],
          );
        }
      }
      return;
    }

    if (operationType == 'grammar_mastery_update' && activeUserId != null) {
      const prefix = '/api/v1/lessons/grammar/';
      if (endpointPath.startsWith(prefix)) {
        final topicCode = Uri.decodeComponent(
          endpointPath.substring(prefix.length),
        );
        if (topicCode.isNotEmpty) {
          await db.customStatement(
            '''
            UPDATE local_knowledge_mastery
            SET sync_status = 'synced'
            WHERE user_id = ?
              AND node_id IN (
                SELECT id FROM cached_knowledge_nodes WHERE code = ?
              )
              AND sync_status = 'pending';
            ''',
            [activeUserId, topicCode],
          );
        }
      }
      return;
    }

    if (operationType == 'crdt_sync') {
      if (payload['offline_lesson_submissions']
          case final List<Object?> submissions) {
        for (final entry in submissions) {
          if (entry case {'lesson_id': final String lessonId}
              when lessonId.trim().isNotEmpty) {
            await db.customStatement(
              "UPDATE local_lesson_sessions SET sync_status = 'synced' WHERE id = ?;",
              [lessonId.trim()],
            );
          }
        }
      }

      if (activeUserId != null) {
        if (payload['vocab_updates'] case final List<Object?> updates) {
          for (final entry in updates) {
            if (entry case {'word': final String rawWord}
                when rawWord.trim().isNotEmpty) {
              final updatedAtMs = switch (entry['updated_at']) {
                final String iso => DateTime.tryParse(
                  iso,
                )?.toUtc().millisecondsSinceEpoch,
                _ => null,
              };
              if (updatedAtMs != null) {
                await db.customStatement(
                  "UPDATE local_vocab_items SET sync_status = 'synced' WHERE user_id = ? AND LOWER(TRIM(word)) = LOWER(TRIM(?)) AND updated_at_ms <= ? AND sync_status = 'pending';",
                  [activeUserId, rawWord, updatedAtMs],
                );
              } else {
                await db.customStatement(
                  "UPDATE local_vocab_items SET sync_status = 'synced' WHERE user_id = ? AND LOWER(TRIM(word)) = LOWER(TRIM(?)) AND sync_status = 'pending';",
                  [activeUserId, rawWord],
                );
              }
            }
          }
        }

        if (responseData?['balance']
            case final Map<Object?, Object?> rawBalance) {
          await _reconcileProfileBalance(
            userId: activeUserId,
            rawBalance: rawBalance,
          );
        }
      }
    }
  }

  Future<void> _reconcileProfileBalance({
    required String userId,
    required Map<Object?, Object?> rawBalance,
  }) async {
    final setClauses = <String>[];
    final values = <Object?>[];

    if (rawBalance['gems'] case final int gems) {
      setClauses.add('gems = ?');
      values.add(gems < 0 ? 0 : gems);
    }
    if (rawBalance['total_xp'] case final int totalXp) {
      setClauses.add('total_xp = ?');
      values.add(totalXp < 0 ? 0 : totalXp);
    }
    if (rawBalance['daily_xp_earned'] case final int dailyXpEarned) {
      setClauses.add('daily_xp_earned = ?');
      values.add(dailyXpEarned < 0 ? 0 : dailyXpEarned);
    }
    if (rawBalance['hearts'] case final int hearts) {
      setClauses.add('hearts = ?');
      values.add(hearts.clamp(0, 5));
    }
    if (rawBalance['streak_freezes'] case final int streakFreezes) {
      setClauses.add('streak_freezes = ?');
      values.add(streakFreezes.clamp(0, 2));
    }
    if (rawBalance['current_streak'] case final int currentStreak) {
      setClauses.add('current_streak = ?');
      values.add(currentStreak < 0 ? 0 : currentStreak);
    }
    if (rawBalance['longest_streak'] case final int longestStreak) {
      setClauses.add('longest_streak = ?');
      values.add(longestStreak < 0 ? 0 : longestStreak);
    }
    if (rawBalance['last_heart_regen_at'] case final String rawRegen) {
      final parsed = DateTime.tryParse(rawRegen);
      if (parsed != null) {
        setClauses.add('last_heart_regen_at_ms = ?');
        values.add(parsed.toUtc().millisecondsSinceEpoch);
      }
    }
    if (rawBalance['subscription_tier'] case final String tier
        when tier == 'free' || tier == 'basic' || tier == 'premium') {
      setClauses.add('subscription_tier = ?');
      values.add(tier);
    }
    if (rawBalance['daily_goal_xp'] case final int dailyGoalXp
        when dailyGoalXp >= 1) {
      final pendingProfileRows = await db.customSelect('''
        SELECT 1
        FROM offline_mutation_outbox
        WHERE operation_type = 'profile_update'
          AND status IN ('pending', 'in_flight')
        LIMIT 1;
        ''').get();
      if (pendingProfileRows.isEmpty) {
        setClauses.add('daily_goal_xp = ?');
        values.add(dailyGoalXp);
      }
    }

    if (setClauses.isEmpty) {
      return;
    }

    setClauses.add('updated_at_ms = ?');
    values
      ..add(_nowMsProvider())
      ..add(userId);
    await db.customStatement(
      'UPDATE local_user_profile SET ${setClauses.join(', ')} WHERE user_id = ?;',
      values,
    );
  }

  Future<void> _markFailedPermanent(int outboxId, String errorCode) =>
      db.customStatement(
        "UPDATE offline_mutation_outbox SET status = 'failed_permanent', last_error_code = ? WHERE outbox_id = ?;",
        [errorCode, outboxId],
      );

  void _scheduleBackoff(Duration delay) {
    _backoffTimer?.cancel();
    if (_stopped) {
      return;
    }
    _backoffTimer = Timer(delay, () {
      _backoffTimer = null;
      if (!_stopped &&
          _isOnline &&
          _currentState != OutboxFsmState.authPaused) {
        unawaited(drain());
      }
    });
  }

  void _setState(OutboxFsmState next) {
    if (_currentState == next) {
      return;
    }
    _currentState = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }
}
