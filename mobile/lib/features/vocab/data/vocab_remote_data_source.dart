import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';

final class VocabRemoteDataSource(final ApiClient _apiClient) {
  Future<Result<VocabListSnapshot, AppFailure>> fetchVocab({
    bool dueOnly = false,
  }) async {
    final collected = <VocabItemDomainModel>[];
    var offset = 0;
    const limit = 200;

    while (true) {
      final pageResult = await _apiClient.get<VocabListSnapshot>(
        '/api/v1/vocab',
        queryParameters: <String, Object?>{
          'due_only': dueOnly,
          'limit': limit,
          'offset': offset,
        },
        decoder: (data) {
          final map = _asJsonMap(data);
          if (map == null) {
            return Err(AppFailure.validation());
          }
          return vocabListFromJson(map);
        },
      );

      switch (pageResult) {
        case Ok(:final value):
          collected.addAll(value.items);
          if (value.items.isEmpty || collected.length >= value.total) {
            return Ok(
              VocabListSnapshot(
                items: List<VocabItemDomainModel>.unmodifiable(collected),
                total: value.total < collected.length
                    ? collected.length
                    : value.total,
              ),
            );
          }
          offset += value.items.length;
        case Err(:final failure):
          return Err(failure);
      }
    }
  }

  Future<Result<VocabItemDomainModel, AppFailure>> createVocab({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) {
    final trimmedContext = contextSentence?.trim();
    return _apiClient.post<VocabItemDomainModel>(
      '/api/v1/vocab',
      data: <String, Object?>{
        'word': word,
        'translation': translation,
        if (trimmedContext != null && trimmedContext.isNotEmpty)
          'context_sentence': trimmedContext,
      },
      extra: <String, Object?>{
        IdempotencyKeyInterceptor.extraKey: idempotencyKey,
      },
      decoder: (data) {
        final map = _asJsonMap(data);
        if (map == null) {
          return Err(AppFailure.validation());
        }
        return vocabItemFromJson(map);
      },
    );
  }

  Future<Result<VocabReviewWireResponse, AppFailure>> reviewVocab({
    required String vocabId,
    required int rating,
    required SrsEngineMode algorithm,
    required String idempotencyKey,
  }) => _apiClient.post<VocabReviewWireResponse>(
    '/api/v1/vocab/$vocabId/review',
    data: <String, Object?>{
      'rating': rating,
      'algorithm': srsModeToWire(algorithm),
      'desired_retention': 0.9,
    },
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: (data) {
      final map = _asJsonMap(data);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      return vocabReviewResponseFromJson(map);
    },
  );

  Future<Result<VocabItemDomainModel, AppFailure>> updateVocab({
    required String vocabId,
    String? word,
    String? translation,
    String? contextSentence,
    bool clearContextSentence = false,
    required String idempotencyKey,
  }) {
    final trimmedWord = word?.trim();
    final trimmedTranslation = translation?.trim();
    final trimmedContext = contextSentence?.trim();
    return _apiClient.patch<VocabItemDomainModel>(
      '/api/v1/vocab/$vocabId',
      data: <String, Object?>{
        if (trimmedWord != null && trimmedWord.isNotEmpty) 'word': trimmedWord,
        if (trimmedTranslation != null && trimmedTranslation.isNotEmpty)
          'translation': trimmedTranslation,
        if (clearContextSentence)
          'clear_context_sentence': true
        else if (trimmedContext != null && trimmedContext.isNotEmpty)
          'context_sentence': trimmedContext,
      },
      extra: <String, Object?>{
        IdempotencyKeyInterceptor.extraKey: idempotencyKey,
      },
      decoder: (data) {
        final map = _asJsonMap(data);
        if (map == null) {
          return Err(AppFailure.validation());
        }
        return vocabItemFromJson(map);
      },
    );
  }

  Future<Result<void, AppFailure>> deleteVocab({
    required String vocabId,
    required String idempotencyKey,
  }) => _apiClient.delete<void>(
    '/api/v1/vocab/$vocabId',
    extra: <String, Object?>{
      IdempotencyKeyInterceptor.extraKey: idempotencyKey,
    },
    decoder: (_) => const Ok<void, AppFailure>(null),
  );

  Future<Result<VocabLookupResult, AppFailure>> lookupTranslations({
    required String query,
    String? contextSentence,
  }) {
    final trimmedQuery = query.trim();
    final trimmedContext = contextSentence?.trim();
    return _apiClient.get<VocabLookupResult>(
      '/api/v1/vocab/lookup',
      queryParameters: <String, Object?>{
        'q': trimmedQuery,
        if (trimmedContext != null && trimmedContext.isNotEmpty)
          'context': trimmedContext,
      },
      decoder: (data) {
        final map = _asJsonMap(data);
        if (map == null) {
          return Err(AppFailure.validation());
        }
        return vocabLookupResultFromJson(map);
      },
    );
  }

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
