import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/backup/backup_io.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/home/store/month_store.dart';
import 'package:carteira_educada/features/investments/store/investment_store.dart';
import 'package:carteira_educada/features/onboarding/screens/onboarding_screen.dart';
import 'package:carteira_educada/features/settings/store/base_store.dart';
import 'package:carteira_educada/features/shared/widgets/entry_tile.dart';
import 'package:carteira_educada/features/shared/widgets/form_fields.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);

class _FakeBackupIO implements BackupIO {
  String? lastSharedFileName;
  String? lastSharedJson;
  PickedBackup? nextPicked;
  bool shareReturnsTrue = true;

  @override
  Future<String> writeTempBackupFile({
    required String fileName,
    required String jsonContent,
  }) async => '/tmp/$fileName';

  @override
  Future<bool> shareBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    lastSharedFileName = fileName;
    lastSharedJson = jsonContent;
    return shareReturnsTrue;
  }

  @override
  Future<PickedBackup?> pickBackupFile() async => nextPicked;
}

Future<void> _setPhoneSize(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> _pumpWithSeed(
  WidgetTester tester, {
  BackupIO? backupIO,
  DateTime? now,
  int initialInvestmentCents = 1000000,
  bool completeOnboarding = true,
  MonthKey? firstMonth,
}) async {
  await _setPhoneSize(tester);
  final fixedNow = now ?? DateTime(2026, 12, 15);
  await tester.runAsync(() async {
    await setupDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      today: () => dec,
      now: () => fixedNow,
      backupIO: backupIO,
      selicFetcher: () async => 1450,
    );
    final base = getIt<BaseStore>();
    if (completeOnboarding) {
      await base.completeOnboarding(
        initialInvestmentCents: initialInvestmentCents,
        cards: const [
          CreditCard(
            id: -1,
            nickname: 'Roxinho',
            lastDigits: '1234',
            goalCents: 100000,
          ),
        ],
        recurring: const [
          RecurringItem(
            id: 0,
            kind: FlowKind.income,
            name: 'Salário',
            amountCents: 500000,
          ),
          RecurringItem(
            id: 0,
            kind: FlowKind.expense,
            name: 'Aluguel',
            amountCents: 200000,
          ),
          RecurringItem(
            id: 0,
            kind: FlowKind.expense,
            name: 'Streaming',
            amountCents: 5000,
            paidWithCardId: -1,
          ),
        ],
      );
      if (firstMonth != null) {
        await base.setInitialInvestment(initialInvestmentCents, firstMonth);
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
  });
  await tester.pumpWidget(const CarteiraEducadaApp());
  await tester.pumpAndSettle();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  tearDown(() => getIt.reset());

  testWidgets('onboarding pede só o investido e o Início convida a cadastrar metas', (
    tester,
  ) async {
    await _pumpWithSeed(tester, completeOnboarding: false);

    expect(find.byType(TextFormField), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('onboarding-initial')),
      '1000000',
    );
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('onboarding-finish')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    // Entrou no app, no mês atual e sem cartões.
    expect(find.text('Resumo do mês'), findsOneWidget);
    expect(find.text('dezembro de 2026'), findsWidgets);
    expect(
      getIt<BaseStore>().settings.value.initialInvestmentCents,
      1000000,
    );
    expect(getIt<BaseStore>().settings.value.firstMonth, dec);
    expect(find.byKey(const Key('goals-total')), findsNothing);

    // O estado vazio leva ao Mês base, onde o cartão é cadastrado.
    await tester.tap(find.byKey(const Key('register-goals')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-card')));
    await tester.pumpAndSettle();
    expect(find.text('Novo cartão'), findsOneWidget);
    expect(find.textContaining('0/'), findsNothing);
    await tester.enterText(find.byKey(const Key('card-name')), 'Roxinho');
    await tester.enterText(find.byKey(const Key('card-goal')), '100000');
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('card-save')));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Início').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-goals')), findsNothing);
    expect(find.byKey(const Key('goals-total')), findsOneWidget);
    expect(find.text('R\$ 0,00 de R\$ 1.000,00'), findsNWidgets(2));
  });

  testWidgets('Início: barra geral no topo, uma por cartão e alerta acima da meta', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    await tester.runAsync(() async {
      // Mais de 5 cartões: não há limite.
      for (var i = 1; i <= 5; i++) {
        await getIt<BaseStore>().saveCard(
          CreditCard(
            id: 0,
            nickname: 'Extra $i',
            goalCents: 20000,
          ),
          applyFrom: dec,
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final store = getIt<MonthStore>();
      final card = store.summary.value.cards.firstWhere(
        (c) => c.entry.name.startsWith('Roxinho'),
      );
      await store.setCardActual(card.entry, 120000);
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pumpAndSettle();

    // Geral: 1.200 de 2.000 (60%). Roxinho: 1.200 de 1.000 (120%).
    expect(find.byType(LinearProgressIndicator), findsNWidgets(7));
    expect(find.text('R\$ 1.200,00 de R\$ 2.000,00'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('120%'), findsOneWidget);
    expect(find.text('passou R\$ 200,00'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('goals-total'))).dy,
      lessThan(tester.getTopLeft(find.text('Resumo do mês')).dy),
    );
  });

  testWidgets('Início: despesas e receitas só com o valor, e o resumo embaixo', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    int value(String label) =>
        tester.widget<ValueRow>(find.widgetWithText(ValueRow, label)).cents;

    // Só o aluguel: a fatura não é despesa, e o streaming já está nela.
    expect(value('Despesas gerais'), 200000);
    expect(value('Receitas totais'), 500000);
    // Só as metas e o resumo expandem.
    expect(find.byType(ExpansionTile), findsNWidgets(2));
    await tester.tap(find.text('Despesas gerais'));
    await tester.tap(find.text('Receitas totais'));
    await tester.pumpAndSettle();
    expect(find.text('Aluguel'), findsNothing);
    expect(find.text('Salário'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Receitas totais')).dy,
      lessThan(tester.getTopLeft(find.text('Resumo do mês')).dy),
    );

    await tester.tap(find.text('Resumo do mês'));
    await tester.pumpAndSettle();
    expect(value('Gasto previsto'), 300000);
    expect(value('• Despesas'), 200000);
    expect(value('• Faturas dos cartões'), 100000);
  });

  testWidgets('Início: o círculo ao lado do cartão marca e desmarca a fatura como paga', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    Future<void> tapAndWait(Finder finder) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
    }

    await tapAndWait(find.byTooltip('Marcar fatura como paga'));
    expect(find.text('Roxinho •1234 · paga'), findsOneWidget);
    await tapAndWait(find.byTooltip('Desfazer pagamento da fatura'));
    expect(find.text('Roxinho •1234'), findsOneWidget);
  });

  testWidgets('Início: fatura atualizada, paga, desfeita, removida e de volta', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    Future<void> tapAndWait(Finder finder) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
    }

    int invested() =>
        getIt<InvestmentStore>().ledger.value.balanceAtEndOf(dec);
    expect(invested(), 1000000);

    await tapAndWait(find.text('Roxinho •1234'));
    await tester.enterText(find.byKey(const Key('card-actual-field')), '35000');
    await tapAndWait(find.byKey(const Key('card-save-actual')));
    expect(find.text('35%'), findsNWidgets(2));
    // Receita 5.000 − 350 gastos. Em aberto, não muda o valor investido.
    expect(find.text('R\$ 4.650,00'), findsOneWidget);
    expect(invested(), 1000000);

    await tapAndWait(find.text('Roxinho •1234'));
    await tapAndWait(find.byKey(const Key('card-confirm-paid')));
    expect(find.text('Roxinho •1234 · paga'), findsOneWidget);
    expect(invested(), 965000);

    await tapAndWait(find.text('Roxinho •1234 · paga'));
    await tapAndWait(find.byKey(const Key('card-undo-paid')));
    expect(find.text('Roxinho •1234'), findsOneWidget);
    expect(invested(), 1000000);

    // Removida, continua no Início para poder voltar.
    await tapAndWait(find.text('Roxinho •1234'));
    await tapAndWait(find.byKey(const Key('entry-remove')));
    expect(find.text('Removida deste mês'), findsOneWidget);
    await tapAndWait(find.text('Roxinho •1234'));
    await tapAndWait(find.byKey(const Key('entry-restore')));
    expect(find.text('Removida deste mês'), findsNothing);
  });

  /// Total no cabeçalho de uma seção.
  int sectionTotal(WidgetTester tester, String title) => tester
      .widget<CollapsibleSection>(
        find.widgetWithText(CollapsibleSection, title),
      )
      .totalCents;

  testWidgets('Mês atual: só as quatro seções, sem cartões, e elas recolhem', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widgetList<CollapsibleSection>(find.byType(CollapsibleSection))
          .map((s) => (s.title, s.totalCents)),
      [
        ('Receitas previstas', 500000),
        ('Receitas avulsas', 0),
        ('Despesas previstas', 200000),
        ('Despesas avulsas', 0),
      ],
    );
    expect(find.byType(TotalsStrip), findsNothing);
    // Um total para receitas e outro para despesas, sem as faturas.
    expect(
      tester
          .widgetList<TotalCard>(find.byType(TotalCard))
          .map((c) => (c.label, c.cents)),
      [('Receitas totais', 500000), ('Despesas gerais', 200000)],
    );
    // Nem o cartão, nem o que é pago nele, nem a opção de pagar com ele.
    final cardText = find.textContaining(
      RegExp('cart(ão|ões)|fatura|Roxinho|Streaming', caseSensitive: false),
    );
    expect(cardText, findsNothing);
    await tester.tap(find.text('Adicionar despesa avulsa'));
    await tester.pumpAndSettle();
    expect(find.text('Despesa avulsa'), findsOneWidget);
    expect(cardText, findsNothing);
    // Sem campo de dia: só descrição e valor.
    expect(find.text('Dia'), findsNothing);
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Recolhida, a seção mantém o total e esconde os itens.
    await tester.tap(find.text('Despesas previstas'));
    await tester.pumpAndSettle();
    expect(find.text('Aluguel'), findsNothing);
    expect(sectionTotal(tester, 'Despesas previstas'), 200000);

    // Continua recolhida ao trocar de mês e volta ao expandir.
    getIt<MonthStore>().goNext();
    await tester.pumpAndSettle();
    expect(find.text('Aluguel'), findsNothing);
    await tester.tap(find.text('Despesas previstas'));
    await tester.pumpAndSettle();
    expect(find.text('Aluguel'), findsOneWidget);
  });

  testWidgets('Mês base: total de cada seção, que recolhe e expande', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    await tester.tap(find.text('Mês base'));
    await tester.pumpAndSettle();

    expect(sectionTotal(tester, 'Cartões'), 100000);
    // Sem o streaming, que já está na fatura.
    expect(sectionTotal(tester, 'Despesas fixas'), 200000);
    expect(sectionTotal(tester, 'Receitas fixas'), 500000);
    // A meta de investimento não é digitada: é a sobra, calculada.
    expect(find.text('Sobra para investir'), findsOneWidget);
    expect(find.textContaining('Meta de investimento'), findsNothing);
    expect(find.byKey(const Key('monthly-goal')), findsNothing);

    for (final (title, item) in [
      ('Cartões', 'Roxinho •1234'),
      ('Despesas fixas', 'Aluguel'),
      ('Receitas fixas', 'Salário'),
    ]) {
      final header = find.descendant(
        of: find.widgetWithText(CollapsibleSection, title),
        matching: find.text(title),
      );
      expect(find.text(item), findsOneWidget);
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(find.text(item), findsNothing, reason: title);
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(find.text(item), findsOneWidget, reason: title);
    }
  });

  testWidgets('Mês atual: deslizar ou tocar no ícone marca como executado', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();
    for (final title in [
      'Receitas previstas',
      'Receitas avulsas',
      'Despesas previstas',
      'Despesas avulsas',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    await tester.drag(find.byType(Dismissible).first, const Offset(500, 0));
    await settle();
    expect(find.textContaining('Executado'), findsOneWidget);

    await tester.tap(find.byTooltip('Marcar como executado').last);
    await settle();
    expect(find.textContaining('Executado'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Desfazer execução').last);
    await settle();
    expect(find.textContaining('Executado'), findsOneWidget);
  });

  testWidgets('Mês atual: avulsa lançada, editada e excluída; prevista removida e de volta', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    Future<void> tapAndWait(Finder finder) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pumpAndSettle();
    }

    await tapAndWait(find.text('Mês atual'));
    await tapAndWait(find.text('Adicionar despesa avulsa'));
    await tester.enterText(find.byKey(const Key('oneoff-name')), 'Presente');
    await tester.enterText(find.byType(MoneyField), '12000');
    await tapAndWait(find.byKey(const Key('oneoff-save')));
    final store = getIt<MonthStore>();
    MonthEntry entry(String name) =>
        store.entries.value.singleWhere((e) => e.name == name);
    expect(entry('Presente').isDone, isTrue);

    await tapAndWait(find.text('Presente'));
    await tester.enterText(find.byKey(const Key('entry-value')), '15000');
    await tapAndWait(find.byKey(const Key('entry-save')));
    expect(entry('Presente').valueCents, 15000);
    await tapAndWait(find.text('Presente'));
    await tapAndWait(find.byKey(const Key('entry-remove')));
    expect(find.text('Presente'), findsNothing);

    await tapAndWait(find.text('Aluguel'));
    await tapAndWait(find.byKey(const Key('entry-remove')));
    expect(entry('Aluguel').isSkipped, isTrue);
    await tapAndWait(find.text('Aluguel'));
    await tapAndWait(find.byKey(const Key('entry-restore')));
    expect(entry('Aluguel').isSkipped, isFalse);
  });

  testWidgets('ajustar um valor do mês base pergunta se o mês base também muda', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    Future<void> tapAndWait(Finder finder) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pumpAndSettle();
    }

    final store = getIt<MonthStore>();
    MonthEntry rent() =>
        store.entries.value.singleWhere((e) => e.name == 'Aluguel');
    final base = rent().baseCents;

    await tapAndWait(find.text('Mês atual'));
    await tapAndWait(find.text('Aluguel'));
    await tester.enterText(find.byKey(const Key('entry-value')), '999900');
    await tapAndWait(find.byKey(const Key('entry-save')));
    expect(find.text('Mudar também o mês base?'), findsOneWidget);

    // "Só neste mês": ajusta e o mês base fica como estava.
    await tapAndWait(find.byKey(const Key('base-change-only-month')));
    expect(rent().forecastCents, 999900);
    expect(rent().baseCents, base);

    // Valor igual ao que já está: não pergunta de novo.
    await tapAndWait(find.text('Aluguel'));
    await tapAndWait(find.byKey(const Key('entry-save')));
    expect(find.text('Mudar também o mês base?'), findsNothing);
  });

  testWidgets('mover pagamento para o mês seguinte aparece lá com origem', (
    tester,
  ) async {
    await _pumpWithSeed(tester);

    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aluguel').last);
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('entry-move-next')));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();

    // Saiu de dezembro.
    expect(find.text('Aluguel'), findsNothing);

    // Vai para janeiro de 2027 e vê os dois Aluguéis (o atrasado de dez e o de jan).
    getIt<MonthStore>().goNext();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aluguel'), findsNWidgets(2));
    expect(find.textContaining('de dezembro de 2026'), findsOneWidget);
  });

  testWidgets('Mês base: editar com "aplicar a partir de" janeiro mantém dezembro', (
    tester,
  ) async {
    await _pumpWithSeed(tester);

    await tester.tap(find.text('Mês base').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salário').last);
    await tester.pumpAndSettle();

    // Troca o valor para R$ 6.000 e escolhe "janeiro de 2027".
    await tester.enterText(find.byKey(const Key('base-value')), '600000');
    await tester.tap(find.byKey(const Key('apply-from-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('janeiro de 2027').last);
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('base-save')));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();

    // Mês base mostra que muda em janeiro de 2027.
    expect(find.textContaining('muda em janeiro de 2027'), findsOneWidget);

    // Dezembro continua com R$ 5.000; janeiro já mostra R$ 6.000.
    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();
    expect(find.text('R\$ 5.000,00'), findsWidgets);

    getIt<MonthStore>().goNext();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
    expect(find.text('R\$ 6.000,00'), findsWidgets);

    // Mês passado, mês atual ou futuro: nunca há alerta de data passada.
    expect(find.textContaining('data passada'), findsNothing);
    getIt<MonthStore>().goPrevious();
    getIt<MonthStore>().goPrevious();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('data passada'), findsNothing);
    expect(find.textContaining(RegExp(r'\bdia \d')), findsNothing);
  });

  testWidgets('Investimentos: rendimento, prejuízo, projeção e Selic', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    Future<void> tapAndWait(Finder finder) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
    }

    String balance() =>
        tester.widget<Text>(find.byKey(const Key('investment-balance'))).data!;

    await tapAndWait(find.text('Investimentos').last);
    expect(balance(), 'R\$ 10.000,00');
    // Só valor investido, rendimento, prejuízo e projeção.
    expect(find.text('Rendimentos'), findsOneWidget);
    expect(find.text('Prejuízos'), findsOneWidget);
    expect(
      find.textContaining(RegExp('Receitas|Despesas|Faturas')),
      findsNothing,
    );
    // A projeção investe a sobra do Mês base (5.000 − 1.000 − 2.000).
    expect(
      find.textContaining('Investindo R\$ 2.000,00 por mês'),
      findsOneWidget,
    );

    await tapAndWait(find.byKey(const Key('add-move')));
    await tester.enterText(find.byKey(const Key('move-value')), '25000');
    await tester.enterText(find.byKey(const Key('move-note')), 'CDB');
    await tapAndWait(find.byKey(const Key('move-save')));
    expect(balance(), 'R\$ 10.250,00');

    await tapAndWait(find.byKey(const Key('add-move')));
    await tapAndWait(find.text('Prejuízo'));
    await tester.enterText(find.byKey(const Key('move-value')), '100000');
    await tapAndWait(find.byKey(const Key('move-save')));
    expect(balance(), 'R\$ 9.250,00');

    await tapAndWait(find.byTooltip('Excluir').last);
    await tapAndWait(find.byKey(const Key('confirm-delete-move')));
    await tapAndWait(find.text('Investimentos').last);
    expect(balance(), 'R\$ 10.250,00');

    expect(find.text('13,75% ao ano'), findsOneWidget);
    expect(find.text('30 anos'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('update-selic')));
    await tapAndWait(find.byKey(const Key('update-selic')));
    expect(find.text('14,50% ao ano'), findsOneWidget);
    expect(find.text('Selic de 15/12/2026'), findsOneWidget);

    // Antes do valor inicial não há investimento, mas a navegação é livre.
    getIt<MonthStore>().goPrevious();
    await tester.pumpAndSettle();
    expect(find.textContaining('começa em dezembro de 2026'), findsOneWidget);
  });

  testWidgets('Configurações: valor inicial com mês e ano, e despesa anual', (
    tester,
  ) async {
    await _pumpWithSeed(tester);
    Future<void> tapAndWait(Finder finder) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
    }

    await tapAndWait(find.text('Configurações').last);
    await tapAndWait(find.byKey(const Key('initial-investment')));
    await tester.enterText(find.byKey(const Key('initial-field')), '500000');
    await tapAndWait(find.byKey(const Key('initial-month')));
    await tapAndWait(find.text('outubro').last);
    await tapAndWait(find.byKey(const Key('initial-save')));
    expect(find.text('No começo de outubro de 2026'), findsOneWidget);
    expect(find.text('R\$ 5.000,00'), findsOneWidget);

    await tapAndWait(find.byKey(const Key('add-annual-expense')));
    await tester.enterText(find.byKey(const Key('annual-name')), 'Seguro');
    await tester.enterText(find.byKey(const Key('annual-value')), '90000');
    await tapAndWait(find.text('Salvar'));
    expect(find.text('Seguro'), findsOneWidget);
    expect(
      getIt<MonthStore>().entries.value.map((e) => e.name),
      contains('Seguro'),
    );
  });

  testWidgets('relatórios: exportar, importar como novo, trocar e excluir', (
    tester,
  ) async {
    final fakeIO = _FakeBackupIO();
    await _pumpWithSeed(tester, backupIO: fakeIO);

    Future<void> tapAndWait(Finder finder) async {
      await tester.runAsync(() async {
        await tester.tap(finder);
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      // O que só começa depois de a tela fechar também precisa terminar.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
    }

    Finder homeReport(String name) => find.descendant(
      of: find.byKey(const Key('active-report'), skipOffstage: false),
      matching: find.text(name, skipOffstage: false),
      matchRoot: true,
      skipOffstage: false,
    );
    expect(homeReport('Relatório padrão'), findsOneWidget);

    await tester.tap(find.text('Configurações').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('backup-restore')),
      200,
    );
    await tapAndWait(find.byKey(const Key('backup-export')));
    expect(fakeIO.lastSharedFileName, 'Relatório padrão.json');
    expect(find.textContaining('Último backup: 15/12/2026'), findsOneWidget);

    // Arquivo inválido mostra o erro e não cria nada.
    fakeIO.nextPicked = (name: 'x.json', content: '{"invalido": true}');
    await tapAndWait(find.byKey(const Key('backup-restore')));
    expect(find.text('Arquivo inválido'), findsOneWidget);
    expect(find.text('Copiar para a IA'), findsOneWidget);
    await tapAndWait(find.text('OK'));
    expect(getIt<BaseStore>().reports.value, hasLength(1));

    // Cancelar no resumo também não cria nada.
    fakeIO.nextPicked = (
      name: 'Relatório padrão.json',
      content: fakeIO.lastSharedJson!,
    );
    await tapAndWait(find.byKey(const Key('backup-restore')));
    expect(find.text('Relatório padrão (2)'), findsOneWidget);
    await tapAndWait(find.text('Cancelar'));
    expect(getIt<BaseStore>().reports.value, hasLength(1));

    await tapAndWait(find.byKey(const Key('backup-restore')));
    await tapAndWait(find.byKey(const Key('confirm-import')));
    await tapAndWait(find.byKey(const Key('activate-report')));
    final imported = getIt<BaseStore>().activeReport.value!;
    expect(imported.name, 'Relatório padrão (2)');
    expect(homeReport('Relatório padrão (2)'), findsOneWidget);

    await tapAndWait(find.byKey(const Key('report-menu-1')));
    expect(find.text('Excluir'), findsOneWidget);
    await tapAndWait(find.text('Renomear'));
    await tester.enterText(find.byKey(const Key('report-name')), 'Casa');
    await tapAndWait(find.byKey(const Key('report-rename-save')));
    expect(find.text('Casa'), findsOneWidget);

    // Excluir o ativo passa para o outro.
    await tapAndWait(find.byKey(Key('report-menu-${imported.id}')));
    await tapAndWait(find.text('Excluir'));
    await tapAndWait(find.byKey(const Key('confirm-delete-report')));
    expect(getIt<BaseStore>().reports.value, hasLength(1));
    expect(homeReport('Casa'), findsOneWidget);

    // Excluir o único avisa que apaga tudo; cancelar não muda nada.
    await tapAndWait(find.byKey(const Key('report-menu-1')));
    await tapAndWait(find.text('Excluir'));
    expect(find.textContaining('Este é seu único relatório'), findsOneWidget);
    await tapAndWait(find.text('Cancelar'));
    expect(getIt<BaseStore>().activeReport.value!.name, 'Casa');

    // Confirmado, o app volta ao começo com um padrão vazio.
    await tapAndWait(find.byKey(const Key('report-menu-1')));
    await tapAndWait(find.text('Excluir'));
    await tapAndWait(find.text('Apagar tudo'));
    final fresh = getIt<BaseStore>().reports.value.single;
    expect((fresh.name, fresh.isActive), ('Relatório padrão', true));
    expect(getIt<BaseStore>().cards.value, isEmpty);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
