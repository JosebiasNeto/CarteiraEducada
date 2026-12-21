import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

MonthEntry entry(
  EntryKind kind,
  int planned, {
  EntrySource source = EntrySource.recurring,
  EntryStatus status = EntryStatus.pending,
  int? actual,
  int? paidWithCardId,
  bool isInvestmentMove = false,
}) => MonthEntry(
  monthKey: const MonthKey(2026, 12),
  kind: kind,
  source: kind == EntryKind.card ? EntrySource.card : source,
  name: 'Item',
  baseCents: planned,
  plannedCents: planned,
  goalCents: kind == EntryKind.card ? planned : null,
  actualCents: actual,
  status: status,
  paidWithCardId: paidWithCardId,
  isInvestmentMove: isInvestmentMove,
);

void main() {
  const income = EntryKind.income;
  const expense = EntryKind.expense;
  const card = EntryKind.card;
  const done = EntryStatus.done;
  const oneOff = EntrySource.oneOff;

  test('a fixa pendente é esperada e a paga continua esperada', () {
    final s = MonthSummary.of([
      entry(income, 5000, status: done, actual: 5200),
      entry(income, 1000),
      entry(expense, 2000, status: done, actual: 1900),
      entry(expense, 300),
      entry(expense, 999, status: EntryStatus.skipped),
      entry(expense, 999, paidWithCardId: 1),
    ]);
    expect((s.receivedIncomesCents, s.expectedIncomesCents), (5200, 6000));
    expect((s.realizedExpensesCents, s.expectedExpensesCents), (1900, 2300));
    expect(s.realizedBalanceCents, 5200 - 1900);
    expect(s.fixedExpensesCents, 1900 + 300);
  });

  test('cartão é esperado pela meta ou pelo gasto, se passou dela', () {
    expect(expectedCentsOf(entry(card, 1000)), 1000);
    expect(expectedCentsOf(entry(card, 1000, actual: 400)), 1000);
    expect(expectedCentsOf(entry(card, 1000, actual: 1500)), 1500);

    // Fatura paga abaixo da meta: realizada pelo valor pago, prevista pela
    // meta.
    final s = MonthSummary.of([
      entry(card, 1000, actual: 700, status: done),
      entry(card, 500, actual: 200),
    ]);
    expect((s.realizedExpensesCents, s.expectedExpensesCents), (700, 1500));
    expect(s.invoicesCents, 1000 + 500);
    expect(s.investmentForecastCents, -1500);
  });

  test('previsão soma o que surgiu fora do mês base', () {
    final s = MonthSummary.of([
      entry(income, 5000),
      entry(income, 400, source: oneOff, status: done),
      entry(expense, 2000),
      entry(expense, 600, source: EntrySource.annual),
      entry(expense, 150, source: oneOff, status: done),
      entry(expense, 50, source: EntrySource.adjustment, status: done),
      entry(card, 1000, actual: 1100),
    ]);
    expect(s.expectedIncomesCents, 5000);
    expect(s.expectedExpensesCents, 2000 + 600 + 1100);
    expect((s.forecastIncomesCents, s.unplannedIncomesCents), (5400, 400));
    expect((s.fixedExpensesCents, s.annualExpensesCents), (2000, 600));
    expect(s.unplannedExpensesCents, 200);
    expect(s.investmentForecastCents, 5400 - 2000 - 600 - 200 - 1100);
  });

  test('depósito e saque lançados não mudam a previsão', () {
    final s = MonthSummary.of([
      entry(income, 1000),
      entry(expense, 1300),
      entry(expense, 500, source: oneOff, status: done, isInvestmentMove: true),
      entry(income, 800, source: oneOff, status: done, isInvestmentMove: true),
    ]);
    expect(s.investmentForecastCents, -300);
    expect((s.unplannedIncomesCents, s.unplannedExpensesCents), (0, 0));
  });
}
