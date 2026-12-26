import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/dictionary/offline_dictionary_service.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/network/api_client.dart';
import 'package:yazykoved_mobile/core/security/secure_token_store.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_models.dart';
import 'package:yazykoved_mobile/features/reading/domain/reading_repository.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/reading_session_page.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_models.dart';
import 'package:yazykoved_mobile/features/sync/domain/sync_repository.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/data/hybrid_vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/data/vocab_remote_data_source.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/vocab_page.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/widgets/vocab_translation_suggestions.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class _FakeHttpAdapter(
  final Future<ResponseBody> Function(RequestOptions options) _handler,
) implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);
}

ResponseBody _jsonResponse(int statusCode, Map<String, Object?> payload) =>
    ResponseBody.fromString(
      jsonEncode(payload),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

ApiClient _createTestApiClient(
  Future<ResponseBody> Function(RequestOptions options) handler,
) => ApiClient(
  baseUrl: 'https://api.yazykoved.ru',
  tokenStore: InMemoryTokenStore(
    accessToken: 'jwt-test',
    deviceFingerprint: 'device-dict-test',
  ),
  errorCatalogRegistry: ErrorCatalogRegistry.fromJsonString('[]'),
  enforceReleaseUrlCheck: false,
  onForceLogout: () async {},
  httpClientAdapter: _FakeHttpAdapter(handler),
);

final class _FakeSyncRepository() implements SyncRepository {
  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();

  @override
  SyncStatusSnapshot get currentStatus =>
      const SyncStatusSnapshot(status: SyncActivityStatus.idle);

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

final class _RecordingVocabRepository() implements VocabRepository {
  final List<VocabItemDomainModel> items = <VocabItemDomainModel>[];
  final List<({String word, String translation, String? contextSentence})>
  addedWords = [];

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) async => Ok(VocabListSnapshot(items: items, total: items.length));

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) async {
    addedWords.add((
      word: word,
      translation: translation,
      contextSentence: contextSentence,
    ));
    final created = VocabItemDomainModel(
      id: 'w-${addedWords.length}',
      userId: 'user-1',
      word: word,
      translation: translation,
      contextSentence: contextSentence,
      repetition: 0,
      interval: 0,
      easinessFactor: 2.5,
      nextReviewDateUtc: DateTime.utc(2026, 6, 1, 12),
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

final class _RecordingLookupRepository(
  final Future<VocabLookupResult> Function({
    required String query,
    String? contextSentence,
    required bool includeOnline,
  })
  _handler,
) implements VocabLookupRepository {
  final List<({String query, String? contextSentence, bool includeOnline})>
  calls = [];

  @override
  Future<VocabLookupResult> lookup({
    required String query,
    String? contextSentence,
    bool includeOnline = false,
  }) {
    calls.add((
      query: query,
      contextSentence: contextSentence,
      includeOnline: includeOnline,
    ));
    return _handler(
      query: query,
      contextSentence: contextSentence,
      includeOnline: includeOnline,
    );
  }
}

final class _FakeReadingRepository(final ReadingSessionSnapshot _snapshot)
    implements ReadingRepository {
  @override
  Future<Result<List<ReadingPassageSummary>, AppFailure>> listPassages({
    String? interest,
    CefrLevel? cefrLevel,
    bool excludeMissingMedia = true,
  }) async => const Ok(<ReadingPassageSummary>[]);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> startSession({
    required String passageId,
    required String idempotencyKey,
  }) async => Ok(_snapshot);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> getSession(
    String sessionId,
  ) async => Ok(_snapshot);

  @override
  Future<Result<ReadingSessionSnapshot, AppFailure>> submitAnswers({
    required String sessionId,
    required int durationSeconds,
    required List<ReadingAnswerSubmission> answers,
    required String idempotencyKey,
  }) async => Ok(_snapshot);

  @override
  Future<ReadingLocalDraft?> loadLocalDraft(String passageId) async => null;

  @override
  Future<void> saveLocalDraft({
    required String passageId,
    required String sessionId,
    required Map<String, List<String>> answersByQuestionId,
    required int elapsedSeconds,
  }) async {}

  @override
  Future<void> markPassageCompleted({
    required String passageId,
    required double accuracyRatio,
    required DateTime completedAtUtc,
  }) async {}
}

void main() {
  group('OfflineDictionaryService', () {
    test('lazy-loads real gzipped 59k dictionary once across concurrent lookups and resolves exact, irregular, and regular inflections', () async {
      var assetLoads = 0;
      final service = OfflineDictionaryService(
        assetLoader: () {
          assetLoads++;
          return File('assets/dictionary/en_ru_compact.tsv.gz').readAsBytes();
        },
      );

      expect(service.isLoaded, isFalse);
      expect(assetLoads, 0);

      final concurrentResults = await Future.wait<OfflineDictionaryEntry?>([
        service.lookup('  Spring! '),
        service.lookup('ephemeral'),
        service.lookup('boarding pass'),
        service.lookup('break down'),
      ]);

      expect(service.isLoaded, isTrue);
      expect(assetLoads, 1);

      final spring = concurrentResults[0];
      expect(spring?.lemma, 'spring');
      expect(spring?.transcription, '/ˈspɹiŋ/');
      expect(
        spring?.suggestions.map((item) => item.translation),
        containsAll(<String>['весна', 'пружина']),
      );
      expect(spring?.suggestions.first.partOfSpeech, 'n');

      final ephemeral = concurrentResults[1];
      expect(ephemeral?.lemma, 'ephemeral');
      expect(
        ephemeral?.suggestions.map((item) => item.translation),
        contains('эфемерный'),
      );
      expect(ephemeral?.suggestions.first.partOfSpeech, 'adj');

      final boardingPass = concurrentResults[2];
      expect(boardingPass?.lemma, 'boarding pass');
      expect(
        boardingPass?.suggestions.map((item) => item.translation),
        contains('посадочный талон'),
      );

      final breakDown = concurrentResults[3];
      expect(breakDown?.lemma, 'break down');
      expect(
        breakDown?.suggestions.map((item) => item.translation),
        contains('ломаться'),
      );
      expect(breakDown?.suggestions.first.partOfSpeech, 'v');

      final went = await service.lookup('went');
      expect(went?.lemma, 'go');
      expect(went?.suggestions, isNotEmpty);

      final wrote = await service.lookup('wrote');
      expect(wrote?.lemma, 'write');
      expect(
        wrote?.suggestions.map((item) => item.translation),
        contains('писать'),
      );

      expect(
        OfflineDictionaryService.resolveCandidateLemmas('written'),
        contains('write'),
      );

      final children = await service.lookup('children');
      expect(children?.lemma, 'child');
      expect(
        children?.suggestions.map((item) => item.translation),
        contains('ребёнок'),
      );

      final packing = await service.lookup('packing');
      expect(packing?.lemma, 'pack');
      expect(
        packing?.suggestions.map((item) => item.translation),
        contains('паковать'),
      );

      final stopped = await service.lookup('stopped');
      expect(stopped?.lemma, 'stop');
      expect(
        stopped?.suggestions.map((item) => item.translation),
        contains('останавливать'),
      );

      final cities = await service.lookup('cities');
      expect(cities?.lemma, 'city');
      expect(
        cities?.suggestions.map((item) => item.translation),
        contains('город'),
      );

      final making = await service.lookup('making');
      expect(making?.lemma, 'make');
      expect(
        making?.suggestions.map((item) => item.translation),
        contains('делать'),
      );

      final compasses = await service.lookup('compasses');
      expect(compasses?.lemma, 'compass');

      final brokeDown = await service.lookup('broke down');
      expect(brokeDown?.lemma, 'break down');

      expect(assetLoads, 1);
    });

    test('fromTsvString resolves written to write when written is absent and respects max 6 suggestions', () async {
      final service = OfflineDictionaryService.fromTsvString(
        'write\t/ɹaɪt/\tv:писать|написать|сочинять|записывать|записать|выписывать|строчить\n',
      );

      expect(service.isLoaded, isTrue);
      final written = await service.lookup('written');
      expect(written?.lemma, 'write');
      expect(written?.transcription, '/ɹaɪt/');
      expect(written?.suggestions.length, 6);
      expect(written?.suggestions.first.translation, 'писать');
    });
  });

  group('HybridVocabLookupRepository', () {
    test('offline hit skips remote, miss falls back to remote, includeOnline merges and deduplicates with Yandex attribution, and network errors degrade cleanly', () async {
      var remoteCalls = 0;
      var failNetwork = false;
      RequestOptions? lastRequest;

      final apiClient = _createTestApiClient((options) async {
        remoteCalls++;
        lastRequest = options;
        if (failNetwork) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          );
        }
        final q = options.queryParameters['q'] as String?;
        if (q == 'break down') {
          return _jsonResponse(200, const <String, Object?>{
            'query': 'break down',
            'lemma': 'break down',
            'transcription': '/bɹeɪk daʊn/',
            'source': 'yandex_dict',
            'attribution': 'Реализовано с помощью сервиса «Яндекс.Словарь»',
            'suggestions': <Map<String, Object?>>[
              {'translation': 'ломаться', 'part_of_speech': 'v'},
              {'translation': 'выходить из строя', 'part_of_speech': 'v'},
              {'translation': 'разрушаться', 'part_of_speech': 'v'},
            ],
          });
        }
        if (q == 'serendipity') {
          return _jsonResponse(200, const <String, Object?>{
            'query': 'serendipity',
            'lemma': 'serendipity',
            'transcription': '/ˌsɛɹənˈdɪpɪti/',
            'source': 'yandex_dict',
            'attribution': 'Реализовано с помощью сервиса «Яндекс.Словарь»',
            'suggestions': <Map<String, Object?>>[
              {'translation': 'счастливая случайность', 'part_of_speech': 'n'},
              {
                'translation': 'интуитивная прозорливость',
                'part_of_speech': 'n',
              },
            ],
          });
        }
        return _jsonResponse(200, <String, Object?>{
          'query': q ?? '',
          'lemma': q,
          'transcription': null,
          'source': 'none',
          'attribution': null,
          'suggestions': const <Object?>[],
        });
      });
      addTearDown(apiClient.dio.close);

      final offline = OfflineDictionaryService.fromTsvString(
        'break down\t\tv:ломаться|разобрать\n'
        'spring\t/ˈspɹiŋ/\tn:весна|пружина\n',
      );
      final repo = HybridVocabLookupRepository(
        offlineDictionary: offline,
        remoteDataSource: VocabRemoteDataSource(apiClient),
      );

      final offlineHit = await repo.lookup(query: 'spring');
      expect(offlineHit.source, VocabLookupSource.offline);
      expect(offlineHit.lemma, 'spring');
      expect(offlineHit.transcription, '/ˈspɹiŋ/');
      expect(offlineHit.suggestions.map((item) => item.translation), <String>[
        'весна',
        'пружина',
      ]);
      expect(remoteCalls, 0);

      final missResult = await repo.lookup(
        query: 'serendipity',
        contextSentence: 'Finding that book was pure serendipity.',
      );
      expect(remoteCalls, 1);
      expect(lastRequest?.path, '/api/v1/vocab/lookup');
      expect(lastRequest?.queryParameters['q'], 'serendipity');
      expect(
        lastRequest?.queryParameters['context'],
        'Finding that book was pure serendipity.',
      );
      expect(missResult.source, VocabLookupSource.yandexDict);
      expect(
        missResult.attribution,
        'Реализовано с помощью сервиса «Яндекс.Словарь»',
      );
      expect(missResult.suggestions.map((item) => item.translation), <String>[
        'счастливая случайность',
        'интуитивная прозорливость',
      ]);

      final cachedMiss = await repo.lookup(query: 'serendipity');
      expect(cachedMiss.suggestions.length, 2);
      expect(remoteCalls, 1);

      final merged = await repo.lookup(
        query: 'break down',
        includeOnline: true,
      );
      expect(remoteCalls, 2);
      expect(merged.source, VocabLookupSource.yandexDict);
      expect(merged.transcription, '/bɹeɪk daʊn/');
      expect(
        merged.attribution,
        'Реализовано с помощью сервиса «Яндекс.Словарь»',
      );
      expect(merged.suggestions.map((item) => item.translation), <String>[
        'ломаться',
        'разобрать',
        'выходить из строя',
        'разрушаться',
      ]);

      failNetwork = true;
      final degradedMiss = await repo.lookup(query: 'unseenwordxyz');
      expect(degradedMiss.source, VocabLookupSource.none);
      expect(degradedMiss.suggestions, isEmpty);

      final degradedOnlineExpand = await repo.lookup(
        query: 'spring',
        includeOnline: true,
      );
      expect(degradedOnlineExpand.source, VocabLookupSource.offline);
      expect(
        degradedOnlineExpand.suggestions.map((item) => item.translation),
        <String>['весна', 'пружина'],
      );
    });
  });

  group('VocabTranslationSuggestions widget & sheets integration', () {
    test('toggleTranslationSelection adds, appends with comma, and removes case-insensitively', () {
      final step1 = VocabTranslationSuggestions.toggleTranslationSelection(
        '',
        'весна',
      );
      expect(step1, 'весна');

      final step2 = VocabTranslationSuggestions.toggleTranslationSelection(
        step1,
        'пружина',
      );
      expect(step2, 'весна, пружина');

      final step3 = VocabTranslationSuggestions.toggleTranslationSelection(
        step2,
        'весна',
      );
      expect(step3, 'пружина');

      final step4 = VocabTranslationSuggestions.toggleTranslationSelection(
        step3,
        'Пружина',
      );
      expect(step4, '');
    });

    testWidgets(
      'VocabPage Add Word sheet debounces lookup, toggles chips to build translation, enables Save, and loads online variants on demand',
      (WidgetTester tester) async {
        final syncRepo = _FakeSyncRepository();
        addTearDown(syncRepo.dispose);
        final vocabRepo = _RecordingVocabRepository();
        final lookupRepo = _RecordingLookupRepository(({
          required String query,
          String? contextSentence,
          required bool includeOnline,
        }) async {
          if (includeOnline) {
            return const VocabLookupResult(
              query: 'spring',
              lemma: 'spring',
              transcription: '/ˈspɹiŋ/',
              source: VocabLookupSource.yandexDict,
              attribution: 'Реализовано с помощью сервиса «Яндекс.Словарь»',
              suggestions: <VocabTranslationSuggestion>[
                VocabTranslationSuggestion(
                  translation: 'весна',
                  partOfSpeech: 'n',
                ),
                VocabTranslationSuggestion(
                  translation: 'пружина',
                  partOfSpeech: 'n',
                ),
                VocabTranslationSuggestion(
                  translation: 'родник',
                  partOfSpeech: 'n',
                ),
              ],
            );
          }
          return const VocabLookupResult(
            query: 'spring',
            lemma: 'spring',
            transcription: '/ˈspɹiŋ/',
            source: VocabLookupSource.offline,
            suggestions: <VocabTranslationSuggestion>[
              VocabTranslationSuggestion(
                translation: 'весна',
                partOfSpeech: 'n',
              ),
              VocabTranslationSuggestion(
                translation: 'пружина',
                partOfSpeech: 'n',
              ),
            ],
          );
        });

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<VocabLookupRepository>.value(
                value: lookupRepo,
              ),
            ],
            child: BlocProvider<SyncCubit>(
              create: (_) => SyncCubit(syncRepo),
              child: MaterialApp(
                locale: const Locale('ru'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: AppTheme.dark,
                home: BlocProvider<VocabCubit>(
                  create: (_) {
                    final cubit = VocabCubit(vocabRepo, UuidV7());
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: const VocabPage(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Добавить слово'));
        await tester.pumpAndSettle();

        final sheetFields = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        );
        await tester.enterText(sheetFields.at(0), 'spring');
        await tester.pump(const Duration(milliseconds: 100));
        expect(lookupRepo.calls, isEmpty);

        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(lookupRepo.calls.length, 1);
        expect(lookupRepo.calls.single.query, 'spring');
        expect(lookupRepo.calls.single.includeOnline, isFalse);
        expect(find.text('Варианты перевода'), findsOneWidget);
        expect(find.text('/ˈspɹiŋ/'), findsOneWidget);
        expect(find.text('весна'), findsOneWidget);
        expect(find.text('пружина'), findsOneWidget);
        expect(find.text('сущ.'), findsNWidgets(2));
        expect(find.text('Найти ещё онлайн'), findsOneWidget);

        await tester.tap(find.text('весна'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(sheetFields.at(1)).controller?.text,
          'весна',
        );

        await tester.tap(find.text('пружина'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(sheetFields.at(1)).controller?.text,
          'весна, пружина',
        );

        await tester.tap(find.text('весна'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(sheetFields.at(1)).controller?.text,
          'пружина',
        );

        await tester.tap(find.text('Найти ещё онлайн'));
        await tester.pumpAndSettle();
        expect(lookupRepo.calls.length, 2);
        expect(lookupRepo.calls.last.includeOnline, isTrue);
        expect(find.text('родник'), findsOneWidget);
        expect(
          find.text('Реализовано с помощью сервиса «Яндекс.Словарь»'),
          findsOneWidget,
        );

        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(vocabRepo.addedWords.length, 1);
        expect(vocabRepo.addedWords.single.word, 'spring');
        expect(vocabRepo.addedWords.single.translation, 'пружина');
      },
    );

    testWidgets(
      'ReadingSessionPage Tap-to-Save sheet looks up initial tapped word immediately without debounce and saves in two taps',
      (WidgetTester tester) async {
        final vocabRepo = _RecordingVocabRepository();
        final lookupRepo = _RecordingLookupRepository(
          ({
            required String query,
            String? contextSentence,
            required bool includeOnline,
          }) async => const VocabLookupResult(
            query: 'compasses',
            lemma: 'compass',
            transcription: '/ˈkʌmpəs/',
            source: VocabLookupSource.offline,
            suggestions: <VocabTranslationSuggestion>[
              VocabTranslationSuggestion(
                translation: 'компас',
                partOfSpeech: 'n',
              ),
              VocabTranslationSuggestion(
                translation: 'циркуль',
                partOfSpeech: 'n',
              ),
            ],
          ),
        );

        const passage = ReadingPassage(
          id: 'p-1',
          title: 'Arctic Expeditions',
          subtitle: 'Navigating polar seas',
          paragraphs: <ReadingParagraph>[
            ReadingParagraph(
              id: 'A',
              text: 'Explorers carried sturdy compasses.',
            ),
          ],
          wordCount: 5,
          estimatedMinutes: 2,
          primaryInterest: 'travel',
          interestCodes: <String>['travel'],
          cefrLevel: CefrLevel.b2,
          difficultyElo: 1400,
          groups: <ReadingQuestionGroup>[],
        );
        final sessionRepo = _FakeReadingRepository(
          ReadingSessionSnapshot(
            id: 'rs-1',
            userId: 'user-1',
            status: ReadingSessionStatus.inProgress,
            totalQuestions: 0,
            correctCount: 0,
            accuracyRatio: 0,
            xpEarned: 0,
            gemsAwarded: 0,
            durationSeconds: 0,
            passage: passage,
            evaluations: const <ReadingAnswerEvaluation>[],
            startedAtUtc: DateTime.utc(2026, 6, 1, 13),
          ),
        );

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<VocabLookupRepository>.value(
                value: lookupRepo,
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.dark,
              home: BlocProvider<ReadingSessionCubit>(
                create: (_) {
                  final cubit = ReadingSessionCubit(sessionRepo, UuidV7());
                  unawaited(cubit.load(passage.id));
                  return cubit;
                },
                child: ReadingSessionPage(
                  passageId: passage.id,
                  vocabRepository: vocabRepo,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final richTextFinder = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('compasses'),
        );
        final richTextWidget = tester.widget<RichText>(richTextFinder);
        TextSpan? compassesSpan;
        richTextWidget.text.visitChildren((span) {
          if (span is TextSpan && span.text == 'compasses') {
            compassesSpan = span;
            return false;
          }
          return true;
        });
        if (compassesSpan?.recognizer case final TapGestureRecognizer tap) {
          tap.onTap?.call();
        }
        await tester.pumpAndSettle();

        expect(lookupRepo.calls.length, 1);
        expect(lookupRepo.calls.single.query, 'compasses');
        expect(
          lookupRepo.calls.single.contextSentence,
          'Explorers carried sturdy compasses.',
        );
        expect(find.text('Базовая форма: compass'), findsOneWidget);
        expect(find.text('/ˈkʌmpəs/'), findsOneWidget);
        expect(find.text('компас'), findsOneWidget);

        await tester.tap(find.text('компас'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Сохранить слово').last);
        await tester.pumpAndSettle();

        expect(vocabRepo.addedWords.length, 1);
        expect(vocabRepo.addedWords.single.word, 'compasses');
        expect(vocabRepo.addedWords.single.translation, 'компас');
        expect(
          vocabRepo.addedWords.single.contextSentence,
          'Explorers carried sturdy compasses.',
        );
      },
    );
  });
}
