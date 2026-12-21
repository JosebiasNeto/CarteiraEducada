import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Valores investidos informados, em ordem de mês.
///
/// O valor investido é sempre o último que a pessoa informou: receitas,
/// despesas, faturas e rendimentos não mudam esse valor (D36). Contas antigas
/// só têm o valor inicial; ele vale como o informado no primeiro mês.
List<InvestmentSnapshot> effectiveInvestmentSnapshots(
  AppSettings settings,
  List<InvestmentSnapshot> snapshots,
) {
  final hasFirstMonth = snapshots.any((s) => s.monthKey == settings.firstMonth);
  return [
    ...snapshots,
    if (settings.initialInvestmentCents > 0 && !hasFirstMonth)
      InvestmentSnapshot(
        monthKey: settings.firstMonth,
        totalCents: settings.initialInvestmentCents,
      ),
  ]..sort((a, b) => a.monthKey.compareTo(b.monthKey));
}

/// O último valor informado até `month`, ou `null` se ainda não havia nenhum.
InvestmentSnapshot? investedAt(
  List<InvestmentSnapshot> snapshots,
  MonthKey month,
) {
  InvestmentSnapshot? latest;
  for (final s in snapshots) {
    if (s.monthKey.isAfter(month)) continue;
    if (latest == null || s.monthKey.isAfter(latest.monthKey)) latest = s;
  }
  return latest;
}

/// Quanto se projeta ter num mês futuro. Não é dinheiro investido.
class InvestedValueProjection {
  const InvestedValueProjection({
    required this.month,
    required this.currentCents,
    required this.addedCents,
    required this.monthsAhead,
  });

  final MonthKey month;

  /// O valor realmente investido hoje, de onde a projeção parte.
  final int currentCents;

  /// Aportes previstos até o mês, sem rendimentos.
  final int addedCents;
  final int monthsAhead;

  int get projectedCents => currentCents + addedCents;
}

/// Projeta o valor de `month`, depois de `today`: o valor atual mais a sobra
/// mensal positiva do Mês base de cada mês até lá.
InvestedValueProjection projectInvestedValue({
  required int currentCents,
  required MonthKey month,
  required MonthKey today,
  required int Function(MonthKey futureMonth) monthlySurplusFor,
}) {
  var added = 0;
  var monthsAhead = 0;
  var cursor = today.next;
  while (!cursor.isAfter(month) && monthsAhead < 1200) {
    final surplus = monthlySurplusFor(cursor);
    if (surplus > 0) added += surplus;
    monthsAhead++;
    cursor = cursor.next;
  }
  return InvestedValueProjection(
    month: month,
    currentCents: currentCents,
    addedCents: added,
    monthsAhead: monthsAhead,
  );
}
