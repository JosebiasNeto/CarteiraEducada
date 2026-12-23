import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_summary.dart';

/// Linha somente leitura do fluxo do mês. O que já aconteceu leva o check e
/// o status em cor positiva; o que falta, um círculo vazio.
class FlowTile extends StatelessWidget {
  const FlowTile({
    super.key,
    required this.title,
    required this.status,
    required this.amountCents,
    required this.done,
    this.note,
    this.onTap,
  });

  final String title;
  final String status;
  final int amountCents;
  final bool done;
  final String? note;

  /// Abre o detalhamento da linha. Sem ele, a linha não é tocável.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final trimmedNote = note?.trim() ?? '';

    return ListTile(
      onTap: onTap,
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
        title,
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
            status,
            style: textTheme.bodySmall?.copyWith(
              color: done ? colors.positive : colors.textSecondary,
            ),
          ),
          if (trimmedNote.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              trimmedNote,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatCents(amountCents),
            style: AppTypography.moneyMedium(colors.textPrimary),
          ),
          if (onTap != null)
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: colors.textMuted,
            ),
        ],
      ),
    );
  }
}

/// Linha somente leitura de um lançamento. O que já aconteceu leva o check e
/// "Executado"; o que falta, um círculo vazio e "A receber" ou "A pagar".
class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, this.subtitle, this.onTap});

  final MonthEntry entry;
  final String? subtitle;
  final VoidCallback? onTap;

  String get _statusLabel {
    if (entry.isDone) return 'Executado';
    return entry.kind == EntryKind.income ? 'A receber' : 'A pagar';
  }

  @override
  Widget build(BuildContext context) {
    final parts = [
      _statusLabel,
      if (entry.isMoved) 'de ${entry.referenceMonthKey!.label}',
      ?subtitle,
    ];
    return FlowTile(
      title: entry.name,
      status: parts.join(' · '),
      amountCents: entry.forecastCents,
      done: entry.isDone,
      note: entry.note,
      onTap: onTap,
    );
  }
}

/// Linha única das despesas avulsas do mês, como se fossem uma só despesa.
class OneOffExpensesTile extends StatelessWidget {
  const OneOffExpensesTile({super.key, required this.entries, this.onTap});

  final List<MonthEntry> entries;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final paid = entries.where((e) => e.isDone).length;
    final pending = entries.length - paid;
    return FlowTile(
      title: 'Despesas avulsas',
      status: [
        if (paid > 0) paid == 1 ? '1 paga' : '$paid pagas',
        if (pending > 0) '$pending a pagar',
      ].join(' · '),
      amountCents: totalOf(entries),
      done: pending == 0,
      onTap: onTap,
    );
  }
}

/// Linha consolidada dos cartões de crédito do mês.
class CardsTile extends StatelessWidget {
  const CardsTile({super.key, required this.summary, this.onTap});

  final MonthSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cards = summary.cards;
    final paidCount = cards.where((c) => c.entry.isDone).length;
    final allPaid = cards.isNotEmpty && paidCount == cards.length;
    if (allPaid) {
      return FlowTile(
        title: 'Cartões de crédito',
        status: 'Executado',
        amountCents: summary.paidInvoicesCents,
        done: true,
        onTap: onTap,
      );
    }

    final goalCents = summary.cardsProgress.goalCents;
    final spent = formatCents(summary.cardsSpentCents);
    final base = summary.invoicesCents > goalCents
        ? 'Acima da meta de ${formatCents(goalCents)} · gasto atual $spent'
        : 'Soma das metas · gasto atual $spent';
    final status = paidCount > 0
        ? '$base · $paidCount de ${cards.length} faturas pagas'
        : base;
    return FlowTile(
      title: 'Cartões de crédito',
      status: status,
      amountCents: summary.invoicesCents,
      done: false,
      onTap: onTap,
    );
  }
}
