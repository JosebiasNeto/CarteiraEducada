import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'card_rules.dart';

/// Situação de um cartão no mês: meta, gasto e detalhe da fatura.
class CardStatus {
  const CardStatus({required this.entry, required this.detailCents});

  final MonthEntry entry;

  /// Soma das despesas "pagas neste cartão" (detalhe da fatura).
  final int detailCents;

  int get goalCents => entry.goalCents ?? entry.baseCents;
  int? get actualCents => entry.actualCents;

  /// Gasto até agora: o valor atual da fatura ou, se já foi paga, o que ela vale.
  int get spentCents => entry.isDone ? entry.valueCents : actualCents ?? 0;

  /// Gasto contra a meta.
  GoalProgress get progress =>
      GoalProgress(spentCents: spentCents, goalCents: goalCents);

  bool get detailExceedsInvoice => detailCents > entry.forecastCents;
}

/// Total de uma lista de lançamentos, usado em cada seção e no resumo. Fica
/// fora o que foi removido do mês e a despesa que já está numa fatura.
///
/// Com `today`, o que o mês base gerou num mês que já passou só entra se foi
/// executado (veja [countsInMonth]).
int totalOf(Iterable<MonthEntry> entries, {MonthKey? today}) => entries
    .where((e) => !e.isSkipped && !e.isCardDetail && countsInMonth(e, today))
    .fold(0, (sum, e) => sum + e.forecastCents);

/// Receita ou despesa que veio do mês base (fixa ou anual), num mês anterior
/// a `today`, só vale se foi confirmada: o que ficou previsto não aconteceu.
bool countsInMonth(MonthEntry e, MonthKey? today) {
  if (today == null || !e.monthKey.isBefore(today)) return true;
  final fromBase =
      e.source == EntrySource.recurring || e.source == EntrySource.annual;
  return !(fromBase && e.status == EntryStatus.pending);
}

/// Resumo do mês. Faturas de cartão e despesas são somadas à parte, e só se
/// juntam no gasto do mês. O que foi removido do mês fica fora de tudo.
class MonthSummary {
  const MonthSummary({
    required this.incomesCents,
    required this.expensesCents,
    required this.invoicesCents,
    required this.spentCents,
    required this.cards,
  });

  factory MonthSummary.of(List<MonthEntry> all, {MonthKey? today}) {
    final entries = [
      for (final e in all)
        if (countsInMonth(e, today)) e,
    ];
    int total(EntryKind kind) => totalOf(entries.where((e) => e.kind == kind));

    var paidExpenses = 0;
    final detailByCard = <(int, int), int>{};
    for (final e in entries) {
      if (e.isSkipped || e.kind != EntryKind.expense) continue;
      if (e.isCardDetail) {
        final key = (e.paidWithCardId!, e.effectiveReferenceMonth.value);
        detailByCard[key] = (detailByCard[key] ?? 0) + e.valueCents;
      } else if (e.isDone) {
        paidExpenses += e.valueCents;
      }
    }

    final cards = [
      for (final e in entries)
        if (e.kind == EntryKind.card && !e.isSkipped)
          CardStatus(
            entry: e,
            detailCents:
                detailByCard[(e.sourceId, e.effectiveReferenceMonth.value)] ??
                0,
          ),
    ];
    return MonthSummary(
      incomesCents: total(EntryKind.income),
      expensesCents: total(EntryKind.expense),
      invoicesCents: total(EntryKind.card),
      spentCents: cards.fold(paidExpenses, (sum, c) => sum + c.spentCents),
      cards: cards,
    );
  }

  /// Receita prevista: todas as receitas do mês, executadas ou não.
  final int incomesCents;

  /// Despesas previstas, sem as faturas dos cartões.
  final int expensesCents;

  /// Faturas previstas dos cartões.
  final int invoicesCents;

  /// Gasto até agora: despesas executadas e o valor atual das faturas.
  final int spentCents;
  final List<CardStatus> cards;

  /// Gasto previsto: despesas e faturas.
  int get forecastSpentCents => expensesCents + invoicesCents;

  /// Gasto de todos os cartões do mês contra a soma das metas.
  GoalProgress get cardsProgress =>
      GoalProgress.total(cards.map((c) => c.progress));

  /// Receita prevista − gasto até agora.
  int get availableNowCents => incomesCents - spentCents;

  /// Receita prevista − gasto previsto.
  int get forecastBalanceCents => incomesCents - forecastSpentCents;
}
