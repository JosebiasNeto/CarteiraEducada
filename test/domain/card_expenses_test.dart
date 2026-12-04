import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/base_totals.dart';
import 'package:carteira_educada/domain/rules/card_expenses.dart';
import 'package:carteira_educada/domain/rules/investment_balance.dart';
import 'package:carteira_educada/domain/rules/month_generator.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);

const salary = RecurringItem(
  id: 1,
  kind: FlowKind.income,
  name: 'Salário',
  amountCents: 500000,
);
const rent = RecurringItem(
  id: 2,
  kind: FlowKind.expense,
  name: 'Aluguel',
  amountCents: 200000,
  day: 10,
);
const streaming = RecurringItem(
  id: 3,
  kind: FlowKind.expense,
  name: 'Streaming',
  amountCents: 5000,
  paidWithCardId: 7,
);

/// Um cartão cadastrado como despesa fixa.
const misplaced = RecurringItem(
  id: 4,
  kind: FlowKind.expense,
  name: 'Cartão Azul',
  amountCents: 80000,
  day: 12,
);
const purple = CreditCard(
  id: 7,
  nickname: 'Roxinho',
  goalCents: 100000,
  paymentDay: 15,
);

void main() {
  test('reconhece pelo nome a despesa fixa que é um cartão', () {
    for (final name in [
      'Cartão',
      'Cartões',
      'cartao nubank',
      'Cartão de crédito Itaú',
      'Cartão da Renner',
      'Fatura do cartão',
      'Fatura Roxinho',
      'Fatura do Roxinho',
    ]) {
      expect(isCardExpenseName(name, ['Roxinho']), isTrue, reason: name);
    }
    for (final name in [
      'Aluguel',
      'Roxinho',
      'Fatura de energia',
      'Fatura Vivo',
      'Anuidade do cartão',
      'Cartão de transporte',
      'Cartão refeição',
      'Cartório',
    ]) {
      expect(isCardExpenseName(name, ['Roxinho']), isFalse, reason: name);
    }
  });

  test('o cartão sai das despesas fixas com os lançamentos, e nada muda de valor', () {
    const recurring = [salary, rent, streaming, misplaced];
    final before = [
      for (final e in generateMonth(
        month: dec,
        recurring: recurring,
        annual: const [],
        cards: const [purple],
      ))
        e.name == 'Cartão Azul'
            ? e.copyWith(status: EntryStatus.done, actualCents: () => 75000)
            : e,
    ];
    final r = separateCards(
      cards: const [purple],
      recurring: recurring,
      entries: before,
    );

    expect(r.moved, ['Cartão Azul']);
    expect(r.recurring, [salary, rent, streaming]);
    final card = r.cards.last;
    expect((card.nickname, card.goalCents, card.paymentDay), (
      'Cartão Azul',
      80000,
      12,
    ));
    expect(card.id, isNot(purple.id));
    final invoice = r.entries.singleWhere((e) => e.name == 'Cartão Azul');
    expect((invoice.kind, invoice.source, invoice.sourceId), (
      EntryKind.card,
      EntrySource.card,
      card.id,
    ));
    expect((invoice.actualCents, invoice.isDone), (75000, true));

    final (a, b) = (MonthSummary.of(before), MonthSummary.of(r.entries));
    expect(b.forecastSpentCents, a.forecastSpentCents);
    expect(b.spentCents, a.spentCents);
    expect((a.expensesCents, a.invoicesCents), (275000, 100000));
    expect((b.expensesCents, b.invoicesCents), (200000, 175000));
  });

  test('despesa paga num cartão continua despesa, mesmo com nome de cartão', () {
    const insurance = RecurringItem(
      id: 5,
      kind: FlowKind.expense,
      name: 'Cartão Azul',
      amountCents: 900,
      paidWithCardId: 7,
    );
    final r = separateCards(
      cards: const [purple],
      recurring: const [insurance],
      entries: const [],
    );
    expect(r.moved, isEmpty);
    expect(r.recurring, [insurance]);
  });

  group('totalizadores', () {
    test('mês base: cartões, despesas e receitas fixas somam à parte', () {
      const later = RecurringItem(
        id: 6,
        kind: FlowKind.expense,
        name: 'Academia',
        amountCents: 10000,
        validFrom: jan,
      );
      final t = baseTotals(
        month: dec,
        recurring: const [salary, rent, streaming, later],
        cards: const [purple],
      );
      expect(t.incomesCents, 500000);
      expect(t.invoicesCents, 100000);
      // O streaming já está na fatura, e a academia só começa em janeiro.
      expect(t.expensesCents, 200000);
      expect(t.forecastBalanceCents, 200000);
    });

    test('seção: fora o removido do mês e o que já está na fatura', () {
      final entries = generateMonth(
        month: dec,
        recurring: const [rent, streaming, misplaced],
        annual: const [],
        cards: const [purple],
      ).where((e) => e.kind == EntryKind.expense);
      expect(totalOf(entries), 280000);
      expect(
        totalOf([
          for (final e in entries)
            e.name == 'Aluguel' ? e.copyWith(status: EntryStatus.skipped) : e,
        ]),
        80000,
      );
      expect(totalOf(const []), 0);
    });

    test('investimento: faturas pagas não entram em despesas executadas', () {
      final ledger = InvestmentLedger(
        settings: const AppSettings(firstMonth: dec),
        entries: [
          for (final e in generateMonth(
            month: dec,
            recurring: const [salary, rent, streaming],
            annual: const [],
            cards: const [purple],
          ))
            e.copyWith(status: EntryStatus.done),
        ],
        moves: const [],
      );
      expect(ledger.expensesIn(dec), 200000);
      expect(ledger.invoicesIn(dec), 100000);
      expect(ledger.balanceAtEndOf(dec), 200000);
    });
  });
}
