import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';

final class SyncRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<CrdtSyncResult, AppFailure>> syncCrdt({
    required CrdtSyncPayload payload,
    required String idempotencyKey,
  }) => _apiClient.post<CrdtSyncResult>(
    '/api/v1/sync/crdt',
    data: payload.toJson(),
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: (data) {
      final map = _asJsonMap(data);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      return CrdtSyncResult.fromJson(map);
    },
  );

  Future<Result<CrdtBalanceSnapshot, AppFailure>> fetchBalance() =>
      _apiClient.get<CrdtBalanceSnapshot>(
        '/api/v1/economy/balance',
        decoder: (data) {
          final map = _asJsonMap(data);
          if (map == null) {
            return Err(AppFailure.validation());
          }
          return CrdtBalanceSnapshot.fromJson(map);
        },
      );

  Future<Result<List<VocabItemDomainModel>, AppFailure>> fetchAllVocab() async {
    final collected = <VocabItemDomainModel>[];
    var offset = 0;
    const limit = 200;

    while (true) {
      final pageResult = await _apiClient
          .get<({List<VocabItemDomainModel> items, int total})>(
            '/api/v1/vocab',
            queryParameters: <String, Object?>{
              'due_only': false,
              'limit': limit,
              'offset': offset,
            },
            decoder: (data) {
              final map = _asJsonMap(data);
              if (map case {
                'items': final List<Object?> rawItems,
                'total': final int total,
              }) {
                final items = <VocabItemDomainModel>[];
                for (final rawItem in rawItems) {
                  final itemMap = _asJsonMap(rawItem);
                  if (itemMap == null) {
                    return Err(AppFailure.validation());
                  }
                  switch (vocabItemFromJson(itemMap)) {
                    case Ok(:final value):
                      items.add(value);
                    case Err(:final failure):
                      return Err(failure);
                  }
                }
                return Ok((items: items, total: total < 0 ? 0 : total));
              }
              return Err(AppFailure.validation());
            },
          );

      switch (pageResult) {
        case Ok(:final value):
          collected.addAll(value.items);
          if (value.items.isEmpty || collected.length >= value.total) {
            return Ok(List<VocabItemDomainModel>.unmodifiable(collected));
          }
          offset += value.items.length;
        case Err(:final failure):
          return Err(failure);
      }
    }
  }

  Future<Result<OfflineSyncPackWire, AppFailure>> fetchOfflinePack({
    int exerciseLimit = 40,
    int readingLimit = 5,
  }) => _apiClient.get<OfflineSyncPackWire>(
    '/api/v1/sync/offline-pack',
    queryParameters: <String, Object?>{
      'exercise_limit': exerciseLimit.clamp(1, 200),
      'reading_limit': readingLimit.clamp(1, 20),
    },
    decoder: (data) {
      final map = _asJsonMap(data);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      return offlineSyncPackFromJson(map);
    },
  );

  static Map<String, Object?>? _asJsonMap(Object? raw) {
    if (raw is Map<Object?, Object?>) {
      return {
        for (final entry in raw.entries)
          if (entry.key case final String k) k: entry.value,
      };
    }
    return null;
  }
}
