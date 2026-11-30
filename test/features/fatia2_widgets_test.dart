import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/backup/backup_io.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/home/store/month_store.dart';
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
  String? nextPickedJson;
  String? lastSafetyJson;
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
  Future<String?> pickBackupFileContent() async => nextPickedJson;

  @override
  Future<String?> saveAutoSafetyBackup({
    required String fileName,
    required String jsonContent,
  }) async {
    lastSafetyJson = jsonContent;
    return '/tmp/$fileName';
  }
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

  testWidgets('onboarding no primeiro uso configura tudo e abre o Início', (
    tester,
  ) async {
    await _pumpWithSeed(tester, completeOnboarding: false);

    // Passo 1: saldo inicial do investimento.
    expect(find.textContaining('Passo 1 de 4'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('onboarding-initial')), '10000');
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    // Passo 2: receitas fixas.
    expect(find.textContaining('Passo 2 de 4'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('onboarding-income-name')),
      'Salário',
    );
    await tester.enterText(
      find.byKey(const Key('onboarding-income-value')),
      '5000',
    );
    await tester.enterText(find.byKey(const Key('onboarding-income-day')), '5');
    await tester.tap(find.byKey(const Key('onboarding-add-income')));
    await tester.pumpAndSettle();
    expect(find.text('Salário'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    // Passo 3: cartões com meta e dia.
    expect(find.textContaining('Passo 3 de 4'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('onboarding-card-name')),
      'Roxinho',
    );
    await tester.enterText(
      find.byKey(const Key('onboarding-card-goal')),
      '1000',
    );
    await tester.enterText(find.byKey(const Key('onboarding-card-day')), '15');
    await tester.tap(find.byKey(const Key('onboarding-add-card')));
    await tester.pumpAndSettle();
    expect(find.text('Roxinho'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    // Passo 4: despesas fixas.
    expect(find.textContaining('Passo 4 de 4'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('onboarding-expense-name')),
      'Aluguel',
    );
    await tester.enterText(
      find.byKey(const Key('onboarding-expense-value')),
      '2000',
    );
    await tester.enterText(
      find.byKey(const Key('onboarding-expense-day')),
      '10',
    );
    await tester.tap(find.byKey(const Key('onboarding-add-expense')));
    await tester.pumpAndSettle();
    expect(find.text('Aluguel'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('onboarding-finish')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    // Abriu no Início com tudo preenchido.
    expect(find.text('Resumo do mês'), findsOneWidget);
    expect(find.text('R\$ 5.000,00'), findsWidgets);
    expect(find.text('R\$ 3.000,00'), findsWidgets); // 2.000 aluguel + 1.000 meta
    expect(find.text('R\$ 10.000,00'), findsWidgets); // investimento inicial
    expect(find.text('Roxinho'), findsWidgets);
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
    await tester.enterText(find.byKey(const Key('base-value')), '6000');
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
    await tester.enterText(find.byKey(const Key('yield-value')), '250');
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

  testWidgets('Backup JSON: exportar, rejeitar inválido e restaurar com confirmação', (
    tester,
  ) async {
    final fakeIO = _FakeBackupIO();
    await _pumpWithSeed(tester, backupIO: fakeIO, initialInvestmentCents: 1000000);

    await tester.tap(find.text('Configurações').last);
    await tester.pumpAndSettle();

    // 1) Exportar backup JSON.
    await tester.scrollUntilVisible(
      find.byKey(const Key('backup-export')),
      200,
    );
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('backup-export')));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();
    expect(fakeIO.lastSharedFileName, 'carteira-educada-2026-12-15.json');
    expect(fakeIO.lastSharedJson, isNotNull);
    expect(find.textContaining('Último backup: 15/12/2026'), findsOneWidget);

    final exportedJson = fakeIO.lastSharedJson!;

    // Altera o investimento inicial para R$ 500,00 depois do backup.
    await tester.runAsync(() async {
      await getIt<BaseStore>().setInitialInvestment(50000);
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pumpAndSettle();
    expect(find.text('R\$ 500,00'), findsWidgets);

    // 2) Tentar restaurar JSON inválido mostra erro e não sobrescreve.
    fakeIO.nextPickedJson = '{"invalido": true}';
    await tester.scrollUntilVisible(
      find.byKey(const Key('backup-restore')),
      200,
    );
    await tester.tap(find.byKey(const Key('backup-restore')));
    await tester.pumpAndSettle();
    expect(find.text('Backup inválido'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // 3) Restaurar o JSON válido mostra resumo, confirma, faz cópia automática e restaura.
    fakeIO.nextPickedJson = exportedJson;
    await tester.tap(find.byKey(const Key('backup-restore')));
    await tester.pumpAndSettle();
    expect(find.text('Restaurar backup?'), findsOneWidget);
    expect(find.textContaining('1 cartão'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm-restore')));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();

    expect(fakeIO.lastSafetyJson, isNotNull);
    expect(find.text('R\$ 10.000,00'), findsWidgets);
  });

  testWidgets('Fatura do cartão: atualizar total real e somar compra', (
    tester,
  ) async {
    await _pumpWithSeed(tester);

    await tester.tap(find.text('Despesas').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Roxinho •1234').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('card-purchase-field')), '350');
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
