import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class VoicePreferenceStore() {
  Future<bool> readWifiOnly();

  Future<void> writeWifiOnly(bool value);

  Future<bool> readNotificationsEnabled();

  Future<void> writeNotificationsEnabled(bool value);
}

final class SecureVoicePreferenceStore({FlutterSecureStorage? storage})
    implements VoicePreferenceStore {
  static const String _wifiOnlyKey = 'voice_download_wifi_only';
  static const String _notificationsEnabledKey = 'push_notifications_enabled';

  final FlutterSecureStorage _storage = storage ?? const FlutterSecureStorage();

  Future<bool> _readBool(String key, {required bool defaultValue}) async {
    try {
      final raw = await _storage.read(key: key);
      if (raw == null) {
        return defaultValue;
      }
      return raw != '0';
    } on PlatformException {
      return defaultValue;
    } on MissingPluginException {
      return defaultValue;
    }
  }

  Future<void> _writeBool(String key, bool value) async {
    try {
      await _storage.write(key: key, value: value ? '1' : '0');
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  @override
  Future<bool> readWifiOnly() => _readBool(_wifiOnlyKey, defaultValue: true);

  @override
  Future<void> writeWifiOnly(bool value) => _writeBool(_wifiOnlyKey, value);

  @override
  Future<bool> readNotificationsEnabled() =>
      _readBool(_notificationsEnabledKey, defaultValue: true);

  @override
  Future<void> writeNotificationsEnabled(bool value) =>
      _writeBool(_notificationsEnabledKey, value);
}

final class InMemoryVoicePreferenceStore({
  bool wifiOnly = true,
  bool notificationsEnabled = true,
}) implements VoicePreferenceStore {
  bool _wifiOnly = wifiOnly;
  bool _notificationsEnabled = notificationsEnabled;

  @override
  Future<bool> readWifiOnly() async => _wifiOnly;

  @override
  Future<void> writeWifiOnly(bool value) async {
    _wifiOnly = value;
  }

  @override
  Future<bool> readNotificationsEnabled() async => _notificationsEnabled;

  @override
  Future<void> writeNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
  }
}
