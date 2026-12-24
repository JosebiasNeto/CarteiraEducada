import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/month_summary.dart';

/// Previsão do mês com o planejado e o que já surgiu fora dele. O resultado diz
/// se o mês prevê depósito ou saque dos investimentos.
class MonthSummaryCard extends StatelessWidget {
  const MonthSummaryCard({super.key, required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final result = summary.investmentForecastCents;
    final (label, icon, color) = result > 0
        ? (
            'Depósito previsto nos investimentos',
            Icons.south_west_rounded,
            colors.positive,
          )
        : result < 0
        ? (
            'Saque previsto dos investimentos',
            Icons.north_east_rounded,
            colors.negative,
          )
        : (
            'Sem depósito nem saque previsto',
            Icons.drag_handle_rounded,
            colors.textSecondary,
          );
    return AppCard(
      key: const Key('home-month-summary'),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Resumo do mês', style: textTheme.titleMedium),
          Text(
            'Previsão com o planejado e os imprevistos que já apareceram',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          ValueRow(
            'Receitas esperadas',
            summary.forecastIncomesCents - summary.unplannedIncomesCents,
          ),
          if (summary.unplannedIncomesCents > 0)
            ValueRow('Receitas novas', summary.unplannedIncomesCents),
          ValueRow(
            'Despesas fixas + cartões',
            -(summary.fixedExpensesCents + summary.invoicesCents),
          ),
          if (summary.annualExpensesCents > 0)
            ValueRow('Despesas anuais do mês', -summary.annualExpensesCents),
          if (summary.earlyExpensesCents > 0)
            ValueRow('Contas pagas adiantado', -summary.earlyExpensesCents),
          if (summary.unplannedExpensesCents > 0)
            ValueRow('Despesas avulsas', -summary.unplannedExpensesCents),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(height: 1, color: colors.border),
          ),
          Row(
            key: const Key('home-investment-forecast'),
            children: [
              Icon(icon, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: textTheme.titleSmall),
                    Text(
                      formatCents(result.abs()),
                      style: AppTypography.moneyLarge(color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
