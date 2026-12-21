import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/investment_balance.dart';
import '../../home/store/month_store.dart';
import '../../settings/store/base_store.dart';
import '../store/investment_store.dart';
import '../widgets/projection_card.dart';

/// Investimentos (100% leitura): o valor realmente investido, total e por
/// banco, separado da projeção, e o histórico de valores informados.
class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<InvestmentStore>();
    final monthStore = getIt<MonthStore>();
    final base = getIt<BaseStore>();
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
                final history = store.history.value;
                final projection = store.projectedIn(month);
                return ListView(
                  padding: AppSpacing.screenPadding,
                  children: [
                    _InvestedCard(
                      snapshot: store.investedIn(month),
                      month: projection == null
                          ? month
                          : store.dataSource.today,
                    ),
                    if (projection != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _ProjectedCard(projection: projection),
                    ],
                    if (history.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _HistoryCard(history: history),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    ProjectionCard(
                      store: store,
                      settings: base.settings.value,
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
}

/// O valor realmente investido e em que banco está. Nunca mostra projeção.
class _InvestedCard extends StatelessWidget {
  const _InvestedCard({required this.snapshot, required this.month});

  final InvestmentSnapshot? snapshot;

  /// O mês mostrado ou, num mês futuro, o de hoje.
  final MonthKey month;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final noteStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: colors.heroMuted,
    );
    final invested = snapshot;
    return AppCard(
      tone: AppCardTone.hero,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VALOR INVESTIDO',
            style: AppTypography.eyebrow(colors.brandGold),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (invested == null)
            Text(
              'Nenhum valor informado até ${month.label}. Conte à sua IA quanto '
              'você tem investido hoje, no total e por banco.',
              style: noteStyle,
            )
          else ...[
            Text(
              formatCents(invested.totalCents),
              key: const Key('investment-balance'),
              style: AppTypography.moneyHero(colors.heroOnSurface),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              invested.monthKey == month
                  ? 'Informado em ${invested.monthKey.label}'
                  : 'Último valor informado, em ${invested.monthKey.label}',
              style: noteStyle,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(height: 1, color: colors.heroBorder),
            ),
            if (invested.banks.isEmpty)
              Text('Peça à sua IA para separar por banco.', style: noteStyle)
            else ...[
              for (final bank in invested.banks)
                ValueRow(bank.name, bank.amountCents, onDark: true),
              if (invested.unallocatedCents > 0)
                ValueRow(
                  'Sem banco informado',
                  invested.unallocatedCents,
                  onDark: true,
                ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Quanto se projeta ter no mês futuro, com visual diferente do investido.
class _ProjectedCard extends StatelessWidget {
  const _ProjectedCard({required this.projection});

  final InvestedValueProjection projection;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final months = projection.monthsAhead;
    return AppCard(
      key: const Key('investment-projected-card'),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: AppBadge(
              'Projeção',
              tone: AppBadgeTone.gold,
              icon: Icons.auto_graph_rounded,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Valor projetado em ${projection.month.label}',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          Text(
            formatCents(projection.projectedCents),
            key: const Key('investment-projected'),
            style: AppTypography.moneyLarge(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          ValueRow('Investido hoje', projection.currentCents),
          ValueRow(
            'Aportes previstos ($months ${months == 1 ? 'mês' : 'meses'})',
            projection.addedCents,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Projeção pela sobra do Mês base. Não é dinheiro investido.',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// O último valor informado em cada mês, do mais novo ao mais antigo.
class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.history});

  final List<InvestmentSnapshot> history;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      key: const Key('investment-history'),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Histórico', style: textTheme.titleMedium),
          Text(
            'Último valor informado em cada mês',
            style: textTheme.bodySmall?.copyWith(
              color: context.appColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final s in history.reversed)
            ValueRow(s.monthKey.label, s.totalCents),
        ],
      ),
    );
  }
}
