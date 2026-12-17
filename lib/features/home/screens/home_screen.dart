import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';
import '../../../domain/models/models.dart';
import '../../ai/screens/ai_history_screen.dart';
import '../../ai/screens/connect_ai_screen.dart';
import '../../ai/store/ai_history_store.dart';
import '../../auth/store/auth_store.dart';
import '../../settings/store/base_store.dart';
import '../../settings/store/ui_preferences_store.dart';
import '../store/month_store.dart';
import '../widgets/card_goals_card.dart';

/// Início (100% leitura): metas dos cartões, totais, insights da IA e resumo do
/// mês, adaptando-se ao estilo visual escolhido (`executive`, `detailed`, `visual`).
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenBase,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenBase;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final base = getIt<BaseStore>();
    final auth = getIt<AuthStore>();
    final uiPrefs = getIt<UiPreferencesStore>();
    final aiHistory = getIt<AiHistoryStore>();
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const AppBrandMark(size: 28),
            const SizedBox(width: AppSpacing.sm + 2),
            const Text('Início'),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: SignalBuilder(
                builder: (context) {
                  final name = base.activeReport.value?.name ?? '';
                  return AppBadge(
                    name,
                    key: const Key('active-report'),
                    tone: AppBadgeTone.gold,
                  );
                },
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('home-ai-history'),
            tooltip: 'Histórico da IA',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => unawaited(
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const AiHistoryScreen(),
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('home-connect-ai'),
            tooltip: 'Conectar IA (MCP)',
            icon: const Icon(Icons.auto_awesome_outlined),
            onPressed: () => unawaited(
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const ConnectAiScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            child: SignalBuilder(
              builder: (context) {
                final s = store.summary.value;
                final layout = uiPrefs.preferences.value.layoutPreset;
                final insights = aiHistory.visibleInsights.value;
                final isDemo = auth.isDemo.value;
                final entries = store.entries.value
                    .where((e) => !e.isSkipped && !e.isCardDetail)
                    .toList();

                return ListView(
                  padding: AppSpacing.screenPadding,
                  children: [
                    if (isDemo) ...[
                      AppCard(
                        tone: AppCardTone.subtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.visibility_outlined,
                              size: 18,
                              color: colors.brandGoldText,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Modo Demonstração (100% leitura · alimentado por IA)',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (layout == AppLayoutPreset.visual) ...[
                      _VisualAllocationCard(
                        expensesCents: s.expensesCents,
                        invoicesCents: s.invoicesCents,
                        balanceCents: s.forecastBalanceCents,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (s.cards.isNotEmpty)
                      CardGoalsCard(summary: s)
                    else
                      CardGoalsEmpty(
                        onConnectAi: () => unawaited(
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const ConnectAiScreen(),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    TotalCard(
                      'Despesas gerais',
                      s.expensesCents,
                      icon: Icons.arrow_downward_rounded,
                      tone: AppTotalTone.expense,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TotalCard(
                      'Receitas totais',
                      s.incomesCents,
                      icon: Icons.arrow_upward_rounded,
                      tone: AppTotalTone.income,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: ExpansionTile(
                        key: ValueKey('summary-tile-${layout.name}'),
                        initiallyExpanded: layout == AppLayoutPreset.detailed,
                        shape: const Border(),
                        collapsedShape: const Border(),
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Resumo do mês',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ValueRow(
                              'Receita − gasto até agora',
                              s.availableNowCents,
                              bold: true,
                              color: balanceColor(context, s.availableNowCents),
                            ),
                            ValueRow(
                              'Receita − gasto previsto',
                              s.forecastBalanceCents,
                              bold: true,
                              color: balanceColor(
                                context,
                                s.forecastBalanceCents,
                              ),
                            ),
                          ],
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          AppSpacing.lg,
                        ),
                        children: [
                          Divider(height: 1, color: colors.border),
                          const SizedBox(height: AppSpacing.sm),
                          ValueRow('Receita prevista', s.incomesCents),
                          ValueRow('Gasto até agora', s.spentCents),
                          ValueRow('Gasto previsto', s.forecastSpentCents),
                          ValueRow('• Despesas', s.expensesCents),
                          ValueRow('• Faturas dos cartões', s.invoicesCents),
                        ],
                      ),
                    ),
                    if (insights.isNotEmpty) ...[
                      const SectionHeader('Leituras da sua IA'),
                      for (final insight in insights.take(
                        layout == AppLayoutPreset.executive ? 2 : 5,
                      )) ...[
                        _InsightCard(insight: insight),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                    if (layout == AppLayoutPreset.detailed &&
                        entries.isNotEmpty) ...[
                      const SectionHeader('Últimos itens do mês'),
                      AppCard(
                        child: Column(
                          children: [
                            for (var i = 0; i < entries.length && i < 6; i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: colors.border),
                              ListTile(
                                dense: true,
                                title: Text(entries[i].name),
                                subtitle: Text(
                                  entries[i].isDone ? 'Executado' : 'Previsto',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: colors.textSecondary),
                                ),
                                trailing: Text(
                                  formatCents(entries[i].forecastCents),
                                  style: AppTypography.moneyMedium(
                                    entries[i].kind == EntryKind.income
                                        ? colors.positive
                                        : colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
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

class _VisualAllocationCard extends StatelessWidget {
  const _VisualAllocationCard({
    required this.expensesCents,
    required this.invoicesCents,
    required this.balanceCents,
  });

  final int expensesCents;
  final int invoicesCents;
  final int balanceCents;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      key: const Key('visual-allocation-card'),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Distribuição visual do mês',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppAllocationBar(
            segments: [
              AppAllocationSegment(
                label: 'Despesas',
                valueCents: expensesCents > 0 ? expensesCents : 0,
                color: colors.negative,
              ),
              AppAllocationSegment(
                label: 'Cartões',
                valueCents: invoicesCents > 0 ? invoicesCents : 0,
                color: colors.brandGold,
              ),
              AppAllocationSegment(
                label: 'Sobra',
                valueCents: balanceCents > 0 ? balanceCents : 0,
                color: colors.positive,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});

  final AiInsight insight;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final tone = switch (insight.severity) {
      InsightSeverity.positive => AppBadgeTone.positive,
      InsightSeverity.warning => AppBadgeTone.warning,
      InsightSeverity.info => AppBadgeTone.gold,
    };
    final icon = switch (insight.severity) {
      InsightSeverity.positive => Icons.trending_up_rounded,
      InsightSeverity.warning => Icons.warning_amber_rounded,
      InsightSeverity.info => Icons.auto_awesome_rounded,
    };
    return AppCard(
      padding: AppSpacing.cardPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(icon, tone: tone, size: 34, iconSize: 18),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  insight.body,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
