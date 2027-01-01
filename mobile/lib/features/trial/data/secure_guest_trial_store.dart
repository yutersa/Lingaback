import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';

final class SecureGuestTrialStore({FlutterSecureStorage? storage})
    implements GuestTrialStore {
  static const String _key = 'yazykoved_guest_trial_result_v1';

  final FlutterSecureStorage _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<GuestTrialResult?> readLastResult() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<Object?, Object?>) {
        return null;
      }
      final normalized = <String, Object?>{
        for (final entry in decoded.entries)
          if (entry.key case final String key) key: entry.value,
      };
      return GuestTrialResult.fromJson(normalized);
    } on PlatformException {
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveResult(GuestTrialResult result) async {
    try {
      await _storage.write(key: _key, value: jsonEncode(result.toJson()));
    } on PlatformException {
      return;
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      return;
    }
  }
}
