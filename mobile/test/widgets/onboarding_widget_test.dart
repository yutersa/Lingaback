import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/app.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/di/app_dependencies.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/onboarding_store.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/speech/speech_recognizer.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/features/onboarding/presentation/onboarding_page.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _FakeSpeechSynthesizer() implements SpeechSynthesizer {
  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) async {}

  @override
  Future<void> stop() async {}
}

final class _FakeSpeechRecognizer() implements SpeechRecognizer {
  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<SpeechCaptureResult> listen({
    String locale = 'en-US',
    Duration timeout = const Duration(seconds: 8),
  }) async => simulateSilence();

  @override
  SpeechCaptureResult simulateSilence() =>
      const SpeechCaptureResult(transcript: '', isSilentOrNoise: true);

  @override
  Future<void> stop() async {}
}

final List<RegExp> _bannedJargonPatterns = <RegExp>[
  RegExp(r'\bFSRS\b', caseSensitive: false),
  RegExp(r'\bSM-2\b', caseSensitive: false),
  RegExp(r'R\(\s*t\s*,\s*S\s*\)', caseSensitive: false),
  RegExp(r'\bElo\b', caseSensitive: false),
  RegExp(r'\bDAG\b', caseSensitive: false),
  RegExp('пререквизит', caseSensitive: false),
  RegExp('пиявк', caseSensitive: false),
  RegExp(r'\bleech\b', caseSensitive: false),
  RegExp('CAT-тест', caseSensitive: false),
  RegExp(r'Каскад\s*1', caseSensitive: false),
  RegExp(r'\bCRDT\b', caseSensitive: false),
  RegExp(r'\boutbox\b', caseSensitive: false),
  RegExp('economy_ledger', caseSensitive: false),
  RegExp(r'\bFSM\b', caseSensitive: false),
  RegExp(r'автомат\s+Мили', caseSensitive: false),
];

void _assertFlatZeroJargonScreen(WidgetTester tester) {
  expect(find.byType(SnackBar), findsNothing);

  for (final widget in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration) {
      expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);
    }
  }

  for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
    final iconData = icon.icon;
    if (iconData != null) {
      expect(iconData.fontFamily, isNot('MaterialIcons'));
    }
  }

  for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
    final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedJargonPatterns) {
      expect(pattern.hasMatch(data), isFalse, reason: 'Found jargon in: $data');
    }
  }
}

