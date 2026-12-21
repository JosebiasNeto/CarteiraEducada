import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/auth/auth_service.dart';
import 'package:carteira_educada/data/repositories/demo_finance_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _dec = MonthKey(2026, 12);

Future<void> _pumpWithUser(WidgetTester tester, AuthUser user) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await setupDependencies(
      dataSource: DemoFinanceDataSource(today: () => _dec),
      authService: DemoAuthService(initialUser: user),
      today: () => _dec,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpWidget(const CarteiraEducadaApp());
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets(
    'conta real exibe Excluir conta, pede confirmação e volta para login',
    (tester) async {
      await _pumpWithUser(
        tester,
        const AuthUser(
          uid: 'real-uid',
          email: 'usuario@exemplo.com',
          isDemo: false,
        ),
      );

      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();

      final deleteTile = find.byKey(const Key('settings-delete-account'));
      await tester.scrollUntilVisible(
        deleteTile,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(deleteTile, findsOneWidget);

      await tester.tap(deleteTile);
      await tester.pumpAndSettle();

      expect(find.text('Excluir conta permanentemente?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-delete-account')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('auth-email')), findsOneWidget);
    },
  );

  testWidgets('modo demonstração não exibe Excluir conta', (tester) async {
    await _pumpWithUser(
      tester,
      const AuthUser(
        uid: 'demo-user',
        email: 'demo@carteiraeducada.web.app',
        isDemo: true,
      ),
    );

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('settings-delete-account')), findsNothing);
    expect(
      find.text('Dados locais de exemplo · somente leitura'),
      findsOneWidget,
    );
  });
}
