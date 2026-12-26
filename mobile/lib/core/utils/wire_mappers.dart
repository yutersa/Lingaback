import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';

enum ContractLeagueTier(final String wireValue) {
  bronze('bronze'),
  silver('silver'),
  gold('gold'),
  sapphire('sapphire'),
  ruby('ruby'),
  emerald('emerald'),
  amethyst('amethyst'),
  pearl('pearl'),
  obsidian('obsidian'),
  diamond('diamond'),
}

enum EconomyOperationType(final String wireValue) {
  lessonReward('lesson_reward'),
  questReward('quest_reward'),
  shopHeartRefill('shop_heart_refill'),
  shopStreakFreeze('shop_streak_freeze'),
  streakFreezeConsumed('streak_freeze_consumed'),
  crdtOfflineSync('crdt_offline_sync'),
  adminAdjustment('admin_adjustment'),
}

String exerciseTypeToWire(ExerciseType value) => switch (value) {
  ExerciseType.matchingPairs => 'matching_pairs',
  ExerciseType.multipleChoice => 'multiple_choice',
  ExerciseType.wordOrder => 'word_order',
  ExerciseType.fillBlank => 'fill_blank',
  ExerciseType.listening => 'listening',
  ExerciseType.translation => 'translation',
  ExerciseType.speaking => 'speaking',
};

ExerciseType? exerciseTypeFromWire(String raw) => switch (raw) {
  'matching_pairs' => ExerciseType.matchingPairs,
  'multiple_choice' => ExerciseType.multipleChoice,
  'word_order' => ExerciseType.wordOrder,
  'fill_blank' => ExerciseType.fillBlank,
  'listening' => ExerciseType.listening,
  'translation' => ExerciseType.translation,
  'speaking' => ExerciseType.speaking,
  _ => null,
};

String cefrToWire(CefrLevel value) => switch (value) {
  CefrLevel.a1 => 'A1',
  CefrLevel.a2 => 'A2',
  CefrLevel.b1 => 'B1',
  CefrLevel.b2 => 'B2',
  CefrLevel.c1 => 'C1',
  CefrLevel.c2 => 'C2',
};

CefrLevel? cefrFromWire(String raw) => switch (raw) {
  'A1' => CefrLevel.a1,
  'A2' => CefrLevel.a2,
  'B1' => CefrLevel.b1,
  'B2' => CefrLevel.b2,
  'C1' => CefrLevel.c1,
  'C2' => CefrLevel.c2,
  _ => null,
};

String questActionToWire(QuestActionType value) => switch (value) {
  QuestActionType.earnXp => 'earn_xp',
  QuestActionType.completeLessons => 'complete_lessons',
  QuestActionType.perfectAnswers => 'perfect_answers',
  QuestActionType.speakWords => 'speak_words',
};

QuestActionType? questActionFromWire(String raw) => switch (raw) {
  'earn_xp' => QuestActionType.earnXp,
  'complete_lessons' => QuestActionType.completeLessons,
  'perfect_answers' => QuestActionType.perfectAnswers,
  'speak_words' => QuestActionType.speakWords,
  _ => null,
};

String srsModeToWire(SrsEngineMode value) => switch (value) {
  SrsEngineMode.fsrs6 => 'fsrs6',
  SrsEngineMode.sm2 => 'sm2',
};

SrsEngineMode? srsModeFromWire(String raw) => switch (raw) {
  'fsrs6' => SrsEngineMode.fsrs6,
  'sm2' => SrsEngineMode.sm2,
  _ => null,
};

String leagueZoneToWire(LeagueZone value) => switch (value) {
  LeagueZone.promotion => 'promotion',
  LeagueZone.safe => 'safe',
  LeagueZone.relegation => 'relegation',
};

LeagueZone? leagueZoneFromWire(String raw) => switch (raw) {
  'promotion' => LeagueZone.promotion,
  'safe' => LeagueZone.safe,
  'relegation' => LeagueZone.relegation,
  _ => null,
};

String subscriptionTierToWire(SubscriptionTier value) => switch (value) {
  SubscriptionTier.free => 'free',
  SubscriptionTier.basic => 'basic',
  SubscriptionTier.premium => 'premium',
};

SubscriptionTier? subscriptionTierFromWire(String raw) => switch (raw) {
  'free' => SubscriptionTier.free,
  'basic' => SubscriptionTier.basic,
  'premium' => SubscriptionTier.premium,
  _ => null,
};

String leagueTierToWire(LeagueTier value) => switch (value) {
  LeagueTier.bronze => 'bronze',
  LeagueTier.silver => 'silver',
  LeagueTier.gold => 'gold',
  LeagueTier.sapphire => 'sapphire',
  LeagueTier.ruby => 'ruby',
  LeagueTier.emerald => 'emerald',
  LeagueTier.amethyst => 'amethyst',
  LeagueTier.pearl => 'pearl',
  LeagueTier.obsidian => 'obsidian',
  LeagueTier.diamond => 'diamond',
};

LeagueTier? leagueTierFromWire(String raw) => switch (raw) {
  'bronze' => LeagueTier.bronze,
  'silver' => LeagueTier.silver,
  'gold' => LeagueTier.gold,
  'sapphire' => LeagueTier.sapphire,
  'ruby' => LeagueTier.ruby,
  'emerald' => LeagueTier.emerald,
  'amethyst' => LeagueTier.amethyst,
  'pearl' => LeagueTier.pearl,
  'obsidian' => LeagueTier.obsidian,
  'diamond' => LeagueTier.diamond,
  _ => null,
};

