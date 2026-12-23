import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:glados/glados.dart' hide expect, group, setUp, test;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/ru_formatters.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/core/utils/wire_mappers.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

void main() {
  group('UuidV7 properties', () {
    Glados<int>(any.intInRange(1700000000000, 1900000000000)).test(
      'generates valid UUIDv7 with extractable timestamp',
      (timestampMs) {
        final generator = UuidV7(nowMsProvider: () => timestampMs);
        final generated = generator.generate();

        expect(UuidV7.isValid(generated), isTrue);
        expect(UuidV7.extractTimestampMs(generated), timestampMs);
      },
    );

    test('guarantees strict monotonicity across rapid calls and backward clock skew', () {
      var nowMs = 1750000000000;
      final generator = UuidV7(nowMsProvider: () => nowMs);
      String? previous;

      for (var i = 0; i < 4500; i++) {
        if (i == 2200) {
          nowMs -= 60000;
        }
        final current = generator.generate();
        expect(UuidV7.isValid(current), isTrue);
        if (previous != null) {
          expect(previous.compareTo(current), lessThan(0));
        }
        previous = current;
      }
    });

    test('rejects invalid UUIDv7 strings', () {
      expect(UuidV7.isValid('not-a-uuid'), isFalse);
      expect(UuidV7.isValid('550e8400-e29b-41d4-a716-446655440000'), isFalse);
      expect(UuidV7.isValid('018f0000-0000-7000-0000-000000000001'), isFalse);
      expect(
        UuidV7.extractTimestampMs('550e8400-e29b-41d4-a716-446655440000'),
        isNull,
      );
    });
  });

  group('WireMappers bijections and invariants', () {
    Glados<ExerciseType>(any.choose(ExerciseType.values))
        .test('ExerciseType wire round-trip', (value) {
          final wire = exerciseTypeToWire(value);
          expect(exerciseTypeFromWire(wire), value);
        });

    Glados<CefrLevel>(any.choose(CefrLevel.values))
        .test('CefrLevel wire round-trip', (value) {
          final wire = cefrToWire(value);
          expect(cefrFromWire(wire), value);
        });

    Glados<QuestActionType>(any.choose(QuestActionType.values))
        .test('QuestActionType wire round-trip', (value) {
          final wire = questActionToWire(value);
          expect(questActionFromWire(wire), value);
        });

    Glados<SrsEngineMode>(any.choose(SrsEngineMode.values))
        .test('SrsEngineMode wire round-trip', (value) {
          final wire = srsModeToWire(value);
          expect(srsModeFromWire(wire), value);
        });

    Glados<LeagueZone>(any.choose(LeagueZone.values))
        .test('LeagueZone wire round-trip', (value) {
          final wire = leagueZoneToWire(value);
          expect(leagueZoneFromWire(wire), value);
        });

    Glados<SubscriptionTier>(any.choose(SubscriptionTier.values))
        .test('SubscriptionTier wire round-trip', (value) {
          final wire = subscriptionTierToWire(value);
          expect(subscriptionTierFromWire(wire), value);
        });

    Glados<LeagueTier>(any.choose(LeagueTier.values))
        .test('LeagueTier wire round-trip', (value) {
          final wire = leagueTierToWire(value);
          expect(leagueTierFromWire(wire), value);
        });

    Glados<ContractLeagueTier>(any.choose(ContractLeagueTier.values))
        .test('ContractLeagueTier wire round-trip', (value) {
          final wire = contractLeagueTierToWire(value);
          expect(contractLeagueTierFromWire(wire), value);
        });

    Glados<EconomyOperationType>(any.choose(EconomyOperationType.values))
        .test('EconomyOperationType wire round-trip', (value) {
          final wire = economyOperationToWire(value);
          expect(economyOperationFromWire(wire), value);
        });

    Glados<String>(any.letterOrDigits)
        .test('unknown wire strings return null across all mappers', (suffix) {
          final unknown = 'unknown_$suffix';
          expect(exerciseTypeFromWire(unknown), isNull);
          expect(cefrFromWire(unknown), isNull);
          expect(questActionFromWire(unknown), isNull);
          expect(srsModeFromWire(unknown), isNull);
          expect(leagueZoneFromWire(unknown), isNull);
          expect(subscriptionTierFromWire(unknown), isNull);
          expect(leagueTierFromWire(unknown), isNull);
          expect(contractLeagueTierFromWire(unknown), isNull);
          expect(economyOperationFromWire(unknown), isNull);
        });

    Glados<int>(any.intInRange(0, 4102444800000))
        .test('epochMsFromIso and isoFromEpochMs round-trip', (epochMs) {
          final iso = isoFromEpochMs(epochMs);
          expect(epochMsFromIso(iso), epochMs);
        });

    test('epochMsFromIso returns null on invalid ISO strings', () {
      expect(epochMsFromIso('not-a-date'), isNull);
      expect(epochMsFromIso(''), isNull);
    });

    Glados3<double, double, double>(
      any.doubleInRange(-10.0, 20.0),
      any.doubleInRange(-5.0, 20.0),
      any.doubleInRange(-5.0, 10.0),
    ).test('vocabItemToCrdtJson enforces OpenAPI and SQLite invariants', (
      stability,
      difficulty,
      easiness,
    ) {
      final item = VocabItemDomainModel(
        id: 'v-1',
        userId: 'u-1',
        word: 'clarity',
        translation: 'ясность',
        repetition: 1,
        interval: 2,
        easinessFactor: easiness,
        lapseCount: 0,
        stability: stability,
        difficultyFsrs: difficulty,
        consecutiveFailures: 0,
        isLeech: false,
      );
      final updatedAt = DateTime.utc(2026, 5, 1, 12);
      final json = vocabItemToCrdtJson(item, updatedAtUtc: updatedAt);

      final outStability = json['stability'] as double?;
      final outDifficulty = json['difficulty_fsrs'] as double?;
      final outEf = json['easiness_factor'] as double?;
      final outNextReview = json['next_review_at'];

      expect(outStability, isNotNull);
      expect(outStability, greaterThan(0.0));
      expect(outDifficulty, inInclusiveRange(1.0, 10.0));
      expect(outEf, greaterThanOrEqualTo(1.3));
      expect(outNextReview, isA<String>());
      if (outNextReview case final String iso) {
        expect(epochMsFromIso(iso), isNotNull);
      }
    });

    test(
      'vocabItemToCrdtJson lifts VocabItemDomainModel.createNew defaults',
      () {
        final created = VocabItemDomainModel.createNew(
          id: 'v-new',
          userId: 'u-1',
          word: 'novel',
          translation: 'новый',
        );
        final now = DateTime.utc(2026, 5, 1, 12);
        final json = vocabItemToCrdtJson(created, updatedAtUtc: now);

        expect(json['stability'] as double?, greaterThan(0.0));
        expect(json['difficulty_fsrs'] as double?, inInclusiveRange(1.0, 10.0));
        expect(json['easiness_factor'] as double?, greaterThanOrEqualTo(1.3));
        expect(json['next_review_at'], now.toIso8601String());
      },
    );

    Glados<Map<String, Object?>>(
      any.map<String, Object?>(
        any.choose<String>(<String>[
          'id',
          'user_id',
          'email',
          'display_name',
          'native_language',
          'target_language',
          'current_level',
          'elo_rating',
          'calibration_exercises_completed',
          'hearts',
          'gems',
          'total_xp',
          'daily_xp_earned',
          'daily_goal_xp',
          'current_streak',
          'longest_streak',
          'streak_freezes',
          'subscription_tier',
          'interests',
          'word',
          'translation',
          'stability',
          'difficulty_fsrs',
          'easiness_factor',
          'interval_days',
          'repetition',
          'lapse_count',
          'consecutive_failures',
          'is_leech',
          'next_review_at',
          'exercise_type',
          'topic',
          'question',
          'distractors',
          'difficulty_elo',
          'cefr_level',
          'action_type',
          'target_amount',
          'current_amount',
          'reward_gems',
          'is_completed',
          'reward_claimed',
          'expires_at',
          'weekly_xp',
          'rank',
          'zone',
          'last_activity_at',
        ]),
        any.choose<Object?>(<Object?>[
          null,
          0,
          -5,
          100,
          1.5,
          true,
          'invalid',
          'A1',
          '2026-05-01T10:00:00Z',
          <Object?>['a', 1],
          <String, Object?>{'k': 'v'},
        ]),
      ),
    ).test('JSON decoders never throw on arbitrary maps', (arbitraryJson) {
      expect(
        userFromJson(arbitraryJson),
        isA<Result<UserDomainModel, Object>>(),
      );
      expect(
        vocabItemFromJson(arbitraryJson),
        isA<Result<VocabItemDomainModel, Object>>(),
      );
      expect(
        exerciseFromJson(arbitraryJson),
        isA<Result<ExerciseDomainModel, Object>>(),
      );
      expect(
        questFromJson(arbitraryJson),
        isA<Result<QuestDomainModel, Object>>(),
      );
      expect(
        leaderboardEntryFromJson(arbitraryJson),
        isA<Result<LeaderboardEntry, Object>>(),
      );
    });

    test('valid JSON payloads decode cleanly with expected derivations', () {
      final userRes = userFromJson(<String, Object?>{
        'id': 'u-1',
        'email': 'test@example.com',
        'display_name': 'Анна',
        'native_language': 'ru',
        'target_language': 'en',
        'current_level': 'B1',
        'elo_rating': 1420,
        'calibration_exercises_completed': 15,
        'hearts': 4,
        'last_heart_regen_at': null,
        'gems': 80,
        'total_xp': 500,
        'daily_xp_earned': 30,
        'daily_goal_xp': 50,
        'current_streak': 7,
        'longest_streak': 14,
        'last_activity_date': '2026-05-01',
        'streak_freezes': 1,
        'subscription_tier': 'premium',
        'interests': <Object?>['travel', 'tech'],
      });
      switch (userRes) {
        case Ok(:final value):
          expect(value.isPremium, isTrue);
          expect(
            lastHeartRegenMsForSqlite(value, fallbackUpdatedAtMs: 99999),
            99999,
          );
        case Err(:final failure):
          fail('Expected Ok user, got ${failure.errorCode}');
      }

      final exRes = exerciseFromJson(<String, Object?>{
        'id': 'ex-1',
        'exercise_type': 'multiple_choice',
        'topic': 'articles',
        'question': 'Choose article',
        'distractors': <Object?>['a', 'an', 'the'],
        'difficulty_elo': 1100,
        'cefr_level': 'A2',
      });
      switch (exRes) {
        case Ok(:final value):
          expect(value.correctAnswer, '');
          expect(value.acceptableAnswers, isEmpty);
          expect(value.options, ['a', 'an', 'the']);
        case Err(:final failure):
          fail('Expected Ok exercise, got ${failure.errorCode}');
      }

      final questRes = questFromJson(<String, Object?>{
        'id': 'q-1',
        'action_type': 'earn_xp',
        'target_amount': 50,
        'current_amount': 25,
        'reward_gems': 15,
        'is_completed': false,
        'reward_claimed': false,
        'expires_at': '2026-05-02T00:00:00Z',
      });
      switch (questRes) {
        case Ok(:final value):
          expect(value.isClaimed, isFalse);
          expect(value.assignedDate, const LocalDate(2026, 5, 1));
        case Err(:final failure):
          fail('Expected Ok quest, got ${failure.errorCode}');
      }

      final lbRes = leaderboardEntryFromJson(<String, Object?>{
        'user_id': 'u-2',
        'display_name': 'Борис',
        'weekly_xp': 310,
        'rank': 2,
        'zone': 'promotion',
        'last_activity_at': '2026-05-01T15:30:00Z',
      });
      switch (lbRes) {
        case Ok(:final value):
          expect(value.eloRating, 1000);
          expect(value.zone, LeagueZone.promotion);
        case Err(:final failure):
          fail('Expected Ok leaderboard entry, got ${failure.errorCode}');
      }
    });
  });

  group('RuFormatters', () {
    test('formats integers with non-breaking space thousands separator', () {
      expect(formatNumber(0), '0');
      expect(formatNumber(999), '999');
      expect(formatNumber(1250), '1\u00A0250');
      expect(formatNumber(1250000), '1\u00A0250\u00A0000');
      expect(formatNumber(-1250), '-1\u00A0250');
    });

    test('formats decimals with Russian comma and non-breaking spaces', () {
      expect(formatDecimal(0.0), '0,0');
      expect(formatDecimal(1234.5), '1\u00A0234,5');
      expect(formatDecimal(-12.34, fractionDigits: 2), '-12,34');
      expect(formatDecimal(double.nan), '0');
    });

    test('formats countdowns in MM:SS and HH:MM', () {
      expect(formatCountdown(const Duration(seconds: -5)), '00:00');
      expect(formatCountdown(const Duration(minutes: 4, seconds: 5)), '04:05');
      expect(
        formatCountdown(const Duration(hours: 2, minutes: 3, seconds: 45)),
        '02:03',
      );
    });

    test('formats relative dates in Russian without raw ISO strings', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('ru'));
      final now = DateTime.utc(2026, 5, 10, 12);

      expect(
        formatRelativeDateRu(
          DateTime.utc(2026, 5, 10, 23),
          nowUtc: now,
          l10n: l10n,
        ),
        l10n.dateToday,
      );
      expect(
        formatRelativeDateRu(
          DateTime.utc(2026, 5, 11, 1),
          nowUtc: now,
          l10n: l10n,
        ),
        l10n.dateTomorrow,
      );
      expect(
        formatRelativeDateRu(
          DateTime.utc(2026, 5, 9, 20),
          nowUtc: now,
          l10n: l10n,
        ),
        l10n.dateYesterday,
      );
      expect(
        formatRelativeDateRu(
          DateTime.utc(2026, 5, 14),
          nowUtc: now,
          l10n: l10n,
        ),
        'Через 4 дня',
      );
      expect(
        formatRelativeDateRu(DateTime.utc(2026, 1, 5), nowUtc: now, l10n: l10n),
        '5 янв',
      );
      expect(
        formatRelativeDateRu(DateTime.utc(2025, 1, 5), nowUtc: now, l10n: l10n),
        '5 янв 2025',
      );
    });
  });
}
