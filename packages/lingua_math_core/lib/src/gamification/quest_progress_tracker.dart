import 'package:lingua_math_core/src/models/quest_domain_model.dart';
import 'package:lingua_math_core/src/models/user_domain_model.dart';

final class const QuestClaimResult({
  required final UserDomainModel user,
  required final QuestDomainModel quest,
  required final int rewardGems,
  required final bool wasClaimed,
});

final class const QuestProgressTracker() {
  QuestDomainModel updateQuestProgress({
    required QuestDomainModel quest,
    required QuestActionType action,
    required int amount,
  }) {
    if (quest.actionType != action || amount <= 0) return quest;

    final newAmount = (quest.currentAmount + amount).clamp(
      0,
      quest.targetAmount,
    );
    return quest.copyWith(currentAmount: newAmount);
  }

  List<QuestDomainModel> updateAllQuestsProgress({
    required List<QuestDomainModel> quests,
    required QuestActionType action,
    required int amount,
  }) => quests
      .map((q) => updateQuestProgress(quest: q, action: action, amount: amount))
      .toList(growable: false);

  QuestClaimResult claimQuestReward({
    required UserDomainModel user,
    required QuestDomainModel quest,
  }) {
    if (!quest.canClaimReward) {
      return QuestClaimResult(
        user: user,
        quest: quest,
        rewardGems: 0,
        wasClaimed: false,
      );
    }

    final updatedUser = user.copyWith(gems: user.gems + quest.rewardGems);
    final updatedQuest = quest.copyWith(isClaimed: true);

    return QuestClaimResult(
      user: updatedUser,
      quest: updatedQuest,
      rewardGems: quest.rewardGems,
      wasClaimed: true,
    );
  }
}
