import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_summary.dart';
import '../../home/store/month_store.dart';
import 'entry_sheets.dart';
import 'entry_tile.dart';

/// O que identifica um lançamento na lista, além do nome e do valor.
String? entryTags(MonthEntry e) {
  final tags = [
    if (e.kind == EntryKind.card) ...[
      'meta ${formatCents(e.goalCents ?? e.baseCents)}',
      if (e.actualCents != null) 'fatura ${formatCents(e.actualCents!)}',
    ],
    if (e.source == EntrySource.annual) 'anual',
    if (e.source == EntrySource.adjustment) 'ajuste',
    if (e.isCardDetail) 'já está na fatura',
    if (e.isInvestmentMove)
      e.kind == EntryKind.income
          ? 'saque do investimento'
          : 'depósito no investimento',
  ];
  return tags.isEmpty ? null : tags.join(' · ');
}

/// Do primeiro ao último dia; sem dia, no fim.
List<MonthEntry> sortedByDay(Iterable<MonthEntry> entries) =>
    entries.toList()..sort((a, b) => (a.day ?? 99).compareTo(b.day ?? 99));

/// Seção editável da aba Mês atual.
class EntrySection extends StatelessWidget {
  const EntrySection({
    super.key,
    required this.title,
    required this.entries,
    this.hint,
    this.emptyText,
    this.addLabel,
    this.onAdd,
  });

  final String title;
  final Iterable<MonthEntry> entries;
  final String? hint;
  final String? emptyText;
  final String? addLabel;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return Watch(
      (context) => CollapsibleSection(
        title: title,
        hint: hint,
        totalCents: totalOf(entries),
        children: [
          for (final e in sortedByDay(entries))
            EntryTile(
              entry: e,
              subtitle: entryTags(e),
              overdue: store.overdue.value.contains(e),
              onTap: () => e.kind == EntryKind.card
                  ? showCardSheet(context, store, e)
                  : showEntrySheet(context, store, e),
              onToggle: () => e.isDone ? store.undo(e) : store.confirm(e),
            ),
          if (entries.isEmpty && emptyText != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(emptyText!),
            ),
          if (onAdd != null) AddTile(label: addLabel!, onTap: onAdd!),
        ],
      ),
    );
  }
}
