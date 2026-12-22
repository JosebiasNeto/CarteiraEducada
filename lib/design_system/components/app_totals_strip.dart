import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../domain/rules/month_summary.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import 'app_card.dart';
import 'app_value_row.dart';

/// Total geral no topo de uma aba: receitas, despesas com cartões e o que sobra.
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
    final colors = context.appColors;
    final balance = summary.forecastBalanceCents;
    final positiveHeroColor = colors.positive == AppPalette.positiveLight
        ? AppPalette.positiveDark
        : colors.positive;
    final negativeHeroColor = colors.negative == AppPalette.negativeLight
        ? AppPalette.negativeDark
        : colors.negative;
    final balanceTextColor = balance < 0 ? negativeHeroColor : positiveHeroColor;

    return AppCard(
      tone: AppCardTone.hero,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'MODELO MENSAL',
            style: AppTypography.eyebrow(AppPalette.gold),
          ),
          const SizedBox(height: AppSpacing.sm),
          ValueRow('Receitas', summary.incomesCents, onDark: true),
          ValueRow(
            'Despesas fixas + cartões',
            -(summary.expensesCents + summary.invoicesCents),
            onDark: true,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(height: 1, color: colors.heroBorder),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  balanceLabel,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: colors.heroOnSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatCents(balance),
                style: AppTypography.moneyLarge(balanceTextColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
