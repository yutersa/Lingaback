import 'package:flutter/foundation.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/learn/domain/learn_models.dart';

@immutable
sealed class const LearnState();

@immutable
final class const LearnLoading() extends LearnState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is LearnLoading;

  @override
  int get hashCode => (LearnLoading).hashCode;
}

@immutable
final class const LearnReady({
  required final UserDomainModel user,
  required final GrammarGraphSnapshot grammar,
  final Duration? nextHeartRemaining,
  final bool isStartingLesson = false,
  final bool isRefillingHearts = false,
  final UserSessionMode preferredSessionMode = UserSessionMode.microLesson,
  final List<SessionPreset> presets = const [],
  final List<bool> weeklyActivity = const [],
  final List<RecentLessonEntry> recentLessons = const [],
}) extends LearnState {
  LearnReady copyWith({
    UserDomainModel? user,
    GrammarGraphSnapshot? grammar,
    Duration? nextHeartRemaining,
    bool clearNextHeartRemaining = false,
    bool? isStartingLesson,
    bool? isRefillingHearts,
    UserSessionMode? preferredSessionMode,
    List<SessionPreset>? presets,
    List<bool>? weeklyActivity,
    List<RecentLessonEntry>? recentLessons,
  }) => LearnReady(
    user: user ?? this.user,
    grammar: grammar ?? this.grammar,
    nextHeartRemaining: clearNextHeartRemaining
        ? null
        : (nextHeartRemaining ?? this.nextHeartRemaining),
    isStartingLesson: isStartingLesson ?? this.isStartingLesson,
    isRefillingHearts: isRefillingHearts ?? this.isRefillingHearts,
    preferredSessionMode: preferredSessionMode ?? this.preferredSessionMode,
    presets: presets ?? this.presets,
    weeklyActivity: weeklyActivity ?? this.weeklyActivity,
    recentLessons: recentLessons ?? this.recentLessons,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LearnReady &&
          runtimeType == other.runtimeType &&
          user == other.user &&
          grammar == other.grammar &&
          nextHeartRemaining == other.nextHeartRemaining &&
          isStartingLesson == other.isStartingLesson &&
          isRefillingHearts == other.isRefillingHearts &&
          preferredSessionMode == other.preferredSessionMode &&
          listEquals(presets, other.presets) &&
          listEquals(weeklyActivity, other.weeklyActivity) &&
          _sameRecentLessons(recentLessons, other.recentLessons);

  @override
  int get hashCode => Object.hash(
    user,
    grammar,
    nextHeartRemaining,
    isStartingLesson,
    isRefillingHearts,
    preferredSessionMode,
    Object.hashAll(presets),
    Object.hashAll(weeklyActivity),
    Object.hashAll([for (final entry in recentLessons) entry.valueHashCode]),
  );

  static bool _sameRecentLessons(
    List<RecentLessonEntry> a,
    List<RecentLessonEntry> b,
  ) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!a[i].sameValues(b[i])) {
        return false;
      }
    }
    return true;
  }
}

@immutable
final class const LearnError(final AppFailure failure) extends LearnState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LearnError &&
          runtimeType == other.runtimeType &&
          failure == other.failure;

  @override
  int get hashCode => Object.hash(LearnError, failure);
}
