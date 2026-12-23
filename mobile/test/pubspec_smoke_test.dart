import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('localizations and core package resolve cleanly', (
    WidgetTester tester,
  ) async {
    expect(CefrLevel.fromElo(950), CefrLevel.a1);
    final l10n = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(l10n.appTitle, 'Языковед');
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Text(l10n.appTitle),
      ),
    );
    expect(find.text('Языковед'), findsOneWidget);
  });
}
