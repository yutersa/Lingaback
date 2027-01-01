import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazykoved_mobile/core/platform/android_platform_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(MethodChannelAndroidPlatformBridge.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('MethodChannelAndroidPlatformBridge', () {
    test(
      'consumeInitialAction parses mini_reader and route payloads',
      () async {
        Object? response = <String, Object>{
          'type': 'mini_reader',
          'text': '  A bright morning in London  ',
        };
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) {
              expect(call.method, 'consumeInitialAction');
              return Future<Object?>.value(response);
            });

        final bridge = MethodChannelAndroidPlatformBridge();
        addTearDown(bridge.dispose);

        expect(
          await bridge.consumeInitialAction(),
          const OpenMiniReaderAction('A bright morning in London'),
        );

        response = <String, Object>{'type': 'route', 'route': '/vocab/review'};
        expect(
          await bridge.consumeInitialAction(),
          const OpenRouteAction('/vocab/review'),
        );

        response = <String, Object>{'type': 'route', 'route': '   '};
        expect(await bridge.consumeInitialAction(), isNull);

        response = <String, Object>{'type': 'unknown', 'route': '/learn'};
        expect(await bridge.consumeInitialAction(), isNull);

        response = null;
        expect(await bridge.consumeInitialAction(), isNull);
      },
    );

    test(
      'drainCapturedWords parses valid entries and filters malformed items',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) {
              expect(call.method, 'drainCapturedWords');
              return Future<Object?>.value(<Object?>[
                <String, Object?>{
                  'id': 'w-1',
                  'word': ' ephemeral ',
                  'translation': ' мимолетный ',
                  'contextSentence': '  Life is ephemeral. ',
                },
                <String, Object?>{
                  'id': 'w-2',
                  'word': 'resilient',
                  'translation': 'стойкий',
                  'contextSentence': null,
                },
                <String, Object?>{
                  'id': '',
                  'word': 'skip',
                  'translation': 'пропустить',
                },
                <String, Object?>{
                  'id': 'w-3',
                  'word': 'missing_translation',
                  'translation': '   ',
                },
                'not_a_map',
              ]);
            });

        final bridge = MethodChannelAndroidPlatformBridge();
        addTearDown(bridge.dispose);

        final words = await bridge.drainCapturedWords();
        expect(words, const <PendingCapturedWord>[
          PendingCapturedWord(
            id: 'w-1',
            word: 'ephemeral',
            translation: 'мимолетный',
            contextSentence: 'Life is ephemeral.',
          ),
          PendingCapturedWord(
            id: 'w-2',
            word: 'resilient',
            translation: 'стойкий',
          ),
        ]);
      },
    );

    test('updateHomeWidget sends complete snapshot payload and requestPinHomeWidget returns flag', () async {
      final calls = <MethodCall>[];
      var pinResult = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) {
            calls.add(call);
            return switch (call.method) {
              'updateHomeWidget' => Future<Object?>.value(),
              'requestPinHomeWidget' => Future<Object?>.value(pinResult),
              _ => Future<Object?>.value(),
            };
          });

      final bridge = MethodChannelAndroidPlatformBridge();
      addTearDown(bridge.dispose);

      const snapshot = HomeWidgetSnapshot(
        cefrLevel: 'B1',
        currentStreak: 7,
        dailyXpEarned: 35,
        dailyGoalXp: 50,
        dueVocabCount: 12,
        localeCode: 'ru',
      );
      await bridge.updateHomeWidget(snapshot);

      expect(calls, hasLength(1));
      expect(calls.first.method, 'updateHomeWidget');
      expect(calls.first.arguments, <String, Object>{
        'cefrLevel': 'B1',
        'currentStreak': 7,
        'dailyXpEarned': 35,
        'dailyGoalXp': 50,
        'dueVocabCount': 12,
        'localeCode': 'ru',
      });

      expect(await bridge.requestPinHomeWidget(), isTrue);
      pinResult = false;
      expect(await bridge.requestPinHomeWidget(), isFalse);
    });

    test('streams live onExternalAction pushes from native host', () async {
      final bridge = MethodChannelAndroidPlatformBridge();
      addTearDown(bridge.dispose);

      final received = <ExternalLaunchAction>[];
      final subscription = bridge.actions.listen(received.add);
      addTearDown(subscription.cancel);

      const codec = StandardMethodCodec();
      final miniReaderEnvelope = codec.encodeMethodCall(
        const MethodCall('onExternalAction', <String, Object>{
          'type': 'mini_reader',
          'text': 'Shared paragraph text',
        }),
      );
      final routeEnvelope = codec.encodeMethodCall(
        const MethodCall('onExternalAction', <String, Object>{
          'type': 'route',
          'route': '/learn',
        }),
      );
      final invalidEnvelope = codec.encodeMethodCall(
        const MethodCall('onExternalAction', <String, Object>{
          'type': 'mini_reader',
          'text': '',
        }),
      );

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      await messenger.handlePlatformMessage(
        MethodChannelAndroidPlatformBridge.channelName,
        miniReaderEnvelope,
        (_) {},
      );
      await messenger.handlePlatformMessage(
        MethodChannelAndroidPlatformBridge.channelName,
        invalidEnvelope,
        (_) {},
      );
      await messenger.handlePlatformMessage(
        MethodChannelAndroidPlatformBridge.channelName,
        routeEnvelope,
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);

      expect(received, const <ExternalLaunchAction>[
        OpenMiniReaderAction('Shared paragraph text'),
        OpenRouteAction('/learn'),
      ]);
    });

    test(
      'gracefully handles MissingPluginException and PlatformException',
      () async {
        final bridge = MethodChannelAndroidPlatformBridge();
        addTearDown(bridge.dispose);

        expect(await bridge.consumeInitialAction(), isNull);
        expect(await bridge.drainCapturedWords(), isEmpty);
        await expectLater(
          bridge.updateHomeWidget(
            const HomeWidgetSnapshot(
              cefrLevel: 'A2',
              currentStreak: 1,
              dailyXpEarned: 10,
              dailyGoalXp: 50,
              dueVocabCount: 0,
              localeCode: 'en',
            ),
          ),
          completes,
        );
        expect(await bridge.requestPinHomeWidget(), isFalse);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              channel,
              (_) => Future<Object?>.error(
                PlatformException(code: 'UNAVAILABLE', message: 'failed'),
              ),
            );

        expect(await bridge.consumeInitialAction(), isNull);
        expect(await bridge.drainCapturedWords(), isEmpty);
        await expectLater(
          bridge.updateHomeWidget(
            const HomeWidgetSnapshot(
              cefrLevel: 'A2',
              currentStreak: 1,
              dailyXpEarned: 10,
              dailyGoalXp: 50,
              dueVocabCount: 0,
              localeCode: 'en',
            ),
          ),
          completes,
        );
        expect(await bridge.requestPinHomeWidget(), isFalse);
      },
    );
  });

  group('NoopAndroidPlatformBridge', () {
    test('returns safe empty defaults without throwing', () async {
      const bridge = NoopAndroidPlatformBridge();
      final events = await bridge.actions.toList();
      expect(events, isEmpty);
      expect(await bridge.consumeInitialAction(), isNull);
      expect(await bridge.drainCapturedWords(), isEmpty);
      await expectLater(
        bridge.updateHomeWidget(
          const HomeWidgetSnapshot(
            cefrLevel: 'A1',
            currentStreak: 0,
            dailyXpEarned: 0,
            dailyGoalXp: 50,
            dueVocabCount: 0,
            localeCode: 'ru',
          ),
        ),
        completes,
      );
      expect(await bridge.requestPinHomeWidget(), isFalse);
      bridge.dispose();
    });
  });
}
