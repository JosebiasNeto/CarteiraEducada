import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/entry_state.dart';

/// Linha de um lançamento com estado, dia e valor.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.subtitle,
  });

  final MonthEntry entry;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final state = displayStateOf(entry);
    final cs = Theme.of(context).colorScheme;
    final skipped = state == EntryDisplayState.skipped;
    final done =
        state == EntryDisplayState.confirmed ||
        state == EntryDisplayState.adjusted;
    final differs =
        state == EntryDisplayState.changed ||
        state == EntryDisplayState.adjusted;
    final parts = [
      if (entry.day != null) 'dia ${entry.day}',
      displayStateLabel(state),
      ?subtitle,
    ];
    return ListTile(
      onTap: onTap,
      leading: Icon(
        skipped
            ? Icons.block
            : done
            ? Icons.check_circle
            : Icons.radio_button_unchecked,
        color: done ? Colors.green.shade700 : cs.outline,
      ),
      title: Text(
        entry.name,
        style: skipped
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text(parts.join(' · ')),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatCents(entry.valueCents),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: skipped ? cs.outline : null,
              decoration: skipped ? TextDecoration.lineThrough : null,
            ),
          ),
          if (differs)
            Text(
              formatCents(entry.baseCents),
              style: TextStyle(
                fontSize: 12,
                color: cs.outline,
                decoration: TextDecoration.lineThrough,
              ),
            ),
        ],
      ),
    );
  }
}

/// Título de seção de lista com total opcional.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.totalCents});

  final String title;
  final int? totalCents;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(
      color: Theme.of(context).colorScheme.primary,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        children: [
          Expanded(child: Text(title, style: style)),
          if (totalCents != null) Text(formatCents(totalCents!), style: style),
        ],
      ),
    );
  }
}