String contractLeagueTierToWire(ContractLeagueTier value) => switch (value) {
  ContractLeagueTier.bronze => 'bronze',
  ContractLeagueTier.silver => 'silver',
  ContractLeagueTier.gold => 'gold',
  ContractLeagueTier.sapphire => 'sapphire',
  ContractLeagueTier.ruby => 'ruby',
  ContractLeagueTier.emerald => 'emerald',
  ContractLeagueTier.amethyst => 'amethyst',
  ContractLeagueTier.pearl => 'pearl',
  ContractLeagueTier.obsidian => 'obsidian',
  ContractLeagueTier.diamond => 'diamond',
};

ContractLeagueTier? contractLeagueTierFromWire(String raw) => switch (raw) {
  'bronze' => ContractLeagueTier.bronze,
  'silver' => ContractLeagueTier.silver,
  'gold' => ContractLeagueTier.gold,
  'sapphire' => ContractLeagueTier.sapphire,
  'ruby' => ContractLeagueTier.ruby,
  'emerald' => ContractLeagueTier.emerald,
  'amethyst' => ContractLeagueTier.amethyst,
  'pearl' => ContractLeagueTier.pearl,
  'obsidian' => ContractLeagueTier.obsidian,
  'diamond' => ContractLeagueTier.diamond,
  _ => null,
};

String economyOperationToWire(EconomyOperationType value) => switch (value) {
  EconomyOperationType.lessonReward => 'lesson_reward',
  EconomyOperationType.questReward => 'quest_reward',
  EconomyOperationType.shopHeartRefill => 'shop_heart_refill',
  EconomyOperationType.shopStreakFreeze => 'shop_streak_freeze',
  EconomyOperationType.streakFreezeConsumed => 'streak_freeze_consumed',
  EconomyOperationType.crdtOfflineSync => 'crdt_offline_sync',
  EconomyOperationType.adminAdjustment => 'admin_adjustment',
};

EconomyOperationType? economyOperationFromWire(String raw) => switch (raw) {
  'lesson_reward' => EconomyOperationType.lessonReward,
  'quest_reward' => EconomyOperationType.questReward,
  'shop_heart_refill' => EconomyOperationType.shopHeartRefill,
  'shop_streak_freeze' => EconomyOperationType.shopStreakFreeze,
  'streak_freeze_consumed' => EconomyOperationType.streakFreezeConsumed,
  'crdt_offline_sync' => EconomyOperationType.crdtOfflineSync,
  'admin_adjustment' => EconomyOperationType.adminAdjustment,
  _ => null,
};

String userSessionModeToWire(UserSessionMode mode) => mode.wireValue;

UserSessionMode userSessionModeFromWire(String? raw) =>
    UserSessionMode.fromWire(raw);

PresetSessionMode presetSessionModeFromWire(String? raw) =>
    PresetSessionMode.fromWire(raw);

UserSessionMode userSessionModeFromJson(Map<String, Object?> json) =>
    switch (json['preferred_session_mode']) {
      final String s => UserSessionMode.fromWire(s),
      _ => UserSessionMode.microLesson,
    };

String encodeMatchingPairs(
  Map<String, String> matchedPairs,
  Iterable<String> orderedLeftKeys,
) => orderedLeftKeys
    .where(matchedPairs.containsKey)
    .map((key) => '$key:${matchedPairs[key]}')
    .join(',');

String? resolveSpeakableText(ExerciseDomainModel exercise) {
  final audio = exercise.audioText?.trim();
  if (audio != null && audio.isNotEmpty) {
    return audio;
  }
  final expected = exercise.expectedText?.trim();
  if (expected != null && expected.isNotEmpty) {
    return expected;
  }
  final sentence = exercise.sentence?.trim();
  if (sentence != null && sentence.isNotEmpty) {
    return sentence;
  }
  final correct = exercise.correctAnswer.trim();
  if (correct.isNotEmpty) {
    return correct;
  }
  final question = exercise.question
      .replaceFirst(RegExp(r'^read aloud:\s*', caseSensitive: false), '')
      .trim();
  return question.isNotEmpty ? question : null;
}

Result<SessionPreset, AppFailure> sessionPresetFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'id': final String id,
    'title_ru': final String titleRu,
    'title_en': final String titleEn,
    'session_mode': final String rawMode,
    'min_cefr_level': final String rawMinLevel,
    'recommended_for_levels': final List<Object?> rawRecLevels,
    'interest_codes': final List<Object?> rawInterests,
    'target_duration_minutes': final int targetDurationMinutes,
  }) {
    final minLevel = cefrFromWire(rawMinLevel);
    if (minLevel == null || targetDurationMinutes < 1) {
      return Err(AppFailure.validation());
    }
    final recLevels = <CefrLevel>[
      for (final raw in rawRecLevels)
        if (raw case final String s) ?cefrFromWire(s),
    ];
    final interests = <String>[
      for (final raw in rawInterests)
        if (raw case final String s) s,
    ];
    final isRecommended = switch (json['is_recommended']) {
      final bool b => b,
      _ => false,
    };
    return Ok(
      SessionPreset(
        id: id,
        titleRu: titleRu,
        titleEn: titleEn,
        sessionMode: PresetSessionMode.fromWire(rawMode),
        minCefrLevel: minLevel,
        recommendedForLevels: List<CefrLevel>.unmodifiable(recLevels),
        interestCodes: List<String>.unmodifiable(interests),
        targetDurationMinutes: targetDurationMinutes,
        isRecommended: isRecommended,
      ),
    );
  }
  return Err(AppFailure.validation());
}

int? epochMsFromIso(String raw) =>
    DateTime.tryParse(raw)?.toUtc().millisecondsSinceEpoch;

String isoFromEpochMs(int epochMs) =>
    DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).toIso8601String();

