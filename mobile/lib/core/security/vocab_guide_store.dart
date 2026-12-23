import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class VocabGuideStore() {
  Future<bool> hasSeenGuide();

  Future<void> markGuideSeen();

  Future<void> clear();
}

final class SecureVocabGuideStore({FlutterSecureStorage? storage})
    implements VocabGuideStore {
  static const String _key = 'vocab_review_guide_seen';

  final FlutterSecureStorage _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<bool> hasSeenGuide() async {
    try {
      return await _storage.read(key: _key) == '1';
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> markGuideSeen() async {
    try {
      await _storage.write(key: _key, value: '1');
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}

final class InMemoryVocabGuideStore({bool seen = false})
    implements VocabGuideStore {
  bool _seen = seen;

  @override
  Future<bool> hasSeenGuide() async => _seen;

  @override
  Future<void> markGuideSeen() async {
    _seen = true;
  }

  @override
  Future<void> clear() async {
    _seen = false;
  }
}
