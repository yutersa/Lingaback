import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';

abstract interface class VocabRepository() {
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  });

  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  });

  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  });
}

abstract interface class VocabCrudPort() {
  Future<Result<VocabItemDomainModel, AppFailure>> updateWord({
    required String vocabId,
    String? word,
    String? translation,
    String? contextSentence,
    bool clearContextSentence = false,
    required String idempotencyKey,
  });

  Future<Result<void, AppFailure>> deleteWord({
    required String vocabId,
    required String idempotencyKey,
  });
}
