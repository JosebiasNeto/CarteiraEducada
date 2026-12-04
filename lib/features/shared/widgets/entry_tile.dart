import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/entry_state.dart';
import '../../../domain/rules/month_summary.dart';
import 'form_fields.dart';

/// Linha de um lançamento com estado, dia e valor. Sem `onTap` e `onToggle`, é
/// só leitura.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    this.onTap,
    this.onToggle,
    this.subtitle,
    this.overdue = false,
  });

  final MonthEntry entry;
  final VoidCallback? onTap;

  /// Marca ou desmarca como executado, pelo ícone. Num item previsto, deslizar
  /// para a direita faz o mesmo.
  final Future<void> Function()? onToggle;
  final String? subtitle;
  final bool overdue;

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
      if (overdue) 'data passada',
      displayStateLabel(state),
      if (entry.isMoved) 'de ${entry.referenceMonthKey!.label}',
      ?subtitle,
    ];
    final canToggle = onToggle != null && !skipped && !entry.isCardDetail;
    final icon = Icon(
      skipped
          ? Icons.block
          : done
          ? Icons.check_circle
          : overdue
          ? Icons.schedule
          : Icons.radio_button_unchecked,
      color: done
          ? Colors.green.shade700
          : overdue
          ? cs.error
          : cs.outline,
    );
    final tile = ListTile(
      onTap: onTap,
      leading: canToggle
          ? IconButton(
              tooltip: done ? 'Desfazer execução' : 'Marcar como executado',
              icon: icon,
              onPressed: onToggle,
            )
          : SizedBox(width: 48, child: icon),
      title: Text(
        entry.name,
        style: skipped
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text(
        parts.join(' · '),
        style: overdue ? TextStyle(color: cs.error) : null,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatCents(entry.forecastCents),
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

    if (!canToggle || done) return tile;

    return Dismissible(
      key: ValueKey(
        'swipe-${entry.id ?? entry.originKey ?? entry.name}-'
        '${entry.monthKey.value}-${entry.effectiveReferenceMonth.value}',
      ),
      direction: DismissDirection.startToEnd,
      background: Container(
        color: Colors.green.shade700,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Row(
          children: [
            Icon(Icons.check, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Executado',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        await onToggle!();
        return false;
      },
      child: tile,
    );
  }
}

/// "+ Adicionar..." no fim de uma seção.
class AddTile extends StatelessWidget {
  const AddTile({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.add),
    title: Text(label),
    onTap: onTap,
  );
}

/// Título de seção de lista.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(title, style: _sectionStyle(context)),
  );
}

/// Seção com o total no cabeçalho, que recolhe e expande (começa expandida).
class CollapsibleSection extends StatelessWidget {
  const CollapsibleSection({
    super.key,
    required this.title,
    required this.totalCents,
    required this.children,
    this.hint,
  });

  final String title;
  final int totalCents;
  final List<Widget> children;

  /// O que entra na seção.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final style = _sectionStyle(context);
    return ExpansionTile(
      initiallyExpanded: true,
      shape: const Border(),
      title: Row(
        children: [
          Expanded(child: Text(title, style: style)),
          Text(formatCents(totalCents), style: style),
        ],
      ),
      subtitle: hint == null
          ? null
          : Text(hint!, style: Theme.of(context).textTheme.bodySmall),
      children: children,
    );
  }
}

TextStyle? _sectionStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .titleSmall
    ?.copyWith(color: Theme.of(context).colorScheme.primary);

/// Total geral no topo de uma aba: receitas, cartões, despesas e o que sobra.
class TotalsStrip extends StatelessWidget {
  const TotalsStrip({
    super.key,
    required this.summary,
    required this.balanceLabel,
  });

  final MonthSummary summary;
  final String balanceLabel;

  @override
  Widget build(BuildContext context) {
    final balance = summary.forecastBalanceCents;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            ValueRow('Receitas', summary.incomesCents),
            ValueRow('Cartões', -summary.invoicesCents),
            ValueRow('Despesas', -summary.expensesCents),
            ValueRow(
              balanceLabel,
              balance,
              bold: true,
              color: balanceColor(context, balance),
            ),
          ],
        ),
      ),
    );
  }
}
