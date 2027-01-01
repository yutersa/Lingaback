import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/reading/data/custom_reading_store.dart';
import 'package:yazykoved_mobile/features/reading/domain/custom_reading_models.dart';
import 'package:yazykoved_mobile/features/reading/presentation/custom_reader_cubit.dart';
import 'package:yazykoved_mobile/features/reading/presentation/custom_reader_page.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_lookup_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class _RecordedVocabAdd({
  required final String word,
  required final String translation,
  required final String? contextSentence,
  required final String idempotencyKey,
});

final class _FakeVocabRepository() implements VocabRepository {
  final List<_RecordedVocabAdd> addedWords = <_RecordedVocabAdd>[];

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) => Future<Result<VocabListSnapshot, AppFailure>>.value(
    const Ok(VocabListSnapshot(items: <VocabItemDomainModel>[], total: 0)),
  );

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) {
    addedWords.add(
      _RecordedVocabAdd(
        word: word,
        translation: translation,
        contextSentence: contextSentence,
        idempotencyKey: idempotencyKey,
      ),
    );
    final item = VocabItemDomainModel.createNew(
      id: 'vocab-${addedWords.length}',
      userId: 'user-1',
      word: word,
      translation: translation,
      contextSentence: contextSentence,
    );
    return Future<Result<VocabCreateOutcome, AppFailure>>.value(
      Ok(VocabCreateOutcome(item: item, stagedOffline: false)),
    );
  }

  @override
  Future<Result<VocabReviewOutcome, AppFailure>> submitReview({
    required VocabItemDomainModel item,
    required VocabReviewRating rating,
    required String idempotencyKey,
  }) => Future<Result<VocabReviewOutcome, AppFailure>>.value(
    Ok(VocabReviewOutcome(item: item, stagedOffline: false)),
  );
}

final class _FakeLookupRepository() implements VocabLookupRepository {
  @override
  Future<VocabLookupResult> lookup({
    required String query,
    String? contextSentence,
    bool includeOnline = false,
  }) => Future<VocabLookupResult>.value(
    VocabLookupResult(
      query: query,
      source: VocabLookupSource.offline,
      suggestions: const <VocabTranslationSuggestion>[
        VocabTranslationSuggestion(
          translation: 'путешествие',
          partOfSpeech: 'n',
        ),
      ],
    ),
  );
}

final class _FakeSpeechSynthesizer({final bool failNeural = false})
    implements MultiEngineSpeechSynthesizer {
  final List<({String text, double rate, TtsEngineKind? engine})> calls =
      <({String text, double rate, TtsEngineKind? engine})>[];
  int stopCalls = 0;

  @override
  Future<bool> isAvailable() => Future<bool>.value(true);

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) {
    calls.add((text: text, rate: rate, engine: null));
    return Future<void>.value();
  }

  @override
  Future<void> speakWithEngine(
    String text, {
    required TtsEngineKind engine,
    String locale = 'en-US',
    double rate = 1.0,
    void Function(double progress)? onDownloadProgress,
  }) {
    if (engine == TtsEngineKind.neural && failNeural) {
      return Future<void>.error(StateError('neural failed'));
    }
    calls.add((text: text, rate: rate, engine: engine));
    return Future<void>.value();
  }

  @override
  String describeEngine(TtsEngineKind engine) => engine.name;

  @override
  Future<bool> isNeuralModelReady() => Future<bool>.value(true);

  @override
  Future<void> downloadNeuralModel({
    void Function(double progress)? onProgress,
  }) => Future<void>.value();

  @override
  Future<void> deleteNeuralModel() => Future<void>.value();

  @override
  Future<int> getNeuralModelSizeBytes() => Future<int>.value(0);

  @override
  Future<void> stop() {
    stopCalls++;
    return Future<void>.value();
  }

  @override
  Future<void> dispose() => Future<void>.value();
}

