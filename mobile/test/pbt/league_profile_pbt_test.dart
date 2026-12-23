import 'package:flutter_test/flutter_test.dart';
import 'package:glados/glados.dart' hide expect, group, setUp, test;
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/features/league/domain/league_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/profile_models.dart';

void main() {
  group('League & Profile Property-Based Tests', () {
    Glados(any.intInRange(100, 3001)).test(
      'ProfileSnapshot.cefrBandProgress always stays within 0.0..1.0 across all Elo ratings',
      (int elo) {
        final user = UserDomainModel.createNew(
          id: 'u-1',
          email: 'u@example.com',
          displayName: 'Анна Смирнова',
          nativeLanguage: 'ru',
          targetLanguage: 'en',
          eloRating: elo,
        );
        final snapshot = ProfileSnapshot(user: user);
        expect(snapshot.cefrBandProgress, inInclusiveRange(0.0, 1.0));
        expect(snapshot.initials.isNotEmpty, isTrue);
      },
    );

    Glados3(
      any.intInRange(1, 100),
      any.intInRange(-20, 200),
      any.intInRange(-5, 45),
    ).test(
      'LeagueQuestItem and LeagueParticipant clamp progress and rank bounds',
      (int target, int current, int rank) {
        final questResult = LeagueQuestItem.fromJson({
          'id': 'q-1',
          'action_type': 'earn_xp',
          'target_amount': target,
          'current_amount': current,
          'reward_gems': 25,
          'is_completed': current >= target,
          'reward_claimed': false,
          'expires_at': '2026-05-02T00:00:00Z',
        });
        expect(questResult.isOk, isTrue);
        final quest = questResult.valueOrNull;
        expect(quest, isNotNull);
        expect(quest?.progress, inInclusiveRange(0.0, 1.0));

        final participantResult = LeagueParticipant.fromJson({
          'user_id': 'u-1',
          'display_name': 'Игрок',
          'weekly_xp': current,
          'rank': rank,
          'zone': 'safe',
          'last_activity_at': '2026-05-01T10:00:00Z',
        });
        expect(participantResult.isOk, isTrue);
        final participant = participantResult.valueOrNull;
        expect(participant?.rank, inInclusiveRange(1, 30));
        expect(participant?.weeklyXp, greaterThanOrEqualTo(0));
      },
    );

    Glados(any.map(any.letterOrDigits, any.letterOrDigits)).test(
      'League & ledger decoders never throw on arbitrary maps',
      (Map<String, String> arbitrary) {
        final raw = Map<String, Object?>.from(arbitrary);
        expect(() => LeagueQuestItem.fromJson(raw), returnsNormally);
        expect(() => LeagueStandingsSnapshot.fromJson(raw), returnsNormally);
        expect(() => LeagueBalanceSnapshot.fromJson(raw), returnsNormally);
        expect(() => EconomyLedgerEntry.fromJson(raw), returnsNormally);
        expect(
          () => EconomyLedgerPage.fromJson(raw, offset: 0, limit: 50),
          returnsNormally,
        );
      },
    );
  });
}
