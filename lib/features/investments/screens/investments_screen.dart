import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../settings/store/base_store.dart';
import '../store/investment_store.dart';
import '../widgets/projection_card.dart';

/// Investimentos (100% leitura nos dados persistidos): valor investido,
/// rendimentos/prejuízos registrados via MCP e projeção interativa.
class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<InvestmentStore>();
    final monthStore = getIt<MonthStore>();
    final base = getIt<BaseStore>();
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Investimentos'),
        actions: [TodayAppBarAction(store: monthStore)],
      ),
      body: Column(
        children: [
          MonthHeader(store: monthStore),
          Expanded(
            child: SignalBuilder(
              builder: (context) {
                final month = monthStore.selectedMonth.value;
                final settings = base.settings.value;
                final moves = store.moves.value
                    .where((m) => m.monthKey == month)
                    .toList();
                if (!store.ledger.value.counts(month)) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: AppCard(
                        padding: AppSpacing.heroPadding,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppIconBadge(
                              Icons.savings_outlined,
                              tone: AppBadgeTone.gold,
                              size: 48,
                              iconSize: 24,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Seu investimento começa em ${settings.firstMonth.label}. '
                              'Para ajustar o saldo inicial, peça à sua IA via MCP.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: colors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                return ListView(
                  padding: AppSpacing.screenPadding,
                  children: [
                    _BalanceCard(store: store, month: month),
                    const SectionHeader('Rendimentos e prejuízos'),
                    AppCard(
                      child: month.isAfter(store.dataSource.today)
                          ? Padding(
                              padding: AppSpacing.cardPadding,
                              child: Text(
                                'Meses futuros exibem apenas o valor estimado com base na sobra do Mês base.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.textSecondary),
                              ),
                            )
                          : moves.isEmpty
                          ? Padding(
                              padding: AppSpacing.cardPadding,
                              child: Text(
                                'Nenhum rendimento ou prejuízo registrado neste mês.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.textSecondary),
                              ),
                            )
                          : Column(
                              children: [
                                for (var i = 0; i < moves.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      indent: 68,
                                      color: colors.border,
                                    ),
                                  _moveTile(context, moves[i]),
                                ],
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ProjectionCard(
                      store: store,
                      settings: settings,
                      month: month,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _moveTile(BuildContext context, InvestmentMove move) {
    final colors = context.appColors;
    final isLoss = move.amountCents < 0;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: AppIconBadge(
        isLoss ? Icons.trending_down_rounded : Icons.trending_up_rounded,
        tone: isLoss ? AppBadgeTone.negative : AppBadgeTone.positive,
      ),
      title: Text(isLoss ? 'Prejuízo' : 'Rendimento'),
      subtitle: move.note == null
          ? null
          : Text(
              move.note!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
      trailing: Text(
        formatCents(move.amountCents),
        style: AppTypography.moneyMedium(
          isLoss ? colors.negative : colors.positive,
        ),
      ),
    );
  }
}

/// O valor investido no mês e de onde ele vem.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.store, required this.month});

  final InvestmentStore store;
  final MonthKey month;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ledger = store.ledger.value;
    final snapshot = store.snapshotAt(month);
    final isEstimated = snapshot.isEstimated;
    final monthlySurplus = store.monthlySurplusFor(month);
    final monthsLabel = snapshot.monthsAhead == 1 ? 'mês' : 'meses';

    return AppCard(
      tone: AppCardTone.hero,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isEstimated)
            Row(
              children: [
                Text(
                  'VALOR ESTIMADO',
                  style: AppTypography.eyebrow(colors.brandGold),
                ),
                const SizedBox(width: AppSpacing.sm),
                const AppBadge(
                  'Meta futura',
                  key: Key('investment-estimated-badge'),
                  tone: AppBadgeTone.gold,
                ),
              ],
            )
          else
            Text(
              'PATRIMÔNIO ACUMULADO',
              style: AppTypography.eyebrow(colors.brandGold),
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isEstimated
                ? 'Valor estimado em ${month.label} (baseado na sobra do Mês base)'
                : 'Valor investido em ${month.label}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.heroMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatCents(snapshot.balanceCents),
            key: const Key('investment-balance'),
            style: AppTypography.moneyHero(colors.heroOnSurface),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, color: colors.heroBorder),
          ),
          if (isEstimated) ...[
            ValueRow(
              'Saldo real (${store.dataSource.today.label})',
              snapshot.realizedBaseCents,
              onDark: true,
            ),
            ValueRow(
              'Aporte estimado (${snapshot.monthsAhead} $monthsLabel)',
              snapshot.estimatedAddedCents,
              onDark: true,
              color: AppPalette.positiveDark,
            ),
            ValueRow(
              'Sobra mensal do Mês base',
              monthlySurplus,
              onDark: true,
              color: AppPalette.positiveDark,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Estimativa baseada apenas na sobra para investir do seu Mês base. '
              'Não inclui rendimentos futuros.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.heroMuted,
              ),
            ),
          ] else ...[
            ValueRow(
              'Rendimentos',
              ledger.gainsIn(month),
              onDark: true,
              color: AppPalette.positiveDark,
            ),
            ValueRow(
              'Prejuízos',
              -ledger.lossesIn(month),
              onDark: true,
              color: AppPalette.negativeDark,
            ),
          ],
        ],
      ),
    );
  }
}
