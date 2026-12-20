import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/investment_balance.dart';
import 'package:carteira_educada/domain/rules/investment_projection.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);

MonthEntry entry(
  int cents, {
  MonthKey month = dec,
  EntryKind kind = EntryKind.expense,
  EntryStatus status = EntryStatus.done,
  int? paidWithCardId,
  bool isInvestmentMove = false,
}) => MonthEntry(
  monthKey: month,
  kind: kind,
  source: EntrySource.oneOff,
  name: 'Item',
  baseCents: cents,
  plannedCents: cents,
  status: status,
  paidWithCardId: paidWithCardId,
  isInvestmentMove: isInvestmentMove,
);

InvestmentLedger ledger(
  List<MonthEntry> entries, {
  MonthKey first = nov,
  List<InvestmentMove> moves = const [],
}) => InvestmentLedger(
  settings: AppSettings(firstMonth: first, initialInvestmentCents: 1000000),
  entries: entries,
  moves: moves,
);

void main() {
  group('valor investido', () {
    test('sobra entra, falta sai, mês a mês', () {
      final l = ledger([
        entry(500000, month: nov, kind: EntryKind.income),
        entry(200000, month: nov),
        entry(100000, month: nov, kind: EntryKind.card),
        entry(50000),
      ]);
      expect(l.balanceAtStartOf(nov), 1000000);
      expect(l.balanceAtEndOf(nov), 1200000);
      expect(l.balanceAtEndOf(dec), 1150000);
      expect(l.balanceAtEndOf(jan), 1150000);
      expect((l.incomesIn(nov), l.expensesIn(nov)), (500000, 200000));
      expect(l.invoicesIn(nov), 100000);
    });

    test('só o executado conta', () {
      final l = ledger([
        entry(1, status: EntryStatus.pending),
        entry(1, status: EntryStatus.skipped),
      ]);
      expect(l.balanceAtEndOf(dec), 1000000);
    });

    test('despesa no cartão, depósito e saque não mudam o valor', () {
      final l = ledger([
        entry(100, paidWithCardId: 1),
        entry(200, isInvestmentMove: true),
        entry(300, kind: EntryKind.income, isInvestmentMove: true),
      ]);
      expect(l.balanceAtEndOf(dec), 1000000);
    });

    test('rendimento soma e prejuízo diminui', () {
      final l = ledger(
        const [],
        moves: const [
          InvestmentMove(id: 1, monthKey: nov, amountCents: 5000),
          InvestmentMove(id: 2, monthKey: dec, amountCents: -20000),
        ],
      );
      expect(l.balanceAtEndOf(nov), 1005000);
      expect(l.balanceAtEndOf(dec), 985000);
      expect(l.movesIn(dec), -20000);
      expect((l.gainsIn(nov), l.lossesIn(nov)), (5000, 0));
      expect((l.gainsIn(dec), l.lossesIn(dec)), (0, 20000));
    });

    test('meses antes do valor inicial não contam', () {
      final l = ledger(
        [entry(100, month: nov)],
        first: dec,
        moves: const [
          InvestmentMove(id: 1, monthKey: nov, amountCents: 999),
        ],
      );
      expect(l.counts(nov), isFalse);
      expect(l.balanceAtEndOf(dec), 1000000);
    });

    test('investmentSnapshotAt retorna realizado até hoje e estimado no futuro', () {
      final l = ledger([
        entry(200000, month: dec, kind: EntryKind.income),
        entry(50000, month: dec),
      ], first: nov);

      final pastSnap = investmentSnapshotAt(
        ledger: l,
        month: nov,
        today: dec,
        monthlySurplusFor: (_) => 300000,
      );
      expect(pastSnap.isEstimated, isFalse);
      expect(pastSnap.balanceCents, 1000000);
      expect(pastSnap.monthsAhead, 0);

      final todaySnap = investmentSnapshotAt(
        ledger: l,
        month: dec,
        today: dec,
        monthlySurplusFor: (_) => 300000,
      );
      expect(todaySnap.isEstimated, isFalse);
      expect(todaySnap.balanceCents, 1150000);
      expect(todaySnap.monthsAhead, 0);

      final plus1 = investmentSnapshotAt(
        ledger: l,
        month: jan,
        today: dec,
        monthlySurplusFor: (_) => 300000,
      );
      expect(plus1.isEstimated, isTrue);
      expect(plus1.realizedBaseCents, 1150000);
      expect(plus1.estimatedAddedCents, 300000);
      expect(plus1.balanceCents, 1450000);
      expect(plus1.monthsAhead, 1);

      // Respeita variação da sobra mês a mês (ex.: cartão que encerra).
      final plus6 = investmentSnapshotAt(
        ledger: l,
        month: const MonthKey(2027, 6),
        today: dec,
        monthlySurplusFor: (m) => m.isBefore(const MonthKey(2027, 4)) ? 100000 : 200000,
      );
      expect(plus6.isEstimated, isTrue);
      expect(plus6.monthsAhead, 6);
      expect(plus6.estimatedAddedCents, 3 * 100000 + 3 * 200000);
      expect(plus6.balanceCents, 1150000 + 900000);

      // Sobra zero ou negativa não diminui o saldo estimado.
      final negativeSurplus = investmentSnapshotAt(
        ledger: l,
        month: jan,
        today: dec,
        monthlySurplusFor: (_) => -50000,
      );
      expect(negativeSurplus.estimatedAddedCents, 0);
      expect(negativeSurplus.balanceCents, 1150000);
    });
  });

  group('projeção', () {
    test('a taxa mensal composta dá a taxa anual em 12 meses', () {
      final year = projectInvestment(
        balanceCents: 100000000,
        monthlyCents: 0,
        annualRateBps: 1375,
        years: [1],
      ).single;
      expect(year.balanceCents, closeTo(113750000, 10));
      expect(
        year.monthlyIncomeCents,
        (year.balanceCents * monthlyRate(1375)).round(),
      );
    });

    test('traz o patrimônio e a renda passiva a valores de hoje', () {
      final p = projectInvestment(
        balanceCents: 100000000,
        monthlyCents: 0,
        annualRateBps: 1375,
        years: [10],
      ).single;
      const factor =
          1.045 * 1.045 * 1.045 * 1.045 * 1.045 * 1.045 * 1.045 * 1.045 * 1.045 * 1.045;
      expect(p.balanceTodayCents, closeTo(p.balanceCents / factor, 1));
      expect(p.monthlyIncomeTodayCents, closeTo(p.monthlyIncomeCents / factor, 1));
      expect(toTodayValue(10450, 1), 10000);
    });

    test('sem taxa, soma só os aportes, em todos os horizontes', () {
      final points = projectInvestment(
        balanceCents: 1000,
        monthlyCents: 100,
        annualRateBps: 0,
      );
      expect(points.map((p) => p.years), [1, 5, 10, 20, 30]);
      expect(points.map((p) => p.balanceCents), [2200, 7000, 13000, 25000, 37000]);
      expect(points.last.monthlyIncomeCents, 0);
    });

    test('o aporte entra no fim do mês', () {
      // 12 aportes rendendo 11, 10, ..., 0 meses a 1% ao mês.
      final point = projectInvestment(
        balanceCents: 0,
        monthlyCents: 100000,
        annualRateBps: 1268,
        years: [1],
      ).single;
      expect(point.balanceCents, closeTo(1268250, 50));
    });

    test('saldo negativo não rende', () {
      final point = projectInvestment(
        balanceCents: -5000,
        monthlyCents: 0,
        annualRateBps: 1375,
        years: [1],
      ).single;
      expect((point.balanceCents, point.monthlyIncomeCents), (-5000, 0));
    });

    test('lê e mostra a taxa', () {
      expect(formatRate(1375), '13,75%');
      expect(formatRate(5), '0,05%');
      expect(parseRate('13,75'), 1375);
      expect(parseRate('13.7'), 1370);
      expect(parseRate('100%'), 10000);
      expect(parseRate('100,01'), isNull);
      expect(parseRate(''), isNull);
    });

    test('lê a resposta do Banco Central', () {
      expect(
        parseSelicResponse('[{"data":"03/12/2026","valor":"13.75"}]'),
        1375,
      );
      for (final body in ['', '[]', '{}', '<html>', '[{"valor":null}]']) {
        expect(parseSelicResponse(body), isNull, reason: body);
      }
    });
  });
}
