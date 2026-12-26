import 'package:meta/meta.dart';

@immutable
final class const VocabItemDomainModel({
  required final String id,
  required final String userId,
  required final String word,
  required final String translation,
  final String? contextSentence,
  required final int repetition,
  required final int interval,
  required final double easinessFactor,
  final DateTime? nextReviewDateUtc,
  required final int lapseCount,
  required final double stability,
  required final double difficultyFsrs,
  required final int consecutiveFailures,
  required final bool isLeech,
  final DateTime? lastReviewedAtUtc,
  final DateTime? updatedAtUtc,
}) {
  factory createNew({
    required String id,
    required String userId,
    required String word,
    required String translation,
    String? contextSentence,
  }) => VocabItemDomainModel(
    id: id,
    userId: userId,
    word: word,
    translation: translation,
    contextSentence: contextSentence,
    repetition: 0,
    interval: 0,
    easinessFactor: 2.5,
    lapseCount: 0,
    stability: 0.4,
    difficultyFsrs: 5.0,
    consecutiveFailures: 0,
    isLeech: false,
  );

  VocabItemDomainModel copyWith({
    String? id,
    String? userId,
    String? word,
    String? translation,
    String? contextSentence,
    int? repetition,
    int? interval,
    double? easinessFactor,
    DateTime? nextReviewDateUtc,
    int? lapseCount,
    double? stability,
    double? difficultyFsrs,
    int? consecutiveFailures,
    bool? isLeech,
    DateTime? lastReviewedAtUtc,
    DateTime? updatedAtUtc,
  }) => VocabItemDomainModel(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    word: word ?? this.word,
    translation: translation ?? this.translation,
    contextSentence: contextSentence ?? this.contextSentence,
    repetition: repetition ?? this.repetition,
    interval: interval ?? this.interval,
    easinessFactor: (easinessFactor ?? this.easinessFactor).clamp(1.3, 10.0),
    nextReviewDateUtc: nextReviewDateUtc ?? this.nextReviewDateUtc,
    lapseCount: lapseCount ?? this.lapseCount,
    stability: stability ?? this.stability,
    difficultyFsrs: (difficultyFsrs ?? this.difficultyFsrs).clamp(1.0, 10.0),
    consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
    isLeech: isLeech ?? this.isLeech,
    lastReviewedAtUtc: lastReviewedAtUtc ?? this.lastReviewedAtUtc,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VocabItemDomainModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          word == other.word &&
          translation == other.translation &&
          contextSentence == other.contextSentence &&
          repetition == other.repetition &&
          interval == other.interval &&
          easinessFactor == other.easinessFactor &&
          nextReviewDateUtc == other.nextReviewDateUtc &&
          lapseCount == other.lapseCount &&
          stability == other.stability &&
          difficultyFsrs == other.difficultyFsrs &&
          consecutiveFailures == other.consecutiveFailures &&
          isLeech == other.isLeech &&
          lastReviewedAtUtc == other.lastReviewedAtUtc &&
          updatedAtUtc == other.updatedAtUtc;

  @override
  int get hashCode => Object.hashAll([
    id,
    userId,
    word,
    translation,
    contextSentence,
    repetition,
    interval,
    easinessFactor,
    nextReviewDateUtc,
    lapseCount,
    stability,
    difficultyFsrs,
    consecutiveFailures,
    isLeech,
    lastReviewedAtUtc,
    updatedAtUtc,
  ]);
}
