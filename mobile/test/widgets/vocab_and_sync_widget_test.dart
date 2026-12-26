import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/router/app_routes.dart';
import 'package:yazykoved_mobile/core/security/vocab_guide_store.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_status_banner.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_page.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_review_page.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final List<RegExp> _bannedJargon = <RegExp>[
  RegExp(r'\bFSRS\b', caseSensitive: false),
  RegExp(r'\bSM-2\b', caseSensitive: false),
  RegExp(r'\bElo\b', caseSensitive: false),
  RegExp(r'\bCAT\b', caseSensitive: false),
  RegExp(r'\bIRT\b', caseSensitive: false),
  RegExp(r'\bDAG\b', caseSensitive: false),
  RegExp('пререквизит', caseSensitive: false),
  RegExp('пиявк', caseSensitive: false),
  RegExp(r'\bleech\b', caseSensitive: false),
  RegExp(r'\bCRDT\b', caseSensitive: false),
  RegExp(r'\boutbox\b', caseSensitive: false),
  RegExp(r'\bG-Counter\b', caseSensitive: false),
  RegExp(r'\bLWW\b', caseSensitive: false),
  RegExp('idempotency_key', caseSensitive: false),
  RegExp('economy_ledger', caseSensitive: false),
];

void _assertFunctionalFlatZeroJargon(WidgetTester tester) {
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
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final value = text.data ?? text.textSpan?.toPlainText() ?? '';
    for (final pattern in _bannedJargon) {
      expect(pattern.hasMatch(value), isFalse, reason: 'Found jargon: $value');
    }
  }
}

final class _FakeSyncRepository() implements SyncRepository {
  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();
  SyncStatusSnapshot _current = const SyncStatusSnapshot(
    status: SyncActivityStatus.idle,
  );

  void emitStatus(SyncStatusSnapshot next) {
    _current = next;
    _controller.add(next);
  }

  @override
  SyncStatusSnapshot get currentStatus => _current;

  @override
  Future<void> dispose() async {
    await _controller.close();
  }

  @override
  Future<void> setOnline(bool online) async {}

  @override
  Future<void> stageOfflineDeltas({
    required int xpDelta,
    required int gemsDelta,
  }) async {}

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<Result<SyncOutcome, AppFailure>> syncNow({
    String? idempotencyKey,
  }) async => const Ok(SyncOutcome(didSync: false));

  @override
  Stream<SyncStatusSnapshot> watchStatus() => _controller.stream;
}

final class _FakeVocabRepository(final List<VocabItemDomainModel> items)
    implements VocabRepository {
  bool returnDuplicateOnAdd = false;

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) async {
    if (dueOnly) {
      final due = VocabListSnapshot(
        items: items,
        total: items.length,
      ).dueItems(DateTime.utc(2026, 5, 1, 12));
      return Ok(VocabListSnapshot(items: due, total: due.length));
    }
    return Ok(VocabListSnapshot(items: items, total: items.length));
  }

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) async {
    if (returnDuplicateOnAdd) {
      return const Err(
        AppFailure(
          errorCode: 'VOCAB_ALREADY_EXISTS',
          clientAction: ClientAction.showInline,
          uiMessageRu: 'Такое слово уже есть в вашем словаре.',
          httpStatus: 409,
        ),
      );
    }
    final trimmedContext = contextSentence?.trim();
    final created = VocabItemDomainModel(
      id: 'new-1',
      userId: 'user-1',
      word: word,
      translation: translation,
      contextSentence: trimmedContext != null && trimmedContext.isNotEmpty
          ? trimmedContext
          : null,
      repetition: 0,
      interval: 0,
      easinessFactor: 2.5,
      nextReviewDateUtc: DateTime.utc(2026, 5, 1, 12),
      lapseCount: 0,
      stability: 0.4,
      difficultyFsrs: 5.0,
      consecutiveFailures: 0,
      isLeech: false,
    );
    items.add(created);
    return Ok(VocabCreateOutcome(item: created, stagedOffline: false));
  }

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) async => Ok(VocabReviewOutcome(item: item, stagedOffline: false));
}