int lastHeartRegenMsForSqlite(
  UserDomainModel user, {
  required int fallbackUpdatedAtMs,
}) => user.lastHeartRegenTimeUtc?.millisecondsSinceEpoch ?? fallbackUpdatedAtMs;

Result<UserDomainModel, AppFailure> userFromJson(Map<String, Object?> json) {
  if (json case {
    'id': final String id,
    'email': final String email,
    'display_name': final String displayName,
    'native_language': final String nativeLanguage,
    'target_language': final String targetLanguage,
    'current_level': final String rawLevel,
    'elo_rating': final int eloRating,
    'calibration_exercises_completed': final int calibrationCompleted,
    'hearts': final int hearts,
    'gems': final int gems,
    'total_xp': final int totalXp,
    'daily_xp_earned': final int dailyXpEarned,
    'daily_goal_xp': final int dailyGoalXp,
    'current_streak': final int currentStreak,
    'longest_streak': final int longestStreak,
    'streak_freezes': final int streakFreezes,
    'subscription_tier': final String rawTier,
    'interests': final List<Object?> rawInterests,
  }) {
    final level = cefrFromWire(rawLevel);
    final tier = subscriptionTierFromWire(rawTier);
    if (level == null || tier == null || dailyGoalXp < 1) {
      return Err(AppFailure.validation());
    }

    final DateTime? lastHeartRegenTimeUtc;
    switch (json['last_heart_regen_at']) {
      case null:
        lastHeartRegenTimeUtc = null;
      case final String rawRegen:
        final parsed = DateTime.tryParse(rawRegen);
        if (parsed == null) {
          return Err(AppFailure.validation());
        }
        lastHeartRegenTimeUtc = parsed.toUtc();
      default:
        return Err(AppFailure.validation());
    }

    final LocalDate? lastPlayedDate;
    switch (json['last_activity_date']) {
      case null:
        lastPlayedDate = null;
      case final String rawDate:
        final parsed = _tryParseLocalDate(rawDate);
        if (parsed == null) {
          return Err(AppFailure.validation());
        }
        lastPlayedDate = parsed;
      default:
        return Err(AppFailure.validation());
    }

    final DateTime? subscriptionExpiresAtUtc;
    switch (json['subscription_expires_at']) {
      case null:
        subscriptionExpiresAtUtc = null;
      case final String rawExpiry:
        final parsed = DateTime.tryParse(rawExpiry);
        if (parsed == null) {
          return Err(AppFailure.validation());
        }
        subscriptionExpiresAtUtc = parsed.toUtc();
      default:
        return Err(AppFailure.validation());
    }

    final avatarUrl = switch (json['avatar_url']) {
      final String s => s,
      _ => null,
    };
    final lastProFreezeGrantedMonth =
        switch (json['last_pro_freeze_granted_month']) {
          final String s => s,
          _ => null,
        };

    final interests = List<String>.unmodifiable([
      for (final item in rawInterests)
        if (item case final String s) s,
    ]);

    return Ok(
      UserDomainModel(
        id: id,
        email: email,
        displayName: displayName,
        avatarUrl: avatarUrl,
        nativeLanguage: nativeLanguage,
        targetLanguage: targetLanguage,
        currentLevel: level,
        eloRating: eloRating.clamp(100, 3000),
        hearts: hearts.clamp(0, 5),
        lastHeartRegenTimeUtc: lastHeartRegenTimeUtc,
        currentStreak: currentStreak < 0 ? 0 : currentStreak,
        longestStreak: longestStreak < 0 ? 0 : longestStreak,
        lastPlayedDate: lastPlayedDate,
        streakFreezes: streakFreezes.clamp(0, 2),
        lastProFreezeGrantedMonth: lastProFreezeGrantedMonth,
        gems: gems < 0 ? 0 : gems,
        totalXp: totalXp < 0 ? 0 : totalXp,
        dailyXpEarned: dailyXpEarned < 0 ? 0 : dailyXpEarned,
        isPremium: tier == SubscriptionTier.premium,
        subscriptionTier: tier,
        subscriptionExpiresAtUtc: subscriptionExpiresAtUtc,
        interests: interests,
        dailyGoalXp: dailyGoalXp,
        calibrationExercisesCompleted: calibrationCompleted < 0
            ? 0
            : calibrationCompleted,
      ),
    );
  }
  return Err(AppFailure.validation());
}

