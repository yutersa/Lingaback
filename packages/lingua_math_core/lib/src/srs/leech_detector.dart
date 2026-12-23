import 'package:lingua_math_core/src/models/vocab_item_domain_model.dart';

final class LeechDetector() {
  static const int kLeechThreshold = 5;

  static bool isLeech(int consecutiveFailures) =>
      consecutiveFailures >= kLeechThreshold;

  static bool shouldTriggerMnemonicMicroExercise(VocabItemDomainModel item) =>
      item.isLeech || item.consecutiveFailures >= kLeechThreshold;

  bool checkIsLeech(int consecutiveFailures) => isLeech(consecutiveFailures);

  bool checkNeedsMnemonic(VocabItemDomainModel item) =>
      shouldTriggerMnemonicMicroExercise(item);
}
