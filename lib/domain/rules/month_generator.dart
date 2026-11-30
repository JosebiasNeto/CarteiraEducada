import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Gera os lançamentos de um mês a partir do mês base, dos itens anuais e
/// dos cartões vigentes naquele mês (respeitando versões por vigência).
/// Função pura: não grava nada.
List<MonthEntry> generateMonth({
  required MonthKey month,
  required List<RecurringItem> recurring,
  required List<AnnualItem> annual,
  required List<CreditCard> cards,
}) {
  final activeCards = <CreditCard>[];
  for (final c in cards) {
    final resolved = c.at(month);
    if (resolved != null) activeCards.add(resolved);
  }
  activeCards.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  final activeCardIds = {for (final c in activeCards) c.id};

  int? cardOrNull(int? id) =>
      id != null && activeCardIds.contains(id) ? id : null;
  int? dayOrNull(int? day) => day == null ? null : month.clampDay(day);

  final sortedRecurring = [...recurring]
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  final entries = <MonthEntry>[];

  for (final item in sortedRecurring) {
    final active = item.at(month);
    if (active == null) continue;
    entries.add(
      MonthEntry(
        monthKey: month,
        kind: active.kind == FlowKind.income
            ? EntryKind.income
            : EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: active.id,
        name: active.name,
        baseCents: active.amountCents,
        plannedCents: active.amountCents,
        paidWithCardId:
            active.kind == FlowKind.expense && !active.isInvestmentMove
            ? cardOrNull(active.paidWithCardId)
            : null,
        isInvestmentMove: active.isInvestmentMove,
        day: dayOrNull(active.day),
      ),
    );
  }

  for (final item in annual) {
    final active = item.at(month);
    if (active == null || month.month != active.monthOfYear) continue;
    entries.add(
      MonthEntry(
        monthKey: month,
        kind: active.kind == FlowKind.income
            ? EntryKind.income
            : EntryKind.expense,
        source: EntrySource.annual,
        sourceId: active.id,
        name: active.name,
        baseCents: active.amountCents,
        plannedCents: active.amountCents,
        paidWithCardId:
            active.kind == FlowKind.expense && !active.isInvestmentMove
            ? cardOrNull(active.paidWithCardId)
            : null,
        isInvestmentMove: active.isInvestmentMove,
        day: dayOrNull(active.day),
      ),
    );
  }

  for (final card in activeCards) {
    entries.add(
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
    );
  }

  return entries;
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
/// - Item novo do mês base: entra no mês (a menos que já tenha sido movido
///   deste mês para outro, informado em `movedOutOriginKeys`).
/// - Item que mudou: só é atualizado se o lançamento ainda está intocado
///   (previsto, sem real, não movido e com o previsto igual ao base).
/// - Item que saiu do mês base: só some se ainda estiver intocado.
/// - Avulsos, ajustes e itens movidos de outro mês nunca são tocados.
ReconcilePlan reconcileMonth({
  required List<MonthEntry> existing,
  required List<MonthEntry> generated,
  Set<String> movedOutOriginKeys = const {},
}) {
  final byOrigin = <String, MonthEntry>{
    for (final e in existing)
      if (e.originKey != null && !e.isMoved) e.originKey!: e,
  };
  final generatedKeys = <String>{};
  final toInsert = <MonthEntry>[];
  final toUpdate = <MonthEntry>[];

  for (final g in generated) {
    final key = g.originKey!;
    generatedKeys.add(key);
    final current = byOrigin[key];
    if (current == null) {
      if (!movedOutOriginKeys.contains(key)) {
        toInsert.add(g);
      }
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
          !e.isMoved &&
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