Result<VocabItemDomainModel, AppFailure> vocabItemFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'id': final String id,
    'user_id': final String userId,
    'word': final String word,
    'translation': final String translation,
    'stability': final num rawStability,
    'difficulty_fsrs': final num rawDifficultyFsrs,
    'easiness_factor': final num rawEasinessFactor,
    'interval_days': final int intervalDays,
    'repetition': final int repetition,
    'lapse_count': final int lapseCount,
    'consecutive_failures': final int consecutiveFailures,
    'is_leech': final bool isLeech,
    'next_review_at': final String rawNextReviewAt,
  }) {
    final parsedNextReview = DateTime.tryParse(rawNextReviewAt);
    if (parsedNextReview == null) {
      return Err(AppFailure.validation());
    }

    final DateTime? lastReviewedAtUtc;
    switch (json['last_reviewed_at']) {
      case null:
        lastReviewedAtUtc = null;
      case final String rawLastReviewed:
        final parsed = DateTime.tryParse(rawLastReviewed);
        if (parsed == null) {
          return Err(AppFailure.validation());
        }
        lastReviewedAtUtc = parsed.toUtc();
      default:
        return Err(AppFailure.validation());
    }

    final DateTime? updatedAtUtc;
    switch (json['updated_at']) {
      case null:
        updatedAtUtc = null;
      case final String rawUpdatedAt:
        final parsed = DateTime.tryParse(rawUpdatedAt);
        if (parsed == null) {
          return Err(AppFailure.validation());
        }
        updatedAtUtc = parsed.toUtc();
      default:
        return Err(AppFailure.validation());
    }

    final contextSentence = switch (json['context_sentence']) {
      final String s when s.trim().isNotEmpty => s.trim(),
      _ => null,
    };

    final stabilityValue = rawStability.toDouble();
    final safeStability = stabilityValue.isFinite && stabilityValue > 0.0
        ? stabilityValue.clamp(0.01, 36500.0)
        : 0.4;

    final difficultyValue = rawDifficultyFsrs.toDouble();
    final safeDifficulty = difficultyValue.isFinite
        ? difficultyValue.clamp(1.0, 10.0)
        : 5.0;

    final efValue = rawEasinessFactor.toDouble();
    final safeEf = efValue.isFinite ? efValue.clamp(1.3, 10.0) : 2.5;

    final safeInterval = intervalDays.clamp(0, 36500);

    return Ok(
      VocabItemDomainModel(
        id: id,
        userId: userId,
        word: word,
        translation: translation,
        contextSentence: contextSentence,
        repetition: repetition < 0 ? 0 : repetition,
        interval: safeInterval,
        easinessFactor: safeEf,
        nextReviewDateUtc: parsedNextReview.toUtc(),
        lapseCount: lapseCount < 0 ? 0 : lapseCount,
        stability: safeStability,
        difficultyFsrs: safeDifficulty,
        consecutiveFailures: consecutiveFailures < 0 ? 0 : consecutiveFailures,
        isLeech: isLeech,
        lastReviewedAtUtc: lastReviewedAtUtc,
        updatedAtUtc: updatedAtUtc,
      ),
    );
  }
  return Err(AppFailure.validation());
}

Map<String, Object?> vocabItemToCrdtJson(
  VocabItemDomainModel item, {
  required DateTime updatedAtUtc,
  DateTime? fallbackNextReviewAtUtc,
}) {
  final safeStability = item.stability.isFinite && item.stability > 0.0
      ? item.stability.clamp(0.01, 36500.0)
      : 0.4;
  final safeDifficulty = item.difficultyFsrs.isFinite
      ? item.difficultyFsrs.clamp(1.0, 10.0)
      : 5.0;
  final safeEf = item.easinessFactor.isFinite
      ? item.easinessFactor.clamp(1.3, 10.0)
      : 2.5;
  final safeInterval = item.interval.clamp(0, 36500);
  final nextReview =
      (item.nextReviewDateUtc ?? fallbackNextReviewAtUtc ?? updatedAtUtc)
          .toUtc();
  final trimmedContext = item.contextSentence?.trim();
  final contextSentence = trimmedContext != null && trimmedContext.isNotEmpty
      ? trimmedContext
      : null;

  return {
    'word': item.word,
    'translation': item.translation,
    'context_sentence': contextSentence,
    'stability': safeStability,
    'difficulty_fsrs': safeDifficulty,
    'easiness_factor': safeEf,
    'interval_days': safeInterval,
    'repetition': item.repetition < 0 ? 0 : item.repetition,
    'lapse_count': item.lapseCount < 0 ? 0 : item.lapseCount,
    'consecutive_failures': item.consecutiveFailures < 0
        ? 0
        : item.consecutiveFailures,
    'is_leech': item.isLeech,
    'last_reviewed_at': item.lastReviewedAtUtc?.toUtc().toIso8601String(),
    'next_review_at': nextReview.toIso8601String(),
    'updated_at': updatedAtUtc.toUtc().toIso8601String(),
  };
}

