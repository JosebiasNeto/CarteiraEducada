import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_summary.dart';
import '../../home/store/month_store.dart';
import 'entry_sheets.dart';
import 'entry_tile.dart';

/// O que identifica um lançamento na lista, além do nome e do valor.
String? entryTags(MonthEntry e) {
  final tags = [
    if (e.source == EntrySource.annual) 'anual',
    if (e.source == EntrySource.adjustment) 'ajuste',
    if (e.isInvestmentMove)
      e.kind == EntryKind.income
          ? 'saque do investimento'
          : 'depósito no investimento',
  ];
  return tags.isEmpty ? null : tags.join(' · ');
}

/// Seção editável da aba Mês atual.
class EntrySection extends StatelessWidget {
  const EntrySection({
    super.key,
    required this.title,
    required this.entries,
    this.emptyText,
    this.addLabel,
    this.onAdd,
  });

  final String title;
  final Iterable<MonthEntry> entries;
  final String? emptyText;
  final String? addLabel;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final colors = context.appColors;
    return SignalBuilder(
      builder: (context) {
      final list = entries.toList();
      return CollapsibleSection(
        title: title,
        totalCents: totalOf(list),
        children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 52, color: colors.border),
            EntryTile(
              entry: list[i],
              subtitle: entryTags(list[i]),
              onTap: () => showEntrySheet(context, store, list[i]),
              onToggle: () =>
                  list[i].isDone ? store.undo(list[i]) : store.confirm(list[i]),
            ),
          ],
          if (list.isEmpty && emptyText != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Text(
                emptyText!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          if (onAdd != null) ...[
            if (list.isNotEmpty || emptyText != null)
              Divider(height: 1, color: colors.border),
            AddTile(label: addLabel!, onTap: onAdd!),
          ],
        ],
      );
    });
  }
}
