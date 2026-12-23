import 'package:lingua_math_core/src/models/local_date.dart';
import 'package:meta/meta.dart';

enum QuestActionType() {
  earnXp,
  completeLessons,
  perfectAnswers,
  speakWords,
}

@immutable
final class const QuestDomainModel({
  required final String id,
  required final String title,
  required final QuestActionType actionType,
  required final int targetAmount,
  required final int currentAmount,
  required final int rewardGems,
  required final bool isClaimed,
  required final LocalDate assignedDate,
}) {
  bool get isCompleted => currentAmount >= targetAmount;
  bool get canClaimReward => isCompleted && !isClaimed;

  QuestDomainModel copyWith({
    String? id,
    String? title,
    QuestActionType? actionType,
    int? targetAmount,
    int? currentAmount,
    int? rewardGems,
    bool? isClaimed,
    LocalDate? assignedDate,
  }) {
    final effectiveTarget = targetAmount ?? this.targetAmount;
    final effectiveCurrent = currentAmount ?? this.currentAmount;
    return QuestDomainModel(
      id: id ?? this.id,
      title: title ?? this.title,
      actionType: actionType ?? this.actionType,
      targetAmount: effectiveTarget,
      currentAmount: effectiveCurrent.clamp(0, effectiveTarget),
      rewardGems: rewardGems ?? this.rewardGems,
      isClaimed: isClaimed ?? this.isClaimed,
      assignedDate: assignedDate ?? this.assignedDate,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuestDomainModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          actionType == other.actionType &&
          targetAmount == other.targetAmount &&
          currentAmount == other.currentAmount &&
          rewardGems == other.rewardGems &&
          isClaimed == other.isClaimed &&
          assignedDate == other.assignedDate;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    actionType,
    targetAmount,
    currentAmount,
    rewardGems,
    isClaimed,
    assignedDate,
  );
}
