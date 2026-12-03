import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/settings/store/base_store.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const dec = MonthKey(2026, 12);

Future<void> pumpApp(WidgetTester tester) async {
  // Tela de celular alta, para as listas caberem sem rolar.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await setupDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      today: () => dec,
    );
    await getIt<BaseStore>().completeOnboarding(
      recurring: const [
        RecurringItem(
          id: 0,
          kind: FlowKind.income,
          name: 'Salário',
          amountCents: 500000,
          day: 5,
        ),
      ],
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpWidget(const CarteiraEducadaApp());
  await tester.pumpAndSettle();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  tearDown(() => getIt.reset());

  testWidgets('cinco abas em português, abrindo no Início', (tester) async {
    await pumpApp(tester);
    for (final label in [
      'Início',
      'Receitas',
      'Despesas',
      'Investimentos',
      'Configurações',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('dezembro de 2026'), findsOneWidget);
    expect(find.text('Resumo do mês'), findsOneWidget);
    expect(find.text('R\$ 5.000,00'), findsWidgets);
  });

  testWidgets('setas navegam entre meses e "Hoje" volta', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Próximo mês').first);
    await tester.pumpAndSettle();
    expect(find.text('janeiro de 2027'), findsWidgets);
    expect(find.textContaining('Projeção'), findsWidgets);
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.pumpAndSettle();
    expect(find.text('novembro de 2026'), findsWidgets);
    await tester.tap(find.text('Hoje').first);
    await tester.pumpAndSettle();
    expect(find.text('dezembro de 2026'), findsWidgets);
  });

  testWidgets('confirmar uma receita na aba Receitas', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Receitas').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salário'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('entry-confirm')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Confirmado'), findsOneWidget);
  });

  testWidgets('fechar o mês pelo Início e reabrir', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('close-month')));
    await tester.pumpAndSettle();
    expect(find.text('Fechar dezembro de 2026'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('confirm-close')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('Reabrir mês'), findsOneWidget);
    expect(find.text('Fechado'), findsOneWidget);
  });

  testWidgets('saldo que não bate sugere ajuste e trava o fechamento', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('close-month')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('informed-balance')), '490000');
    await tester.pumpAndSettle();
    expect(find.textContaining('despesa extra de ajuste'), findsWidgets);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('confirm-close')),
    );
    expect(button.onPressed, isNull);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('add-adjustment')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    final after = tester.widget<FilledButton>(
      find.byKey(const Key('confirm-close')),
    );
    expect(after.onPressed, isNotNull);
  });
}