Result<ExerciseDomainModel, AppFailure> exerciseFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'id': final String id,
    'exercise_type': final String rawType,
    'topic': final String topic,
    'question': final String question,
    'distractors': final List<Object?> rawDistractors,
    'difficulty_elo': final int difficultyElo,
    'cefr_level': final String rawLevel,
  }) {
    final type = exerciseTypeFromWire(rawType);
    final level = cefrFromWire(rawLevel);
    if (type == null || level == null) {
      return Err(AppFailure.validation());
    }

    final distractors = [
      for (final item in rawDistractors)
        if (item case final String s) s,
    ];

    final parsedOptions = switch (json['options']) {
      final List<Object?> rawOptions => [
        for (final item in rawOptions)
          if (item case final String s) s,
      ],
      _ => const <String>[],
    };
    final options = List<String>.unmodifiable(
      parsedOptions.isNotEmpty ? parsedOptions : distractors,
    );

    final shuffledWords = switch (json['shuffled_words']) {
      final List<Object?> rawWords => List<String>.unmodifiable([
        for (final item in rawWords)
          if (item case final String s) s,
      ]),
      _ => null,
    };

    final targetPhonemes = switch (json['target_phonemes']) {
      final List<Object?> rawPhonemes => List<String>.unmodifiable([
        for (final item in rawPhonemes)
          if (item case final String s) s,
      ]),
      _ => null,
    };

    final Map<String, String>? pairs;
    if (json['matching']
        case {
          'left': final List<Object?> rawLeft,
          'right': final List<Object?> rawRight,
        }
        when rawLeft.length == rawRight.length && rawLeft.isNotEmpty) {
      final map = <String, String>{};
      for (var i = 0; i < rawLeft.length; i++) {
        if (rawLeft[i] case final String l) {
          if (rawRight[i] case final String r) {
            map[l] = r;
          }
        }
      }
      pairs = map.isEmpty ? null : Map<String, String>.unmodifiable(map);
    } else {
      pairs = switch (json['pairs']) {
        final Map<Object?, Object?> rawPairs =>
          Map<String, String>.unmodifiable({
            for (final entry in rawPairs.entries)
              if (entry case MapEntry(
                key: final String k,
                value: final String v,
              ))
                k: v,
          }),
        _ => null,
      };
    }

    final sentence = switch (json['sentence']) {
      final String s => s,
      _ => null,
    };
    final expectedText = switch (json['expected_text']) {
      final String s => s,
      _ => null,
    };
    final audioUrl = switch (json['audio_url']) {
      final String s => s,
      _ => null,
    };
    final audioText = switch (json['audio_text']) {
      final String s => s,
      _ => null,
    };
    final explanation = switch (json['explanation']) {
      final String s => s,
      _ => null,
    };
    final selectionMode = switch (json['selection_mode']) {
      final String s when s.isNotEmpty => s,
      _ => 'single',
    };
    final interestCodes = switch (json['interest_codes']) {
      final List<Object?> rawCodes => List<String>.unmodifiable([
        for (final item in rawCodes)
          if (item case final String s) s,
      ]),
      _ => const <String>[],
    };
    final requiresMedia = switch (json['requires_media']) {
      final bool b => b,
      _ => false,
    };
    final requiredMorphemeSuffix = switch (json['required_morpheme_suffix']) {
      final String s => s,
      _ => null,
    };
    final correctAnswer = switch (json['correct_answer']) {
      final String s => s,
      _ => '',
    };
    final acceptableAnswers = switch (json['acceptable_answers']) {
      final List<Object?> rawAnswers => List<String>.unmodifiable([
        for (final item in rawAnswers)
          if (item case final String s) s,
      ]),
      _ => const <String>[],
    };

    return Ok(
      ExerciseDomainModel(
        id: id,
        type: type,
        question: question,
        correctAnswer: correctAnswer,
        acceptableAnswers: acceptableAnswers,
        options: options,
        pairs: pairs,
        shuffledWords: shuffledWords,
        sentence: sentence,
        expectedText: expectedText,
        targetPhonemes: targetPhonemes,
        audioUrl: audioUrl,
        audioText: audioText,
        explanation: explanation,
        selectionMode: selectionMode,
        interestCodes: interestCodes,
        requiresMedia: requiresMedia,
        topic: topic,
        level: level,
        difficulty: difficultyElo.clamp(100, 3000),
        requiredMorphemeSuffix: requiredMorphemeSuffix,
      ),
    );
  }
  return Err(AppFailure.validation());
}

Result<QuestDomainModel, AppFailure> questFromJson(Map<String, Object?> json) {
  if (json case {
    'id': final String id,
    'action_type': final String rawActionType,
    'target_amount': final int targetAmount,
    'current_amount': final int currentAmount,
    'reward_gems': final int rewardGems,
    'is_completed': final bool _,
    'reward_claimed': final bool rewardClaimed,
    'expires_at': final String rawExpiresAt,
  }) {
    final actionType = questActionFromWire(rawActionType);
    final expiresAt = DateTime.tryParse(rawExpiresAt);
    if (actionType == null || expiresAt == null || targetAmount < 1) {
      return Err(AppFailure.validation());
    }

    final title = switch (json['title']) {
      final String t => t,
      _ => actionType.name,
    };

    final assignedDate =
        _tryParseLocalDate(json['assigned_date']) ??
        LocalDate.fromDateTime(
          expiresAt.toUtc().subtract(const Duration(days: 1)),
        );

    return Ok(
      QuestDomainModel(
        id: id,
        title: title,
        actionType: actionType,
        targetAmount: targetAmount,
        currentAmount: currentAmount < 0 ? 0 : currentAmount,
        rewardGems: rewardGems < 0 ? 0 : rewardGems,
        isClaimed: rewardClaimed,
        assignedDate: assignedDate,
      ),
    );
  }
  return Err(AppFailure.validation());
}

Result<LeaderboardEntry, AppFailure> leaderboardEntryFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'user_id': final String userId,
    'display_name': final String displayName,
    'weekly_xp': final int weeklyXp,
    'rank': final int rank,
    'zone': final String rawZone,
    'last_activity_at': final String rawLastActivityAt,
  }) {
    final zone = leagueZoneFromWire(rawZone);
    final lastActivity = DateTime.tryParse(rawLastActivityAt);
    if (zone == null || lastActivity == null || rank < 1) {
      return Err(AppFailure.validation());
    }

    final avatarUrl = switch (json['avatar_url']) {
      final String s => s,
      _ => null,
    };
    final eloRating = switch (json['elo_rating']) {
      final int elo => elo,
      _ => 1000,
    };

    return Ok(
      LeaderboardEntry(
        userId: userId,
        displayName: displayName,
        avatarUrl: avatarUrl,
        weeklyXp: weeklyXp < 0 ? 0 : weeklyXp,
        eloRating: eloRating,
        rank: rank,
        zone: zone,
        lastActivityUtc: lastActivity.toUtc(),
      ),
    );
  }
  return Err(AppFailure.validation());
}

LocalDate? _tryParseLocalDate(Object? raw) {
  if (raw is! String) {
    return null;
  }
  final datePart = raw.length >= 10 ? raw.substring(0, 10) : raw;
  final parts = datePart.split('-');
  if (parts.length != 3 ||
      parts[0].length != 4 ||
      parts[1].length != 2 ||
      parts[2].length != 2) {
    return null;
  }
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) {
    return null;
  }
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }
  final check = DateTime.utc(year, month, day);
  if (check.year != year || check.month != month || check.day != day) {
    return null;
  }
  return LocalDate(year, month, day);
}

