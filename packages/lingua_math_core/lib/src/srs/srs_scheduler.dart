import 'package:lingua_math_core/src/models/vocab_item_domain_model.dart';

abstract interface class SrsScheduler() {
  VocabItemDomainModel scheduleReview({
    required VocabItemDomainModel item,
    required int rating,
    required DateTime reviewTimeUtc,
  });
}
