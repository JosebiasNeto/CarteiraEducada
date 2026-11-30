import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/card_rules.dart';
import 'package:carteira_educada/domain/rules/entry_state.dart';
import 'package:carteira_educada/domain/rules/month_generator.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

const dec = MonthKey(2026, 12);
const feb = MonthKey(2027, 2);

const salary = RecurringItem(
  id: 1,
  kind: FlowKind.income,
  name: 'Salário',
  amountCents: 500000,
  day: 5,
);
const rent = RecurringItem(
  id: 2,
  kind: FlowKind.expense,
  name: 'Aluguel',
  amountCents: 200000,
  day: 31,
);
const streaming = RecurringItem(
  id: 3,
  kind: FlowKind.expense,
  name: 'Streaming',
  amountCents: 5000,
  day: 10,
  paidWithCardId: 10,
);
const deposit = RecurringItem(
  id: 4,
  kind: FlowKind.expense,
  name: 'Aporte',
  amountCents: 50000,
  isInvestmentMove: true,
);
const nubank = CreditCard(
  id: 10,
  nickname: 'Roxinho',
  lastDigits: '1234',
  goalCents: 100000,
  paymentDay: 15,
);
const ipva = AnnualItem(
  id: 20,
  kind: FlowKind.expense,
  name: 'IPVA',
  monthOfYear: 2,
  amountCents: 240000,
  day: 30,
);

List<MonthEntry> gen(MonthKey m, {List<CreditCard> cards = const [nubank]}) =>
    generateMonth(
      month: m,
      recurring: const [salary, rent, streaming, deposit],
      annual: const [ipva],
      cards: cards,
    );

