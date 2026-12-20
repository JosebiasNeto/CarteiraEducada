import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/design_system/design_system.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/shared/widgets/entry_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const dec = MonthKey(2026, 12);

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await setupDependencies(useDemo: true, today: () => dec);
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpWidget(const CarteiraEducadaApp());
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets('cinco abas em português no modo demonstração, abrindo no Início', (
    tester,
  ) async {
    await pumpApp(tester);
    for (final label in [
      'Início',
      'Mês atual',
      'Mês base',
      'Investimentos',
      'Configurações',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('dezembro de 2026'), findsOneWidget);
    expect(find.text('Resumo do mês'), findsOneWidget);
    expect(find.text('Metas dos cartões'), findsOneWidget);
    // Tag de relatório removida e bolinha dos cartões removida.
    expect(find.byKey(const Key('active-report')), findsNothing);
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNothing);
    // Nota da fatura gravada pela IA aparece diretamente no cartão.
    expect(
      find.text('Fatura parcial da IA: assinaturas R\$ 140 + parcelas R\$ 620'),
      findsOneWidget,
    );
  });

  testWidgets('setas navegam entre meses e "Hoje" no AppBar volta', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Próximo mês').first);
    await tester.pumpAndSettle();
    expect(find.text('janeiro de 2027'), findsWidgets);
    expect(find.byKey(const Key('month-go-today')), findsOneWidget);
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.pumpAndSettle();
    expect(find.text('novembro de 2026'), findsWidgets);
    await tester.tap(find.text('Hoje').first);
    await tester.pumpAndSettle();
    expect(find.text('dezembro de 2026'), findsWidgets);
    expect(find.byKey(const Key('month-go-today')), findsNothing);
  });

  testWidgets('aba Mês atual mostra apenas realizado e zera meses futuros', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();
    expect(find.text('Salário'), findsOneWidget);
    expect(find.text('Aluguel'), findsOneWidget);
    expect(find.text('Condomínio e Energia'), findsNothing);
    expect(find.textContaining('Executado'), findsWidgets);
    expect(find.byType(Dismissible), findsNothing);
    expect(find.textContaining('Adicionar'), findsNothing);

    await tester.tap(find.byTooltip('Próximo mês').first);
    await tester.pumpAndSettle();
    expect(find.text('Salário'), findsNothing);
    expect(find.text('Aluguel'), findsNothing);
    expect(
      find.textContaining('Meses futuros ficam zerados aqui'),
      findsWidgets,
    );
  });

  testWidgets('Mês base mostra seções anuais e Sobra para investir em verde', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mês base'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('base-annual-expenses')), findsOneWidget);
    expect(find.byKey(const Key('base-annual-incomes')), findsOneWidget);
    expect(find.text('Despesas anuais'), findsOneWidget);
    expect(find.text('Receitas anuais'), findsOneWidget);
    expect(find.text('Sobra para investir'), findsOneWidget);
    final surplusText = tester.widget<Text>(find.text('R\$ 2.350,00'));
    expect(surplusText.style?.color, AppPalette.positiveDark);
  });

  testWidgets('Investimentos exibe Hoje no AppBar e valor estimado no futuro', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Investimentos'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('investment-estimated-badge')), findsNothing);
    final todayBalance = tester.widget<Text>(
      find.byKey(const Key('investment-balance')),
    ).data;

    await tester.tap(find.byTooltip('Próximo mês').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('month-go-today')), findsOneWidget);
    expect(find.byKey(const Key('investment-estimated-badge')), findsOneWidget);
    final futureBalance = tester.widget<Text>(
      find.byKey(const Key('investment-balance')),
    ).data;
    expect(futureBalance, isNot(todayBalance));

    await tester.tap(find.byKey(const Key('month-go-today')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('investment-estimated-badge')), findsNothing);
  });

  testWidgets('Configurações não exibe seção de Relatórios', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    expect(find.text('Relatórios'), findsNothing);
  });

  testWidgets('EntryTile exibe nota da IA quando presente', (tester) async {
    const entry = MonthEntry(
      monthKey: dec,
      kind: EntryKind.expense,
      source: EntrySource.recurring,
      name: 'Josiane',
      baseCents: 200000,
      plannedCents: 200000,
      actualCents: 100000,
      status: EntryStatus.done,
      note: 'Pago R\$ 1.000 em 05/12 (previsto R\$ 2.000)',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(body: EntryTile(entry: entry, realizedOnly: true)),
      ),
    );
    expect(find.text('Josiane'), findsOneWidget);
    expect(
      find.text('Pago R\$ 1.000 em 05/12 (previsto R\$ 2.000)'),
      findsOneWidget,
    );
  });
}