void _configureRussianCompactViewport(
  WidgetTester tester, {
  Size size = const Size(320, 568),
}) {
  tester.platformDispatcher.localeTestValue = const Locale('ru');
  tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ru')];
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _wrapLocalized(Widget child) => MaterialApp(
  theme: AppTheme.dark,
  locale: const Locale('ru'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

void main() {
  late ErrorCatalogRegistry catalog;

  setUpAll(() async {
    await ensureSqliteLoadedForTests();
    final raw = File('assets/errors/error_catalog.json').readAsStringSync();
    catalog = ErrorCatalogRegistry.fromJsonString(raw);
  });

  testWidgets(
    'OnboardingPage plays SplashRibbonAnimation, advances through 3 slides, and completes on start',
    (WidgetTester tester) async {
      _configureRussianCompactViewport(tester);

      final store = InMemoryOnboardingStore(completed: false);
      var finishedCount = 0;

      await tester.pumpWidget(
        _wrapLocalized(
          OnboardingPage(
            onboardingStore: store,
            onFinished: () {
              finishedCount += 1;
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(SplashRibbonAnimation), findsOneWidget);
      expect(find.byType(OnboardingHexLensVisual), findsNothing);

      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(OnboardingHexLensVisual), findsOneWidget);
      expect(find.text('Учи язык в своём\nритме'), findsOneWidget);
      expect(find.text('Далее'), findsOneWidget);
      expect(find.byType(StoryProgressBar), findsOneWidget);
      expect(finishedCount, 0);
      expect(await store.isCompleted(), isFalse);
      _assertFlatZeroJargonScreen(tester);

      await tester.ensureVisible(find.text('Далее'));
      await tester.tap(find.text('Далее'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(OnboardingTrendChartVisual), findsOneWidget);
      expect(find.text('Видимый прогресс\nкаждый день'), findsOneWidget);
      expect(find.text('ПН'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester);

      await tester.ensureVisible(find.text('Далее'));
      await tester.tap(find.text('Далее'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(OnboardingParticleSphereVisual), findsOneWidget);
      expect(find.text('Живая речь\nи понимание'), findsOneWidget);
      expect(find.text('Начать'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester);

      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Начать'), findsOneWidget);
      expect(finishedCount, 0);

      await tester.ensureVisible(find.text('Начать'));
      await tester.tap(find.text('Начать'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(await store.isCompleted(), isTrue);
      expect(finishedCount, 1);
    },
  );

  testWidgets(
    'Skip button and sign-in link complete onboarding immediately and mark store',
    (WidgetTester tester) async {
      _configureRussianCompactViewport(tester);

      final skipStore = InMemoryOnboardingStore(completed: false);
      var skipFinishedCount = 0;

      await tester.pumpWidget(
        _wrapLocalized(
          OnboardingPage(
            key: const ValueKey<String>('skip-onboarding'),
            onboardingStore: skipStore,
            skipSplash: true,
            onFinished: () {
              skipFinishedCount += 1;
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Пропустить'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(await skipStore.isCompleted(), isTrue);
      expect(skipFinishedCount, 1);

      final signInStore = InMemoryOnboardingStore(completed: false);
      var signInFinishedCount = 0;

      await tester.pumpWidget(
        _wrapLocalized(
          OnboardingPage(
            key: const ValueKey<String>('signin-onboarding'),
            onboardingStore: signInStore,
            skipSplash: true,
            onFinished: () {
              signInFinishedCount += 1;
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.ensureVisible(find.text('Уже есть аккаунт?'));
      final promptWidget = tester.widget<Text>(find.text('Уже есть аккаунт?'));
      expect(promptWidget.style?.decoration, isNot(TextDecoration.underline));
      await tester.tap(find.text('Уже есть аккаунт?'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(await signInStore.isCompleted(), isFalse);
      expect(signInFinishedCount, 0);

      await tester.ensureVisible(find.text('Войти'));
      final actionWidget = tester.widget<Text>(find.text('Войти'));
      expect(actionWidget.style?.decoration, TextDecoration.underline);
      await tester.tap(find.text('Войти'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(await signInStore.isCompleted(), isTrue);
      expect(signInFinishedCount, 1);
    },
  );

  testWidgets(
    'AppDependencies.bootstrap lands on /onboarding when incomplete and redirects to /auth after completion at 320x568',
    (WidgetTester tester) async {
      _configureRussianCompactViewport(tester);

      final db = AppDatabase(NativeDatabase.memory());
      final onboardingStore = InMemoryOnboardingStore(completed: false);
      final dependencies = await AppDependencies.bootstrap(
        database: db,
        tokenStore: InMemoryTokenStore(),
        onboardingStore: onboardingStore,
        errorCatalogRegistry: catalog,
        speechSynthesizer: _FakeSpeechSynthesizer(),
        speechRecognizer: _FakeSpeechRecognizer(),
        startOutbox: false,
      );

      await tester.pumpWidget(YazykovedApp(dependencies: dependencies));
      await tester.pump();

      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.onboarding,
      );
      expect(find.byType(SplashRibbonAnimation), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.onboarding,
      );
      expect(find.text('Далее'), findsOneWidget);
      _assertFlatZeroJargonScreen(tester);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Пропустить'));
      await tester.pumpAndSettle();

      expect(await onboardingStore.isCompleted(), isTrue);
      expect(
        dependencies.appRouter.router.routeInformationProvider.value.uri.path,
        AppRoutes.auth,
      );
      expect(find.text('Вход и регистрация'), findsWidgets);
      _assertFlatZeroJargonScreen(tester);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.runAsync(dependencies.dispose);
    },
  );
}