void main() {
  group('generateMonth', () {
    test('gera recorrentes, cartões e anuais do mês', () {
      final decEntries = gen(dec);
      expect(decEntries.map((e) => e.name), [
        'Salário',
        'Aluguel',
        'Streaming',
        'Aporte',
        'Roxinho •1234',
      ]);
      final febEntries = gen(feb);
      final ipvaEntry = febEntries.singleWhere((e) => e.name == 'IPVA');
      expect(ipvaEntry.plannedCents, 240000, reason: 'anual entra inteiro');
      expect(ipvaEntry.day, 28, reason: 'dia 30 vira 28 em fevereiro');
      expect(febEntries.singleWhere((e) => e.name == 'Aluguel').day, 28);
    });

    test('fatura começa valendo a meta, com o dia do cartão', () {
      final card = gen(dec).singleWhere((e) => e.kind == EntryKind.card);
      expect(card.goalCents, 100000);
      expect(card.plannedCents, 100000);
      expect(card.actualCents, isNull);
      expect(card.day, 15);
    });

    test('respeita vigência e solta o cartão encerrado', () {
      const ended = CreditCard(
        id: 10,
        nickname: 'Roxinho',
        goalCents: 100000,
        paymentDay: 15,
        validTo: MonthKey(2026, 11),
      );
      final entries = gen(dec, cards: const [ended]);
      expect(entries.any((e) => e.kind == EntryKind.card), isFalse);
      expect(
        entries.singleWhere((e) => e.name == 'Streaming').paidWithCardId,
        isNull,
      );
    });
  });

  group('estado do lançamento', () {
    final base = gen(dec).first;
    test('previsto, alterado, confirmado, ajustado e não ocorreu', () {
      expect(displayStateOf(base), EntryDisplayState.planned);
      expect(
        displayStateOf(base.copyWith(plannedCents: 1)),
        EntryDisplayState.changed,
      );
      expect(
        displayStateOf(base.copyWith(status: EntryStatus.done)),
        EntryDisplayState.confirmed,
      );
      expect(
        displayStateOf(
          base.copyWith(status: EntryStatus.done, actualCents: () => 1),
        ),
        EntryDisplayState.adjusted,
      );
      expect(
        displayStateOf(base.copyWith(status: EntryStatus.skipped)),
        EntryDisplayState.skipped,
      );
    });
  });

  group('MonthSummary', () {
    test('exemplo da estratégia: depósito e sobra vão para o investimento', () {
      final entries = gen(dec)
          .where((e) => e.kind != EntryKind.card && e.name != 'Streaming')
          .toList();
      // Salário 5.000, aluguel 2.000 e aporte 500.
      final s = MonthSummary.of(entries);
      expect(s.incomesCents, 500000);
      expect(s.expensesCents, 250000);
      expect(s.balanceCents, 250000);
      expect(s.investmentDeltaCents, 300000);
    });

    test('despesa paga no cartão não soma de novo no caixa', () {
      final s = MonthSummary.of(gen(dec));
      // aluguel 2.000 + aporte 500 + fatura (meta) 1.000; streaming fica fora.
      expect(s.expensesCents, 350000);
      expect(s.cardsTotalCents, 100000);
      expect(s.cards.single.detailCents, 5000);
    });

    test('fatura abaixo da meta vale o real e a diferença vira sobra', () {
      final entries = [
        for (final e in gen(dec))
          e.kind == EntryKind.card ? e.copyWith(actualCents: () => 70000) : e,
      ];
      final s = MonthSummary.of(entries);
      expect(s.cardsTotalCents, 70000);
      expect(s.cards.single.balanceCents, 30000);
      expect(s.balanceCents, MonthSummary.of(gen(dec)).balanceCents + 30000);
    });

    test('fatura acima da meta: saldo do cartão negativo', () {
      final card = gen(dec).singleWhere((e) => e.kind == EntryKind.card);
      final s = MonthSummary.of([card.copyWith(actualCents: () => 120000)]);
      expect(s.cards.single.balanceCents, -20000);
      expect(s.cards.single.usage, closeTo(1.2, 1e-9));
    });

    test('não ocorreu fica fora; status não filtra a soma', () {
      final entries = [
        for (final e in gen(dec))
          if (e.name == 'Aluguel')
            e.copyWith(status: EntryStatus.skipped)
          else if (e.name == 'Salário')
            e.copyWith(status: EntryStatus.done)
          else
            e,
      ];
      final s = MonthSummary.of(entries);
      expect(s.incomesCents, 500000);
      expect(s.receivedCents, 500000);
      expect(s.expensesCents, 150000);
    });

    test('saque do investimento é receita e reduz a variação', () {
      const withdrawal = MonthEntry(
        monthKey: dec,
        kind: EntryKind.income,
        source: EntrySource.oneOff,
        name: 'Saque',
        baseCents: 100000,
        plannedCents: 100000,
        isInvestmentMove: true,
      );
      final s = MonthSummary.of([withdrawal]);
      expect(s.balanceCents, 100000);
      expect(s.investmentDeltaCents, 0);
    });
  });

  group('reconcileMonth', () {
    test('atualiza só o intocado, insere o novo e remove o que saiu', () {
      final existing = [
        for (final (i, e) in gen(dec).indexed)
          e.name == 'Aluguel'
              ? e.copyWith(id: i + 1, status: EntryStatus.done)
              : e.copyWith(id: i + 1),
      ];
      const raisedSalary = RecurringItem(
        id: 1,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 550000,
        day: 5,
      );
      const raisedRent = RecurringItem(
        id: 2,
        kind: FlowKind.expense,
        name: 'Aluguel',
        amountCents: 210000,
        day: 31,
      );
      const gym = RecurringItem(
        id: 5,
        kind: FlowKind.expense,
        name: 'Academia',
        amountCents: 10000,
      );
      final generated = generateMonth(
        month: dec,
        recurring: const [raisedSalary, raisedRent, gym],
        annual: const [],
        cards: const [nubank],
      );
      final plan = reconcileMonth(existing: existing, generated: generated);
      expect(plan.toInsert.map((e) => e.name), ['Academia']);
      expect(plan.toUpdate.single.name, 'Salário');
      expect(plan.toUpdate.single.plannedCents, 550000);
      expect(plan.toDelete.map((e) => e.name), ['Streaming', 'Aporte']);
    });

    test('avulsos não são tocados', () {
      const oneOff = MonthEntry(
        id: 99,
        monthKey: dec,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Conserto',
        baseCents: 1,
        plannedCents: 1,
      );
      final plan = reconcileMonth(
        existing: const [oneOff],
        generated: const [],
      );
      expect(plan.isEmpty, isTrue);
    });
  });

  test('no máximo 5 cartões ativos', () {
    final cards = [
      for (var i = 1; i <= 5; i++)
        CreditCard(id: i, nickname: 'C$i', goalCents: 1, paymentDay: 1),
    ];
    expect(canAddCard(cards.take(4).toList(), dec), isTrue);
    expect(canAddCard(cards, dec), isFalse);
  });
}
