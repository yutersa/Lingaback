import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';

abstract interface class TokenStore() {
  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<String> getOrCreateDeviceFingerprint();

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });

  Future<void> clearTokens({bool clearDeviceFingerprint = false});
}

final class SecureTokenStore({
  FlutterSecureStorage? storage,
  UuidV7? uuidGenerator,
}) implements TokenStore {
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String deviceFingerprintKey = 'device_fingerprint';

  final FlutterSecureStorage _storage = storage ?? const FlutterSecureStorage();
  final UuidV7 _uuidGenerator = uuidGenerator ?? UuidV7();
  String? _cachedDeviceFingerprint;

  @override
  Future<String?> readAccessToken() async {
    try {
      return await _storage.read(key: accessTokenKey);
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: refreshTokenKey);
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<String> getOrCreateDeviceFingerprint() async {
    final cached = _cachedDeviceFingerprint;
    if (cached != null && cached.length >= 4 && cached.length <= 128) {
      return cached;
    }

    try {
      final existing = await _storage.read(key: deviceFingerprintKey);
      if (existing != null && existing.length >= 4 && existing.length <= 128) {
        _cachedDeviceFingerprint = existing;
        return existing;
      }
    } on PlatformException {
      final fallback = _uuidGenerator.generate();
      _cachedDeviceFingerprint = fallback;
      return fallback;
    }

    final generated = _uuidGenerator.generate();
    _cachedDeviceFingerprint = generated;
    try {
      await _storage.write(key: deviceFingerprintKey, value: generated);
    } on PlatformException {
      return generated;
    }
    return generated;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await _storage.write(key: accessTokenKey, value: accessToken);
      await _storage.write(key: refreshTokenKey, value: refreshToken);
    } on PlatformException {
      try {
        await _storage.delete(key: accessTokenKey);
        await _storage.delete(key: refreshTokenKey);
      } on PlatformException {
        return;
      }
    }
  }

  @override
  Future<void> clearTokens({bool clearDeviceFingerprint = false}) async {
    if (clearDeviceFingerprint) {
      _cachedDeviceFingerprint = null;
    }
    try {
      await _storage.delete(key: accessTokenKey);
      await _storage.delete(key: refreshTokenKey);
      if (clearDeviceFingerprint) {
        await _storage.delete(key: deviceFingerprintKey);
      }
    } on PlatformException {
      return;
    }
  }
}

final class InMemoryTokenStore({
  String? accessToken,
  String? refreshToken,
  String? deviceFingerprint,
  UuidV7? uuidGenerator,
}) implements TokenStore {
  final UuidV7 _uuidGenerator = uuidGenerator ?? UuidV7();
  String? _accessToken = accessToken;
  String? _refreshToken = refreshToken;
  String? _deviceFingerprint = deviceFingerprint;

  @override
  Future<String?> readAccessToken() async => _accessToken;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<String> getOrCreateDeviceFingerprint() async {
    final existing = _deviceFingerprint;
    if (existing != null && existing.length >= 4 && existing.length <= 128) {
      return existing;
    }
    final generated = _uuidGenerator.generate();
    _deviceFingerprint = generated;
    return generated;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<void> clearTokens({bool clearDeviceFingerprint = false}) async {
    _accessToken = null;
    _refreshToken = null;
    if (clearDeviceFingerprint) {
      _deviceFingerprint = null;
    }
  }
}
