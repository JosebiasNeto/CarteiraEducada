import '../../core/money/money.dart';
import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'backup_data.dart';
import 'base_totals.dart';

enum DiffKind { added, updated, removed }

class DiffItem {
  const DiffItem({required this.kind, required this.label, this.detail});

  final DiffKind kind;
  final String label;
  final String? detail;
}

/// Resumo comparativo entre o relatório ativo e o JSON prestes a ser importado.
class BackupDiff {
  const BackupDiff({
    required this.initialInvestmentBeforeCents,
    required this.initialInvestmentAfterCents,
    required this.initialMonthBefore,
    required this.initialMonthAfter,
    required this.monthlySurplusBeforeCents,
    required this.monthlySurplusAfterCents,
    required this.cards,
    required this.recurringIncomes,
    required this.recurringExpenses,
    required this.annualItems,
    required this.invoices,
    required this.monthEntries,
    required this.investmentMoves,
  });

  final int initialInvestmentBeforeCents;
  final int initialInvestmentAfterCents;
  final MonthKey initialMonthBefore;
  final MonthKey initialMonthAfter;
  final int monthlySurplusBeforeCents;
  final int monthlySurplusAfterCents;
  final List<DiffItem> cards;
  final List<DiffItem> recurringIncomes;
  final List<DiffItem> recurringExpenses;
  final List<DiffItem> annualItems;
  final List<DiffItem> invoices;
  final List<DiffItem> monthEntries;
  final List<DiffItem> investmentMoves;

  bool get initialInvestmentChanged =>
      initialInvestmentBeforeCents != initialInvestmentAfterCents ||
      initialMonthBefore != initialMonthAfter;

  bool get monthlySurplusChanged =>
      monthlySurplusBeforeCents != monthlySurplusAfterCents;

  int get totalChanges =>
      (initialInvestmentChanged ? 1 : 0) +
      (monthlySurplusChanged ? 1 : 0) +
      cards.length +
      recurringIncomes.length +
      recurringExpenses.length +
      annualItems.length +
      invoices.length +
      monthEntries.length +
      investmentMoves.length;

  bool get hasChanges => totalChanges > 0;
}

/// Calcula o diff entre [current] (relatório ativo) e [incoming] (novo plano).
BackupDiff computeBackupDiff({
  required BackupData current,
  required BackupData incoming,
  required MonthKey today,
}) {
  final initialBefore =
      int.tryParse(current.settings[settingInitialInvestment] ?? '') ?? 0;
  final initialAfter =
      int.tryParse(incoming.settings[settingInitialInvestment] ?? '') ?? 0;
  final monthBefore =
      _monthSetting(current.settings[settingFirstMonth]) ?? today;
  final monthAfter =
      _monthSetting(incoming.settings[settingFirstMonth]) ?? today;

  final surplusBefore = baseTotals(
    month: today,
    recurring: current.recurringItems,
    cards: current.cards,
  ).forecastBalanceCents;
  final surplusAfter = baseTotals(
    month: today,
    recurring: incoming.recurringItems,
    cards: incoming.cards,
  ).forecastBalanceCents;

  final cardsDiff = _diffByIdentity<CreditCard>(
    before: current.cards,
    after: incoming.cards,
    idOf: (c) => c.id,
    nameOf: (c) => _normalize(c.currentOrNext(today).nickname),
    labelOf: (c) => c.currentOrNext(today).label,
    describeAdded: (c) => 'Meta: ${formatCents(c.currentOrNext(today).goalCents)}',
    describeRemoved: (c) => 'Meta era ${formatCents(c.currentOrNext(today).goalCents)}',
    describeChange: (a, b) => _describeCardChange(a, b, today),
  );

  final incomesDiff = _diffByIdentity<RecurringItem>(
    before: current.recurringItems
        .where((r) => r.kind == FlowKind.income)
        .toList(),
    after: incoming.recurringItems
        .where((r) => r.kind == FlowKind.income)
        .toList(),
    idOf: (r) => r.id,
    nameOf: (r) => _normalize(r.currentOrNext(today).name),
    labelOf: (r) => r.currentOrNext(today).name,
    describeAdded: (r) => formatCents(r.currentOrNext(today).amountCents),
    describeRemoved: (r) => 'Era ${formatCents(r.currentOrNext(today).amountCents)}',
    describeChange: (a, b) => _describeRecurringChange(a, b, today),
  );

  final expensesDiff = _diffByIdentity<RecurringItem>(
    before: current.recurringItems
        .where((r) => r.kind == FlowKind.expense)
        .toList(),
    after: incoming.recurringItems
        .where((r) => r.kind == FlowKind.expense)
        .toList(),
    idOf: (r) => r.id,
    nameOf: (r) => _normalize(r.currentOrNext(today).name),
    labelOf: (r) => r.currentOrNext(today).name,
    describeAdded: (r) => formatCents(r.currentOrNext(today).amountCents),
    describeRemoved: (r) => 'Era ${formatCents(r.currentOrNext(today).amountCents)}',
    describeChange: (a, b) => _describeRecurringChange(a, b, today),
  );

  final annualDiff = _diffByIdentity<AnnualItem>(
    before: current.annualItems,
    after: incoming.annualItems,
    idOf: (a) => a.id,
    nameOf: (a) =>
        '${a.currentOrNext(today).kind.name}:${_normalize(a.currentOrNext(today).name)}',
    labelOf: (a) {
      final shown = a.currentOrNext(today);
      return '${shown.name} (${MonthKey.monthNames[shown.monthOfYear - 1]})';
    },
    describeAdded: (a) => formatCents(a.currentOrNext(today).amountCents),
    describeRemoved: (a) => 'Era ${formatCents(a.currentOrNext(today).amountCents)}',
    describeChange: (a, b) => _describeAnnualChange(a, b, today),
  );

  final invoicesDiff = _diffInvoices(current.entries, incoming.entries);
  final entriesDiff = _diffMonthEntries(current.entries, incoming.entries);
  final movesDiff = _diffMoves(current.investmentMoves, incoming.investmentMoves);

  return BackupDiff(
    initialInvestmentBeforeCents: initialBefore,
    initialInvestmentAfterCents: initialAfter,
    initialMonthBefore: monthBefore,
    initialMonthAfter: monthAfter,
    monthlySurplusBeforeCents: surplusBefore,
    monthlySurplusAfterCents: surplusAfter,
    cards: cardsDiff,
    recurringIncomes: incomesDiff,
    recurringExpenses: expensesDiff,
    annualItems: annualDiff,
    invoices: invoicesDiff,
    monthEntries: entriesDiff,
    investmentMoves: movesDiff,
  );
}

