import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:yazykoved_mobile/core/security/haptics_preference_store.dart';

enum AppHapticsType(final String wireName) {
  selection('selection'),
  lightTap('light_tap'),
  mediumImpact('medium_impact'),
  toggleOn('toggle_on'),
  toggleOff('toggle_off'),
  success('success'),
  error('error'),
  celebration('celebration'),
  warning('warning'),
}

abstract final class const AppHaptics._() {
  static const MethodChannel defaultChannel = MethodChannel('yazykoved/haptics');

  static final ValueNotifier<bool> enabledListenable = ValueNotifier<bool>(true);
  static HapticsPreferenceStore? _store;
  static MethodChannel _channel = defaultChannel;
  static bool? _usePlatformChannelOverride;

  static bool get isEnabled => enabledListenable.value;

  static Future<void> initialize(HapticsPreferenceStore store) async {
    _store = store;
    enabledListenable.value = await store.isEnabled();
  }

  static Future<void> setEnabled(bool enabled) async {
    enabledListenable.value = enabled;
    final store = _store;
    if (store != null) {
      await store.setEnabled(enabled);
    }
    if (enabled) {
      toggle(isOn: true);
    }
  }

  @visibleForTesting
  static void configureForTest({
    bool enabled = true,
    HapticsPreferenceStore? store,
    MethodChannel? channel,
    bool? usePlatformChannelOverride,
  }) {
    enabledListenable.value = enabled;
    _store = store;
    _channel = channel ?? defaultChannel;
    _usePlatformChannelOverride = usePlatformChannelOverride;
  }

  static void selection() => _trigger(AppHapticsType.selection);

  static void lightTap() => _trigger(AppHapticsType.lightTap);

  static void mediumImpact() => _trigger(AppHapticsType.mediumImpact);

  static void toggle({required bool isOn}) =>
      _trigger(isOn ? AppHapticsType.toggleOn : AppHapticsType.toggleOff);

  static void success() => _trigger(AppHapticsType.success);

  static void error() => _trigger(AppHapticsType.error);

  static void celebration() => _trigger(AppHapticsType.celebration);

  static void warning() => _trigger(AppHapticsType.warning);

  static void _trigger(AppHapticsType type) {
    if (!enabledListenable.value) {
      return;
    }
    unawaited(_invoke(type));
  }

  static Future<void> _invoke(AppHapticsType type) async {
    final useNative = _usePlatformChannelOverride ?? Platform.isAndroid;
    if (useNative) {
      try {
        await _channel.invokeMethod<void>(
          'trigger',
          <String, Object?>{'type': type.wireName},
        );
        return;
      } on MissingPluginException {
        return;
      } on PlatformException {
        return;
      } on Exception {
        return;
      } catch (_) {
        return;
      }
    }
    try {
      switch (type) {
        case AppHapticsType.selection:
        case AppHapticsType.toggleOff:
          await HapticFeedback.selectionClick();
        case AppHapticsType.lightTap:
        case AppHapticsType.toggleOn:
          await HapticFeedback.lightImpact();
        case AppHapticsType.mediumImpact:
        case AppHapticsType.warning:
          await HapticFeedback.mediumImpact();
        case AppHapticsType.success:
        case AppHapticsType.celebration:
          await HapticFeedback.heavyImpact();
        case AppHapticsType.error:
          await HapticFeedback.vibrate();
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } on Exception {
      return;
    } catch (_) {
      return;
    }
  }
}
