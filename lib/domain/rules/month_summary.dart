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

/// Resumo do mês. O que foi removido do mês fica fora de tudo.
class MonthSummary {
  const MonthSummary({
    required this.incomesCents,
    required this.expensesCents,
    required this.spentCents,
    required this.cards,
  });

  factory MonthSummary.of(List<MonthEntry> entries) {
    var incomes = 0;
    var expenses = 0;
    var spent = 0;
    final detailByCard = <(int, int), int>{};

    for (final e in entries) {
      if (e.isSkipped) continue;
      if (e.isCardDetail) {
        final key = (e.paidWithCardId!, e.effectiveReferenceMonth.value);
        detailByCard[key] = (detailByCard[key] ?? 0) + e.valueCents;
        continue;
      }
      switch (e.kind) {
        case EntryKind.income:
          incomes += e.forecastCents;
        case EntryKind.expense:
          expenses += e.forecastCents;
          if (e.isDone) spent += e.valueCents;
        case EntryKind.card:
          expenses += e.forecastCents;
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
      incomesCents: incomes,
      expensesCents: expenses,
      spentCents: cards.fold(spent, (sum, c) => sum + c.spentCents),
      cards: cards,
    );
  }

  /// Receita prevista: todas as receitas do mês, executadas ou não.
  final int incomesCents;

  /// Gasto previsto: todas as despesas e faturas do mês.
  final int expensesCents;

  /// Gasto até agora: despesas executadas e o valor atual das faturas.
  final int spentCents;
  final List<CardStatus> cards;

  /// Gasto de todos os cartões do mês contra a soma das metas.
  GoalProgress get cardsProgress =>
      GoalProgress.total(cards.map((c) => c.progress));

  /// Receita prevista − gasto até agora.
  int get availableNowCents => incomesCents - spentCents;

  /// Receita prevista − gasto previsto.
  int get forecastBalanceCents => incomesCents - expensesCents;
}
