import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';

abstract interface class PushNotificationService() {
  Future<void> initializeAndSync();

  Future<void> unregisterCurrentDevice();

  Future<void> dispose();
}

final class const NoopPushNotificationService()
    implements PushNotificationService {
  @override
  Future<void> initializeAndSync() async {}

  @override
  Future<void> unregisterCurrentDevice() async {}

  @override
  Future<void> dispose() async {}
}

final class FirebasePushNotificationService({
  required final ApiClient apiClient,
  required final TokenStore tokenStore,
  required final UuidV7 uuidV7,
}) implements PushNotificationService {
  StreamSubscription<String>? _tokenRefreshSub;

  bool get _firebaseReady => Firebase.apps.isNotEmpty;

  String get _platformWire =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  @override
  Future<void> initializeAndSync() async {
    if (!_firebaseReady) {
      return;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      final authorized =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      await _tokenRefreshSub?.cancel();
      _tokenRefreshSub = messaging.onRegistered.listen((registeredTarget) {
        final cleaned = registeredTarget.trim();
        if (cleaned.isNotEmpty) {
          unawaited(_syncToken(cleaned, notificationsEnabled: authorized));
        }
      }, onError: (Object _) {});
      await messaging.register();
    } on Object {
      return;
    }
  }

  Future<void> _syncToken(
    String fcmToken, {
    required bool notificationsEnabled,
  }) async {
    final accessToken = await tokenStore.readAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      return;
    }
    final fingerprint = await tokenStore.getOrCreateDeviceFingerprint();
    final locale = PlatformDispatcher.instance.locale.languageCode;
    final normalizedLocale = locale.isEmpty ? 'ru' : locale;
    await apiClient.put<void>(
      '/api/v1/notifications/devices',
      data: <String, Object?>{
        'device_fingerprint': fingerprint,
        'platform': _platformWire,
        'fcm_token': fcmToken,
        'locale': normalizedLocale,
        'notifications_enabled': notificationsEnabled,
      },
      extra: <String, Object?>{
        IdempotencyKeyInterceptor.extraKey: uuidV7.generate(),
      },
      decoder: _voidDecoder,
    );
  }

  @override
  Future<void> unregisterCurrentDevice() async {
    try {
      final accessToken = await tokenStore.readAccessToken();
      if (accessToken == null || accessToken.isEmpty) {
        return;
      }
      final fingerprint = await tokenStore.getOrCreateDeviceFingerprint();
      await apiClient.delete<void>(
        '/api/v1/notifications/devices/$fingerprint',
        extra: <String, Object?>{
          IdempotencyKeyInterceptor.extraKey: uuidV7.generate(),
        },
        decoder: _voidDecoder,
      );
      if (_firebaseReady) {
        await FirebaseMessaging.instance.unregister();
      }
    } on Object {
      return;
    }
  }

  @override
  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
  }

  static Result<void, AppFailure> _voidDecoder(Object? _) =>
      const Ok<void, AppFailure>(null);
}
