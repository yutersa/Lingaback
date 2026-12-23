import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/error/error_catalog_registry.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

void main() {
  group('ErrorCatalogRegistry', () {
    testWidgets(
      'loads asset and resolves all 44 catalog codes and 6 client actions',
      (WidgetTester tester) async {
        final registry = await ErrorCatalogRegistry.loadFromAsset();
        final rawJson = File('assets/errors/error_catalog.json')
            .readAsStringSync();
        final decoded = jsonDecode(rawJson);
        if (decoded case {'errors': final Map<Object?, Object?> errors}) {
          expect(errors.length, 44);

          final seenActions = <ClientAction>{};
          for (final entry in errors.entries) {
            final code = entry.key;
            final item = entry.value;
            if (code is! String || item is! Map<Object?, Object?>) {
              fail('Invalid catalog entry');
            }
            final resolved = registry.resolve(
              errorCode: code,
              traceId: 'tr-$code',
            );
            final rawAction = item['client_action'];
            if (rawAction is! String) {
              fail('Missing client_action');
            }
            final expectedAction = ClientAction.fromWire(rawAction);
            expect(resolved.errorCode, code);
            expect(resolved.clientAction, expectedAction);
            expect(resolved.uiMessageRu, item['ui_message_ru']);
            expect(resolved.traceId, 'tr-$code');
            seenActions.add(resolved.clientAction);
          }

          expect(seenActions, containsAll(ClientAction.values));
        } else {
          fail('Invalid error catalog JSON');
        }

        final unknown = registry.resolve(
          errorCode: 'SOME_FUTURE_CODE',
          traceId: 'trace-future',
        );
        expect(unknown.clientAction, ClientAction.showBanner);
        expect(unknown.retryable, isFalse);
        expect(unknown.traceId, 'trace-future');
      },
    );
  });

  group('ErrorBannerController and ErrorBannerHost', () {
    testWidgets(
      'shows non-stacking banner, auto-dismisses after 4000ms, and never uses SnackBar',
      (WidgetTester tester) async {
        final controller = ErrorBannerController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: ErrorBannerHost(
              controller: controller,
              child: const Scaffold(body: SizedBox.expand()),
            ),
          ),
        );

        controller.present(
          const AppFailure(
            errorCode: 'INSUFFICIENT_GEMS',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Недостаточно кристаллов для совершения покупки.',
          ),
        );
        await tester.pump();

        expect(
          find.text('Недостаточно кристаллов для совершения покупки.'),
          findsOneWidget,
        );
        expect(find.byType(SnackBar), findsNothing);

        controller.present(
          const AppFailure(
            errorCode: 'LEAGUE_NOT_FOUND',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Активная лига не найдена.',
          ),
        );
        await tester.pump();

        expect(
          find.text('Недостаточно кристаллов для совершения покупки.'),
          findsNothing,
        );
        expect(find.text('Активная лига не найдена.'), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);

        await tester.pump(const Duration(seconds: 4));

        expect(find.text('Активная лига не найдена.'), findsNothing);
        expect(controller.state.activeBanner, isNull);
      },
    );

    testWidgets(
      'close button meets 48x48 target and dismisses banner immediately',
      (WidgetTester tester) async {
        final controller = ErrorBannerController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: ErrorBannerHost(
              controller: controller,
              child: const Scaffold(body: SizedBox.expand()),
            ),
          ),
        );

        controller.present(
          const AppFailure(
            errorCode: 'INTERNAL_SERVER_ERROR',
            clientAction: ClientAction.showBanner,
            uiMessageRu: 'Внутренняя ошибка сервера.',
          ),
        );
        await tester.pump();

        final closeButton = find.byType(IconButton);
        expect(closeButton, findsOneWidget);
        expect(tester.getSize(closeButton), const Size(48, 48));

        await tester.tap(closeButton);
        await tester.pump();

        expect(find.text('Внутренняя ошибка сервера.'), findsNothing);
        expect(controller.state.activeBanner, isNull);
      },
    );

    testWidgets(
      'handles forceLogout, showInline, queueRetry, refreshToken, and none deterministically',
      (WidgetTester tester) async {
        var forceLogoutCalls = 0;
        final controller = ErrorBannerController(
          onForceLogout: () => forceLogoutCalls += 1,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: ErrorBannerHost(
              controller: controller,
              child: Scaffold(
                body: ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    final emailErr =
                        controller.state.inlineFieldErrors['email'];
                    if (emailErr == null) {
                      return const SizedBox.shrink();
                    }
                    return InlineFieldError(message: emailErr);
                  },
                ),
              ),
            ),
          ),
        );

        controller
          ..present(
            const AppFailure(
              errorCode: 'ROUTE_NOT_FOUND',
              clientAction: ClientAction.none,
              uiMessageRu: 'Не найдено.',
              traceId: 'trace-none',
            ),
          )
          ..present(
            const AppFailure(
              errorCode: 'AUTH_TOKEN_EXPIRED',
              clientAction: ClientAction.refreshToken,
              uiMessageRu: 'Обновляем доступ...',
            ),
          );
        await tester.pump();
        expect(controller.state.activeBanner, isNull);

        controller.present(
          const AppFailure(
            errorCode: 'DATABASE_UNAVAILABLE',
            clientAction: ClientAction.queueRetry,
            uiMessageRu: 'База недоступна.',
          ),
        );
        await tester.pump();
        expect(controller.state.isOffline, isTrue);
        expect(controller.state.activeBanner, isNull);

        controller.present(
          AppFailure.validation(
            details: const <ErrorDetail>[
              ErrorDetail(field: 'email', issue: 'Неверный формат почты'),
            ],
          ),
        );
        await tester.pump();
        expect(find.byType(InlineFieldError), findsOneWidget);
        expect(find.text('Неверный формат почты'), findsOneWidget);

        controller.present(
          const AppFailure(
            errorCode: 'AUTH_REFRESH_INVALID',
            clientAction: ClientAction.forceLogout,
            uiMessageRu: 'Сессия завершена. Войдите в аккаунт снова.',
          ),
        );
        await tester.pump();

        expect(forceLogoutCalls, 1);
        expect(
          find.text('Сессия завершена. Войдите в аккаунт снова.'),
          findsOneWidget,
        );
        expect(find.byType(SnackBar), findsNothing);

        await tester.pump(const Duration(seconds: 4));
      },
    );
  });
}