bool isListeningTranslationExercise(ExerciseDomainModel exercise) {
  if (exercise.type != ExerciseType.listening) {
    return false;
  }
  final lowered = exercise.question.toLowerCase();
  return lowered.contains('translat') ||
      lowered.contains('перевед') ||
      lowered.contains('перевод');
}

String _normalizeForCompare(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[.!?…]+$'), '')
    .replaceAll(RegExp(r'\s+'), ' ');

String resolveSpeakingHeading(
  ExerciseDomainModel exercise, {
  required String defaultReadAloudHeading,
}) {
  if (exercise.type != ExerciseType.speaking) {
    return exercise.question;
  }
  final target = resolveSpeakableText(exercise)?.trim() ?? '';
  if (target.isEmpty) {
    return exercise.question;
  }
  final question = exercise.question.trim();
  if (RegExp(
    r'^(read aloud|прочитайте вслух|произнесите вслух)\s*:',
    caseSensitive: false,
  ).hasMatch(question)) {
    return defaultReadAloudHeading;
  }
  final colonIndex = question.indexOf(':');
  if (colonIndex >= 0) {
    final prefix = question.substring(0, colonIndex).trim();
    final tail = question.substring(colonIndex + 1);
    if (_normalizeForCompare(tail) == _normalizeForCompare(target)) {
      return prefix.isEmpty ? defaultReadAloudHeading : prefix;
    }
  }
  if (_normalizeForCompare(question) == _normalizeForCompare(target)) {
    return defaultReadAloudHeading;
  }
  return question;
}

String resolveWordOrderHeading(
  ExerciseDomainModel exercise, {
  required String defaultArrangeWordsHeading,
}) {
  if (exercise.type != ExerciseType.wordOrder) {
    return exercise.question;
  }
  final wordPool =
      exercise.shuffledWords ?? exercise.options ?? const <String>[];
  if (wordPool.isEmpty) {
    return exercise.question;
  }
  final question = exercise.question.trim();
  final colonIndex = question.indexOf(':');
  if (colonIndex < 0) {
    return exercise.question;
  }
  final tail = question.substring(colonIndex + 1).trim();
  if (!tail.contains('/')) {
    return exercise.question;
  }
  final slashTokens = tail
      .split('/')
      .map(_normalizeForCompare)
      .where((token) => token.isNotEmpty)
      .toList();
  final poolTokens = wordPool
      .map(_normalizeForCompare)
      .where((token) => token.isNotEmpty)
      .toList();
  if (slashTokens.length == poolTokens.length &&
      slashTokens.toSet().containsAll(poolTokens) &&
      poolTokens.toSet().containsAll(slashTokens)) {
    return defaultArrangeWordsHeading;
  }
  return exercise.question;
}

final class const VocabReviewWireResponse({
  required final VocabItemDomainModel item,
  required final SrsEngineMode algorithm,
  required final double retrievability,
  required final int scheduledIntervalDays,
  final int xpAwarded = 0,
  final bool heartRestored = false,
  final int? hearts,
  final int practiceReviewsToday = 0,
  final int practiceHeartTarget = 3,
}) {
  static Result<VocabReviewWireResponse, AppFailure> fromJson(
    Map<String, Object?> json,
  ) => vocabReviewResponseFromJson(json);
}

Result<VocabReviewWireResponse, AppFailure> vocabReviewResponseFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'item': final Map<Object?, Object?> rawItem,
    'algorithm': final String rawAlgorithm,
    'retrievability': final num rawRetrievability,
    'scheduled_interval_days': final int scheduledIntervalDays,
  }) {
    final algorithm = srsModeFromWire(rawAlgorithm);
    final retrievability = rawRetrievability.toDouble();
    if (algorithm == null || !retrievability.isFinite) {
      return Err(AppFailure.validation());
    }
    final itemMap = _asStringKeyMap(rawItem);
    if (itemMap == null) {
      return Err(AppFailure.validation());
    }
    final xpAwarded = switch (json['xp_awarded']) {
      final int v when v >= 0 => v,
      _ => 0,
    };
    final heartRestored = switch (json['heart_restored']) {
      final bool b => b,
      _ => false,
    };
    final int? hearts = switch (json['hearts']) {
      final int v => v.clamp(0, 5),
      _ => null,
    };
    final practiceReviewsToday = switch (json['practice_reviews_today']) {
      final int v when v >= 0 => v,
      _ => 0,
    };
    final practiceHeartTarget = switch (json['practice_heart_target']) {
      final int v when v >= 1 => v,
      _ => 3,
    };
    switch (vocabItemFromJson(itemMap)) {
      case Ok(:final value):
        return Ok(
          VocabReviewWireResponse(
            item: value,
            algorithm: algorithm,
            retrievability: retrievability.clamp(0.0, 1.0),
            scheduledIntervalDays: scheduledIntervalDays < 0
                ? 0
                : scheduledIntervalDays,
            xpAwarded: xpAwarded,
            heartRestored: heartRestored,
            hearts: hearts,
            practiceReviewsToday: practiceReviewsToday,
            practiceHeartTarget: practiceHeartTarget,
          ),
        );
      case Err(:final failure):
        return Err(failure);
    }
  }
  return Err(AppFailure.validation());
}

final class const OfflineExerciseWire({
  required final ExerciseDomainModel exercise,
  required final String correctAnswer,
  required final List<String> acceptableAnswers,
}) {
  static Result<OfflineExerciseWire, AppFailure> fromJson(
    Map<String, Object?> json,
  ) => offlineExerciseFromJson(json);
}

