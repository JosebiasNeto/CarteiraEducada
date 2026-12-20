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
int totalOf(Iterable<MonthEntry> entries) => entries
    .where((e) => !e.isSkipped && !e.isCardDetail)
    .fold(0, (sum, e) => sum + e.forecastCents);

/// Resumo do mês. Faturas de cartão e despesas são somadas à parte, e só se
/// juntam no gasto do mês. O que foi removido do mês fica fora de tudo.
class MonthSummary {
  const MonthSummary({
    required this.incomesCents,
    required this.expensesCents,
    required this.invoicesCents,
    required this.spentCents,
    required this.cards,
    this.receivedIncomesCents = 0,
    this.paidExpensesCents = 0,
    this.paidInvoicesCents = 0,
  });

  factory MonthSummary.of(List<MonthEntry> entries) {
    int total(EntryKind kind) => totalOf(entries.where((e) => e.kind == kind));

    var receivedIncomes = 0;
    var paidExpenses = 0;
    var paidInvoices = 0;
    final detailByCard = <(int, int), int>{};
    for (final e in entries) {
      if (e.isSkipped) continue;
      if (e.kind == EntryKind.income) {
        if (e.isDone) receivedIncomes += e.valueCents;
        continue;
      }
      if (e.kind == EntryKind.card) {
        if (e.isDone) paidInvoices += e.valueCents;
        continue;
      }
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
      receivedIncomesCents: receivedIncomes,
      paidExpensesCents: paidExpenses,
      paidInvoicesCents: paidInvoices,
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

  /// Receitas efetivamente recebidas (`isDone`).
  final int receivedIncomesCents;

  /// Despesas efetivamente pagas (`isDone`), sem detalhes de cartão.
  final int paidExpensesCents;

  /// Faturas efetivamente pagas (`isDone`).
  final int paidInvoicesCents;

  /// Soma do gasto atual/comprometido dos cartões do mês.
  int get cardsSpentCents => cards.fold(0, (sum, c) => sum + c.spentCents);

  /// Resultado efetivamente realizado no mês.
  int get realizedBalanceCents =>
      receivedIncomesCents - paidExpensesCents - paidInvoicesCents;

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
