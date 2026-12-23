import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/database/local_wipe_service.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/device_timezone.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_local_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_remote_data_source.dart';
import 'package:yazykoved_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_local_data_source.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_remote_data_source.dart';
import 'package:yazykoved_mobile/features/profile/data/profile_repository_impl.dart';

typedef _HttpHandler = Future<ResponseBody> Function(RequestOptions options);

final class _FakeAdapter(final _HttpHandler _handler)
    implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

final class _MemoryTokenStore() implements TokenStore {
  String? _access;
  String? _refresh;
  String _fingerprint = 'fp-device-0001';

  @override
  Future<String> getOrCreateDeviceFingerprint() async => _fingerprint;

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clearTokens({bool clearDeviceFingerprint = false}) async {
    _access = null;
    _refresh = null;
    if (clearDeviceFingerprint) {
      _fingerprint = 'fp-reset-0002';
    }
  }
}

ErrorCatalogRegistry _testCatalog() => ErrorCatalogRegistry.fromJsonString(
  jsonEncode({
    'errors': {
      'VALIDATION_ERROR': {
        'code': 'VALIDATION_ERROR',
        'http_status': 422,
        'domain': 'common',
        'retryable': false,
        'client_action': 'show_inline',
        'description_en': 'validation failed',
        'ui_message_ru': 'Проверьте введённые данные.',
      },
    },
  }),
);

ResponseBody _jsonResponse(int statusCode, Map<String, Object?> payload) =>
    ResponseBody.fromString(
      jsonEncode(payload),
      statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      },
    );

Map<String, Object?> _userPayload() => <String, Object?>{
  'id': 'u-tz-1',
  'email': 'tz@example.com',
  'display_name': 'Alice',
  'native_language': 'ru',
  'target_language': 'en',
  'current_level': 'A1',
  'elo_rating': 1000,
  'calibration_exercises_completed': 0,
  'hearts': 5,
  'last_heart_regen_at': null,
  'gems': 0,
  'total_xp': 0,
  'daily_xp_earned': 0,
  'daily_goal_xp': 50,
  'current_streak': 0,
  'longest_streak': 0,
  'last_activity_date': null,
  'streak_freezes': 0,
  'subscription_tier': 'free',
  'preferred_session_mode': 'micro_lesson',
  'timezone': 'Europe/Moscow',
  'interests': const <String>['daily'],
  'created_at': '2026-12-23T08:00:00Z',
  'updated_at': '2026-12-23T08:00:00Z',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sanitizeIanaTimezone accepts Olson IDs and rejects malformed values', () {
    expect(sanitizeIanaTimezone('Europe/Moscow'), 'Europe/Moscow');
    expect(sanitizeIanaTimezone('America/New_York'), 'America/New_York');
    expect(sanitizeIanaTimezone('UTC'), 'UTC');
    expect(sanitizeIanaTimezone(''), 'UTC');
    expect(sanitizeIanaTimezone(null), 'UTC');
    expect(sanitizeIanaTimezone('../UTC'), 'UTC');
    expect(sanitizeIanaTimezone('GMT+03:00'), 'UTC');
    expect(sanitizeIanaTimezone('A' * 65), 'UTC');
  });

  test('readDeviceTimezone reads MethodChannel and falls back safely', () async {
    const channel = MethodChannel('yazykoved/permissions_tz_test');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'getTimeZoneId') {
              return 'Asia/Vladivostok';
            }
            return null;
          });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await readDeviceTimezone(channel: channel), 'Asia/Vladivostok');

    messenger.setMockMethodCallHandler(
      channel,
      (_) => throw PlatformException(code: 'ERR'),
    );
    expect(await readDeviceTimezone(channel: channel), 'UTC');
  });

  test('register and updateProfile send sanitized device timezone', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final adapter = _FakeAdapter((options) async {
      if (options.uri.path == '/api/v1/auth/register') {
        return _jsonResponse(201, <String, Object?>{
          'access_token': 'acc-1',
          'refresh_token': 'ref-1',
          'token_type': 'bearer',
          'expires_in_seconds': 900,
          'user': _userPayload(),
        });
      }
      return _jsonResponse(200, _userPayload());
    });
    final tokenStore = _MemoryTokenStore();
    final client = ApiClient(
      tokenStore: tokenStore,
      errorCatalogRegistry: _testCatalog(),
      onForceLogout: () async {},
      baseUrl: 'https://api.example.com',
      enforceReleaseUrlCheck: false,
      httpClientAdapter: adapter,
    );
    final authRepo = AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSource(client),
      localDataSource: AuthLocalDataSource(db),
      tokenStore: tokenStore,
      localWipeService: LocalWipeService(db: db, tokenStore: tokenStore),
      deviceTimezoneProvider: () async => 'Europe/Moscow',
    );
    final profileRepo = ProfileRepositoryImpl(
      authRepository: authRepo,
      localDataSource: ProfileLocalDataSource(db),
      remoteDataSource: ProfileRemoteDataSource(client),
      deviceTimezoneProvider: () async => 'Asia/Vladivostok',
    );

    final regResult = await authRepo.register(
      email: 'tz@example.com',
      password: 'StrongPassword123!',
      displayName: 'Alice',
      interests: const <AuthInterest>[AuthInterest.daily],
    );
    expect(regResult.isOk, isTrue);
    final regBody = adapter.requests.first.data as Map<String, Object?>;
    expect(regBody['timezone'], 'Europe/Moscow');

    final patchResult = await profileRepo.updateProfile(
      displayName: 'Alice Updated',
      idempotencyKey: '01900000-0000-7000-8000-000000000099',
    );
    expect(patchResult.isOk, isTrue);
    final patchBody = adapter.requests.last.data as Map<String, Object?>;
    expect(patchBody['timezone'], 'Asia/Vladivostok');
  });
}