Result<OfflineExerciseWire, AppFailure> offlineExerciseFromJson(
  Map<String, Object?> json,
) {
  final rawCorrectAnswer = json['correct_answer'];
  if (rawCorrectAnswer is! String) {
    return Err(AppFailure.validation());
  }
  final acceptableAnswers = switch (json['acceptable_answers']) {
    null => const <String>[],
    final List<Object?> rawList => List<String>.unmodifiable([
      for (final item in rawList)
        if (item case final String s) s,
    ]),
    _ => null,
  };
  if (acceptableAnswers == null) {
    return Err(AppFailure.validation());
  }
  switch (exerciseFromJson(json)) {
    case Ok(:final value):
      final enriched = value.copyWith(
        correctAnswer: rawCorrectAnswer,
        acceptableAnswers: acceptableAnswers,
      );
      return Ok(
        OfflineExerciseWire(
          exercise: enriched,
          correctAnswer: rawCorrectAnswer,
          acceptableAnswers: acceptableAnswers,
        ),
      );
    case Err(:final failure):
      return Err(failure);
  }
}

Result<ReadingPassage, AppFailure> readingPassageFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'id': final String id,
    'title': final String title,
    'subtitle': final String subtitle,
    'paragraphs': final List<Object?> rawParagraphs,
    'word_count': final int wordCount,
    'estimated_minutes': final int estimatedMinutes,
    'primary_interest': final String primaryInterest,
    'interest_codes': final List<Object?> rawInterests,
    'cefr_level': final String rawCefr,
    'difficulty_elo': final int difficultyElo,
    'groups': final List<Object?> rawGroups,
  }) {
    final level = cefrFromWire(rawCefr);
    if (level == null || wordCount < 1 || estimatedMinutes < 1) {
      return Err(AppFailure.validation());
    }
    final paragraphs = <ReadingParagraph>[];
    for (final rawParagraph in rawParagraphs) {
      final map = _asStringKeyMap(rawParagraph);
      if (map case {'id': final String pId, 'text': final String pText}) {
        paragraphs.add(ReadingParagraph(id: pId, text: pText));
      } else {
        return Err(AppFailure.validation());
      }
    }
    final groups = <ReadingQuestionGroup>[];
    for (final rawGroup in rawGroups) {
      final map = _asStringKeyMap(rawGroup);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      switch (_readingGroupFromJson(map)) {
        case Ok(:final value):
          groups.add(value);
        case Err(:final failure):
          return Err(failure);
      }
    }
    groups.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return Ok(
      ReadingPassage(
        id: id,
        title: title,
        subtitle: subtitle,
        paragraphs: List<ReadingParagraph>.unmodifiable(paragraphs),
        wordCount: wordCount,
        estimatedMinutes: estimatedMinutes,
        primaryInterest: primaryInterest,
        interestCodes: List<String>.unmodifiable([
          for (final item in rawInterests)
            if (item case final String code) code,
        ]),
        cefrLevel: level,
        difficultyElo: difficultyElo.clamp(100, 3000),
        groups: List<ReadingQuestionGroup>.unmodifiable(groups),
      ),
    );
  }
  return Err(AppFailure.validation());
}

Result<ReadingQuestionGroup, AppFailure> _readingGroupFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'id': final String id,
    'sort_order': final int sortOrder,
    'question_type': final String questionType,
    'selection_mode': final String selectionMode,
    'instruction': final String instruction,
    'has_word_bank': final bool hasWordBank,
    'options': final List<Object?> rawOptions,
    'questions': final List<Object?> rawQuestions,
  }) {
    final questions = <ReadingQuestion>[];
    for (final rawQuestion in rawQuestions) {
      final map = _asStringKeyMap(rawQuestion);
      if (map == null) {
        return Err(AppFailure.validation());
      }
      switch (_readingQuestionFromJson(map)) {
        case Ok(:final value):
          questions.add(value);
        case Err(:final failure):
          return Err(failure);
      }
    }
    questions.sort((a, b) => a.questionNumber.compareTo(b.questionNumber));
    return Ok(
      ReadingQuestionGroup(
        id: id,
        sortOrder: sortOrder,
        questionType: questionType,
        selectionMode: selectionMode,
        instruction: instruction,
        contextTitle: switch (json['context_title']) {
          final String s => s,
          _ => null,
        },
        contextText: switch (json['context_text']) {
          final String s => s,
          _ => null,
        },
        hasWordBank: hasWordBank,
        options: List<String>.unmodifiable([
          for (final item in rawOptions)
            if (item case final String opt) opt,
        ]),
        questions: List<ReadingQuestion>.unmodifiable(questions),
      ),
    );
  }
  return Err(AppFailure.validation());
}

Result<ReadingQuestion, AppFailure> _readingQuestionFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'id': final String id,
    'question_number': final int questionNumber,
    'text': final String text,
    'cefr_level': final String rawCefr,
    'difficulty_elo': final int difficultyElo,
  }) {
    final level = cefrFromWire(rawCefr);
    if (level == null || questionNumber < 1) {
      return Err(AppFailure.validation());
    }
    final List<String>? options = switch (json['options']) {
      final List<Object?> rawList => List<String>.unmodifiable([
        for (final item in rawList)
          if (item case final String s) s,
      ]),
      _ => null,
    };
    return Ok(
      ReadingQuestion(
        id: id,
        questionNumber: questionNumber,
        text: text,
        options: options,
        cefrLevel: level,
        difficultyElo: difficultyElo.clamp(100, 3000),
      ),
    );
  }
  return Err(AppFailure.validation());
}

final class const OfflineReadingPackWire({
  required final ReadingPassage passage,
  required final Map<String, List<String>> answerKeys,
  required final Map<String, String?> explanations,
}) {
  static Result<OfflineReadingPackWire, AppFailure> fromJson(
    Map<String, Object?> json,
  ) => offlineReadingPackFromJson(json);
}

