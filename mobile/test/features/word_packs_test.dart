import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_models.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_repository.dart';
import 'package:yazykoved_mobile/features/vocab/domain/word_pack_catalog.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/word_packs_cubit.dart';
import 'package:yazykoved_mobile/features/vocab/presentation/word_packs_page.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class _SavedEntryRecord({
  required final String word,
  required final String translation,
  required final String? contextSentence,
  required final String idempotencyKey,
});

final class _FakePackVocabRepository({
  List<VocabItemDomainModel> initialItems = const <VocabItemDomainModel>[],
  Set<String> failWords = const <String>{},
  Set<String> alreadyExistsWords = const <String>{},
}) implements VocabRepository {
  final List<VocabItemDomainModel> _items = List<VocabItemDomainModel>.of(
    initialItems,
  );
  final Set<String> _failWords = failWords;
  final Set<String> _alreadyExistsWords = alreadyExistsWords;
  final List<_SavedEntryRecord> addedRecords = <_SavedEntryRecord>[];

  @override
  Future<Result<VocabListSnapshot, AppFailure>> loadVocab({
    bool dueOnly = false,
  }) => Future<Result<VocabListSnapshot, AppFailure>>.value(
    Ok(
      VocabListSnapshot(
        items: List<VocabItemDomainModel>.unmodifiable(_items),
        total: _items.length,
      ),
    ),
  );

  @override
  Future<Result<VocabCreateOutcome, AppFailure>> addWord({
    required String word,
    required String translation,
    String? contextSentence,
    required String idempotencyKey,
  }) {
    final normalized = word.trim().toLowerCase();
    if (_failWords.contains(normalized)) {
      return Future<Result<VocabCreateOutcome, AppFailure>>.value(
        Err(AppFailure.networkOffline()),
      );
    }
    if (_alreadyExistsWords.contains(normalized)) {
      return Future<Result<VocabCreateOutcome, AppFailure>>.value(
        Err(AppFailure.unexpected(errorCode: 'VOCAB_ALREADY_EXISTS')),
      );
    }
    addedRecords.add(
      _SavedEntryRecord(
        word: word,
        translation: translation,
        contextSentence: contextSentence,
        idempotencyKey: idempotencyKey,
      ),
    );
    final created = VocabItemDomainModel.createNew(
      id: 'item-${_items.length + 1}',
      userId: 'user-1',
      word: word,
      translation: translation,
      contextSentence: contextSentence,
    );
    _items.add(created);
    return Future<Result<VocabCreateOutcome, AppFailure>>.value(
      Ok(VocabCreateOutcome(item: created, stagedOffline: false)),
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

final class _FakeSpeechSynthesizer() implements SpeechSynthesizer {
  final List<String> spokenTexts = <String>[];

  @override
  Future<bool> isAvailable() => Future<bool>.value(true);

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) {
    spokenTexts.add(text);
    return Future<void>.value();
  }

  @override
  Future<void> stop() => Future<void>.value();

  @override
  Future<void> dispose() => Future<void>.value();
}

Widget _wrapWordPacksPage({
  required WordPacksCubit cubit,
  SpeechSynthesizer? speechSynthesizer,
}) => BlocProvider<WordPacksCubit>.value(
  value: cubit,
  child: MaterialApp(
    locale: const Locale('ru'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.dark.copyWith(splashFactory: NoSplash.splashFactory),
    home: WordPacksPage(speechSynthesizer: speechSynthesizer),
  ),
);

void main() {
  group('wordPackCatalog integrity', () {
    test('contains 6 distinct packs with 18 unique EN-RU entries each', () {
      expect(wordPackCatalog.length, 6);
      expect(
        wordPackCatalog.map((pack) => pack.id).toSet(),
        WordPackId.values.toSet(),
      );

      final cyrillicPattern = RegExp('[А-Яа-яЁё]');
      final latinPattern = RegExp('[A-Za-z]');
      final globalWords = <String>{};

      for (final pack in wordPackCatalog) {
        expect(pack.cefrRange.trim(), isNotEmpty);
        expect(pack.entries.length, 18);

        final packWords = <String>{};
        for (final entry in pack.entries) {
          final normalizedWord = entry.word.trim().toLowerCase();
          expect(normalizedWord, isNotEmpty);
          expect(latinPattern.hasMatch(entry.word), isTrue);
          expect(
            packWords.add(normalizedWord),
            isTrue,
            reason: 'Duplicate word in ${pack.id}: ${entry.word}',
          );
          expect(
            globalWords.add(normalizedWord),
            isTrue,
            reason: 'Duplicate word across catalog: ${entry.word}',
          );
          expect(entry.translation.trim(), isNotEmpty);
          expect(
            cyrillicPattern.hasMatch(entry.translation),
            isTrue,
            reason: 'Expected Russian translation for ${entry.word}',
          );
          expect(entry.contextSentence.trim(), isNotEmpty);
          expect(latinPattern.hasMatch(entry.contextSentence), isTrue);
        }
      }

      expect(globalWords.length, 108);
    });
  });

  group('WordPacksCubit', () {
    test(
      'deduplicates against saved words and batch-adds selected entries',
      () async {
        final travelPack = wordPackById(WordPackId.travel);
        final repo = _FakePackVocabRepository(
          initialItems: <VocabItemDomainModel>[
            VocabItemDomainModel.createNew(
              id: 'existing-1',
              userId: 'user-1',
              word: 'Boarding Pass',
              translation: 'посадочный талон',
            ),
          ],
        );
        final cubit = WordPacksCubit(repo, UuidV7());
        addTearDown(cubit.close);

        await cubit.load();
        expect(cubit.state.isLoading, isFalse);
        expect(cubit.state.savedWords, contains('boarding pass'));
        expect(cubit.state.savedCountFor(travelPack), 1);

        cubit.openPack(travelPack);
        expect(cubit.state.activePack?.id, WordPackId.travel);
        expect(cubit.state.selectedCount, 17);
        expect(cubit.state.isWordSelected('boarding pass'), isFalse);

        cubit.toggleWord('boarding pass');
        expect(cubit.state.selectedCount, 17);

        cubit.deselectAllInActivePack();
        expect(cubit.state.selectedCount, 0);

        cubit
          ..toggleWord('layover')
          ..toggleWord('customs');
        expect(cubit.state.selectedCount, 2);

        final addedCount = await cubit.addSelectedWords();
        expect(addedCount, 2);
        expect(repo.addedRecords.length, 2);
        expect(
          repo.addedRecords.map((record) => record.word).toList(),
          <String>['layover', 'customs'],
        );
        expect(
          repo.addedRecords
              .map((record) => record.idempotencyKey)
              .toSet()
              .length,
          2,
        );
        expect(cubit.state.lastAddedCount, 2);
        expect(cubit.state.savedCountFor(travelPack), 3);
        expect(cubit.state.selectedCount, 0);
      },
    );

    test('handles partial failures and VOCAB_ALREADY_EXISTS cleanly', () async {
      final techPack = wordPackById(WordPackId.techIt);
      final repo = _FakePackVocabRepository(
        failWords: const <String>{'bottleneck'},
        alreadyExistsWords: const <String>{'scalability'},
      );
      final cubit = WordPacksCubit(repo, UuidV7());
      addTearDown(cubit.close);

      await cubit.load();
      cubit
        ..openPack(techPack)
        ..deselectAllInActivePack()
        ..toggleWord('trade-off')
        ..toggleWord('bottleneck')
        ..toggleWord('scalability');

      final addedCount = await cubit.addSelectedWords();
      expect(addedCount, 1);
      expect(
        cubit.state.savedWords,
        containsAll(<String>['trade-off', 'scalability']),
      );
      expect(cubit.state.savedWords, isNot(contains('bottleneck')));
      expect(cubit.state.selectedWords, const <String>{'bottleneck'});
      expect(cubit.state.lastAddedCount, 1);
      expect(cubit.state.saveError, isNotNull);
    });
  });

  group('WordPacksPage', () {
    testWidgets('lists packs, opens detail, speaks word, and adds selected', (
      tester,
    ) async {
      final repo = _FakePackVocabRepository(
        initialItems: <VocabItemDomainModel>[
          VocabItemDomainModel.createNew(
            id: 'existing-1',
            userId: 'user-1',
            word: 'boarding pass',
            translation: 'посадочный талон',
          ),
        ],
      );
      final speech = _FakeSpeechSynthesizer();
      final cubit = WordPacksCubit(repo, UuidV7());
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrapWordPacksPage(cubit: cubit, speechSynthesizer: speech),
      );
      await tester.pumpAndSettle();

      expect(find.text('Наборы слов'), findsOneWidget);
      expect(find.text('Аэропорт и путешествия'), findsOneWidget);
      expect(find.text('1/18'), findsOneWidget);

      await tester.tap(find.text('Аэропорт и путешествия'));
      await tester.pumpAndSettle();

      expect(find.text('Уже в словаре'), findsOneWidget);
      expect(find.text('Добавить в словарь (17)'), findsOneWidget);

      await tester.tap(find.text('Снять выбор'));
      await tester.pumpAndSettle();
      expect(find.text('Добавить в словарь (0)'), findsOneWidget);

      await tester.tap(find.text('layover'));
      await tester.pumpAndSettle();
      expect(find.text('Добавить в словарь (1)'), findsOneWidget);

      await tester.tap(find.byTooltip('Озвучить слово').first);
      await tester.pumpAndSettle();
      expect(speech.spokenTexts, <String>['boarding pass']);

      await tester.tap(find.text('Добавить в словарь (1)'));
      await tester.pumpAndSettle();

      expect(repo.addedRecords.length, 1);
      expect(repo.addedRecords.first.word, 'layover');
      expect(find.text('Добавлено в словарь: 1'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets(
      'shows disabled all-saved button when every word in pack is saved',
      (tester) async {
        final spokenPack = wordPackById(WordPackId.spokenEnglish);
        final repo = _FakePackVocabRepository(
          initialItems: <VocabItemDomainModel>[
            for (var i = 0; i < spokenPack.entries.length; i++)
              VocabItemDomainModel.createNew(
                id: 'item-$i',
                userId: 'user-1',
                word: spokenPack.entries[i].word,
                translation: spokenPack.entries[i].translation,
              ),
          ],
        );
        final cubit = WordPacksCubit(repo, UuidV7());
        addTearDown(cubit.close);

        await tester.pumpWidget(_wrapWordPacksPage(cubit: cubit));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Живая разговорная речь'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Живая разговорная речь'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Живая разговорная речь'));
        await tester.pumpAndSettle();

        expect(find.text('Все слова уже в словаре'), findsOneWidget);
        expect(find.text('Выбрать все'), findsNothing);
      },
    );
  });
}
