import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';

final class const GrammarNode({
  required final String id,
  required final String code,
  required final String title,
  required final CefrLevel cefrLevel,
  required final double mastery,
  final List<String> prerequisiteCodes = const [],
  final List<String> weakPrerequisiteCodes = const [],
}) {
  static Result<GrammarNode, AppFailure> fromJson(Map<String, Object?> json) {
    if (json case {
      'id': final String id,
      'code': final String code,
      'title': final String title,
      'cefr_level': final String rawLevel,
      'mastery': final num rawMastery,
    }) {
      final level = cefrFromWire(rawLevel);
      final masteryValue = rawMastery.toDouble();
      if (level == null || !masteryValue.isFinite) {
        return Err(AppFailure.validation());
      }

      final List<String> prerequisiteCodes;
      switch (json['prerequisite_codes']) {
        case null:
          prerequisiteCodes = const [];
        case final List<Object?> rawPrereqs:
          prerequisiteCodes = List<String>.unmodifiable([
            for (final item in rawPrereqs)
              if (item case final String s) s,
          ]);
        default:
          return Err(AppFailure.validation());
      }

      final List<String> weakPrerequisiteCodes;
      switch (json['weak_prerequisite_codes']) {
        case null:
          weakPrerequisiteCodes = const [];
        case final List<Object?> rawWeak:
          weakPrerequisiteCodes = List<String>.unmodifiable([
            for (final item in rawWeak)
              if (item case final String s) s,
          ]);
        default:
          return Err(AppFailure.validation());
      }

      return Ok(
        GrammarNode(
          id: id,
          code: code,
          title: title,
          cefrLevel: level,
          mastery: masteryValue.clamp(0.0, 1.0),
          prerequisiteCodes: prerequisiteCodes,
          weakPrerequisiteCodes: weakPrerequisiteCodes,
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  GrammarNode copyWith({
    String? id,
    String? code,
    String? title,
    CefrLevel? cefrLevel,
    double? mastery,
    List<String>? prerequisiteCodes,
    List<String>? weakPrerequisiteCodes,
  }) => GrammarNode(
    id: id ?? this.id,
    code: code ?? this.code,
    title: title ?? this.title,
    cefrLevel: cefrLevel ?? this.cefrLevel,
    mastery: (mastery ?? this.mastery).clamp(0.0, 1.0),
    prerequisiteCodes: prerequisiteCodes != null
        ? List<String>.unmodifiable(prerequisiteCodes)
        : this.prerequisiteCodes,
    weakPrerequisiteCodes: weakPrerequisiteCodes != null
        ? List<String>.unmodifiable(weakPrerequisiteCodes)
        : this.weakPrerequisiteCodes,
  );
}

final class const GrammarEdge({
  required final String prerequisiteCode,
  required final String targetCode,
}) {
  static Result<GrammarEdge, AppFailure> fromJson(Map<String, Object?> json) {
    if (json case {
      'prerequisite_code': final String prerequisiteCode,
      'target_code': final String targetCode,
    }) {
      return Ok(
        GrammarEdge(prerequisiteCode: prerequisiteCode, targetCode: targetCode),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const GrammarGraphSnapshot({
  final List<GrammarNode> nodes = const [],
  final List<GrammarEdge> edges = const [],
}) {
  static Result<GrammarGraphSnapshot, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'nodes': final List<Object?> rawNodes,
      'edges': final List<Object?> rawEdges,
    }) {
      final parsedNodes = <GrammarNode>[];
      for (final item in rawNodes) {
        final itemMap = _asJsonMap(item);
        if (itemMap == null) {
          return Err(AppFailure.validation());
        }
        switch (GrammarNode.fromJson(itemMap)) {
          case Ok(:final value):
            parsedNodes.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }

      final parsedEdges = <GrammarEdge>[];
      for (final item in rawEdges) {
        final itemMap = _asJsonMap(item);
        if (itemMap == null) {
          return Err(AppFailure.validation());
        }
        switch (GrammarEdge.fromJson(itemMap)) {
          case Ok(:final value):
            parsedEdges.add(value);
          case Err(:final failure):
            return Err(failure);
        }
      }

      return Ok(
        GrammarGraphSnapshot(
          nodes: List<GrammarNode>.unmodifiable(parsedNodes),
          edges: List<GrammarEdge>.unmodifiable(parsedEdges),
        ),
      );
    }
    return Err(AppFailure.validation());
  }

  String? resolveFirstWeakTitle(GrammarNode node) {
    if (node.weakPrerequisiteCodes.isEmpty) {
      return null;
    }
    final targetCode = node.weakPrerequisiteCodes.first;
    for (final candidate in nodes) {
      if (candidate.code == targetCode) {
        return candidate.title;
      }
    }
    return null;
  }

  GrammarGraphSnapshot recomputeWeakPrerequisites({
    double masteryThreshold = 0.75,
  }) {
    final graph = GrammarKnowledgeGraph();
    for (final node in nodes) {
      graph.addTopic(node.code, prerequisites: node.prerequisiteCodes);
    }
    for (final edge in edges) {
      graph.addTopic(edge.targetCode, prerequisites: [edge.prerequisiteCode]);
    }

    final masteryByCode = <String, double>{
      for (final node in nodes) node.code: node.mastery,
    };

    final updatedNodes = <GrammarNode>[
      for (final node in nodes)
        node.copyWith(
          weakPrerequisiteCodes: List<String>.unmodifiable(
            graph.findWeakPrerequisites(
              node.code,
              masteryByCode,
              masteryThreshold: masteryThreshold,
            ),
          ),
        ),
    ];

    return GrammarGraphSnapshot(
      nodes: List<GrammarNode>.unmodifiable(updatedNodes),
      edges: List<GrammarEdge>.unmodifiable(edges),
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

final class const HeartRegenStatus({
  required final int hearts,
  required final int heartsRestored,
  final DateTime? lastHeartRegenAtUtc,
  final int? nextHeartInSeconds,
}) {
  static Result<HeartRegenStatus, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'hearts': final int hearts,
      'hearts_restored': final int heartsRestored,
    }) {
      final DateTime? lastHeartRegenAtUtc;
      switch (json['last_heart_regen_at']) {
        case null:
          lastHeartRegenAtUtc = null;
        case final String rawRegen:
          final parsed = DateTime.tryParse(rawRegen);
          if (parsed == null) {
            return Err(AppFailure.validation());
          }
          lastHeartRegenAtUtc = parsed.toUtc();
        default:
          return Err(AppFailure.validation());
      }

      final int? nextHeartInSeconds;
      switch (json['next_heart_in_seconds']) {
        case null:
          nextHeartInSeconds = null;
        case final int seconds:
          nextHeartInSeconds = seconds < 0 ? 0 : seconds;
        default:
          return Err(AppFailure.validation());
      }

      return Ok(
        HeartRegenStatus(
          hearts: hearts.clamp(0, 5),
          heartsRestored: heartsRestored.clamp(0, 5),
          lastHeartRegenAtUtc: lastHeartRegenAtUtc,
          nextHeartInSeconds: nextHeartInSeconds,
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const EconomyBalanceSnapshot({
  required final int gems,
  required final int totalXp,
  required final int dailyXpEarned,
  required final int dailyGoalXp,
  required final int hearts,
  final DateTime? lastHeartRegenAtUtc,
  required final int currentStreak,
  required final int longestStreak,
  required final int streakFreezes,
  required final SubscriptionTier subscriptionTier,
}) {
  static Result<EconomyBalanceSnapshot, AppFailure> fromJson(
    Map<String, Object?> json,
  ) {
    if (json case {
      'gems': final int gems,
      'total_xp': final int totalXp,
      'daily_xp_earned': final int dailyXpEarned,
      'daily_goal_xp': final int dailyGoalXp,
      'hearts': final int hearts,
      'current_streak': final int currentStreak,
      'longest_streak': final int longestStreak,
      'streak_freezes': final int streakFreezes,
      'subscription_tier': final String rawTier,
    }) {
      final tier = subscriptionTierFromWire(rawTier);
      if (tier == null || dailyGoalXp < 1) {
        return Err(AppFailure.validation());
      }

      final DateTime? lastHeartRegenAtUtc;
      switch (json['last_heart_regen_at']) {
        case null:
          lastHeartRegenAtUtc = null;
        case final String rawRegen:
          final parsed = DateTime.tryParse(rawRegen);
          if (parsed == null) {
            return Err(AppFailure.validation());
          }
          lastHeartRegenAtUtc = parsed.toUtc();
        default:
          return Err(AppFailure.validation());
      }

      return Ok(
        EconomyBalanceSnapshot(
          gems: gems < 0 ? 0 : gems,
          totalXp: totalXp < 0 ? 0 : totalXp,
          dailyXpEarned: dailyXpEarned < 0 ? 0 : dailyXpEarned,
          dailyGoalXp: dailyGoalXp,
          hearts: hearts.clamp(0, 5),
          lastHeartRegenAtUtc: lastHeartRegenAtUtc,
          currentStreak: currentStreak < 0 ? 0 : currentStreak,
          longestStreak: longestStreak < 0 ? 0 : longestStreak,
          streakFreezes: streakFreezes.clamp(0, 2),
          subscriptionTier: tier,
        ),
      );
    }
    return Err(AppFailure.validation());
  }
}

final class const RecentLessonEntry({
  required final String id,
  required final String topicTitle,
  required final int xpEarned,
  required final double accuracyRatio,
  required final DateTime completedAtUtc,
  final bool isCompleted = true,
}) {
  bool sameValues(RecentLessonEntry other) =>
      identical(this, other) ||
      id == other.id &&
          topicTitle == other.topicTitle &&
          xpEarned == other.xpEarned &&
          accuracyRatio == other.accuracyRatio &&
          completedAtUtc == other.completedAtUtc &&
          isCompleted == other.isCompleted;

  int get valueHashCode => Object.hash(
    id,
    topicTitle,
    xpEarned,
    accuracyRatio,
    completedAtUtc,
    isCompleted,
  );
}

final class const LearnDashboardData({
  required final UserDomainModel user,
  required final GrammarGraphSnapshot grammar,
  final DateTime? nextHeartTargetUtc,
  final bool isFromCache = false,
  final UserSessionMode preferredSessionMode = UserSessionMode.microLesson,
  final List<SessionPreset> presets = const [],
  final List<bool> weeklyActivity = const [],
  final List<RecentLessonEntry> recentLessons = const [],
});
