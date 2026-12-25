import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/security/haptics_preference_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = AppHaptics.defaultChannel;

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    AppHaptics.configureForTest();
  });

  test('triggers distinct haptic wire types on Android channel when enabled', () async {
    final recorded = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'trigger') {
            final args = call.arguments as Map<Object?, Object?>?;
            final type = args?['type'] as String?;
            if (type != null) {
              recorded.add(type);
            }
          }
          return null;
        });

    final store = InMemoryHapticsPreferenceStore();
    AppHaptics.configureForTest(
      store: store,
      usePlatformChannelOverride: true,
    );

    AppHaptics.selection();
    AppHaptics.lightTap();
    AppHaptics.mediumImpact();
    AppHaptics.toggle(isOn: true);
    AppHaptics.toggle(isOn: false);
    AppHaptics.success();
    AppHaptics.error();
    AppHaptics.celebration();
    AppHaptics.warning();
    await Future<void>.delayed(Duration.zero);

    expect(recorded, <String>[
      'selection',
      'light_tap',
      'medium_impact',
      'toggle_on',
      'toggle_off',
      'success',
      'error',
      'celebration',
      'warning',
    ]);
  });

  test('persists preference and suppresses haptics when disabled', () async {
    final recorded = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'trigger') {
            final args = call.arguments as Map<Object?, Object?>?;
            final type = args?['type'] as String?;
            if (type != null) {
              recorded.add(type);
            }
          }
          return null;
        });

    final store = InMemoryHapticsPreferenceStore();
    AppHaptics.configureForTest(
      store: store,
      usePlatformChannelOverride: true,
    );
    await AppHaptics.initialize(store);
    expect(AppHaptics.isEnabled, isTrue);

    await AppHaptics.setEnabled(false);
    expect(AppHaptics.isEnabled, isFalse);
    expect(await store.isEnabled(), isFalse);

    AppHaptics.success();
    AppHaptics.error();
    AppHaptics.mediumImpact();
    await Future<void>.delayed(Duration.zero);
    expect(recorded, isEmpty);

    await AppHaptics.setEnabled(true);
    await Future<void>.delayed(Duration.zero);
    expect(AppHaptics.isEnabled, isTrue);
    expect(await store.isEnabled(), isTrue);
    expect(recorded, <String>['toggle_on']);
  });
}
