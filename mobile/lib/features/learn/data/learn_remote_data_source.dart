import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';

final class LearnRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<UserDomainModel, AppFailure>> fetchProfile() =>
      _apiClient.get('/api/v1/auth/me', decoder: _decodeUser);

  Future<
    Result<
      ({UserDomainModel user, UserSessionMode preferredSessionMode}),
      AppFailure
    >
  >
  fetchProfileWithSessionMode() =>
      _apiClient.get('/api/v1/auth/me', decoder: _decodeUserWithSessionMode);

  Future<Result<List<SessionPreset>, AppFailure>> fetchPresets() =>
      _apiClient.get('/api/v1/content/presets', decoder: _decodePresets);

  Future<Result<HeartRegenStatus, AppFailure>> evaluateHeartRegen(
    String idempotencyKey,
    DateTime clientTimestamp,
  ) => _apiClient.post(
    '/api/v1/economy/hearts/regen',
    data: <String, Object?>{
      'client_timestamp': clientTimestamp.toUtc().toIso8601String(),
    },
    extra: {IdempotencyKeyInterceptor.extraKey: idempotencyKey},
    decoder: _decodeHeartRegen,
  );

  Future<Result<EconomyBalanceSnapshot, AppFailure>> purchaseHeartRefill(
    String idempotencyKey,
  ) => _apiClient.post(
    '/api/v1/economy/shop/hearts',
    extra: {IdempotencyKeyInterceptor.extraKey: idempotencyKey},
    decoder: _decodeShopBalance,
  );

  Future<Result<GrammarGraphSnapshot, AppFailure>> fetchGrammarGraph() =>
      _apiClient.get('/api/v1/lessons/grammar', decoder: _decodeGrammarGraph);

  Future<Result<GrammarNode, AppFailure>> updateGrammarMastery(
    String topicCode,
    double mastery,
    String idempotencyKey,
  ) => _apiClient.put(
    '/api/v1/lessons/grammar/${Uri.encodeComponent(topicCode)}',
    data: {'mastery': mastery.clamp(0.0, 1.0)},
    extra: {IdempotencyKeyInterceptor.extraKey: idempotencyKey},
    decoder: _decodeGrammarNodeUpdate,
  );

  static Result<UserDomainModel, AppFailure> _decodeUser(Object? data) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return userFromJson(map);
  }

  static Result<
    ({UserDomainModel user, UserSessionMode preferredSessionMode}),
    AppFailure
  >
  _decodeUserWithSessionMode(Object? data) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return userFromJson(map).map(
      (user) =>
          (user: user, preferredSessionMode: userSessionModeFromJson(map)),
    );
  }

  static Result<List<SessionPreset>, AppFailure> _decodePresets(Object? data) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    final rawPresets = map['presets'];
    if (rawPresets is! List<Object?>) {
      return Err(AppFailure.validation());
    }
    final presets = <SessionPreset>[];
    for (final item in rawPresets) {
      final presetMap = _asJsonMap(item);
      if (presetMap == null) {
        return Err(AppFailure.validation());
      }
      final parsed = sessionPresetFromJson(presetMap);
      switch (parsed) {
        case Ok(:final value):
          presets.add(value);
        case Err(:final failure):
          return Err(failure);
      }
    }
    return Ok(List<SessionPreset>.unmodifiable(presets));
  }

  static Result<HeartRegenStatus, AppFailure> _decodeHeartRegen(Object? data) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return HeartRegenStatus.fromJson(map);
  }

  static Result<EconomyBalanceSnapshot, AppFailure> _decodeShopBalance(
    Object? data,
  ) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    final balanceMap = _asJsonMap(map['balance']);
    if (balanceMap == null) {
      return Err(AppFailure.validation());
    }
    return EconomyBalanceSnapshot.fromJson(balanceMap);
  }

  static Result<GrammarGraphSnapshot, AppFailure> _decodeGrammarGraph(
    Object? data,
  ) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    return GrammarGraphSnapshot.fromJson(map);
  }

  static Result<GrammarNode, AppFailure> _decodeGrammarNodeUpdate(
    Object? data,
  ) {
    final map = _asJsonMap(data);
    if (map == null) {
      return Err(AppFailure.validation());
    }
    final nodeMap = _asJsonMap(map['node']);
    if (nodeMap == null) {
      return Err(AppFailure.validation());
    }
    return GrammarNode.fromJson(nodeMap);
  }

  static Map<String, Object?>? _asJsonMap(Object? data) {
    if (data is Map<Object?, Object?>) {
      return {
        for (final entry in data.entries)
          if (entry.key case final String key) key: entry.value,
      };
    }
    return null;
  }
}