String _normalize(String value) => value.trim().toLowerCase();

MonthKey? _monthSetting(String? raw) {
  final parsed = int.tryParse(raw ?? '');
  return parsed == null ? null : MonthKey.fromInt(parsed);
}

List<DiffItem> _diffByIdentity<T>({
  required List<T> before,
  required List<T> after,
  required int Function(T) idOf,
  required String Function(T) nameOf,
  required String Function(T) labelOf,
  required String Function(T) describeAdded,
  required String Function(T) describeRemoved,
  required String? Function(T, T) describeChange,
}) {
  final unmatchedBefore = List<T>.from(before);
  final pairs = <(T, T)>[];
  final added = <T>[];

  for (final item in after) {
    final byId = unmatchedBefore.indexWhere((b) => idOf(b) == idOf(item));
    if (byId >= 0) {
      pairs.add((unmatchedBefore.removeAt(byId), item));
      continue;
    }
    final key = nameOf(item);
    final byName = unmatchedBefore.indexWhere((b) => nameOf(b) == key);
    if (byName >= 0) {
      pairs.add((unmatchedBefore.removeAt(byName), item));
    } else {
      added.add(item);
    }
  }

  return [
    for (final (a, b) in pairs)
      if (describeChange(a, b) case final detail?)
        DiffItem(kind: DiffKind.updated, label: labelOf(b), detail: detail),
    for (final b in added)
      DiffItem(
        kind: DiffKind.added,
        label: labelOf(b),
        detail: describeAdded(b),
      ),
    for (final a in unmatchedBefore)
      DiffItem(
        kind: DiffKind.removed,
        label: labelOf(a),
        detail: describeRemoved(a),
      ),
  ];
}

String? _describeCardChange(CreditCard a, CreditCard b, MonthKey today) {
  final va = a.currentOrNext(today);
  final vb = b.currentOrNext(today);
  final parts = <String>[];
  if (va.goalCents != vb.goalCents) {
    parts.add('Meta: ${formatCents(va.goalCents)} → ${formatCents(vb.goalCents)}');
  }
  if (va.nickname != vb.nickname || va.lastDigits != vb.lastDigits) {
    parts.add('Antes: ${va.nickname}');
  }
  if (a.validTo != b.validTo && b.validTo != null) {
    parts.add('Encerrado em ${b.validTo!.label}');
  } else if (a.effectiveVersions.length != b.effectiveVersions.length &&
      parts.isEmpty) {
    parts.add('Vigência atualizada');
  }
  return parts.isEmpty ? null : parts.join(' · ');
}

