import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/category_totals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const dec = MonthKey(2026, 12);

  test('agrega despesas do caixa e categoryTotals das faturas sem duplicar', () {
    final entries = <MonthEntry>[
      const MonthEntry(
        id: 1,
        monthKey: dec,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        name: 'Aluguel',
        baseCents: 200000,
        plannedCents: 200000,
        actualCents: 200000,
        status: EntryStatus.done,
        category: 'Moradia',
      ),
      const MonthEntry(
        id: 2,
        monthKey: dec,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        name: 'Streaming no cartão',
        baseCents: 5000,
        plannedCents: 5000,
        paidWithCardId: 1,
        category: 'Assinaturas',
      ),
      const MonthEntry(
        id: 3,
        monthKey: dec,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 1,
        name: 'Nubank •1234',
        baseCents: 150000,
        plannedCents: 150000,
        actualCents: 120000,
        goalCents: 150000,
        categoryTotals: {'Alimentação': 80000, 'Assinaturas': 20000},
      ),
      const MonthEntry(
        id: 4,
        monthKey: dec,
        kind: EntryKind.income,
        source: EntrySource.recurring,
        name: 'Salário',
        baseCents: 900000,
        plannedCents: 900000,
      ),
    ];

    final breakdown = computeCategoryBreakdown(entries);
    expect(breakdown.map((c) => (c.name, c.cents)).toList(), [
      ('Moradia', 200000),
      ('Alimentação', 80000),
      ('Assinaturas', 20000),
      ('Cartão (não categorizado)', 20000),
    ]);
  });

  test('fatura sem categoryTotals aparece como número fechado por cartão', () {
    final entries = <MonthEntry>[
      const MonthEntry(
        id: 1,
        monthKey: dec,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 1,
        name: 'Itaú •8899',
        baseCents: 100000,
        plannedCents: 100000,
        actualCents: 60000,
        goalCents: 100000,
      ),
    ];

    final breakdown = computeCategoryBreakdown(entries);
    expect(breakdown.single.name, 'Cartão (Itaú •8899)');
    expect(breakdown.single.cents, 60000);
  });
}
