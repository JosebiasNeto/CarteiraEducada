import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Quanto um lançamento muda o valor investido. Só o executado conta, e a
/// despesa paga no cartão já está na fatura. Depósitos e saques são neutros:
/// o dinheiro só muda de lugar.
int investmentEffectOf(MonthEntry e) {
  if (!e.isDone || e.isCardDetail || e.isInvestmentMove) return 0;
  return e.kind == EntryKind.income ? e.valueCents : -e.valueCents;
}

/// O valor investido, sempre calculado: valor inicial + resultado do que foi
/// executado em cada mês + rendimentos − prejuízos.
class InvestmentLedger {
  const InvestmentLedger({
    required this.settings,
    required this.entries,
    required this.moves,
  });

  final AppSettings settings;

  /// Lançamentos de todos os meses (os não executados são ignorados).
  final List<MonthEntry> entries;
  final List<InvestmentMove> moves;

  /// Meses antes do valor inicial não contam.
  bool counts(MonthKey month) => !month.isBefore(settings.firstMonth);

  /// Receitas executadas no mês.
  int incomesIn(MonthKey month) => _effectIn(month, EntryKind.income);

  /// Despesas executadas no mês, sem as faturas (valor positivo).
  int expensesIn(MonthKey month) => -_effectIn(month, EntryKind.expense);

  /// Faturas pagas no mês (valor positivo).
  int invoicesIn(MonthKey month) => -_effectIn(month, EntryKind.card);

  /// Rendimentos menos prejuízos do mês.
  int movesIn(MonthKey month) =>
      moves.where((m) => m.monthKey == month).map((m) => m.amountCents).sum;

  /// Rendimentos do mês (valor positivo).
  int gainsIn(MonthKey month) => moves
      .where((m) => m.monthKey == month && m.amountCents > 0)
      .map((m) => m.amountCents)
      .sum;

  /// Prejuízos do mês (valor positivo).
  int lossesIn(MonthKey month) => moves
      .where((m) => m.monthKey == month && m.amountCents < 0)
      .map((m) => -m.amountCents)
      .sum;

  /// Valor investido no começo do mês.
  int balanceAtStartOf(MonthKey month) =>
      settings.initialInvestmentCents +
      entries
          .where((e) => counts(e.monthKey) && e.monthKey.isBefore(month))
          .map(investmentEffectOf)
          .sum +
      moves
          .where((m) => counts(m.monthKey) && m.monthKey.isBefore(month))
          .map((m) => m.amountCents)
          .sum;

  /// Valor investido no fim do mês, com o que foi executado até agora.
  int balanceAtEndOf(MonthKey month) => balanceAtStartOf(month.next);

  int _effectIn(MonthKey month, EntryKind kind) => entries
      .where((e) => e.monthKey == month && e.kind == kind)
      .map(investmentEffectOf)
      .sum;
}

/// Fotografia do saldo de investimento em um mês: realizado (passado/atual) ou
/// estimado (meses futuros acumulados com base na sobra do Mês base).
class InvestmentMonthSnapshot {
  const InvestmentMonthSnapshot({
    required this.month,
    required this.balanceCents,
    required this.isEstimated,
    required this.realizedBaseCents,
    required this.estimatedAddedCents,
    required this.monthsAhead,
  });

  final MonthKey month;
  final int balanceCents;
  final bool isEstimated;
  final int realizedBaseCents;
  final int estimatedAddedCents;
  final int monthsAhead;
}

/// Calcula o saldo de investimento em `month`.
///
/// - Passado e mês atual: apenas o saldo efetivamente realizado no [ledger].
/// - Meses futuros: saldo realizado até `today` + sobra mensal positiva do
///   Mês base acumulada mês a mês (sem rendimentos futuros).
InvestmentMonthSnapshot investmentSnapshotAt({
  required InvestmentLedger ledger,
  required MonthKey month,
  required MonthKey today,
  required int Function(MonthKey futureMonth) monthlySurplusFor,
}) {
  if (!month.isAfter(today)) {
    final realized = ledger.balanceAtEndOf(month);
    return InvestmentMonthSnapshot(
      month: month,
      balanceCents: realized,
      isEstimated: false,
      realizedBaseCents: realized,
      estimatedAddedCents: 0,
      monthsAhead: 0,
    );
  }

  final realizedAtToday = ledger.counts(today)
      ? ledger.balanceAtEndOf(today)
      : ledger.settings.initialInvestmentCents;

  var added = 0;
  var monthsAhead = 0;
  var cursor = today.next;
  while (!cursor.isAfter(month) && monthsAhead < 1200) {
    if (ledger.counts(cursor)) {
      final surplus = monthlySurplusFor(cursor);
      if (surplus > 0) added += surplus;
      monthsAhead++;
    }
    cursor = cursor.next;
  }

  return InvestmentMonthSnapshot(
    month: month,
    balanceCents: realizedAtToday + added,
    isEstimated: true,
    realizedBaseCents: realizedAtToday,
    estimatedAddedCents: added,
    monthsAhead: monthsAhead,
  );
}

extension on Iterable<int> {
  int get sum => fold(0, (total, value) => total + value);
}
