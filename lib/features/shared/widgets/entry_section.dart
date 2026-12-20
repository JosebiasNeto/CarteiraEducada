import 'package:material_ui/material_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_summary.dart';
import 'entry_tile.dart';

/// O que identifica um lançamento na lista, além do nome e do valor.
String? entryTags(MonthEntry e, {bool realizedOnly = false}) {
  final tags = [
    if (e.source == EntrySource.annual) 'anual',
    if (realizedOnly && e.source == EntrySource.oneOff) 'avulsa',
    if (e.source == EntrySource.adjustment) 'ajuste',
    if (realizedOnly && e.category != null && e.category!.trim().isNotEmpty)
      e.category!.trim(),
    if (e.isInvestmentMove)
      e.kind == EntryKind.income
          ? 'saque do investimento'
          : 'depósito no investimento',
  ];
  return tags.isEmpty ? null : tags.join(' · ');
}

/// Seção somente leitura da aba Mês atual.
class EntrySection extends StatelessWidget {
  const EntrySection({
    super.key,
    required this.title,
    required this.entries,
    this.emptyText,
    this.realizedOnly = false,
  });

  final String title;
  final Iterable<MonthEntry> entries;
  final String? emptyText;
  final bool realizedOnly;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final list = entries.toList();
    final totalCents = realizedOnly
        ? list.fold<int>(0, (sum, e) => sum + e.valueCents)
        : totalOf(list);
    return CollapsibleSection(
      title: title,
      totalCents: totalCents,
      children: [
        for (var i = 0; i < list.length; i++) ...[
          if (i > 0) Divider(height: 1, indent: 52, color: colors.border),
          EntryTile(
            entry: list[i],
            realizedOnly: realizedOnly,
            subtitle: entryTags(list[i], realizedOnly: realizedOnly),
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
      ],
    );
  }
}
