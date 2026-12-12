import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/entry_state.dart';

export '../../../design_system/design_system.dart'
    show AddTile, CollapsibleSection, SectionHeader, TotalsStrip;

/// Linha de um lançamento com estado e valor consumindo o Design System.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onToggle,
    this.subtitle,
  });

  final MonthEntry entry;
  final VoidCallback onTap;

  /// Marca ou desmarca como executado, pelo ícone. Num item previsto, deslizar
  /// para a direita faz o mesmo.
  final Future<void> Function() onToggle;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final state = displayStateOf(entry);
    final colors = context.appColors;
    final skipped = state == EntryDisplayState.skipped;
    final done =
        state == EntryDisplayState.confirmed ||
        state == EntryDisplayState.adjusted;
    final differs =
        state == EntryDisplayState.changed ||
        state == EntryDisplayState.adjusted;

    final parts = [
      displayStateLabel(state),
      if (entry.isMoved) 'de ${entry.referenceMonthKey!.label}',
      ?subtitle,
    ];

    final icon = Icon(
      skipped
          ? Icons.block_rounded
          : done
          ? Icons.check_circle_rounded
          : Icons.radio_button_unchecked_rounded,
      color: done ? colors.positive : colors.textMuted,
    );

    final tile = ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.only(
        left: AppSpacing.xs,
        right: AppSpacing.lg,
        top: AppSpacing.xxs,
        bottom: AppSpacing.xxs,
      ),
      leading: skipped
          ? SizedBox(width: 48, child: icon)
          : IconButton(
              tooltip: done ? 'Desfazer execução' : 'Marcar como executado',
              icon: icon,
              onPressed: onToggle,
            ),
      title: Text(
        entry.name,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
          color: skipped ? colors.textMuted : colors.textPrimary,
          decoration: skipped ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text(
        parts.join(' · '),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: done ? colors.positive : colors.textSecondary,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatCents(entry.forecastCents),
            style: AppTypography.moneyMedium(
              skipped ? colors.textMuted : colors.textPrimary,
            ).copyWith(
              decoration: skipped ? TextDecoration.lineThrough : null,
            ),
          ),
          if (differs)
            Text(
              formatCents(entry.baseCents),
              style: AppTypography.moneyRegular(colors.textMuted).copyWith(
                fontSize: 12,
                decoration: TextDecoration.lineThrough,
              ),
            ),
        ],
      ),
    );

    if (skipped || done) return tile;

    return Dismissible(
      key: ValueKey(
        'swipe-${entry.id ?? entry.originKey ?? entry.name}-'
        '${entry.monthKey.value}-${entry.effectiveReferenceMonth.value}',
      ),
      direction: DismissDirection.startToEnd,
      background: Container(
        color: colors.positive,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: const Row(
          children: [
            Icon(Icons.check_rounded, color: Colors.white),
            SizedBox(width: AppSpacing.sm),
            Text(
              'Executado',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        await onToggle();
        return false;
      },
      child: tile,
    );
  }
}
