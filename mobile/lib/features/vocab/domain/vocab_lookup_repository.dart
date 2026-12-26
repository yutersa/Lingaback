import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';

abstract interface class VocabLookupRepository() {
  Future<VocabLookupResult> lookup({
    required String query,
    String? contextSentence,
    bool includeOnline = false,
  });
}