Result<OfflineReadingPackWire, AppFailure> offlineReadingPackFromJson(
  Map<String, Object?> json,
) {
  final passageMap = _asStringKeyMap(json['passage']);
  final answerKeysRaw = _asStringKeyMap(json['answer_keys']);
  final explanationsRaw = _asStringKeyMap(json['explanations']);
  if (passageMap == null || answerKeysRaw == null || explanationsRaw == null) {
    return Err(AppFailure.validation());
  }
  final answerKeys = <String, List<String>>{};
  for (final entry in answerKeysRaw.entries) {
    if (entry.value case final List<Object?> rawAnswers) {
      answerKeys[entry.key] = List<String>.unmodifiable([
        for (final item in rawAnswers)
          if (item case final String s) s,
      ]);
    } else {
      return Err(AppFailure.validation());
    }
  }
  final explanations = <String, String?>{};
  for (final entry in explanationsRaw.entries) {
    switch (entry.value) {
      case null:
        explanations[entry.key] = null;
      case final String s:
        final trimmed = s.trim();
        explanations[entry.key] = trimmed.isEmpty ? null : trimmed;
      default:
        return Err(AppFailure.validation());
    }
  }
  switch (readingPassageFromJson(passageMap)) {
    case Ok(:final value):
      return Ok(
        OfflineReadingPackWire(
          passage: value,
          answerKeys: Map<String, List<String>>.unmodifiable(answerKeys),
          explanations: Map<String, String?>.unmodifiable(explanations),
        ),
      );
    case Err(:final failure):
      return Err(failure);
  }
}

final class const OfflineSyncPackWire({
  required final List<OfflineExerciseWire> exercises,
  required final List<OfflineReadingPackWire> readingPassages,
  required final DateTime generatedAtUtc,
}) {
  static Result<OfflineSyncPackWire, AppFailure> fromJson(
    Map<String, Object?> json,
  ) => offlineSyncPackFromJson(json);
}

Result<OfflineSyncPackWire, AppFailure> offlineSyncPackFromJson(
  Map<String, Object?> json,
) {
  if (json case {
    'exercises': final List<Object?> rawExercises,
    'reading_passages': final List<Object?> rawPassages,
    'generated_at': final String rawGeneratedAt,
  }) {
    final generatedAt = DateTime.tryParse(rawGeneratedAt)?.toUtc();
    if (generatedAt == null) {
      return Err(AppFailure.validation());
    }
    final exercises = <OfflineExerciseWire>[];
    for (final rawEx in rawExercises) {
      final exMap = _asStringKeyMap(rawEx);
      if (exMap == null) {
        return Err(AppFailure.validation());
      }
      switch (offlineExerciseFromJson(exMap)) {
        case Ok(:final value):
          exercises.add(value);
        case Err(:final failure):
          return Err(failure);
      }
    }
    final readingPassages = <OfflineReadingPackWire>[];
    for (final rawPack in rawPassages) {
      final packMap = _asStringKeyMap(rawPack);
      if (packMap == null) {
        return Err(AppFailure.validation());
      }
      switch (offlineReadingPackFromJson(packMap)) {
        case Ok(:final value):
          readingPassages.add(value);
        case Err(:final failure):
          return Err(failure);
      }
    }
    return Ok(
      OfflineSyncPackWire(
        exercises: List<OfflineExerciseWire>.unmodifiable(exercises),
        readingPassages: List<OfflineReadingPackWire>.unmodifiable(
          readingPassages,
        ),
        generatedAtUtc: generatedAt,
      ),
    );
  }
  return Err(AppFailure.validation());
}

final class const OfflineLessonAnswerWire({
  required final String exerciseId,
  required final String userAnswer,
  required final double responseTimeSeconds,
  final bool isPronunciation = false,
  final int? accuracyScore,
}) {
  Map<String, Object?> toJson() => <String, Object?>{
    'exercise_id': exerciseId,
    'user_answer': userAnswer,
    'response_time_seconds': responseTimeSeconds.clamp(0.0, 600.0),
    'is_pronunciation': isPronunciation,
    if (accuracyScore case final int score)
      'accuracy_score': score.clamp(0, 100),
  };
}

final class const OfflineLessonSubmissionWire({
  required final String lessonId,
  required final DateTime startedAtUtc,
  required final DateTime completedAtUtc,
  required final List<OfflineLessonAnswerWire> answers,
}) {
  Map<String, Object?> toJson() => <String, Object?>{
    'lesson_id': lessonId,
    'started_at': startedAtUtc.toUtc().toIso8601String(),
    'completed_at': completedAtUtc.toUtc().toIso8601String(),
    'answers': [for (final item in answers) item.toJson()],
  };
}

final class const OfflineReadingAnswerWire({
  required final String questionId,
  final String answer = '',
  final List<String>? answers,
}) {
  Map<String, Object?> toJson() => <String, Object?>{
    'question_id': questionId,
    'answer': answer,
    if (answers case final List<String> list) 'answers': list,
  };
}

final class const OfflineReadingSubmissionWire({
  required final String sessionId,
  required final String passageId,
  required final int durationSeconds,
  required final List<OfflineReadingAnswerWire> answers,
}) {
  Map<String, Object?> toJson() => <String, Object?>{
    'session_id': sessionId,
    'passage_id': passageId,
    'duration_seconds': durationSeconds.clamp(0, 7200),
    'answers': [for (final item in answers) item.toJson()],
  };
}

Map<String, Object?>? _asStringKeyMap(Object? raw) {
  if (raw is Map<Object?, Object?>) {
    return <String, Object?>{
      for (final entry in raw.entries)
        if (entry.key case final String k) k: entry.value,
    };
  }
  return null;
}
