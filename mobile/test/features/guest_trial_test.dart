import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/speech/speech_synthesizer.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_catalog.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';
import 'package:yazykoved_mobile/features/trial/presentation/guest_trial_cubit.dart';
import 'package:yazykoved_mobile/features/trial/presentation/guest_trial_page.dart';
import 'package:yazykoved_mobile/features/trial/presentation/guest_trial_state.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class _FakeSpeechSynthesizer() implements SpeechSynthesizer {
  final List<({String text, String locale, double rate})> speakCalls =
      <({String text, String locale, double rate})>[];
  int stopCount = 0;

  @override
  Future<bool> isAvailable() => Future<bool>.value(true);

  @override
  Future<void> speak(
    String text, {
    String locale = 'en-US',
    double rate = 1.0,
  }) {
    speakCalls.add((text: text, locale: locale, rate: rate));
    return Future<void>.value();
  }

  @override
  Future<void> stop() {
    stopCount += 1;
    return Future<void>.value();
  }

  @override
  Future<void> dispose() => Future<void>.value();
}

void main() {
  setUp(() {
    AppHaptics.configureForTest(enabled: false);
  });

  group('GuestTrialResult serialization', () {
    test('round-trips through toJson and fromJson', () {
      final completedAt = DateTime.utc(2027, 1, 15, 10, 30);
      final original = GuestTrialResult(
        xpEarned: 105,
        accuracyRatio: 0.8,
        estimatedCefr: 'A2',
        completedAtUtc: completedAt,
      );

      final parsed = GuestTrialResult.fromJson(original.toJson());

      expect(parsed, isNotNull);
      expect(parsed?.xpEarned, 105);
      expect(parsed?.accuracyRatio, 0.8);
      expect(parsed?.estimatedCefr, 'A2');
      expect(parsed?.completedAtUtc, completedAt);
    });

    test('rejects malformed payload', () {
      expect(
        GuestTrialResult.fromJson(const <String, Object?>{'xp_earned': 10}),
        isNull,
      );
    });
  });

  group('GuestTrialCubit', () {
    test('completes all 5 mechanics, forgives 1-char listening typo, and persists result', () async {
      final store = InMemoryGuestTrialStore();
      final fixedNow = DateTime.utc(2027, 2, 1, 12);
      final cubit = GuestTrialCubit(trialStore: store, nowUtc: () => fixedNow);
      addTearDown(cubit.close);

      expect(GuestTrialCatalog.defaultExercises, hasLength(5));

      var current = cubit.state as GuestTrialInProgress;
      expect(
        current.currentExercise.kind,
        GuestTrialExerciseKind.multipleChoice,
      );
      expect(current.canSubmit, isFalse);

      cubit
        ..selectOption('Could I have a coffee, please?')
        ..submitAnswer();
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.correct);
      expect(current.comboStreak, 1);
      expect(current.correctCount, 1);
      expect(current.xpEarned, 12);
      expect(current.hearts, 5);
      await cubit.continueToNext();

      current = cubit.state as GuestTrialInProgress;
      expect(current.currentExercise.kind, GuestTrialExerciseKind.fillBlank);
      cubit
        ..selectOption('at')
        ..submitAnswer();
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.correct);
      expect(current.comboStreak, 2);
      expect(current.xpEarned, 26);
      await cubit.continueToNext();

      current = cubit.state as GuestTrialInProgress;
      expect(current.currentExercise.kind, GuestTrialExerciseKind.wordOrder);
      final wordOptions = current.currentExercise.options;
      for (final word in <String>[
        'I',
        'have',
        'never',
        'been',
        'to',
        'London',
      ]) {
        cubit.toggleWordIndex(wordOptions.indexOf(word));
      }
      cubit.submitAnswer();
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.correct);
      expect(current.comboStreak, 3);
      expect(current.xpEarned, 42);
      await cubit.continueToNext();

      current = cubit.state as GuestTrialInProgress;
      expect(
        current.currentExercise.kind,
        GuestTrialExerciseKind.matchingPairs,
      );
      for (final entry in current.currentExercise.matchingPairs.entries) {
        cubit
          ..selectLeftPair(entry.key)
          ..selectRightPair(entry.value);
      }
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.correct);
      expect(current.comboStreak, 4);
      expect(current.correctCount, 4);
      expect(current.xpEarned, 60);
      await cubit.continueToNext();

      current = cubit.state as GuestTrialInProgress;
      expect(current.currentExercise.kind, GuestTrialExerciseKind.listening);
      cubit
        ..toggleShowAudioText()
        ..updateTypedAnswer('She boked a window seat')
        ..submitAnswer();
      current = cubit.state as GuestTrialInProgress;
      expect(current.showAudioText, isTrue);
      expect(current.feedback?.kind, GuestTrialFeedbackKind.typoAccepted);
      expect(current.comboStreak, 5);
      expect(current.correctCount, 5);
      expect(current.xpEarned, 80);

      await cubit.continueToNext();

      final completed = cubit.state as GuestTrialCompleted;
      expect(completed.correctCount, 5);
      expect(completed.totalExercises, 5);
      expect(completed.accuracyPercent, 100);
      expect(completed.result.estimatedCefr, 'B1');
      expect(completed.result.xpEarned, 105);
      expect(completed.result.completedAtUtc, fixedNow);

      final saved = await store.readLastResult();
      expect(saved, isNotNull);
      expect(saved?.xpEarned, 105);
      expect(saved?.estimatedCefr, 'B1');
    });

    test('handles wrong answers, matching mistakes, and never hard-blocks at 0 hearts', () async {
      final store = InMemoryGuestTrialStore();
      final cubit = GuestTrialCubit(trialStore: store);
      addTearDown(cubit.close);

      cubit
        ..selectOption('Give me a coffee right now.')
        ..submitAnswer();
      var current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.incorrect);
      expect(current.feedback?.explanationRu, isNotEmpty);
      expect(current.hearts, 4);
      expect(current.comboStreak, 0);
      await cubit.continueToNext();

      cubit
        ..selectOption('in')
        ..submitAnswer();
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.incorrect);
      expect(current.hearts, 3);
      await cubit.continueToNext();

      cubit
        ..toggleWordIndex(0)
        ..submitAnswer();
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.incorrect);
      expect(current.hearts, 2);
      await cubit.continueToNext();

      current = cubit.state as GuestTrialInProgress;
      cubit
        ..selectLeftPair('boarding pass')
        ..selectRightPair('чек');
      current = cubit.state as GuestTrialInProgress;
      expect(current.wrongPairLeft, 'boarding pass');
      expect(current.wrongPairRight, 'чек');
      expect(current.hearts, 1);

      cubit
        ..selectLeftPair('luggage')
        ..selectRightPair('вылет');
      current = cubit.state as GuestTrialInProgress;
      expect(current.hearts, 0);

      cubit
        ..selectLeftPair('departure')
        ..selectRightPair('чек');
      current = cubit.state as GuestTrialInProgress;
      expect(current.hearts, 0);

      for (final entry in current.currentExercise.matchingPairs.entries) {
        cubit
          ..selectLeftPair(entry.key)
          ..selectRightPair(entry.value);
      }
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.correct);
      await cubit.continueToNext();

      cubit
        ..enableCantListenMode()
        ..selectOption('She booking a window seat')
        ..submitAnswer();
      current = cubit.state as GuestTrialInProgress;
      expect(current.feedback?.kind, GuestTrialFeedbackKind.incorrect);
      expect(current.hearts, 0);
      await cubit.continueToNext();

      final completed = cubit.state as GuestTrialCompleted;
      expect(completed.heartsRemaining, 0);
      expect(completed.result.estimatedCefr, 'A1');
      expect(completed.result.xpEarned, 35);
      expect(await store.readLastResult(), isNotNull);
    });
  });

  group('GuestTrialPage widget tests', () {
    testWidgets(
      'completes all 5 interactive exercises end-to-end and triggers save progress',
      (tester) async {
        final fakeTts = _FakeSpeechSynthesizer();
        final store = InMemoryGuestTrialStore();
        var savedTriggered = false;
        var exitTriggered = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: GuestTrialPage(
              speechSynthesizer: fakeTts,
              trialStore: store,
              onSaveProgress: () => savedTriggered = true,
              onExit: () => exitTriggered = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ПРОБНЫЙ УРОК'), findsOneWidget);
        expect(find.text('Задание 1 из 5'), findsOneWidget);

        await tester.tap(find.text('Could I have a coffee, please?'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Проверить'));
        await tester.pumpAndSettle();
        expect(find.text('Верно!'), findsOneWidget);
        await tester.tap(find.text('Далее'));
        await tester.pumpAndSettle();

        expect(find.text('Задание 2 из 5'), findsOneWidget);
        await tester.tap(find.text('at'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Проверить'));
        await tester.pumpAndSettle();
        expect(find.text('Верно!'), findsOneWidget);
        await tester.tap(find.text('Далее'));
        await tester.pumpAndSettle();

        expect(find.text('Задание 3 из 5'), findsOneWidget);
        for (final token in <String>[
          'I',
          'have',
          'never',
          'been',
          'to',
          'London',
        ]) {
          await tester.tap(find.text(token).last);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Проверить'));
        await tester.pumpAndSettle();
        expect(find.text('Верно!'), findsOneWidget);
        await tester.tap(find.text('Далее'));
        await tester.pumpAndSettle();

        expect(find.text('Задание 4 из 5'), findsOneWidget);
        final pairs = GuestTrialCatalog.defaultExercises[3].matchingPairs;
        for (final entry in pairs.entries) {
          await tester.tap(find.text(entry.key));
          await tester.pumpAndSettle();
          await tester.tap(find.text(entry.value));
          await tester.pumpAndSettle();
        }
        expect(find.text('Верно!'), findsOneWidget);
        await tester.tap(find.text('Далее'));
        await tester.pumpAndSettle();

        expect(find.text('Задание 5 из 5'), findsOneWidget);
        await tester.tap(find.text('Прослушать'));
        await tester.pump();
        await tester.tap(find.text('0.6×'));
        await tester.pump();
        expect(fakeTts.speakCalls, hasLength(2));
        expect(fakeTts.speakCalls[0].rate, 1.0);
        expect(fakeTts.speakCalls[1].rate, 0.6);

        await tester.tap(find.text('Показать текст'));
        await tester.pumpAndSettle();
        expect(find.text('She booked a window seat'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'She boked a window seat',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Проверить'));
        await tester.pumpAndSettle();
        expect(
          find.text('Почти идеально — есть небольшая опечатка'),
          findsOneWidget,
        );
        await tester.tap(find.text('Далее'));
        await tester.pumpAndSettle();

        expect(find.text('Отличное начало'), findsOneWidget);
        expect(find.text('100%'), findsOneWidget);
        expect(find.text('B1'), findsOneWidget);
        expect(find.text('+105 XP'), findsOneWidget);

        final persisted = await store.readLastResult();
        expect(persisted, isNotNull);
        expect(persisted?.xpEarned, 105);

        await tester.tap(find.text('Сохранить прогресс'));
        await tester.pumpAndSettle();
        expect(savedTriggered, isTrue);
        expect(exitTriggered, isFalse);
      },
    );

    testWidgets(
      'supports silent cant-listen fallback and return-to-auth action',
      (tester) async {
        final fakeTts = _FakeSpeechSynthesizer();
        var exitCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: GuestTrialPage(
              speechSynthesizer: fakeTts,
              exercises: <GuestTrialExercise>[
                GuestTrialCatalog.defaultExercises.last,
              ],
              onSaveProgress: () {},
              onExit: () => exitCalled = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Не могу сейчас слушать'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('She booked a window seat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Проверить'));
        await tester.pumpAndSettle();
        expect(find.text('Верно!'), findsOneWidget);

        await tester.tap(find.text('Далее'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Вернуться ко входу'));
        await tester.pumpAndSettle();
        expect(exitCalled, isTrue);
      },
    );
  });
}
