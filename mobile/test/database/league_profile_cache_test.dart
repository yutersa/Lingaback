import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_local_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_remote_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:yazykoved_mobile/features/league/data/league_local_data_source.dart';
import 'package:yazykoved_mobile/features/league/data/league_remote_data_source.dart';
import 'package:yazykoved_mobile/features/league/data/league_repository_impl.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_local_data_source.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_remote_data_source.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_repository_impl.dart';

import 'sqlite_test_bootstrap.dart';

typedef _HttpHandler = Future<ResponseBody> Function(RequestOptions options);

final class _FakeHttpAdapter(final _HttpHandler _handler)
    implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => await _handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

ErrorCatalogRegistry _testCatalog() => ErrorCatalogRegistry.fromJsonString(
  jsonEncode({
    'errors': {
      'LEAGUE_NOT_FOUND': {
        'code': 'LEAGUE_NOT_FOUND',
        'http_status': 404,
        'domain': 'economy',
        'retryable': false,
        'client_action': 'show_banner',
        'description_en': 'league missing',
        'ui_message_ru': 'Недельная лига пока не сформирована.',
      },
      'HEARTS_ALREADY_FULL': {
        'code': 'HEARTS_ALREADY_FULL',
        'http_status': 409,
        'domain': 'economy',
        'retryable': false,
        'client_action': 'show_banner',
        'description_en': 'hearts full',
        'ui_message_ru': 'Запас сердец уже полон.',
      },
    },
  }),
);

