import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/security/haptics_preference_store.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/features/feedback/domain/content_feedback_models.dart';
import 'package:yazykoved_mobile/features/feedback/presentation/content_report_sheet.dart';
import 'package:yazykoved_mobile/features/vocab/domain/vocab_export_formatter.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class _FakeFeedbackRepo() implements ContentFeedbackRepository {
  final List<
    ({
      ContentReportKind kind,
      String id,
      ContentReportReason reason,
      String comment,
    })
  >
  submissions = [];

  @override
  Future<Result<void, AppFailure>> submitReport({
    required ContentReportKind contentKind,
    required String contentId,
    required ContentReportReason reason,
    String comment = '',
    required String idempotencyKey,
  }) async {
    submissions.add((
      kind: contentKind,
      id: contentId,
      reason: reason,
      comment: comment,
    ));
    return const Ok(null);
  }
}

void main() {
  setUpAll(() async {
    await AppHaptics.initialize(InMemoryHapticsPreferenceStore(enabled: false));
  });

  group('VocabExportFormatter', () {
    final sampleItems = <VocabItemDomainModel>[
      VocabItemDomainModel.createNew(
        id: 'v-1',
        userId: 'u-1',
        word: 'departure',
        translation: 'вылет, отправление',
        contextSentence: 'Check the "departure" gate.',
      ).copyWith(interval: 14, repetition: 3),
      VocabItemDomainModel.createNew(
        id: 'v-2',
        userId: 'u-1',
        word: '=SUM(A1)',
        translation: '+формула',
      ),
    ];

    test('formats UTF-8 BOM CSV with escaping and formula guard', () {
      final csv = VocabExportFormatter.format(
        sampleItems,
        VocabExportFormat.csv,
      );
      expect(csv.startsWith('\uFEFFword,translation,context,'), isTrue);
      expect(
        csv,
        contains(
          'departure,"вылет, отправление","Check the ""departure"" gate.",14,3',
        ),
      );
      expect(csv, contains("'=SUM(A1),'+формула,,0,0"));
    });

    test('formats Anki TSV with tab header and context', () {
      final tsv = VocabExportFormatter.format(
        sampleItems,
        VocabExportFormat.ankiTsv,
      );
      expect(tsv, startsWith('#separator:tab\n#html:false\n'));
      expect(
        tsv,
        contains(
          'departure\tвылет, отправление — Check the "departure" gate.\tyazykoved\n',
        ),
      );
    });
  });

  testWidgets('ContentReportSheet submits selected reason and comment', (
    tester,
  ) async {
    final repo = _FakeFeedbackRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                unawaited(
                  ContentReportSheet.show(
                    context,
                    contentKind: ContentReportKind.exercise,
                    contentId: 'ex-42',
                    repository: repo,
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Сообщить об ошибке'), findsOneWidget);
    await tester.tap(find.text('Неверный правильный ответ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Вариант тоже верный');
    await tester.tap(find.text('Отправить'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(repo.submissions.length, 1);
    expect(repo.submissions.first.kind, ContentReportKind.exercise);
    expect(repo.submissions.first.id, 'ex-42');
    expect(repo.submissions.first.reason, ContentReportReason.wrongAnswer);
    expect(repo.submissions.first.comment, 'Вариант тоже верный');
  });
}
