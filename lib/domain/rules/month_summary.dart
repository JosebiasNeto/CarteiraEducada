import '../models/models.dart';
import 'card_rules.dart';

/// Situação de um cartão no mês: meta, real e saldo = meta − real.
class CardStatus {
  const CardStatus({required this.entry, required this.detailCents});

  final MonthEntry entry;

  /// Soma das despesas "pagas neste cartão" (detalhe da fatura).
  final int detailCents;

  int get goalCents => entry.goalCents ?? entry.baseCents;
  int? get actualCents => entry.actualCents;

  /// Saldo = meta − real (negativo quando estoura). Sem real, é a meta.
  int get balanceCents => goalCents - (actualCents ?? 0);

  /// O que a fatura vale no caixa: o real, se informado (mesmo abaixo da
  /// meta; a diferença vira sobra); senão, o previsto (a meta).
  int get valueCents => entry.valueCents;

  /// Gasto (o real da fatura; 0 enquanto não informado) contra a meta.
  GoalProgress get progress =>
      GoalProgress(spentCents: actualCents ?? 0, goalCents: goalCents);

  bool get detailExceedsInvoice => detailCents > valueCents;
}

/// Resumo do mês. "Não ocorreu" fica fora de tudo; confirmado ou não, soma.
class MonthSummary {
  const MonthSummary({
    required this.incomesCents,
    required this.expensesCents,
    required this.depositsCents,
    required this.withdrawalsCents,
    required this.cardsTotalCents,
    required this.receivedCents,
    required this.paidCents,
    required this.cards,
    required this.pendingCount,
  });

  factory MonthSummary.of(List<MonthEntry> entries) {
    var incomes = 0;
    var expenses = 0;
    var deposits = 0;
    var withdrawals = 0;
    var cardsTotal = 0;
    var received = 0;
    var paid = 0;
    var pending = 0;
    final detailByCard = <(int, int), int>{};

    for (final e in entries) {
      if (e.isSkipped) continue;
      if (e.status == EntryStatus.pending && !e.isCardDetail) pending++;
      switch (e.kind) {
        case EntryKind.income:
          incomes += e.valueCents;
          if (e.isInvestmentMove) withdrawals += e.valueCents;
          if (e.status == EntryStatus.done) received += e.valueCents;
        case EntryKind.expense:
          if (e.isCardDetail) {
            final key = (e.paidWithCardId!, e.effectiveReferenceMonth.value);
            detailByCard.update(
              key,
              (v) => v + e.valueCents,
              ifAbsent: () => e.valueCents,
            );
            continue;
          }
          expenses += e.valueCents;
          if (e.isInvestmentMove) deposits += e.valueCents;
          if (e.status == EntryStatus.done) paid += e.valueCents;
        case EntryKind.card:
          expenses += e.valueCents;
          cardsTotal += e.valueCents;
          if (e.status == EntryStatus.done) paid += e.valueCents;
      }
    }

    final cards = [
      for (final e in entries)
        if (e.kind == EntryKind.card && !e.isSkipped)
          CardStatus(
            entry: e,
            detailCents: e.sourceId == null
                ? 0
                : detailByCard[(e.sourceId!, e.effectiveReferenceMonth.value)] ??
                      0,
          ),
    ];

    return MonthSummary(
      incomesCents: incomes,
      expensesCents: expenses,
      depositsCents: deposits,
      withdrawalsCents: withdrawals,
      cardsTotalCents: cardsTotal,
      receivedCents: received,
      paidCents: paid,
      cards: cards,
      pendingCount: pending,
    );
  }

  /// Receitas, incluindo saques do investimento.
  final int incomesCents;

  /// Despesas fora do cartão (incluindo depósitos) mais as faturas.
  final int expensesCents;
  final int depositsCents;
  final int withdrawalsCents;

  /// Total das faturas (calculado, não é lançamento).
  final int cardsTotalCents;
  final int receivedCents;
  final int paidCents;
  final List<CardStatus> cards;

  /// Gasto de todos os cartões do mês contra a soma das metas.
  GoalProgress get cardsProgress =>
      GoalProgress.total(cards.map((c) => c.progress));

  /// Lançamentos ainda não confirmados (só informativo).
  final int pendingCount;

  /// Saldo do mês = receitas − despesas. Positivo: sobra. Negativo: déficit.
  int get balanceCents => incomesCents - expensesCents;

  /// Quanto o investimento muda no fechamento: saldo + depósitos − saques.
  int get investmentDeltaCents =>
      balanceCents + depositsCents - withdrawalsCents;
}
