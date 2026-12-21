import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/investment_projection.dart';
import '../store/investment_store.dart';

String _formatDate(DateTime date) {
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  return '$dd/$mm/${date.year}';
}

/// Patrimônio e renda passiva ao longo dos anos com gráfico de evolução e
/// simulador local de taxa (para salvar definitivamente, peça à sua IA).
class ProjectionCard extends StatelessWidget {
  const ProjectionCard({
    super.key,
    required this.store,
    required this.settings,
    required this.month,
  });

  final InvestmentStore store;
  final AppSettings settings;
  final MonthKey month;

  static const _quickRates = <int>[800, 1000, 1200, 1400];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return SignalBuilder(
      builder: (context) {
        final effectiveRateBps = store.effectiveAnnualRateBps.value;
        final isSimulated = store.simulatedRateBps.value != null;
        final startingCents = store.startingCentsFor(month);
        final monthly = store.monthlySurplusFor(month);
        final points = store.projectionFrom(month);
        final largest = points.fold(
          0,
          (max, p) => p.balanceCents > max ? p.balanceCents : max,
        );

        final sparkPoints = [
          AppSparklinePoint(
            label: store.projectedIn(month) != null ? month.label : 'Hoje',
            valueCents: startingCents.toDouble(),
          ),
          for (final p in points)
            AppSparklinePoint(
              label: '${p.years}a',
              valueCents: p.balanceCents.toDouble(),
            ),
        ];

        return AppCard(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AppIconBadge(
                    Icons.auto_graph_rounded,
                    tone: AppBadgeTone.gold,
                    size: 34,
                    iconSize: 18,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Projeção para os próximos anos',
                          style: textTheme.titleMedium,
                        ),
                        Text(
                          'Investindo ${formatCents(monthly)} '
                          'por mês, a sobra do Mês base. Não é dinheiro investido.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppSparklineChart(points: sparkPoints),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                tone: AppCardTone.subtle,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${formatRate(effectiveRateBps)} ao ano'
                                '${isSimulated ? ' · simulação' : ''}',
                                key: const Key('annual-rate'),
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (settings.selicUpdatedAt != null && !isSimulated)
                                Text(
                                  'Selic de ${_formatDate(settings.selicUpdatedAt!)}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (isSimulated)
                          TextButton(
                            key: const Key('clear-rate-simulation'),
                            onPressed: store.clearSimulation,
                            child: const Text('Restaurar'),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final bps in _quickRates)
                          ChoiceChip(
                            label: Text(formatRate(bps)),
                            selected: effectiveRateBps == bps,
                            onSelected: (_) => store.simulateAnnualRate(bps),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      key: const Key('update-selic'),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        store.updatingSelic.value
                            ? 'Buscando...'
                            : 'Simular com Selic atual',
                      ),
                      onPressed: store.updatingSelic.value
                          ? null
                          : () => unawaited(store.updateSelicPreview()),
                    ),
                  ],
                ),
              ),
              for (final p in points)
                _ProjectionRow(point: p, largest: largest),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Estimativa com juros compostos, sem descontar impostos. Os valores de hoje '
                'descontam uma inflação de ${formatRate(projectionInflationBps)} ao ano.',
                style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Uma linha do gráfico de barras: os valores ficam sempre escritos.
class _ProjectionRow extends StatelessWidget {
  const _ProjectionRow({required this.point, required this.largest});

  final ProjectionPoint point;
  final int largest;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final fraction = largest == 0 || point.balanceCents < 0
        ? 0.0
        : (point.balanceCents / largest).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueRow(
            point.years == 1 ? '1 ano' : '${point.years} anos',
            point.balanceCents,
            bold: true,
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: Container(
              height: 9,
              width: double.infinity,
              color: colors.subtle,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  height: 9,
                  decoration: BoxDecoration(
                    color: colors.brandGold,
                    borderRadius: AppRadii.pillAll,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            'Renda passiva: ${formatCents(point.monthlyIncomeCents)} por mês',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          Text(
            'Em valores de hoje: ${formatCents(point.monthlyIncomeTodayCents)} '
            'por mês (patrimônio ${formatCents(point.balanceTodayCents)})',
            style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
