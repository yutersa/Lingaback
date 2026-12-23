import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class OnboardingStore() {
  Future<bool> isCompleted();

  Future<void> markCompleted();
}

final class SecureOnboardingStore({FlutterSecureStorage? storage})
    implements OnboardingStore {
  static const String _key = 'onboarding_completed';

  final FlutterSecureStorage _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<bool> isCompleted() async {
    try {
      return await _storage.read(key: _key) == '1';
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> markCompleted() async {
    try {
      await _storage.write(key: _key, value: '1');
    } on PlatformException {
      return;
    }
  }
}

final class InMemoryOnboardingStore({bool completed = true})
    implements OnboardingStore {
  bool _completed = completed;

  @override
  Future<bool> isCompleted() async => _completed;

  @override
  Future<void> markCompleted() async {
    _completed = true;
  }
}
