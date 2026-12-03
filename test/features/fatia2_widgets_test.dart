import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/backup/backup_io.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/home/store/month_store.dart';
import 'package:carteira_educada/features/onboarding/screens/onboarding_screen.dart';
import 'package:carteira_educada/features/settings/store/base_store.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);

class _FakeBackupIO implements BackupIO {
  String? lastSharedFileName;
  String? lastSharedJson;
  PickedBackup? nextPicked;
  bool shareReturnsTrue = true;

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
            paymentDay: 18,
          ),
        ],
        recurring: const [
          RecurringItem(
            id: 0,
            kind: FlowKind.income,
            name: 'Salário',
            amountCents: 500000,
            day: 5,
          ),
          RecurringItem(
            id: 0,
            kind: FlowKind.expense,
            name: 'Aluguel',
            amountCents: 200000,
            day: 20,
          ),
          RecurringItem(
            id: 0,
            kind: FlowKind.expense,
            name: 'Streaming',
            amountCents: 5000,
            day: 8,
            paidWithCardId: -1,
          ),
        ],
      );
      if (firstMonth != null) {
        await base.setFirstMonth(firstMonth);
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
    expect(find.text('R\$ 10.000,00'), findsWidgets);
    expect(getIt<BaseStore>().settings.value.firstMonth, dec);
    expect(find.byKey(const Key('goals-total')), findsNothing);

    // O estado vazio leva ao cadastro do cartão, sem contador de caracteres.
    await tester.tap(find.byKey(const Key('register-goals')));
    await tester.pumpAndSettle();
    expect(find.text('Novo cartão'), findsOneWidget);
    expect(find.textContaining('0/'), findsNothing);
    await tester.enterText(find.byKey(const Key('card-name')), 'Roxinho');
    await tester.enterText(find.byKey(const Key('card-goal')), '100000');
    await tester.enterText(find.byKey(const Key('card-day')), '15');
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('card-save')));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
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
            paymentDay: 10,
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

  testWidgets('Início mostra pendências do mês (com atrasados) e aviso de mês anterior aberto', (
    tester,
  ) async {
    await _pumpWithSeed(tester, firstMonth: nov);

    // Aviso de virada de mês (D5): novembro ainda não foi fechado.
    expect(find.byKey(const Key('unclosed-previous-banner')), findsOneWidget);
    expect(find.textContaining('Novembro de 2026 ainda não foi fechado'), findsOneWidget);

    // Lista de pendências do mês: Salário (dia 5, data passada), Roxinho (dia 18), Aluguel (dia 20).
    // Streaming é detalhe de cartão, não entra como pendência própria.
    expect(find.byKey(const Key('pendencies-card')), findsOneWidget);
    expect(find.textContaining('Pendências do mês (3 · 1 atrasada(s))'), findsOneWidget);
    expect(find.text('Salário'), findsOneWidget);
    expect(find.text('Aluguel'), findsOneWidget);
    expect(find.text('Streaming'), findsNothing);

    // Botão "Ver" pula para o mês anterior aberto.
    await tester.tap(find.byKey(const Key('open-unclosed-month')));
    await tester.pumpAndSettle();
    expect(find.text('novembro de 2026'), findsWidgets);
  });

  testWidgets('deslizar para confirmar confirma receita e despesa direto na lista', (
    tester,
  ) async {
    await _pumpWithSeed(tester);

    // Vai para Receitas e desliza Salário para a direita.
    await tester.tap(find.text('Receitas').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Previsto'), findsOneWidget);

    await tester.drag(find.byType(Dismissible).first, const Offset(500, 0));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Confirmado'), findsOneWidget);

    // Vai para Despesas e desliza Aluguel para a direita.
    await tester.tap(find.text('Despesas').last);
    await tester.pumpAndSettle();
    await tester.drag(
      find.ancestor(
        of: find.text('Aluguel'),
        matching: find.byType(Dismissible),
      ),
      const Offset(500, 0),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Confirmado'), findsWidgets);
  });

  testWidgets('mover pagamento para o mês seguinte aparece lá com origem', (
    tester,
  ) async {
    await _pumpWithSeed(tester);

    await tester.tap(find.text('Despesas').last);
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

  testWidgets('Configurações: editar mês base com "aplicar a partir de" janeiro mantém dezembro', (
    tester,
  ) async {
    await _pumpWithSeed(tester);

    await tester.tap(find.text('Configurações').last);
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

    // Configurações mostra que muda em janeiro de 2027.
    expect(find.textContaining('muda em janeiro de 2027'), findsOneWidget);

    // Dezembro continua com R$ 5.000; janeiro já mostra R$ 6.000.
    await tester.tap(find.text('Receitas').last);
    await tester.pumpAndSettle();
    expect(find.text('R\$ 5.000,00'), findsWidgets);

    getIt<MonthStore>().goNext();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
    expect(find.text('R\$ 6.000,00'), findsWidgets);
  });

  testWidgets('Investimentos: adicionar e excluir rendimento atualiza o saldo', (
    tester,
  ) async {
    await _pumpWithSeed(tester, initialInvestmentCents: 1000000);

    await tester.tap(find.text('Investimentos').last);
    await tester.pumpAndSettle();
    expect(find.text('R\$ 10.000,00'), findsWidgets);

    // Adiciona rendimento de R$ 250,00.
    await tester.tap(find.byKey(const Key('add-yield-fab')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('yield-value')), '25000');
    await tester.enterText(find.byKey(const Key('yield-note')), 'CDB');
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('yield-save')));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();

    expect(find.text('R\$ 10.250,00'), findsWidgets);
    expect(find.textContaining('CDB'), findsOneWidget);

    // Exclui o rendimento lançado com confirmação.
    await tester.tap(find.byTooltip('Excluir rendimento'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir rendimento?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm-delete-yield')));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();

    expect(find.text('R\$ 10.000,00'), findsWidgets);
    expect(find.textContaining('CDB'), findsNothing);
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

  testWidgets('Fatura do cartão: atualizar total real e somar compra', (
    tester,
  ) async {
    await _pumpWithSeed(tester);

    await tester.tap(find.text('Despesas').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Roxinho •1234').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('card-purchase-field')), '35000');
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('card-add-purchase')));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();

    // Fatura abaixo da meta (R$ 350 vs R$ 1.000) -> vale R$ 350, saldo R$ 650.
    expect(find.text('R\$ 350,00'), findsWidgets);
    expect(find.textContaining('saldo R\$ 650,00'), findsOneWidget);
  });
}
