import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/month_summary.dart';

/// Destaque do modo `cardFocus`: número fechado do cartão e quanto falta gastar na meta.
class CardFocusHeroCard extends StatelessWidget {
  const CardFocusHeroCard({
    super.key,
    required this.summary,
    this.isFuture = false,
  });

  final MonthSummary summary;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final progress = summary.cardsProgress;
    final remaining = progress.remainingCents;
    final over = remaining < 0;

    return AppCard(
      key: const Key('card-focus-hero'),
      tone: AppCardTone.hero,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isFuture ? 'CARTÕES PREVISTOS NO MÊS' : 'CARTÃO FECHADO NO MÊS',
            style: AppTypography.eyebrow(colors.brandGold),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatCents(progress.spentCents),
            style: AppTypography.moneyHero(colors.heroOnSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            over
                ? 'Passou ${formatCents(-remaining)} da meta de ${formatCents(progress.goalCents)}'
                : 'Faltam ${formatCents(remaining)} para bater a meta de ${formatCents(progress.goalCents)}',
            style: textTheme.bodyMedium?.copyWith(
              color: over ? AppPalette.negativeDark : colors.heroMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LinearProgressIndicator(
            value: progress.fraction,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: over ? AppPalette.negativeDark : colors.brandGold,
            backgroundColor: Colors.white.withValues(alpha: 0.14),
          ),
        ],
      ),
    );
  }
}

/// Destaque do modo `investorFirst`: valor investido (ou projetado, no futuro), sobra mensal e curva projetada.
class InvestorFirstHomeCard extends StatelessWidget {
  const InvestorFirstHomeCard({
    super.key,
    required this.balanceCents,
    required this.monthlySurplusCents,
    required this.annualRateLabel,
    required this.sparklinePoints,
    this.isProjected = false,
  });

  final int balanceCents;
  final int monthlySurplusCents;
  final String annualRateLabel;
  final List<AppSparklinePoint> sparklinePoints;
  final bool isProjected;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      key: const Key('investor-first-card'),
      tone: AppCardTone.hero,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isProjected ? 'VALOR PROJETADO' : 'VALOR INVESTIDO',
            style: AppTypography.eyebrow(colors.brandGold),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatCents(balanceCents),
            style: AppTypography.moneyHero(colors.heroOnSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Sobra prevista p/ investir: ${formatCents(monthlySurplusCents > 0 ? monthlySurplusCents : 0)} / mês · taxa $annualRateLabel',
            style: textTheme.bodySmall?.copyWith(color: colors.heroMuted),
          ),
          if (sparklinePoints.length >= 2) ...[
            const SizedBox(height: AppSpacing.md),
            AppSparklineChart(
              points: sparklinePoints,
              height: 96,
              lineColor: colors.brandGold,
            ),
          ],
        ],
      ),
    );
  }
}

/// Destaque do modo `cashflowPulse`: foca no saldo livre real vs. já executado no mês.
class CashflowPulseCard extends StatelessWidget {
  const CashflowPulseCard({super.key, required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final available = summary.availableNowCents;
    final forecast = summary.forecastBalanceCents;

    return AppCard(
      key: const Key('cashflow-pulse-card'),
      tone: AppCardTone.hero,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PULSO DO CAIXA HOJE',
            style: AppTypography.eyebrow(colors.brandGold),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatCents(available),
            style: AppTypography.moneyHero(
              available < 0 ? AppPalette.negativeDark : colors.heroOnSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ValueRow(
            'Gasto já realizado',
            summary.spentCents,
            onDark: true,
          ),
          ValueRow(
            'Saldo previsto no fechamento',
            forecast,
            bold: true,
            onDark: true,
            color: forecast < 0 ? AppPalette.negativeDark : AppPalette.positiveDark,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Receita prevista: ${formatCents(summary.incomesCents)}',
            style: textTheme.bodySmall?.copyWith(color: colors.heroMuted),
          ),
        ],
      ),
    );
  }
}

/// Modo `minimalZen`: apenas os 3 números essenciais do mês com respiro visual.
class MinimalZenSummaryCard extends StatelessWidget {
  const MinimalZenSummaryCard({super.key, required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      key: const Key('minimal-zen-card'),
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'O essencial do mês',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          ValueRow(
            'Entrou / previsto',
            summary.incomesCents,
            bold: true,
            color: colors.positive,
          ),
          Divider(height: AppSpacing.lg, color: colors.border),
          ValueRow(
            'Despesas + cartões',
            summary.forecastSpentCents,
            bold: true,
            color: colors.negative,
          ),
          Divider(height: AppSpacing.lg, color: colors.border),
          ValueRow(
            'Sobra prevista',
            summary.forecastBalanceCents,
            bold: true,
            color: balanceColor(context, summary.forecastBalanceCents),
          ),
        ],
      ),
    );
  }
}

/// Modo `budgetEnvelope`: renda dividida em envelopes (Essenciais, Cartões e Sobra).
class BudgetEnvelopesCard extends StatelessWidget {
  const BudgetEnvelopesCard({super.key, required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final income = summary.incomesCents > 0 ? summary.incomesCents : 1;

    Widget envelope(String label, int cents, Color color, String hint) {
      final frac = (cents / income).clamp(0.0, 1.0);
      final pct = ((cents / income) * 100).round().clamp(0, 999);
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: textTheme.titleSmall)),
                Text(
                  '$pct% · ${formatCents(cents)}',
                  style: AppTypography.moneyMedium(colors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              hint,
              style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xs),
            LinearProgressIndicator(
              value: frac,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: color,
              backgroundColor: colors.subtle,
            ),
          ],
        ),
      );
    }

    return AppCard(
      key: const Key('budget-envelopes-card'),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Envelopes do mês', style: textTheme.titleMedium),
          envelope(
            'Essenciais do caixa',
            summary.expensesCents,
            colors.negative,
            'Contas fixas e avulsas fora do cartão',
          ),
          envelope(
            'Cartões de crédito',
            summary.invoicesCents,
            colors.brandGold,
            'Soma das metas / faturas do mês',
          ),
          envelope(
            'Sobra para investir',
            summary.forecastBalanceCents > 0 ? summary.forecastBalanceCents : 0,
            colors.positive,
            'Margem disponível após caixa e cartões',
          ),
        ],
      ),
    );
  }
}
