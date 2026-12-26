import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/network/idempotency_key_interceptor.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/security/voice_preference_store.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';

@immutable
final class const IncomingPushNotification({
  required final String title,
  required final String body,
  final String? route,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IncomingPushNotification &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          body == other.body &&
          route == other.route;

  @override
  int get hashCode => Object.hash(title, body, route);
}

abstract interface class PushNotificationService() {
  Stream<IncomingPushNotification> get foregroundMessages;

  void setOnNotificationTap(void Function(String route)? handler);

  Future<void> setNotificationsEnabled(bool enabled);

  Future<void> initializeAndSync();

  Future<void> unregisterCurrentDevice();

  Future<void> dispose();
}

final class const NoopPushNotificationService()
    implements PushNotificationService {
  @override
  Stream<IncomingPushNotification> get foregroundMessages =>
      const Stream<IncomingPushNotification>.empty();

  @override
  void setOnNotificationTap(void Function(String route)? handler) {}

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {}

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
  final VoicePreferenceStore? voicePreferenceStore,
  void Function(String route)? onNotificationTap,
}) implements PushNotificationService {
  static const Set<String> allowedRoutes = <String>{
    '/learn',
    '/vocab',
    '/vocab/review',
    '/reading',
    '/league',
    '/profile',
  };

  final StreamController<IncomingPushNotification> _foregroundController =
      StreamController<IncomingPushNotification>.broadcast();
  void Function(String route)? _onNotificationTap = onNotificationTap;
  String? _pendingTapRoute;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  String? _lastRegisteredToken;
  bool _osAuthorized = false;
  bool _userNotificationsEnabled = true;
  bool _initialMessageChecked = false;
  bool _disposed = false;

  bool get _firebaseReady => Firebase.apps.isNotEmpty;

  String get _platformWire =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  @override
  Stream<IncomingPushNotification> get foregroundMessages =>
      _foregroundController.stream;

  static String? sanitizeRoute(Object? raw) {
    if (raw case final String s) {
      final trimmed = s.trim();
      if (allowedRoutes.contains(trimmed)) {
        return trimmed;
      }
    }
    return null;
  }

  static IncomingPushNotification? parseRemoteMessage(RemoteMessage message) {
    final Object? rawTitle = message.data['title'];
    final Object? rawBody = message.data['body'];
    final Object? rawRoute = message.data['route'];
    final title = (message.notification?.title ?? _stringOrNull(rawTitle) ?? '')
        .trim();
    final body = (message.notification?.body ?? _stringOrNull(rawBody) ?? '')
        .trim();
    if (title.isEmpty && body.isEmpty) {
      return null;
    }
    return IncomingPushNotification(
      title: title,
      body: body,
      route: sanitizeRoute(rawRoute),
    );
  }

  static String? _stringOrNull(Object? value) => value is String ? value : null;

  void _dispatchNotificationTap(RemoteMessage message) {
    if (_disposed) {
      return;
    }
    final Object? rawRoute = message.data['route'];
    final route = sanitizeRoute(rawRoute);
    if (route == null) {
      return;
    }
    final handler = _onNotificationTap;
    if (handler != null) {
      handler(route);
    } else {
      _pendingTapRoute = route;
    }
  }

  @override
  void setOnNotificationTap(void Function(String route)? handler) {
    if (_disposed) {
      return;
    }
    _onNotificationTap = handler;
    final pending = _pendingTapRoute;
    if (handler != null && pending != null) {
      _pendingTapRoute = null;
      handler(pending);
    }
  }

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {
    _userNotificationsEnabled = enabled;
    final store = voicePreferenceStore;
    if (store != null) {
      await store.writeNotificationsEnabled(enabled);
    }
    if (_disposed) {
      return;
    }
    if (enabled && !_osAuthorized && _firebaseReady) {
      try {
        final settings = await FirebaseMessaging.instance.requestPermission();
        _osAuthorized =
            settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      } on Object {
        _osAuthorized = false;
      }
    }
    final token = _lastRegisteredToken;
    if (token != null && token.isNotEmpty) {
      await _syncToken(token, notificationsEnabled: enabled && _osAuthorized);
    } else if (_firebaseReady) {
      await initializeAndSync();
    }
  }

  @override
  Future<void> initializeAndSync() async {
    if (!_firebaseReady || _disposed) {
      return;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      _osAuthorized =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      final store = voicePreferenceStore;
      if (store != null) {
        _userNotificationsEnabled = await store.readNotificationsEnabled();
      }
      await _foregroundSub?.cancel();
      _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
        if (_disposed || _foregroundController.isClosed) {
          return;
        }
        final incoming = parseRemoteMessage(message);
        if (incoming != null) {
          _foregroundController.add(incoming);
        }
      }, onError: (Object _) {});
      await _openedAppSub?.cancel();
      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(
        _dispatchNotificationTap,
        onError: (Object _) {},
      );
      if (!_initialMessageChecked) {
        _initialMessageChecked = true;
        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          _dispatchNotificationTap(initialMessage);
        }
      }
      await _tokenRefreshSub?.cancel();
      _tokenRefreshSub = messaging.onRegistered.listen((registeredTarget) {
        final cleaned = registeredTarget.trim();
        if (cleaned.isNotEmpty) {
          _lastRegisteredToken = cleaned;
          unawaited(
            _syncToken(
              cleaned,
              notificationsEnabled: _osAuthorized && _userNotificationsEnabled,
            ),
          );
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
      _lastRegisteredToken = null;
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
    if (_disposed) {
      return;
    }
    _disposed = true;
    _onNotificationTap = null;
    _pendingTapRoute = null;
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    await _foregroundSub?.cancel();
    _foregroundSub = null;
    await _openedAppSub?.cancel();
    _openedAppSub = null;
    await _foregroundController.close();
  }

  static Result<void, AppFailure> _voidDecoder(Object? _) =>
      const Ok<void, AppFailure>(null);
}
