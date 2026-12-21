import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/investment_balance.dart';
import 'package:carteira_educada/domain/rules/investment_projection.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);

const jun = MonthKey(2027, 6);

InvestmentSnapshot informed(MonthKey month, int cents) =>
    InvestmentSnapshot(monthKey: month, totalCents: cents);

void main() {
  group('valor investido', () {
    test('vale sempre o último valor informado até o mês', () {
      final snapshots = [informed(jan, 300), informed(nov, 100)];
      expect(investedAt(snapshots, nov.previous), isNull);
      expect(investedAt(snapshots, nov)?.totalCents, 100);
      expect(investedAt(snapshots, dec)?.totalCents, 100);
      expect(investedAt(snapshots, jan.next)?.totalCents, 300);
    });

    test('conta antiga: o valor inicial vale como o informado no 1º mês', () {
      const settings = AppSettings(
        firstMonth: nov,
        initialInvestmentCents: 1000,
      );
      expect(
        effectiveInvestmentSnapshots(settings, [
          informed(jan, 300),
          informed(dec, 200),
        ]).map((s) => (s.monthKey, s.totalCents)),
        [(nov, 1000), (dec, 200), (jan, 300)],
      );
      // O informado no próprio mês vale mais que o inicial antigo.
      expect(
        effectiveInvestmentSnapshots(settings, [informed(nov, 700)])
            .single
            .totalCents,
        700,
      );
      expect(
        effectiveInvestmentSnapshots(const AppSettings(firstMonth: nov), []),
        isEmpty,
      );
    });

    test('o que falta separar por banco nunca é negativo', () {
      InvestmentSnapshot at(int total) => InvestmentSnapshot(
        monthKey: dec,
        totalCents: total,
        banks: const [
          BankBalance(name: 'A', amountCents: 300),
          BankBalance(name: 'B', amountCents: 200),
        ],
      );
      expect(at(800).unallocatedCents, 300);
      expect(at(500).unallocatedCents, 0);
      expect(at(400).unallocatedCents, 0);
    });

    test('a projeção soma a sobra de cada mês ao valor atual', () {
      InvestedValueProjection project(
        MonthKey month,
        int Function(MonthKey) surplus,
      ) => projectInvestedValue(
        currentCents: 1150000,
        month: month,
        today: dec,
        monthlySurplusFor: surplus,
      );

      final plus1 = project(jan, (_) => 300000);
      expect((plus1.currentCents, plus1.addedCents), (1150000, 300000));
      expect((plus1.projectedCents, plus1.monthsAhead), (1450000, 1));

      // Respeita a variação da sobra mês a mês (ex.: cartão que encerra).
      final plus6 = project(
        jun,
        (m) => m.isBefore(const MonthKey(2027, 4)) ? 100000 : 200000,
      );
      expect((plus6.addedCents, plus6.monthsAhead), (900000, 6));

      // Sobra negativa não diminui o valor projetado.
      expect(project(jan, (_) => -50000).projectedCents, 1150000);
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