String? _describeRecurringChange(
  RecurringItem a,
  RecurringItem b,
  MonthKey today,
) {
  final va = a.currentOrNext(today);
  final vb = b.currentOrNext(today);
  final parts = <String>[];
  if (va.amountCents != vb.amountCents) {
    parts.add('${formatCents(va.amountCents)} → ${formatCents(vb.amountCents)}');
  }
  if (a.validTo != b.validTo && b.validTo != null) {
    parts.add('Encerrado em ${b.validTo!.label}');
  } else if (va.name != vb.name ||
      va.paidWithCardId != vb.paidWithCardId ||
      va.isInvestmentMove != vb.isInvestmentMove ||
      a.effectiveVersions.length != b.effectiveVersions.length) {
    if (parts.isEmpty) parts.add('Cadastro atualizado');
  }
  return parts.isEmpty ? null : parts.join(' · ');
}

String? _describeAnnualChange(AnnualItem a, AnnualItem b, MonthKey today) {
  final va = a.currentOrNext(today);
  final vb = b.currentOrNext(today);
  final parts = <String>[];
  if (va.amountCents != vb.amountCents) {
    parts.add('${formatCents(va.amountCents)} → ${formatCents(vb.amountCents)}');
  }
  if (va.monthOfYear != vb.monthOfYear) {
    parts.add(
      'Mês: ${MonthKey.monthNames[va.monthOfYear - 1]} → '
      '${MonthKey.monthNames[vb.monthOfYear - 1]}',
    );
  }
  if (a.validTo != b.validTo && b.validTo != null) {
    parts.add('Encerrado em ${b.validTo!.label}');
  }
  return parts.isEmpty ? null : parts.join(' · ');
}

List<DiffItem> _diffInvoices(
  List<MonthEntry> before,
  List<MonthEntry> after,
) {
  final beforeCards = [
    for (final e in before)
      if (e.kind == EntryKind.card) e,
  ];
  final afterCards = [
    for (final e in after)
      if (e.kind == EntryKind.card) e,
  ];
  final unmatched = List<MonthEntry>.from(beforeCards);
  final diffs = <DiffItem>[];

  for (final item in afterCards) {
    final byId = unmatched.indexWhere(
      (b) =>
          b.monthKey == item.monthKey &&
          b.sourceId != null &&
          b.sourceId == item.sourceId,
    );
    final idx = byId >= 0
        ? byId
        : unmatched.indexWhere(
            (b) =>
                b.monthKey == item.monthKey &&
                _normalize(b.name) == _normalize(item.name),
          );
    if (idx < 0) {
      if (item.actualCents != null || item.status != EntryStatus.pending) {
        diffs.add(
          DiffItem(
            kind: DiffKind.added,
            label: '${item.name} (${item.monthKey.label})',
            detail: _invoiceStateText(item),
          ),
        );
      }
      continue;
    }
    final prev = unmatched.removeAt(idx);
    if (prev.actualCents == item.actualCents &&
        prev.status == item.status &&
        prev.goalCents == item.goalCents &&
        prev.plannedCents == item.plannedCents &&
        prev.note == item.note) {
      continue;
    }
    diffs.add(
      DiffItem(
        kind: DiffKind.updated,
        label: '${item.name} (${item.monthKey.label})',
        detail: '${_invoiceStateText(prev)} → ${_invoiceStateText(item)}',
      ),
    );
  }

  for (final prev in unmatched) {
    if (prev.actualCents == null && prev.status == EntryStatus.pending) {
      continue;
    }
    diffs.add(
      DiffItem(
        kind: DiffKind.removed,
        label: '${prev.name} (${prev.monthKey.label})',
        detail: _invoiceStateText(prev),
      ),
    );
  }
  return diffs;
}

String _invoiceStateText(MonthEntry e) {
  final amount = e.actualCents ?? e.goalCents ?? e.plannedCents;
  final prefix = e.actualCents == null && e.status == EntryStatus.pending
      ? 'Meta '
      : '';
  return '$prefix${formatCents(amount)} (${_statusText(e.status, isCard: true)})';
}

