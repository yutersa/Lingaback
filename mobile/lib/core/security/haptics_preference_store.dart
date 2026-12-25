import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class HapticsPreferenceStore() {
  Future<bool> isEnabled();

  Future<void> setEnabled(bool enabled);
}

final class SecureHapticsPreferenceStore({FlutterSecureStorage? storage})
    implements HapticsPreferenceStore {
  static const String _key = 'haptics_enabled';

  final FlutterSecureStorage _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<bool> isEnabled() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) {
        return true;
      }
      return raw != '0';
    } on PlatformException {
      return true;
    } on MissingPluginException {
      return true;
    }
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    try {
      await _storage.write(key: _key, value: enabled ? '1' : '0');
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}

final class InMemoryHapticsPreferenceStore({bool enabled = true})
    implements HapticsPreferenceStore {
  bool _enabled = enabled;

  @override
  Future<bool> isEnabled() async => _enabled;

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
  }
}
