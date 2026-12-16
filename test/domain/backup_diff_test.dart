import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_data.dart';
import 'package:carteira_educada/domain/rules/backup_diff.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const dec = MonthKey(2026, 12);

  BackupData base({
    int initialCents = 1000000,
    List<CreditCard>? cards,
    List<RecurringItem>? recurring,
    List<AnnualItem>? annual,
    List<MonthEntry>? entries,
    List<InvestmentMove>? moves,
  }) => BackupData(
    appVersion: backupAppVersion,
    settings: {
      settingFirstMonth: '202612',
      settingInitialInvestment: '$initialCents',
    },
    cards:
        cards ??
        const [
          CreditCard(
            id: 1,
            nickname: 'Roxinho',
            lastDigits: '1234',
            goalCents: 100000,
          ),
        ],
    recurringItems:
        recurring ??
        const [
          RecurringItem(
            id: 1,
            kind: FlowKind.income,
            name: 'Salário',
            amountCents: 500000,
          ),
          RecurringItem(
            id: 2,
            kind: FlowKind.expense,
            name: 'Aluguel',
            amountCents: 200000,
          ),
        ],
    annualItems: annual ?? const [],
    months: const [dec],
    entries:
        entries ??
        const [
          MonthEntry(
            monthKey: dec,
            kind: EntryKind.card,
            source: EntrySource.card,
            sourceId: 1,
            name: 'Roxinho •1234',
            baseCents: 100000,
            plannedCents: 100000,
            goalCents: 100000,
          ),
        ],
    investmentMoves: moves ?? const [],
  );

  test('sem alterações retorna diff vazio', () {
    final diff = computeBackupDiff(
      current: base(),
      incoming: base(),
      today: dec,
    );
    expect(diff.hasChanges, isFalse);
    expect(diff.totalChanges, 0);
  });

  test('detecta cartão novo, fatura atualizada, remoção e mudança na sobra', () {
    final current = base();
    final incoming = base(
      initialCents: 1200000,
      cards: const [
        CreditCard(
          id: 1,
          nickname: 'Roxinho',
          lastDigits: '1234',
          goalCents: 120000,
        ),
        CreditCard(
          id: 2,
          nickname: 'Azul',
          goalCents: 80000,
        ),
      ],
      recurring: const [
        RecurringItem(
          id: 1,
          kind: FlowKind.income,
          name: 'Salário',
          amountCents: 550000,
        ),
      ],
      entries: const [
        MonthEntry(
          monthKey: dec,
          kind: EntryKind.card,
          source: EntrySource.card,
          sourceId: 1,
          name: 'Roxinho •1234',
          baseCents: 120000,
          plannedCents: 120000,
          actualCents: 95000,
          goalCents: 120000,
          status: EntryStatus.done,
        ),
      ],
    );

    final diff = computeBackupDiff(
      current: current,
      incoming: incoming,
      today: dec,
    );
    expect(diff.hasChanges, isTrue);
    expect(diff.initialInvestmentChanged, isTrue);
    expect(diff.monthlySurplusChanged, isTrue);
    expect(diff.monthlySurplusBeforeCents, 200000);
    expect(diff.monthlySurplusAfterCents, 350000);

    expect(
      diff.cards.map((d) => (d.kind, d.label)),
      [
        (DiffKind.updated, 'Roxinho •1234'),
        (DiffKind.added, 'Azul'),
      ],
    );
    expect(diff.recurringIncomes.single.kind, DiffKind.updated);
    expect(diff.recurringExpenses.single.kind, DiffKind.removed);
    expect(diff.invoices.single.kind, DiffKind.updated);
    expect(diff.invoices.single.detail, contains('paga'));
  });
}