List<DiffItem> _diffMonthEntries(
  List<MonthEntry> before,
  List<MonthEntry> after,
) {
  final beforeNonCard = [
    for (final e in before)
      if (e.kind != EntryKind.card) e,
  ];
  final afterNonCard = [
    for (final e in after)
      if (e.kind != EntryKind.card) e,
  ];
  final unmatched = List<MonthEntry>.from(beforeNonCard);
  final diffs = <DiffItem>[];

  for (final item in afterNonCard) {
    final idx = _matchEntryIndex(unmatched, item);
    if (idx < 0) {
      if (item.source == EntrySource.oneOff ||
          item.source == EntrySource.adjustment ||
          item.actualCents != null ||
          item.status != EntryStatus.pending ||
          item.isMoved) {
        diffs.add(
          DiffItem(
            kind: DiffKind.added,
            label: '${item.name} (${item.monthKey.label})',
            detail:
                '${formatCents(item.valueCents)} (${_statusText(item.status)})',
          ),
        );
      }
      continue;
    }
    final prev = unmatched.removeAt(idx);
    if (prev.plannedCents == item.plannedCents &&
        prev.actualCents == item.actualCents &&
        prev.status == item.status &&
        prev.note == item.note &&
        prev.paidWithCardId == item.paidWithCardId) {
      continue;
    }
    diffs.add(
      DiffItem(
        kind: DiffKind.updated,
        label: '${item.name} (${item.monthKey.label})',
        detail:
            '${formatCents(prev.valueCents)} (${_statusText(prev.status)}) → '
            '${formatCents(item.valueCents)} (${_statusText(item.status)})',
      ),
    );
  }

  for (final prev in unmatched) {
    if (prev.source != EntrySource.oneOff &&
        prev.source != EntrySource.adjustment &&
        prev.actualCents == null &&
        prev.status == EntryStatus.pending) {
      continue;
    }
    diffs.add(
      DiffItem(
        kind: DiffKind.removed,
        label: '${prev.name} (${prev.monthKey.label})',
        detail: formatCents(prev.valueCents),
      ),
    );
  }
  return diffs;
}

int _matchEntryIndex(List<MonthEntry> pool, MonthEntry target) {
  if (target.originKey != null) {
    final byOrigin = pool.indexWhere(
      (e) =>
          e.monthKey == target.monthKey &&
          e.kind == target.kind &&
          e.originKey == target.originKey &&
          e.referenceMonthKey == target.referenceMonthKey,
    );
    if (byOrigin >= 0) return byOrigin;
  }
  return pool.indexWhere(
    (e) =>
        e.monthKey == target.monthKey &&
        e.kind == target.kind &&
        e.source == target.source &&
        _normalize(e.name) == _normalize(target.name) &&
        e.referenceMonthKey == target.referenceMonthKey,
  );
}

List<DiffItem> _diffMoves(
  List<InvestmentMove> before,
  List<InvestmentMove> after,
) {
  final unmatched = List<InvestmentMove>.from(before);
  final diffs = <DiffItem>[];
  for (final item in after) {
    final idx = unmatched.indexWhere(
      (m) =>
          m.monthKey == item.monthKey &&
          m.amountCents == item.amountCents &&
          (m.note ?? '') == (item.note ?? ''),
    );
    if (idx >= 0) {
      unmatched.removeAt(idx);
      continue;
    }
    final kindLabel = item.amountCents >= 0 ? 'Rendimento' : 'Prejuízo';
    final note = item.note?.trim();
    final label = note != null && note.isNotEmpty
        ? '$kindLabel · $note (${item.monthKey.label})'
        : '$kindLabel (${item.monthKey.label})';
    diffs.add(
      DiffItem(
        kind: DiffKind.added,
        label: label,
        detail: formatCents(item.amountCents.abs()),
      ),
    );
  }
  for (final prev in unmatched) {
    final kindLabel = prev.amountCents >= 0 ? 'Rendimento' : 'Prejuízo';
    final note = prev.note?.trim();
    final label = note != null && note.isNotEmpty
        ? '$kindLabel · $note (${prev.monthKey.label})'
        : '$kindLabel (${prev.monthKey.label})';
    diffs.add(
      DiffItem(
        kind: DiffKind.removed,
        label: label,
        detail: formatCents(prev.amountCents.abs()),
      ),
    );
  }
  return diffs;
}

String _statusText(EntryStatus status, {bool isCard = false}) => switch (status) {
  EntryStatus.pending => isCard ? 'em aberto' : 'previsto',
  EntryStatus.done => isCard ? 'paga' : 'executado',
  EntryStatus.skipped => 'removido',
};