void main() {
  final nowUtc = DateTime.utc(2026, 5, 1, 12);

  test('ARB files contain zero forbidden algorithmic jargon', () {
    for (final path in const <String>[
      'lib/l10n/app_ru.arb',
      'lib/l10n/app_en.arb',
    ]) {
      final decoded =
          jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
      for (final entry in decoded.entries) {
        if (entry.key.startsWith('@')) {
          continue;
        }
        final value = entry.value.toString();
        for (final pattern in _bannedJargon) {
          expect(
            pattern.hasMatch(value),
            isFalse,
            reason: 'ARB $path key ${entry.key} contains jargon: $value',
          );
        }
      }
    }
  });

  testWidgets(
    'VocabPage renders filters, status badges, human dates, and inline VOCAB_ALREADY_EXISTS',
    (WidgetTester tester) async {
      final syncRepo = _FakeSyncRepository();
      final vocabRepo = _FakeVocabRepository([
        VocabItemDomainModel(
          id: 'w-1',
          userId: 'user-1',
          word: 'journey',
          translation: 'путешествие',
          repetition: 0,
          interval: 0,
          easinessFactor: 2.5,
          nextReviewDateUtc: nowUtc,
          lapseCount: 0,
          stability: 0.4,
          difficultyFsrs: 5.0,
          consecutiveFailures: 0,
          isLeech: false,
        ),
        VocabItemDomainModel(
          id: 'w-2',
          userId: 'user-1',
          word: 'harbor',
          translation: 'гавань',
          repetition: 4,
          interval: 21,
          easinessFactor: 2.6,
          nextReviewDateUtc: nowUtc.add(const Duration(days: 4)),
          lapseCount: 0,
          stability: 20.0,
          difficultyFsrs: 3.5,
          consecutiveFailures: 0,
          isLeech: false,
        ),
        VocabItemDomainModel(
          id: 'w-3',
          userId: 'user-1',
          word: 'subtle',
          translation: 'тонкий',
          repetition: 1,
          interval: 1,
          easinessFactor: 2.1,
          nextReviewDateUtc: nowUtc.add(const Duration(days: 1)),
          lapseCount: 5,
          stability: 1.2,
          difficultyFsrs: 8.2,
          consecutiveFailures: 5,
          isLeech: true,
        ),
      ]);

      final bannerController = ErrorBannerController();
      addTearDown(bannerController.dispose);
      addTearDown(syncRepo.dispose);

      final router = GoRouter(
        initialLocation: AppRoutes.vocab,
        routes: [
          GoRoute(
            path: AppRoutes.vocab,
            builder: (context, _) => BlocProvider<VocabCubit>(
              create: (_) {
                final cubit = VocabCubit(
                  vocabRepo,
                  UuidV7(),
                  nowUtcProvider: () => nowUtc,
                );
                unawaited(cubit.load());
                return cubit;
              },
              child: const VocabPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.vocabReview,
            builder: (context, _) => const Scaffold(body: SizedBox.shrink()),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(syncRepo),
          child: MaterialApp.router(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            routerConfig: router,
            builder: (context, child) => ErrorBannerHost(
              controller: bannerController,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Повторить сейчас (1 слово)'), findsOneWidget);
      expect(find.text('journey'), findsOneWidget);
      expect(find.text('НОВОЕ'), findsOneWidget);
      expect(find.text('Сегодня'), findsOneWidget);
      expect(
        find.text('Нет сети · прогресс сохраняется на устройстве'),
        findsNothing,
      );
      _assertFunctionalFlatZeroJargon(tester);

      await tester.tap(find.text('journey'));
      await tester.pumpAndSettle();
      expect(
        find.text('Пример появится после повторения в уроке'),
        findsOneWidget,
      );
      await tester.tap(find.text('journey'));
      await tester.pumpAndSettle();
      expect(
        find.text('Пример появится после повторения в уроке'),
        findsNothing,
      );

      await tester.tap(find.text('Все'));
      await tester.pumpAndSettle();
      expect(find.text('harbor'), findsOneWidget);
      expect(find.text('ЗАКРЕПЛЕНО'), findsOneWidget);
      expect(find.text('Через 4 дня'), findsOneWidget);
      expect(find.text('subtle'), findsOneWidget);
      expect(find.text('СЛОЖНОЕ'), findsOneWidget);
      expect(find.text('Завтра'), findsOneWidget);

      await tester.tap(find.text('Сложные'));
      await tester.pumpAndSettle();
      expect(find.text('subtle'), findsOneWidget);
      expect(find.text('harbor'), findsNothing);

      vocabRepo.returnDuplicateOnAdd = true;
      await tester.tap(find.byTooltip('Добавить слово'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'journey');
      await tester.enterText(find.byType(TextField).at(1), 'путешествие');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(
        find.text('Такое слово уже есть в вашем словаре.'),
        findsOneWidget,
      );
      _assertFunctionalFlatZeroJargon(tester);
    },
  );

  testWidgets(
    'VocabReviewPage reveals translation, renders 4 rating buttons, and shows completion screen',
    (WidgetTester tester) async {
      final guideStore = InMemoryVocabGuideStore();
      final syncRepo = _FakeSyncRepository();
      final vocabRepo = _FakeVocabRepository([
        VocabItemDomainModel(
          id: 'w-1',
          userId: 'user-1',
          word: 'compass',
          translation: 'компас',
          contextSentence: 'Keep a compass handy.',
          repetition: 0,
          interval: 0,
          easinessFactor: 2.5,
          nextReviewDateUtc: nowUtc,
          lapseCount: 0,
          stability: 0.4,
          difficultyFsrs: 5.0,
          consecutiveFailures: 0,
          isLeech: false,
        ),
      ]);
      addTearDown(syncRepo.dispose);

      await tester.pumpWidget(
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(syncRepo),
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: BlocProvider<VocabReviewCubit>(
              create: (_) {
                final cubit = VocabReviewCubit(vocabRepo, UuidV7());
                unawaited(cubit.load());
                return cubit;
              },
              child: VocabReviewPage(guideStore: guideStore),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Как повторять слова'), findsOneWidget);
      await tester.tap(find.text('Понятно'));
      await tester.pumpAndSettle();
      expect(find.text('Как повторять слова'), findsNothing);
      expect(await guideStore.hasSeenGuide(), isTrue);

      expect(find.text('compass'), findsOneWidget);
      expect(find.text('компас'), findsNothing);
      expect(find.text('Показать перевод'), findsOneWidget);
      _assertFunctionalFlatZeroJargon(tester);

      await tester.tap(find.text('Показать перевод'));
      await tester.pumpAndSettle();
      expect(find.text('компас'), findsOneWidget);
      expect(find.text('Keep a compass handy.'), findsOneWidget);
      expect(find.text('Не помню'), findsOneWidget);
      expect(find.text('Трудно'), findsOneWidget);
      expect(find.text('Хорошо'), findsOneWidget);
      expect(find.text('Легко'), findsOneWidget);
      _assertFunctionalFlatZeroJargon(tester);

      await tester.tap(find.text('Хорошо'));
      await tester.pumpAndSettle();
      expect(find.text('Повторение завершено'), findsOneWidget);
      expect(find.text('Повторено 1 слово'), findsOneWidget);
      expect(find.text('Вернуться в словарь'), findsOneWidget);
      _assertFunctionalFlatZeroJargon(tester);
    },
  );

  testWidgets(
    'SyncStatusBanner is hidden online/idle and shows offline/syncing messages accurately',
    (WidgetTester tester) async {
      final syncRepo = _FakeSyncRepository();
      addTearDown(syncRepo.dispose);

      await tester.pumpWidget(
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(syncRepo),
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark,
            home: const Scaffold(body: SyncStatusBanner()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Нет сети · прогресс сохраняется на устройстве'),
        findsNothing,
      );
      expect(find.text('Отправляем сохранённый прогресс…'), findsNothing);

      syncRepo.emitStatus(
        const SyncStatusSnapshot(status: SyncActivityStatus.offline),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Нет сети · прогресс сохраняется на устройстве'),
        findsOneWidget,
      );
      _assertFunctionalFlatZeroJargon(tester);

      syncRepo.emitStatus(
        const SyncStatusSnapshot(status: SyncActivityStatus.syncing),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Отправляем сохранённый прогресс…'), findsOneWidget);
      _assertFunctionalFlatZeroJargon(tester);

      syncRepo.emitStatus(
        const SyncStatusSnapshot(status: SyncActivityStatus.idle),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Нет сети · прогресс сохраняется на устройстве'),
        findsNothing,
      );
      expect(find.text('Отправляем сохранённый прогресс…'), findsNothing);
    },
  );
}
