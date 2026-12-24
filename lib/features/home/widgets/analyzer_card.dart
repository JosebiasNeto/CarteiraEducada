import 'package:material_ui/material_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models/home_analyzers.dart';

/// A leitura curta de um analisador: um número ou uma frase e, se ajudar, um
/// gráfico pequeno.
class AnalyzerReading {
  const AnalyzerReading({
    required this.value,
    required this.detail,
    this.tone = AppBadgeTone.gold,
    this.chart,
  });

  final String value;
  final String detail;
  final AppBadgeTone tone;
  final Widget? chart;
}

IconData analyzerIcon(HomeAnalyzer analyzer) => switch (analyzer) {
  HomeAnalyzer.momentQuestion => Icons.chat_bubble_outline_rounded,
  HomeAnalyzer.spendable => Icons.account_balance_wallet_outlined,
  HomeAnalyzer.dailySpendable => Icons.filter_center_focus_rounded,
  HomeAnalyzer.incomes => Icons.arrow_upward_rounded,
  HomeAnalyzer.cards => Icons.credit_card_rounded,
  HomeAnalyzer.bills => Icons.event_repeat_outlined,
  HomeAnalyzer.oneOffs => Icons.arrow_downward_rounded,
  HomeAnalyzer.categories => Icons.pie_chart_outline_rounded,
  HomeAnalyzer.extraIncome => Icons.south_west_rounded,
  HomeAnalyzer.toInvest => Icons.savings_outlined,
  HomeAnalyzer.monthComparison => Icons.bar_chart_rounded,
  HomeAnalyzer.recurringSpends => Icons.history_rounded,
  HomeAnalyzer.monthPace => Icons.trending_up_rounded,
  HomeAnalyzer.aiInsights => Icons.auto_awesome_rounded,
};

/// Card compacto de um analisador no Início. O toque abre a página dele.
class AnalyzerCard extends StatelessWidget {
  const AnalyzerCard({
    super.key,
    required this.analyzer,
    required this.reading,
    required this.onOpen,
    required this.onHide,
  });

  final HomeAnalyzer analyzer;
  final AnalyzerReading reading;
  final VoidCallback onOpen;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final valueColor = switch (reading.tone) {
      AppBadgeTone.positive => colors.positive,
      AppBadgeTone.negative => colors.negative,
      AppBadgeTone.warning => colors.warning,
      _ => colors.textPrimary,
    };
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            analyzerIcon(analyzer),
            tone: reading.tone,
            size: 34,
            iconSize: 18,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  analyzer.label,
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  reading.value,
                  style: textTheme.titleMedium?.copyWith(
                    color: valueColor,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  reading.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (reading.chart != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  reading.chart!,
                ],
              ],
            ),
          ),
          IconButton(
            key: Key('hide-${analyzer.name}'),
            tooltip: 'Esconder ${analyzer.label}',
            icon: Icon(
              Icons.visibility_off_outlined,
              size: 18,
              color: colors.textMuted,
            ),
            onPressed: onHide,
          ),
        ],
      ),
    );
  }
}

/// Barra fina de progresso ou de proporção dentro de um card.
class ThinBar extends StatelessWidget {
  const ThinBar({super.key, required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: fraction.clamp(0, 1),
    minHeight: 6,
    borderRadius: BorderRadius.circular(3),
    color: color,
    backgroundColor: context.appColors.subtle,
  );
}
