import 'dart:convert';
import 'dart:math' as math;

/// Maior taxa anual aceita: 100%.
const maxAnnualRateBps = 10000;

const projectionYears = [1, 5, 10, 20, 30];

/// Inflação anual usada para trazer os valores a valores de hoje: 4,5%
/// (IPCA, em centésimos de ponto percentual).
const projectionInflationBps = 450;

/// Valor de daqui a `years` anos, trazido a valores de hoje.
int toTodayValue(
  int cents,
  int years, {
  int inflationBps = projectionInflationBps,
}) => (cents / math.pow(1 + inflationBps / 10000, years)).round();

class ProjectionPoint {
  const ProjectionPoint({
    required this.years,
    required this.balanceCents,
    required this.monthlyIncomeCents,
    required this.balanceTodayCents,
    required this.monthlyIncomeTodayCents,
  });

  final int years;
  final int balanceCents;

  /// Renda passiva: quanto o patrimônio rende num mês.
  final int monthlyIncomeCents;

  /// O patrimônio e a renda passiva em valores de hoje (sem a inflação).
  final int balanceTodayCents;
  final int monthlyIncomeTodayCents;
}

/// Taxa mensal equivalente, em juros compostos (`annualRateBps`: 13,75% = 1375).
double monthlyRate(int annualRateBps) =>
    math.pow(1 + annualRateBps / 10000, 1 / 12) - 1.0;

/// Projeta o patrimônio com aporte no fim de cada mês. O saldo é arredondado
/// para centavos todo mês, e saldo negativo não rende.
List<ProjectionPoint> projectInvestment({
  required int balanceCents,
  required int monthlyCents,
  required int annualRateBps,
  List<int> years = projectionYears,
}) {
  final rate = monthlyRate(annualRateBps);
  int interest(int cents) => cents <= 0 ? 0 : (cents * rate).round();

  final points = <ProjectionPoint>[];
  var balance = balanceCents;
  var month = 0;
  for (final year in years) {
    for (; month < year * 12; month++) {
      balance += interest(balance) + monthlyCents;
    }
    final income = interest(balance);
    points.add(
      ProjectionPoint(
        years: year,
        balanceCents: balance,
        monthlyIncomeCents: income,
        balanceTodayCents: toTodayValue(balance, year),
        monthlyIncomeTodayCents: toTodayValue(income, year),
      ),
    );
  }
  return points;
}

/// `13,75%`
String formatRate(int bps) =>
    '${bps ~/ 100},${(bps % 100).toString().padLeft(2, '0')}%';

/// Lê `13,75`, `13.75` ou `13,75%`. `null` se não for uma taxa de 0 a 100%.
int? parseRate(String text) {
  final match = RegExp(
    r'^(\d{1,3})(?:[.,](\d{1,2}))?\s*%?$',
  ).firstMatch(text.trim());
  if (match == null) return null;
  final bps =
      int.parse(match[1]!) * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
  return bps > maxAnnualRateBps ? null : bps;
}

/// Lê a resposta da série 432 do Banco Central:
/// `[{"data":"03/12/2026","valor":"13.75"}]`.
int? parseSelicResponse(String body) {
  try {
    if (jsonDecode(body) case [..., {'valor': final String value}]) {
      return parseRate(value);
    }
  } on FormatException {
    // Resposta que não é JSON (ex.: página de erro).
  }
  return null;
}
