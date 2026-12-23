import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/design_system/design_system.dart';
import 'package:carteira_educada/domain/models/ai_models.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:carteira_educada/features/settings/store/ui_preferences_store.dart';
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

  Finder inside(String key, Finder matching) =>
      find.descendant(of: find.byKey(Key(key)), matching: matching);

  testWidgets('Mês atual mostra o realizado, o que falta e o Saldo atual', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();

    Finder tile(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(FlowTile));
    Finder inTile(String name, Finder matching) =>
        find.descendant(of: tile(name), matching: matching);

    expect(inTile('Aluguel', find.textContaining('Executado')), findsOneWidget);
    expect(
      inTile('Aluguel', find.byIcon(Icons.check_circle_rounded)),
      findsOneWidget,
    );
    // Fixa pendente do Mês base: aparece sem check e sem "Executado".
    const pending = 'Condomínio e Energia';
    expect(inTile(pending, find.textContaining('A pagar')), findsOneWidget);
    expect(inTile(pending, find.textContaining('Executado')), findsNothing);
    expect(
      inTile(pending, find.byIcon(Icons.check_circle_rounded)),
      findsNothing,
    );
    // Cartões aparecem consolidados numa única linha pela soma das metas.
    expect(find.text('Nubank •1234'), findsNothing);
    expect(find.text('Itaú Black •8899'), findsNothing);
    expect(find.byType(CardsTile), findsOneWidget);
    expect(find.text('Cartões de crédito'), findsOneWidget);
    expect(
      inTile('Cartões de crédito', find.text(r'R$ 4.000,00')),
      findsOneWidget,
    );
    expect(
      inTile('Cartões de crédito', find.byIcon(Icons.check_circle_rounded)),
      findsNothing,
    );
    expect(
      inTile(
        'Cartões de crédito',
        find.text(r'Soma das metas · gasto atual R$ 2.565,00'),
      ),
      findsOneWidget,
    );

    expect(find.text(r'R$ 7.150,00'), findsOneWidget); // esperadas
    expect(
      inside('month-current-balance', find.text(r'R$ 6.920,00')),
      findsOneWidget,
    );
    expect(find.byType(Dismissible), findsNothing);
    expect(find.textContaining('Adicionar'), findsNothing);

    // Mês anterior: todas as faturas pagas.
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.pumpAndSettle();
    expect(find.text('Nubank •1234'), findsNothing);
    expect(find.text('Cartões de crédito'), findsOneWidget);
    expect(
      inTile('Cartões de crédito', find.text(r'R$ 3.470,00')),
      findsOneWidget,
    );
    expect(
      inTile('Cartões de crédito', find.text('Executado')),
      findsOneWidget,
    );
    expect(
      inTile('Cartões de crédito', find.byIcon(Icons.check_circle_rounded)),
      findsOneWidget,
    );

    await tester.tap(find.text('Hoje').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Próximo mês').first);
    await tester.pumpAndSettle();
    expect(inTile('Salário', find.textContaining('A receber')), findsOneWidget);
    expect(find.textContaining('Executado'), findsNothing);
    expect(
      inside('month-current-balance', find.text(r'R$ 0,00')),
      findsOneWidget,
    );
  });

  testWidgets('avulsas são uma linha só e cada despesa abre o detalhamento', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();

    Future<void> open(String name) async {
      await tester.ensureVisible(find.text(name));
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    // No Mês atual só aparece a linha única, com a soma.
    expect(find.text('Conserto do chuveiro'), findsNothing);
    final tile = find.byKey(const Key('one-off-expenses-tile'));
    expect(tile, findsOneWidget);
    expect(
      find.descendant(of: tile, matching: find.text('1 paga')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text(r'R$ 180,00')),
      findsOneWidget,
    );

    await open('Despesas avulsas');
    expect(find.text('2 pagamentos feitos'), findsOneWidget);
    expect(find.text(r'R$ 300,00'), findsOneWidget);
    expect(find.text('Conserto do chuveiro'), findsOneWidget);
    expect(find.text('Pago em 08/12/2026 · Moradia'), findsOneWidget);
    expect(find.text('Presente de aniversário'), findsOneWidget);
    expect(find.text('Pago em 18/11/2026 · Lazer'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await open('Aluguel');
    expect(find.text('2 pagamentos feitos'), findsOneWidget);
    expect(find.text('Pago em 05/12/2026 · Moradia'), findsOneWidget);
    expect(find.text('Pago em 05/11/2026'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await open('Condomínio e Energia');
    expect(find.text('1 pagamento feito'), findsOneWidget);
    expect(find.text('A pagar · Moradia'), findsOneWidget);
    expect(find.text('Pago · Dia não informado'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await open('Cartões de crédito');
    expect(find.text('2 pagamentos feitos'), findsOneWidget);
    expect(find.text('Pago em 12/11/2026'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Receita não abre.
    await tester.tap(find.text('Salário'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment-history-summary')), findsNothing);
  });

  testWidgets('Mês base não mostra anuais e a Sobra para investir é verde', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mês base'));
    await tester.pumpAndSettle();
    expect(find.textContaining('anuais'), findsNothing);
    expect(find.text('IPVA'), findsNothing);
    expect(find.text('Sobra para investir'), findsOneWidget);
    expect(find.text('Despesas fixas + cartões'), findsOneWidget);
    expect(find.text('Nubank •1234'), findsNothing);
    expect(find.text('Itaú Black •8899'), findsNothing);
    final cardsRow = find.ancestor(
      of: find.text('Cartões de crédito'),
      matching: find.byType(ListTile),
    );
    expect(cardsRow, findsOneWidget);
    expect(
      find.descendant(of: cardsRow, matching: find.text(r'R$ 4.000,00')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: cardsRow,
        matching: find.text('Soma das metas de 2 cartões'),
      ),
      findsOneWidget,
    );
    final surplusText = tester.widget<Text>(find.text(r'R$ 2.350,00'));
    expect(surplusText.style?.color, AppPalette.positiveDark);
  });

  testWidgets('Início termina com a previsão de depósito ou saque', (
    tester,
  ) async {
    await pumpApp(tester);
    final prefs = getIt<UiPreferencesStore>();
    for (final layout in AppLayoutPreset.values) {
      await prefs.setLayoutPreset(layout);
      await tester.pumpAndSettle();
      final list = tester.widget<ListView>(
        find.byKey(Key('home-mode-${layout.name}')),
      );
      final children =
          (list.childrenDelegate as SliverChildListDelegate).children;
      await tester.dragUntilVisible(
        find.byKey(const Key('home-month-summary')),
        find.byKey(Key('home-mode-${layout.name}')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byWidget(children.last),
          matching: find.byKey(const Key('home-month-summary')),
        ),
        findsOneWidget,
        reason: layout.name,
      );
    }
    expect(
      inside('home-investment-forecast', find.textContaining('Depósito')),
      findsOneWidget,
    );
    expect(
      inside('home-investment-forecast', find.text(r'R$ 2.170,00')),
      findsOneWidget,
    );
  });

  testWidgets('Investimentos separa o valor investido do projetado', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Investimentos'));
    await tester.pumpAndSettle();
    String textOf(String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;

    expect(textOf('investment-balance'), r'R$ 20.500,00');
    expect(find.text('Informado em dezembro de 2026'), findsOneWidget);
    expect(find.text('Nubank'), findsOneWidget);
    expect(find.byKey(const Key('investment-projected-card')), findsNothing);

    // No futuro, o investido continua o de hoje e a projeção vem à parte.
    await tester.tap(find.byTooltip('Próximo mês').first);
    await tester.pumpAndSettle();
    expect(textOf('investment-balance'), r'R$ 20.500,00');
    expect(textOf('investment-projected'), r'R$ 22.850,00');

    await tester.tap(find.byKey(const Key('month-go-today')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('investment-projected-card')), findsNothing);

    await tester.dragUntilVisible(
      find.byKey(const Key('investment-history')),
      find.byType(ListView),
      const Offset(0, -300),
    );
    expect(
      inside('investment-history', find.text(r'R$ 18.100,00')),
      findsOneWidget,
    );
  });

  // A fonte dos testes é quase duas vezes mais larga que a do app, então isto
  // equivale a uma fonte bem grande no celular.
  testWidgets('telas não estouram em 360 px com fonte grande', (tester) async {
    await pumpApp(tester);
    tester.view.physicalSize = const Size(720, 1600);
    await tester.pumpAndSettle();
    for (final tab in ['Mês atual', 'Investimentos', 'Início']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      final scrollable = find.byType(Scrollable).first;
      for (var i = 0; i < 6; i++) {
        await tester.drag(scrollable, const Offset(0, -500));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull, reason: tab);
    }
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
        home: const Scaffold(body: EntryTile(entry: entry)),
      ),
    );
    expect(find.text('Josiane'), findsOneWidget);
    expect(
      find.text('Pago R\$ 1.000 em 05/12 (previsto R\$ 2.000)'),
      findsOneWidget,
    );
  });

  testWidgets('CardsTile mostra progresso quando só parte das faturas está paga', (
    tester,
  ) async {
    final summary = MonthSummary.of(const [
      MonthEntry(
        monthKey: dec,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 1,
        name: 'Nubank •1234',
        baseCents: 250000,
        plannedCents: 250000,
        actualCents: 200000,
        goalCents: 250000,
        status: EntryStatus.done,
      ),
      MonthEntry(
        monthKey: dec,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 2,
        name: 'Itaú Black •8899',
        baseCents: 150000,
        plannedCents: 150000,
        actualCents: 50000,
        goalCents: 150000,
        status: EntryStatus.pending,
      ),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(body: CardsTile(summary: summary)),
      ),
    );
    expect(find.text('Cartões de crédito'), findsOneWidget);
    expect(find.text(r'R$ 4.000,00'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    expect(
      find.text(r'Soma das metas · gasto atual R$ 2.500,00 · 1 de 2 faturas pagas'),
      findsOneWidget,
    );
  });
}