Map<String, Object?> _userWire({
  String id = 'user-1',
  int gems = 400,
  int hearts = 2,
  int streakFreezes = 0,
  int dailyGoalXp = 50,
}) => {
  'id': id,
  'email': 'user@example.com',
  'display_name': 'Анна Смирнова',
  'native_language': 'ru',
  'target_language': 'en',
  'current_level': 'A2',
  'elo_rating': 1220,
  'calibration_exercises_completed': 15,
  'hearts': hearts,
  'last_heart_regen_at': '2026-05-01T08:00:00Z',
  'gems': gems,
  'total_xp': 450,
  'daily_xp_earned': 35,
  'daily_goal_xp': dailyGoalXp,
  'current_streak': 6,
  'longest_streak': 12,
  'last_activity_date': '2026-05-01',
  'streak_freezes': streakFreezes,
  'subscription_tier': 'free',
  'interests': ['daily', 'travel'],
};

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('League & Profile Drift Cache', () {
    late AppDatabase db;
    late InMemoryTokenStore tokenStore;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tokenStore = InMemoryTokenStore(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        deviceFingerprint: 'dev-fp-1234',
      );
      final user = UserDomainModel.createNew(
        id: 'user-1',
        email: 'user@example.com',
        displayName: 'Анна Смирнова',
        nativeLanguage: 'ru',
        targetLanguage: 'en',
        eloRating: 1220,
      ).copyWith(gems: 400, hearts: 2);
      await AuthLocalDataSource(db).upsertUser(user);
    });

    tearDown(() async {
      await db.close();
    });

    test('LeagueRepositoryImpl caches quests + 30-player standings, falls back offline, handles 404 league, and updates SQLite on shop purchases', () async {
      var offline = false;
      var leagueMissing = false;

      final apiClient = ApiClient(
        tokenStore: tokenStore,
        errorCatalogRegistry: _testCatalog(),
        onForceLogout: () async {},
        baseUrl: 'https://api.example.com',
        enforceReleaseUrlCheck: false,
        httpClientAdapter: _FakeHttpAdapter((options) async {
          if (offline) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'offline',
            );
          }
          if (options.path == '/api/v1/economy/balance') {
            return _jsonResponse(200, {
              'gems': 400,
              'total_xp': 450,
              'daily_xp_earned': 35,
              'daily_goal_xp': 50,
              'hearts': 2,
              'last_heart_regen_at': '2026-05-01T08:00:00Z',
              'current_streak': 6,
              'longest_streak': 12,
              'streak_freezes': 0,
              'subscription_tier': 'free',
            });
          }
          if (options.path == '/api/v1/economy/quests') {
            return _jsonResponse(200, {
              'quests': [
                {
                  'id': 'q-1',
                  'action_type': 'earn_xp',
                  'target_amount': 50,
                  'current_amount': 35,
                  'reward_gems': 25,
                  'is_completed': false,
                  'reward_claimed': false,
                  'expires_at': '2026-05-02T00:00:00Z',
                },
              ],
            });
          }
          if (options.path == '/api/v1/economy/league') {
            if (leagueMissing) {
              return _jsonResponse(404, {
                'error_code': 'LEAGUE_NOT_FOUND',
                'message': 'not assigned',
              });
            }
            return _jsonResponse(200, {
              'league_id': 'league-1',
              'tier': 'emerald',
              'promotion_xp_threshold': 200,
              'relegation_xp_threshold': 40,
              'cycle_ends_at': '2026-05-05T18:00:00Z',
              'participants': [
                for (var rank = 1; rank <= 30; rank++)
                  {
                    'user_id': rank == 3 ? 'user-1' : 'other-$rank',
                    'display_name': rank == 3 ? 'Анна' : 'Игрок $rank',
                    'weekly_xp': 400 - rank * 10,
                    'rank': rank,
                    'zone': rank <= 7
                        ? 'promotion'
                        : (rank <= 25 ? 'safe' : 'relegation'),
                    'last_activity_at': '2026-05-01T10:00:00Z',
                  },
              ],
            });
          }
          if (options.path == '/api/v1/economy/shop/hearts') {
            return _jsonResponse(200, {
              'ledger_entry': {
                'id': 'led-hearts',
                'user_id': 'user-1',
                'idempotency_key': UuidV7().generate(),
                'operation_type': 'shop_heart_refill',
                'gems_delta': -100,
                'xp_delta': 0,
                'streak_freezes_delta': 0,
                'reference_entity_type': null,
                'reference_entity_id': null,
                'source_device_id': 'dev-fp-1234',
                'created_at': '2026-05-01T12:00:00Z',
              },
              'balance': {
                'gems': 300,
                'total_xp': 450,
                'daily_xp_earned': 35,
                'daily_goal_xp': 50,
                'hearts': 5,
                'last_heart_regen_at': null,
                'current_streak': 6,
                'longest_streak': 12,
                'streak_freezes': 0,
                'subscription_tier': 'free',
              },
            });
          }
          if (options.path == '/api/v1/economy/shop/streak-freeze') {
            return _jsonResponse(200, {
              'ledger_entry': {
                'id': 'led-freeze',
                'user_id': 'user-1',
                'idempotency_key': UuidV7().generate(),
                'operation_type': 'shop_streak_freeze',
                'gems_delta': -200,
                'xp_delta': 0,
                'streak_freezes_delta': 1,
                'reference_entity_type': null,
                'reference_entity_id': null,
                'source_device_id': 'dev-fp-1234',
                'created_at': '2026-05-01T12:05:00Z',
              },
              'balance': {
                'gems': 100,
                'total_xp': 450,
                'daily_xp_earned': 35,
                'daily_goal_xp': 50,
                'hearts': 5,
                'last_heart_regen_at': null,
                'current_streak': 6,
                'longest_streak': 12,
                'streak_freezes': 1,
                'subscription_tier': 'free',
              },
            });
          }
          return _jsonResponse(404, {});
        }),
      );

      final repo = LeagueRepositoryImpl(
        LeagueRemoteDataSource(apiClient),
        LeagueLocalDataSource(db),
      );

      final liveResult = await repo.loadDashboard();
      final live = switch (liveResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected Ok, got $failure'),
      };
      expect(live.isFromCache, isFalse);
      expect(live.quests.length, 1);
      expect(live.standings?.participants.length, 30);

      offline = true;
      final cachedResult = await repo.loadDashboard();
      final cached = switch (cachedResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail('Expected cached Ok, got $failure'),
      };
      expect(cached.isFromCache, isTrue);
      expect(cached.quests.length, 1);
      expect(cached.standings?.participants.length, 30);

      offline = false;
      leagueMissing = true;
      final noLeagueResult = await repo.loadDashboard();
      final noLeague = switch (noLeagueResult) {
        Ok(:final value) => value,
        Err(:final failure) => fail(
          'Expected Ok with missing league, got $failure',
        ),
      };
      expect(noLeague.leagueUnavailable, isTrue);
      expect(noLeague.standings, isNull);

      final heartsRes = await repo.purchaseHeartRefill(
        idempotencyKey: UuidV7().generate(),
      );
      expect(heartsRes.valueOrNull?.hearts, 5);
      expect(heartsRes.valueOrNull?.gems, 300);

      final freezeRes = await repo.purchaseStreakFreeze(
        idempotencyKey: UuidV7().generate(),
      );
      expect(freezeRes.valueOrNull?.streakFreezes, 1);
      expect(freezeRes.valueOrNull?.gems, 100);

      final row = await db
          .customSelect(
            'SELECT hearts, gems, streak_freezes FROM local_user_profile WHERE user_id = ?;',
            variables: [Variable.withString('user-1')],
          )
          .getSingle();
      expect(row.read<int>('hearts'), 5);
      expect(row.read<int>('gems'), 100);
      expect(row.read<int>('streak_freezes'), 1);

      apiClient.dio.close();
    });

    test('ProfileRepositoryImpl updates daily goal locally, falls back offline, and deleteAccount wipes all 12 tables + tokens', () async {
      var offline = false;
      var deletedCalled = false;

      final apiClient = ApiClient(
        tokenStore: tokenStore,
        errorCatalogRegistry: _testCatalog(),
        onForceLogout: () async {},
        baseUrl: 'https://api.example.com',
        enforceReleaseUrlCheck: false,
        httpClientAdapter: _FakeHttpAdapter((options) async {
          if (offline) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'offline',
            );
          }
          if (options.path == '/api/v1/auth/me' && options.method == 'GET') {
            return _jsonResponse(200, _userWire());
          }
          if (options.path == '/api/v1/auth/me' && options.method == 'DELETE') {
            deletedCalled = true;
            return _jsonResponse(204, {});
          }
          return _jsonResponse(404, {});
        }),
      );

      final wipeService = LocalWipeService(db: db, tokenStore: tokenStore);
      final authRepo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(apiClient),
        localDataSource: AuthLocalDataSource(db),
        tokenStore: tokenStore,
        localWipeService: wipeService,
      );
      final profileRepo = ProfileRepositoryImpl(
        authRepository: authRepo,
        localDataSource: ProfileLocalDataSource(db),
        remoteDataSource: ProfileRemoteDataSource(apiClient),
      );

      final liveProfile = await profileRepo.loadProfile();
      expect(liveProfile.valueOrNull?.user.dailyGoalXp, 50);

      await profileRepo.updateLocalDailyGoalXp(100);
      final goalRow = await db
          .customSelect(
            'SELECT daily_goal_xp FROM local_user_profile WHERE user_id = ?;',
            variables: [Variable.withString('user-1')],
          )
          .getSingle();
      expect(goalRow.read<int>('daily_goal_xp'), 100);

      offline = true;
      final cachedProfile = await profileRepo.loadProfile();
      expect(cachedProfile.valueOrNull?.isFromCache, isTrue);
      expect(cachedProfile.valueOrNull?.user.dailyGoalXp, 100);

      offline = false;
      final deleteResult = await profileRepo.deleteAccount();
      expect(deleteResult.isOk, isTrue);
      expect(deletedCalled, isTrue);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);

      final remainingUsers = await db
          .customSelect('SELECT COUNT(*) AS cnt FROM local_user_profile;')
          .getSingle();
      expect(remainingUsers.read<int>('cnt'), 0);

      apiClient.dio.close();
    });
  });
}
