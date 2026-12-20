import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/entry_state.dart';

export '../../../design_system/design_system.dart'
    show CollapsibleSection, SectionHeader, TotalsStrip;

/// Linha somente leitura de um lançamento com estado, origem e valor.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    this.subtitle,
    this.realizedOnly = false,
  });

  final MonthEntry entry;
  final String? subtitle;
  final bool realizedOnly;

  @override
  Widget build(BuildContext context) {
    final state = displayStateOf(entry);
    final colors = context.appColors;
    final skipped = !realizedOnly && state == EntryDisplayState.skipped;
    final done =
        realizedOnly ||
        state == EntryDisplayState.confirmed ||
        state == EntryDisplayState.adjusted;
    final differs =
        !realizedOnly &&
        (state == EntryDisplayState.changed ||
            state == EntryDisplayState.adjusted);

    final parts = [
      realizedOnly ? 'Executado' : displayStateLabel(state),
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

    final amountCents = realizedOnly ? entry.valueCents : entry.forecastCents;

    final note = entry.note?.trim();
    final hasNote = note != null && note.isNotEmpty;
    final metaStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: done ? colors.positive : colors.textSecondary,
    );

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppSpacing.xs,
        right: AppSpacing.lg,
        top: AppSpacing.xxs,
        bottom: AppSpacing.xxs,
      ),
      leading: SizedBox(width: 48, child: icon),
      title: Text(
        entry.name,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
          color: skipped ? colors.textMuted : colors.textPrimary,
          decoration: skipped ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: hasNote
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(parts.join(' · '), style: metaStyle),
                const SizedBox(height: 2),
                Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            )
          : Text(parts.join(' · '), style: metaStyle),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatCents(amountCents),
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
  }
}
