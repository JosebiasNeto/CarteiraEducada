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
    test('previsto, alterado, executado e removido', () {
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
    /// O mês gerado, com o lançamento `name` alterado.
    MonthSummary summary([Map<String, MonthEntry Function(MonthEntry)>? edit]) =>
        MonthSummary.of([
          for (final e in gen(dec)) edit?[e.name]?.call(e) ?? e,
        ]);
    const card = 'Roxinho •1234';

    test('sem nada executado: gasto até agora é zero', () {
      final s = summary();
      // Aluguel 2.000 + aporte 500; o streaming já está na fatura.
      expect(s.expensesCents, 250000);
      expect(s.invoicesCents, 100000);
      expect(s.forecastSpentCents, 350000);
      expect(s.spentCents, 0);
      expect(s.availableNowCents, 500000);
      expect(s.forecastBalanceCents, 150000);
      expect(s.cards.single.detailCents, 5000);
    });

    test('gasto até agora = despesas executadas + valor atual da fatura', () {
      final s = summary({
        'Aluguel': (e) => e.copyWith(
          status: EntryStatus.done,
          actualCents: () => 210000,
        ),
        card: (e) => e.copyWith(actualCents: () => 30000),
      });
      expect(s.spentCents, 240000);
      expect(s.availableNowCents, 260000);
      // A fatura aberta ainda conta a meta inteira no gasto previsto.
      expect((s.expensesCents, s.invoicesCents), (260000, 100000));
      expect(s.forecastBalanceCents, 140000);
    });

    test('fatura acima da meta aumenta o gasto previsto', () {
      final s = summary({card: (e) => e.copyWith(actualCents: () => 120000)});
      expect((s.expensesCents, s.invoicesCents), (250000, 120000));
      expect(s.cards.single.progress.percent, 120);
    });

    test('fatura paga abaixo da meta vale o real', () {
      final s = summary({
        card: (e) =>
            e.copyWith(status: EntryStatus.done, actualCents: () => 70000),
      });
      expect((s.forecastSpentCents, s.spentCents), (320000, 70000));
    });

    test('fatura paga sem valor informado vale a meta', () {
      final s = summary({card: (e) => e.copyWith(status: EntryStatus.done)});
      expect(s.spentCents, 100000);
      expect(s.cardsProgress.spentCents, 100000);
    });

    test('receita prevista soma tudo; removido do mês fica fora', () {
      final s = summary({
        'Salário': (e) => e.copyWith(status: EntryStatus.done),
        'Aluguel': (e) => e.copyWith(status: EntryStatus.skipped),
      });
      expect((s.incomesCents, s.expensesCents), (500000, 50000));
      expect(
        summary({
          'Salário': (e) => e.copyWith(status: EntryStatus.skipped),
        }).incomesCents,
        0,
      );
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

  group('meta dos cartões', () {
    GoalProgress p(int spent, int goal) =>
        GoalProgress(spentCents: spent, goalCents: goal);

    test('alerta a partir de 80% e acima da meta', () {
      expect(p(7999, 10000).level, GoalLevel.ok);
      expect(p(8000, 10000).level, GoalLevel.near);
      expect(p(10000, 10000).level, GoalLevel.near);
      expect(p(10001, 10000).level, GoalLevel.over);
      expect(p(10001, 10000).fraction, 1);
      expect(p(12000, 10000).remainingCents, -2000);
    });

    test('meta zero não divide por zero', () {
      expect(p(0, 0).level, GoalLevel.ok);
      expect(p(0, 0).fraction, 0);
      expect(p(1, 0).level, GoalLevel.over);
      expect(p(1, 0).percent, isNull);
    });

    test('barra geral soma todos os cartões, sem limite de quantidade', () {
      final entries = generateMonth(
        month: dec,
        recurring: const [],
        annual: const [],
        cards: [
          for (var i = 1; i <= 8; i++)
            CreditCard(id: i, nickname: 'C$i', goalCents: 10000, paymentDay: 1),
        ],
      );
      final total = MonthSummary.of([
        entries.first.copyWith(actualCents: () => 20000),
        ...entries.skip(1),
      ]).cardsProgress;
      expect(total.goalCents, 80000);
      expect(total.spentCents, 20000);
      expect(total.percent, 25);
    });
  });
}