Widget _wrapWithApp({
  required CustomReaderCubit cubit,
  required VocabRepository vocabRepository,
  required VocabLookupRepository lookupRepository,
  SpeechSynthesizer? speechSynthesizer,
}) => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<VocabRepository>.value(value: vocabRepository),
    RepositoryProvider<VocabLookupRepository>.value(value: lookupRepository),
    RepositoryProvider<UuidV7>.value(value: UuidV7()),
  ],
  child: BlocProvider<CustomReaderCubit>.value(
    value: cubit,
    child: MaterialApp(
      locale: const Locale('ru'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.dark.copyWith(splashFactory: NoSplash.splashFactory),
      home: CustomReaderPage(speechSynthesizer: speechSynthesizer),
    ),
  ),
);

void main() {
  group('CustomReadingDocument & store', () {
    test('splits paragraphs, counts words, and round-trips JSON', () {
      final doc = CustomReadingDocument(
        id: 'doc-1',
        title: 'Morning Essay',
        bodyText: 'First paragraph here.\n\nSecond line.\nThird line!',
        updatedAtUtc: DateTime.utc(2026, 4, 1, 10, 30),
      );

      expect(doc.paragraphs, <String>[
        'First paragraph here.',
        'Second line.',
        'Third line!',
      ]);
      expect(doc.wordCount, 7);

      final parsed = CustomReadingDocument.fromJson(doc.toJson());
      expect(parsed, isNotNull);
      expect(parsed?.id, 'doc-1');
      expect(parsed?.title, 'Morning Essay');
      expect(parsed?.bodyText, doc.bodyText);
      expect(parsed?.updatedAtUtc, doc.updatedAtUtc);

      expect(
        CustomReadingDocument.fromJson(const <String, Object?>{'id': ''}),
        isNull,
      );
    });

    test('FileCustomReadingStore persists up to 20 most recent docs', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'yazykoved_custom_reader_test_',
      );
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final store = FileCustomReadingStore(
        directoryProvider: () => Future<Directory>.value(tempDir),
      );

      for (var i = 0; i < 23; i++) {
        await store.save(
          CustomReadingDocument(
            id: 'doc-$i',
            title: 'Title $i',
            bodyText: 'Sample paragraph $i.',
            updatedAtUtc: DateTime.utc(2026, 4, 1, 0, i),
          ),
        );
      }

      final loaded = await store.loadAll();
      expect(loaded.length, 20);
      expect(loaded.first.id, 'doc-22');
      expect(loaded.last.id, 'doc-3');

      await store.deleteById('doc-22');
      final afterDelete = await store.loadAll();
      expect(afterDelete.length, 19);
      expect(afterDelete.first.id, 'doc-21');
    });
  });

  group('CustomReaderCubit', () {
    test('initialText auto-saves and opens directly in reader mode', () async {
      final store = InMemoryCustomReadingStore();
      final cubit = CustomReaderCubit(
        store,
        UuidV7(),
        initialText: 'Bright stars shine over the quiet river.',
      );
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.isEditing, isFalse);
      expect(cubit.state.activeDocument, isNotNull);
      expect(
        cubit.state.activeDocument?.bodyText,
        'Bright stars shine over the quiet river.',
      );
      expect(cubit.state.recentDocuments.length, 1);
    });

    test('openText validates, persists, edits, and deletes cleanly', () async {
      final store = InMemoryCustomReadingStore();
      final cubit = CustomReaderCubit(store, UuidV7());
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state.isEditing, isTrue);

      final rejected = await cubit.openText(title: 'Empty', bodyText: '   ');
      expect(rejected, isFalse);
      expect(cubit.state.showEmptyTextError, isTrue);
      expect(cubit.state.isEditing, isTrue);

      final opened = await cubit.openText(
        title: 'Travel Note',
        bodyText: 'We booked a morning train.\nThe coastal view was calm.',
      );
      expect(opened, isTrue);
      expect(cubit.state.isEditing, isFalse);
      expect(cubit.state.showEmptyTextError, isFalse);
      expect(cubit.state.recentDocuments.length, 1);

      final savedDoc = cubit.state.activeDocument;
      expect(savedDoc, isNotNull);
      final savedId = savedDoc?.id ?? '';

      cubit.enterEditMode();
      expect(cubit.state.isEditing, isTrue);

      await cubit.openText(
        title: 'Travel Note Edited',
        bodyText: 'Updated sentence for the journey.',
      );
      expect(cubit.state.recentDocuments.length, 1);
      expect(cubit.state.activeDocument?.id, savedId);
      expect(cubit.state.activeDocument?.title, 'Travel Note Edited');

      await cubit.deleteDocument(savedId);
      expect(cubit.state.recentDocuments, isEmpty);
      expect(cubit.state.activeDocument, isNull);
      expect(cubit.state.isEditing, isTrue);
    });
  });

  group('CustomReaderPage', () {
    testWidgets(
      'opens pasted text, plays TTS at normal and 0.6x speed, and saves tapped word with context',
      (tester) async {
        final store = InMemoryCustomReadingStore();
        final cubit = CustomReaderCubit(store, UuidV7());
        final vocabRepo = _FakeVocabRepository();
        final lookupRepo = _FakeLookupRepository();
        final speech = _FakeSpeechSynthesizer();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          _wrapWithApp(
            cubit: cubit,
            vocabRepository: vocabRepo,
            lookupRepository: lookupRepo,
            speechSynthesizer: speech,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Свой текст'), findsOneWidget);

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'City Walk');
        await tester.enterText(
          fields.at(1),
          'Journey begins early. Quiet streets wake up.',
        );
        await tester.tap(find.text('Открыть для чтения'));
        await tester.pumpAndSettle();

        expect(find.text('City Walk'), findsOneWidget);
        expect(find.text('7 слов'), findsOneWidget);

        await tester.tap(find.byTooltip('Озвучить абзац'));
        await tester.pumpAndSettle();
        expect(speech.calls.length, 1);
        expect(speech.calls.first.rate, 1.0);
        expect(speech.calls.first.engine, TtsEngineKind.neural);

        await tester.tap(find.text('0.6×'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Озвучить абзац'));
        await tester.pumpAndSettle();
        expect(speech.calls.length, 2);
        expect(speech.calls.last.rate, 0.6);

        final richTextFinder = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('Journey begins early.'),
        );
        expect(richTextFinder, findsOneWidget);

        final richTextRect = tester.getRect(richTextFinder);
        await tester.tapAt(
          Offset(richTextRect.left + 12, richTextRect.top + 8),
        );
        await tester.pumpAndSettle();

        expect(find.text('Сохранить слово'), findsWidgets);
        expect(find.text('путешествие'), findsOneWidget);

        await tester.tap(find.text('путешествие'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Сохранить слово').last);
        await tester.pumpAndSettle();

        expect(vocabRepo.addedWords.length, 1);
        expect(vocabRepo.addedWords.first.word, 'Journey');
        expect(vocabRepo.addedWords.first.translation, 'путешествие');
        expect(
          vocabRepo.addedWords.first.contextSentence,
          'Journey begins early.',
        );
        expect(
          find.text('Слово «Journey» добавлено в словарь'),
          findsOneWidget,
        );
        expect(find.byType(SnackBar), findsNothing);

        await tester.tap(find.byTooltip('Изменить текст'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Недавние тексты'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Недавние тексты'), findsOneWidget);
        expect(find.text('City Walk'), findsWidgets);
      },
    );

    testWidgets('falls back to system TTS when neural engine fails', (
      tester,
    ) async {
      final store = InMemoryCustomReadingStore();
      final cubit = CustomReaderCubit(
        store,
        UuidV7(),
        initialText: 'Morning coffee tastes better on Sunday.',
      );
      final vocabRepo = _FakeVocabRepository();
      final lookupRepo = _FakeLookupRepository();
      final speech = _FakeSpeechSynthesizer(failNeural: true);
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrapWithApp(
          cubit: cubit,
          vocabRepository: vocabRepo,
          lookupRepository: lookupRepo,
          speechSynthesizer: speech,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Озвучить абзац'));
      await tester.pumpAndSettle();

      expect(speech.calls.length, 1);
      expect(speech.calls.first.engine, TtsEngineKind.system);
    });
  });
}
