import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Gera os lançamentos de um mês a partir do mês base, dos itens anuais e
/// dos cartões vigentes. Função pura: não grava nada.
List<MonthEntry> generateMonth({
  required MonthKey month,
  required List<RecurringItem> recurring,
  required List<AnnualItem> annual,
  required List<CreditCard> cards,
}) {
  final activeCardIds = {
    for (final c in cards)
      if (c.isActiveIn(month)) c.id,
  };
  int? cardOrNull(int? id) =>
      id != null && activeCardIds.contains(id) ? id : null;
  int? dayOrNull(int? day) => day == null ? null : month.clampDay(day);

  final sortedRecurring = [...recurring]
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  final sortedCards = [...cards]
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  return [
    for (final item in sortedRecurring)
      if (item.isActiveIn(month))
        MonthEntry(
          monthKey: month,
          kind: item.kind == FlowKind.income
              ? EntryKind.income
              : EntryKind.expense,
          source: EntrySource.recurring,
          sourceId: item.id,
          name: item.name,
          baseCents: item.amountCents,
          plannedCents: item.amountCents,
          paidWithCardId:
              item.kind == FlowKind.expense && !item.isInvestmentMove
              ? cardOrNull(item.paidWithCardId)
              : null,
          isInvestmentMove: item.isInvestmentMove,
          day: dayOrNull(item.day),
        ),
    for (final item in annual)
      if (item.occursIn(month))
        MonthEntry(
          monthKey: month,
          kind: item.kind == FlowKind.income
              ? EntryKind.income
              : EntryKind.expense,
          source: EntrySource.annual,
          sourceId: item.id,
          name: item.name,
          baseCents: item.amountCents,
          plannedCents: item.amountCents,
          paidWithCardId:
              item.kind == FlowKind.expense && !item.isInvestmentMove
              ? cardOrNull(item.paidWithCardId)
              : null,
          isInvestmentMove: item.isInvestmentMove,
          day: dayOrNull(item.day),
        ),
    for (final card in sortedCards)
      if (card.isActiveIn(month))
        MonthEntry(
          monthKey: month,
          kind: EntryKind.card,
          source: EntrySource.card,
          sourceId: card.id,
          name: card.label,
          baseCents: card.goalCents,
          plannedCents: card.goalCents,
          goalCents: card.goalCents,
          day: month.clampDay(card.paymentDay),
        ),
  ];
}

/// O que muda num mês gravado (e aberto) quando o mês base muda.
class ReconcilePlan {
  const ReconcilePlan({
    this.toInsert = const [],
    this.toUpdate = const [],
    this.toDelete = const [],
  });

  final List<MonthEntry> toInsert;
  final List<MonthEntry> toUpdate;
  final List<MonthEntry> toDelete;

  bool get isEmpty => toInsert.isEmpty && toUpdate.isEmpty && toDelete.isEmpty;
}

/// Compara um mês gravado com o que o mês base geraria hoje.
///
/// - Item novo do mês base: entra no mês.
/// - Item que mudou: só é atualizado se o lançamento ainda está intocado
///   (previsto, sem real e com o previsto igual ao base).
/// - Item que saiu do mês base: só some se ainda estiver intocado.
/// - Avulsos e ajustes nunca são tocados.
ReconcilePlan reconcileMonth({
  required List<MonthEntry> existing,
  required List<MonthEntry> generated,
}) {
  final byOrigin = <String, MonthEntry>{
    for (final e in existing)
      if (e.originKey != null) e.originKey!: e,
  };
  final generatedKeys = <String>{};
  final toInsert = <MonthEntry>[];
  final toUpdate = <MonthEntry>[];

  for (final g in generated) {
    final key = g.originKey!;
    generatedKeys.add(key);
    final current = byOrigin[key];
    if (current == null) {
      toInsert.add(g);
      continue;
    }
    if (!current.isUntouched) continue;
    final changed =
        current.name != g.name ||
        current.baseCents != g.baseCents ||
        current.day != g.day ||
        current.goalCents != g.goalCents ||
        current.paidWithCardId != g.paidWithCardId ||
        current.isInvestmentMove != g.isInvestmentMove;
    if (changed) {
      toUpdate.add(
        current.copyWith(
          name: g.name,
          baseCents: g.baseCents,
          plannedCents: g.plannedCents,
          day: () => g.day,
          goalCents: () => g.goalCents,
          paidWithCardId: () => g.paidWithCardId,
          isInvestmentMove: g.isInvestmentMove,
        ),
      );
    }
  }

  final toDelete = [
    for (final e in existing)
      if (e.originKey != null &&
          !generatedKeys.contains(e.originKey) &&
          e.isUntouched)
        e,
  ];

  return ReconcilePlan(
    toInsert: toInsert,
    toUpdate: toUpdate,
    toDelete: toDelete,
  );
}
