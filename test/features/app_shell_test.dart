import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/platform/ai_launcher.dart';
import 'package:carteira_educada/data/repositories/demo_finance_data_source.dart';
import 'package:carteira_educada/design_system/design_system.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/ai_connect_links.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:carteira_educada/domain/models/home_analyzers.dart';
import 'package:carteira_educada/domain/rules/card_banks.dart';
import 'package:carteira_educada/features/home/store/month_store.dart';
import 'package:carteira_educada/features/settings/store/ui_preferences_store.dart';
import 'package:carteira_educada/features/shared/widgets/entry_tile.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const dec = MonthKey(2026, 12);

class _FakeAiLauncher implements AiLauncher {
  final opened = <Uri>[];

  @override
  Future<bool> openUrl(Uri uri, {AiAppTarget? target}) async {
    opened.add(uri);
    return true;
  }
}

Future<void> pumpApp(WidgetTester tester, {AiLauncher? launcher}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await setupDependencies(
      useDemo: true,
      dataSource: DemoFinanceDataSource(
        today: () => dec,
        now: () => DateTime(2026, 12, 10, 12),
      ),
      aiLauncher: launcher,
      today: () => dec,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpWidget(const CarteiraEducadaApp());
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets(
    'cinco abas em português no modo demonstração, abrindo no Início',
    (tester) async {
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
      // Início fala de agora: sem mês, sem setas e sem "Hoje".
      expect(find.text('dezembro de 2026'), findsNothing);
      expect(find.byTooltip('Próximo mês'), findsNothing);
      expect(find.byKey(const Key('month-go-today')), findsNothing);
      // Tag de relatório removida e bolinha dos cartões removida.
      expect(find.byKey(const Key('active-report')), findsNothing);
      expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNothing);
    },
  );

  testWidgets('setas navegam entre meses e "Hoje" no AppBar volta', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();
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
    // Uma linha por banco, com o valor real da fatura e sem meta.
    expect(inTile('Nubank', find.text(r'R$ 1.945,00')), findsOneWidget);
    expect(inTile('Itaú', find.text(r'R$ 620,00')), findsOneWidget);
    expect(inTile('Itaú', find.text('Em aberto')), findsOneWidget);
    expect(find.textContaining(RegExp('[Mm]eta')), findsNothing);
    expect(find.text(r'R$ 4.000,00'), findsNothing);

    // Esperado: R$ 3.150 do caixa + R$ 2.565 de faturas reais.
    expect(find.text(r'R$ 5.715,00'), findsOneWidget);
    expect(find.text('Previsto no Mês base'), findsNWidgets(2));
    expect(find.text('Fora do Mês base'), findsNWidgets(2));
    expect(
      inside('month-current-balance', find.text(r'R$ 7.485,00')),
      findsOneWidget,
    );
    expect(find.byType(Dismissible), findsNothing);
    expect(find.textContaining('Adicionar'), findsNothing);

    // Mês anterior: todas as faturas pagas.
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.pumpAndSettle();
    expect(inTile('Nubank', find.text(r'R$ 2.290,00')), findsOneWidget);
    expect(inTile('Nubank', find.text('Executado')), findsOneWidget);
    expect(
      inTile('Itaú', find.byIcon(Icons.check_circle_rounded)),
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
      find.descendant(of: tile, matching: find.text('2 pagas')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text(r'R$ 265,00')),
      findsOneWidget,
    );

    await open('Despesas avulsas');
    expect(find.text('4 pagamentos feitos'), findsOneWidget);
    expect(find.text(r'R$ 475,00'), findsOneWidget);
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

    await open('Nubank');
    expect(find.text('1 pagamento feito'), findsOneWidget);
    expect(find.text('Em aberto'), findsOneWidget);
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

  Finder card(HomeAnalyzer a) => find.byKey(Key('analyzer-card-${a.name}'));
  Finder inCard(HomeAnalyzer a, String text) =>
      find.descendant(of: card(a), matching: find.textContaining(text));

  Future<void> showCard(WidgetTester tester, HomeAnalyzer a) async {
    await tester.scrollUntilVisible(
      card(a),
      200,
      scrollable: find.descendant(
        of: find.byKey(const Key('home-analyzers')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Início lista os analisadores na ordem, cada um com a leitura', (
    tester,
  ) async {
    await pumpApp(tester);
    const readings = {
      HomeAnalyzer.momentQuestion: r'Entrou R$ 650,00 fora do Mês base',
      HomeAnalyzer.spendable: r'R$ 1.170,00',
      HomeAnalyzer.dailySpendable: r'R$ 53,18 por dia',
      HomeAnalyzer.incomes: r'R$ 10.150,00 recebidos',
      HomeAnalyzer.cards: r'R$ 2.565,00 gastos',
      HomeAnalyzer.bills: 'vence em 10 dias',
      HomeAnalyzer.oneOffs: r'R$ 265,00',
      HomeAnalyzer.categories: 'Moradia',
      HomeAnalyzer.extraIncome: 'Venda da bicicleta',
      HomeAnalyzer.toInvest: r'R$ 2.735,00',
      HomeAnalyzer.monthComparison: 'a menos',
      HomeAnalyzer.recurringSpends: 'Farmácia',
      HomeAnalyzer.monthPace: 'Faltariam',
      HomeAnalyzer.aiInsights: 'Cartão Nubank em 78% da meta',
    };
    expect(readings.keys, HomeAnalyzer.values);
    for (final MapEntry(key: analyzer, value: text) in readings.entries) {
      await showCard(tester, analyzer);
      expect(inCard(analyzer, text), findsOneWidget, reason: analyzer.name);
    }
  });

  testWidgets('cada analisador abre a sua página, com o botão da IA', (
    tester,
  ) async {
    await pumpApp(tester);
    for (final analyzer in HomeAnalyzer.values) {
      await showCard(tester, analyzer);
      await tester.tap(inCard(analyzer, analyzer.label).first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(Key('analyzer-page-${analyzer.name}')),
        findsOneWidget,
        reason: analyzer.name,
      );
      expect(find.byKey(const Key('organize-with-ai')), findsOneWidget);
      expect(
        find.byTooltip('Mês anterior'),
        const {
              HomeAnalyzer.incomes,
              HomeAnalyzer.cards,
              HomeAnalyzer.bills,
              HomeAnalyzer.oneOffs,
              HomeAnalyzer.categories,
            }.contains(analyzer)
            ? findsOneWidget
            : findsNothing,
        reason: analyzer.name,
      );
      expect(tester.takeException(), isNull, reason: analyzer.name);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('mês da página não muda o das abas e vai no pedido à IA', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final launcher = _FakeAiLauncher();
    await pumpApp(tester, launcher: launcher);
    await showCard(tester, HomeAnalyzer.incomes);
    await tester.tap(card(HomeAnalyzer.incomes));
    await tester.pumpAndSettle();
    expect(find.text('Venda da bicicleta'), findsOneWidget);
    await tester.tap(find.byTooltip('Mês anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Venda da bicicleta'), findsNothing);
    expect(getIt<MonthStore>().selectedMonth.value, dec);

    await tester.tap(find.byKey(const Key('organize-with-ai')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('organize-claude')));
    await tester.pumpAndSettle();
    final prompt = launcher.opened.single.queryParameters['q']!;
    expect(prompt, contains('2026-11'));
    expect(prompt, isNot(contains(r'R$')));
  });

  testWidgets('esconder, desfazer, dispensar a pergunta e restaurar', (
    tester,
  ) async {
    await pumpApp(tester);
    final prefs = getIt<UiPreferencesStore>();

    await tester.tap(find.byKey(const Key('hide-spendable')));
    await tester.pumpAndSettle();
    expect(card(HomeAnalyzer.spendable), findsNothing);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(card(HomeAnalyzer.spendable), findsOneWidget);

    await tester.tap(find.byKey(const Key('dismiss-question')));
    await tester.pumpAndSettle();
    expect(card(HomeAnalyzer.momentQuestion), findsNothing);

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-analyzers')));
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('drag-momentQuestion'))),
    );
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, 20));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await tester.pumpAndSettle();
    final order = prefs.preferences.value.homeAnalyzers.order;
    expect(order.first, HomeAnalyzer.spendable);
    expect(order.toSet(), HomeAnalyzer.values.toSet());

    await tester.tap(find.byKey(const Key('toggle-spendable')));
    await tester.pumpAndSettle();
    expect(prefs.preferences.value.homeAnalyzers.hidden, {
      HomeAnalyzer.spendable,
    });
    await tester.tap(find.byKey(const Key('restore-analyzers')));
    await tester.pumpAndSettle();
    expect(prefs.preferences.value.homeAnalyzers.visible, HomeAnalyzer.values);
  });

  testWidgets('tudo escondido ainda deixa o caminho para escolher', (
    tester,
  ) async {
    await pumpApp(tester);
    final prefs = getIt<UiPreferencesStore>();
    for (final a in HomeAnalyzer.values) {
      await prefs.setAnalyzerHidden(a, hide: true);
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-edit-analyzers')), findsOneWidget);
    expect(find.byKey(const Key('connect-ai-from-home')), findsNothing);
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

  testWidgets('conta já paga adiantado aparece com o mês e valor zero', (
    tester,
  ) async {
    const entry = MonthEntry(
      monthKey: MonthKey(2027, 1),
      kind: EntryKind.expense,
      source: EntrySource.recurring,
      sourceId: 1,
      name: 'Internet',
      baseCents: 9900,
      plannedCents: 9900,
      status: EntryStatus.skipped,
      paidInMonthKey: dec,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(body: EntryTile(entry: entry)),
      ),
    );
    expect(find.text('Já paga em dezembro de 2026'), findsOneWidget);
    expect(find.text(r'R$ 0,00'), findsOneWidget);
  });

  testWidgets('receita recebida em partes mostra o que entrou, sem check', (
    tester,
  ) async {
    const entry = MonthEntry(
      monthKey: MonthKey(2026, 12),
      kind: EntryKind.income,
      source: EntrySource.recurring,
      sourceId: 1,
      name: 'Salário',
      baseCents: 200000,
      plannedCents: 200000,
      parts: [EntryPart(cents: 50000), EntryPart(cents: 30000)],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: EntryTile(entry: entry)),
      ),
    );
    expect(find.text(r'Recebido R$ 800,00 de R$ 2.000,00'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
  });

  testWidgets('fatura do banco mostra quando só parte dos cartões está paga', (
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
        home: Scaffold(
          body: BankInvoiceTile(
            invoice: groupByBank(summary.cards, (_) => 'Banco').single,
          ),
        ),
      ),
    );
    expect(find.text('Banco'), findsOneWidget);
    expect(find.text(r'R$ 2.500,00'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    expect(find.text('Em aberto · 2 cartões · 1 de 2 pagas'), findsOneWidget);
  });
}
