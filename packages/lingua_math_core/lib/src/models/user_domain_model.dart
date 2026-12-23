import 'package:collection/collection.dart';
import 'package:lingua_math_core/src/models/cefr_level.dart';
import 'package:lingua_math_core/src/models/local_date.dart';
import 'package:lingua_math_core/src/models/subscription_tier.dart';
import 'package:meta/meta.dart';

@immutable
final class const UserDomainModel({
  required final String id,
  required final String email,
  required final String displayName,
  final String? avatarUrl,
  required final String nativeLanguage,
  required final String targetLanguage,
  required final CefrLevel currentLevel,
  required final int eloRating,
  required final int hearts,
  final DateTime? lastHeartRegenTimeUtc,
  required final int currentStreak,
  required final int longestStreak,
  final LocalDate? lastPlayedDate,
  required final int streakFreezes,
  final String? lastProFreezeGrantedMonth,
  required final int gems,
  required final int totalXp,
  required final int dailyXpEarned,
  required final bool isPremium,
  required final SubscriptionTier subscriptionTier,
  final DateTime? subscriptionExpiresAtUtc,
  required final List<String> interests,
  required final int dailyGoalXp,
  required final int calibrationExercisesCompleted,
}) {
  factory createNew({
    required String id,
    required String email,
    required String displayName,
    String? avatarUrl,
    required String nativeLanguage,
    required String targetLanguage,
    int eloRating = 1000,
    List<String> interests = const [],
    int dailyGoalXp = 50,
  }) {
    final clampedElo = eloRating.clamp(100, 3000);
    return UserDomainModel(
      id: id,
      email: email,
      displayName: displayName,
      avatarUrl: avatarUrl,
      nativeLanguage: nativeLanguage,
      targetLanguage: targetLanguage,
      currentLevel: CefrLevel.fromElo(clampedElo),
      eloRating: clampedElo,
      hearts: 5,
      currentStreak: 0,
      longestStreak: 0,
      streakFreezes: 0,
      gems: 0,
      totalXp: 0,
      dailyXpEarned: 0,
      isPremium: false,
      subscriptionTier: .free,
      interests: List<String>.unmodifiable(interests),
      dailyGoalXp: dailyGoalXp,
      calibrationExercisesCompleted: 0,
    );
  }

  UserDomainModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? avatarUrl,
    String? nativeLanguage,
    String? targetLanguage,
    CefrLevel? currentLevel,
    int? eloRating,
    int? hearts,
    DateTime? lastHeartRegenTimeUtc,
    bool clearLastHeartRegenTimeUtc = false,
    int? currentStreak,
    int? longestStreak,
    LocalDate? lastPlayedDate,
    int? streakFreezes,
    String? lastProFreezeGrantedMonth,
    int? gems,
    int? totalXp,
    int? dailyXpEarned,
    bool? isPremium,
    SubscriptionTier? subscriptionTier,
    DateTime? subscriptionExpiresAtUtc,
    List<String>? interests,
    int? dailyGoalXp,
    int? calibrationExercisesCompleted,
  }) {
    final newElo = eloRating?.clamp(100, 3000) ?? this.eloRating;
    return UserDomainModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      nativeLanguage: nativeLanguage ?? this.nativeLanguage,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      currentLevel: currentLevel ?? CefrLevel.fromElo(newElo),
      eloRating: newElo,
      hearts: (hearts ?? this.hearts).clamp(0, 5),
      lastHeartRegenTimeUtc: clearLastHeartRegenTimeUtc
          ? null
          : (lastHeartRegenTimeUtc ?? this.lastHeartRegenTimeUtc),
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastPlayedDate: lastPlayedDate ?? this.lastPlayedDate,
      streakFreezes: (streakFreezes ?? this.streakFreezes).clamp(0, 2),
      lastProFreezeGrantedMonth:
          lastProFreezeGrantedMonth ?? this.lastProFreezeGrantedMonth,
      gems: (gems ?? this.gems).clamp(0, 1000000000),
      totalXp: (totalXp ?? this.totalXp).clamp(0, 1000000000),
      dailyXpEarned: (dailyXpEarned ?? this.dailyXpEarned).clamp(0, 1000000),
      isPremium: isPremium ?? this.isPremium,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      subscriptionExpiresAtUtc:
          subscriptionExpiresAtUtc ?? this.subscriptionExpiresAtUtc,
      interests: interests != null
          ? List<String>.unmodifiable(interests)
          : this.interests,
      dailyGoalXp: dailyGoalXp ?? this.dailyGoalXp,
      calibrationExercisesCompleted:
          calibrationExercisesCompleted ?? this.calibrationExercisesCompleted,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserDomainModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          email == other.email &&
          displayName == other.displayName &&
          avatarUrl == other.avatarUrl &&
          nativeLanguage == other.nativeLanguage &&
          targetLanguage == other.targetLanguage &&
          currentLevel == other.currentLevel &&
          eloRating == other.eloRating &&
          hearts == other.hearts &&
          lastHeartRegenTimeUtc == other.lastHeartRegenTimeUtc &&
          currentStreak == other.currentStreak &&
          longestStreak == other.longestStreak &&
          lastPlayedDate == other.lastPlayedDate &&
          streakFreezes == other.streakFreezes &&
          lastProFreezeGrantedMonth == other.lastProFreezeGrantedMonth &&
          gems == other.gems &&
          totalXp == other.totalXp &&
          dailyXpEarned == other.dailyXpEarned &&
          isPremium == other.isPremium &&
          subscriptionTier == other.subscriptionTier &&
          subscriptionExpiresAtUtc == other.subscriptionExpiresAtUtc &&
          const ListEquality<String>().equals(interests, other.interests) &&
          dailyGoalXp == other.dailyGoalXp &&
          calibrationExercisesCompleted == other.calibrationExercisesCompleted;

  @override
  int get hashCode => Object.hashAll([
    id,
    email,
    displayName,
    avatarUrl,
    nativeLanguage,
    targetLanguage,
    currentLevel,
    eloRating,
    hearts,
    lastHeartRegenTimeUtc,
    currentStreak,
    longestStreak,
    lastPlayedDate,
    streakFreezes,
    lastProFreezeGrantedMonth,
    gems,
    totalXp,
    dailyXpEarned,
    isPremium,
    subscriptionTier,
    subscriptionExpiresAtUtc,
    const ListEquality<String>().hash(interests),
    dailyGoalXp,
    calibrationExercisesCompleted,
  ]);
}
