import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_summary.dart';

/// Linha somente leitura de um lançamento. O que já aconteceu leva o check e
/// "Executado"; o que falta, um círculo vazio e "A receber" ou "A pagar".
class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, this.subtitle});

  final MonthEntry entry;
  final String? subtitle;

  String get _statusLabel {
    if (entry.isDone) return 'Executado';
    if (entry.kind == EntryKind.income) return 'A receber';
    if (entry.kind != EntryKind.card) return 'A pagar';
    final goal = entry.goalCents ?? entry.baseCents;
    final spent = entry.actualCents ?? 0;
    return spent > goal
        ? 'Acima da meta de ${formatCents(goal)}'
        : 'Meta do cartão · gasto atual ${formatCents(spent)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final done = entry.isDone;
    final amountCents = !done && entry.kind == EntryKind.card
        ? expectedCentsOf(entry)
        : entry.forecastCents;
    final parts = [
      _statusLabel,
      if (entry.isMoved) 'de ${entry.referenceMonthKey!.label}',
      ?subtitle,
    ];
    final note = entry.note?.trim() ?? '';

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppSpacing.xs,
        right: AppSpacing.lg,
        top: AppSpacing.xxs,
        bottom: AppSpacing.xxs,
      ),
      leading: SizedBox(
        width: 48,
        child: Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: done ? colors.positive : colors.textMuted,
        ),
      ),
      title: Text(
        entry.name,
        style: textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
          color: colors.textPrimary,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            parts.join(' · '),
            style: textTheme.bodySmall?.copyWith(
              color: done ? colors.positive : colors.textSecondary,
            ),
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
      trailing: Text(
        formatCents(amountCents),
        style: AppTypography.moneyMedium(colors.textPrimary),
      ),
    );
  }
}
