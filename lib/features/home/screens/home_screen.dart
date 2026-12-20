import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/investment_projection.dart';
import '../../../domain/rules/month_summary.dart';
import '../../ai/screens/ai_history_screen.dart';
import '../../ai/screens/connect_ai_screen.dart';
import '../../ai/store/ai_history_store.dart';
import '../../auth/store/auth_store.dart';
import '../../investments/store/investment_store.dart';
import '../../settings/store/ui_preferences_store.dart';
import '../store/month_store.dart';
import '../widgets/card_goals_card.dart';
import '../widgets/category_breakdown_card.dart';
import '../widgets/home_mode_sections.dart';

/// Início (100% leitura) com 10 modos de visualização personalizáveis pelo app
/// ou via conversa com a IA no MCP.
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
    final auth = getIt<AuthStore>();
    final uiPrefs = getIt<UiPreferencesStore>();
    final aiHistory = getIt<AiHistoryStore>();
    final investment = getIt<InvestmentStore>();
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            AppBrandMark(size: 28),
            SizedBox(width: AppSpacing.sm + 2),
            Text('Início'),
          ],
        ),
        actions: [
          TodayAppBarAction(store: store),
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
                final prefs = uiPrefs.preferences.value;
                final layout = prefs.layoutPreset;
                final insights = aiHistory.visibleInsights.value;
                final isDemo = auth.isDemo.value;
                final monthEntries = store.entries.value;
                final visibleEntries = monthEntries
                    .where((e) => !e.isSkipped && !e.isCardDetail)
                    .toList();
                final selectedMonth = store.selectedMonth.value;
                final isFuture = store.isFuture.value;
                final isPast = store.isPast.value;
                final invSnap = investment.snapshotAt(selectedMonth);
                final showCategories =
                    prefs.showCategoryBreakdown ||
                    layout == AppLayoutPreset.categoryRadar;

                Widget cardsWidget() => s.cards.isNotEmpty
                    ? CardGoalsCard(summary: s, cardColors: prefs.cardColors)
                    : CardGoalsEmpty(
                        onConnectAi: () => unawaited(
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const ConnectAiScreen(),
                            ),
                          ),
                        ),
                      );

                Widget totalsPair() => Column(
                  children: [
                    TotalCard(
                      'Despesas gerais',
                      s.expensesCents,
                      subtitle: isFuture
                          ? 'Meta prevista do mês'
                          : 'Executado: ${formatCents(s.paidExpensesCents)}',
                      icon: Icons.arrow_downward_rounded,
                      tone: AppTotalTone.expense,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TotalCard(
                      'Receitas totais',
                      s.incomesCents,
                      subtitle: isFuture
                          ? 'Meta prevista do mês'
                          : 'Recebido: ${formatCents(s.receivedIncomesCents)}',
                      icon: Icons.arrow_upward_rounded,
                      tone: AppTotalTone.income,
                    ),
                  ],
                );

                Widget summaryTile({bool expanded = false}) =>
                    _MonthSummaryTile(
                      summary: s,
                      layoutName: layout.name,
                      expanded: expanded,
                      isFuture: isFuture,
                      isPast: isPast,
                    );

                Widget categoryWidget() => CategoryBreakdownCard(
                  entries: monthEntries,
                  categoryColors: prefs.categoryColors,
                );

                Widget insightsBlock({int max = 2}) => insights.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader('Leituras da sua IA'),
                          for (final insight in insights.take(max)) ...[
                            _InsightCard(insight: insight),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      );

                Widget latestEntriesBlock() => visibleEntries.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader('Últimos itens do mês'),
                          AppCard(
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < visibleEntries.length && i < 6;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    Divider(height: 1, color: colors.border),
                                  ListTile(
                                    dense: true,
                                    title: Text(visibleEntries[i].name),
                                    subtitle: Text(
                                      [
                                        visibleEntries[i].isDone
                                            ? 'Executado'
                                            : 'Previsto',
                                        if (visibleEntries[i].category != null)
                                          visibleEntries[i].category!,
                                      ].join(' · '),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colors.textSecondary,
                                          ),
                                    ),
                                    trailing: Text(
                                      formatCents(
                                        visibleEntries[i].forecastCents,
                                      ),
                                      style: AppTypography.moneyMedium(
                                        visibleEntries[i].kind ==
                                                EntryKind.income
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
                      );

                final bodySections = switch (layout) {
                  AppLayoutPreset.executive => <Widget>[
                    cardsWidget(),
                    const SizedBox(height: AppSpacing.md),
                    totalsPair(),
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    insightsBlock(max: 2),
                  ],
                  AppLayoutPreset.cardFocus => <Widget>[
                    if (s.cards.isNotEmpty) ...[
                      CardFocusHeroCard(summary: s, isFuture: isFuture),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    cardsWidget(),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(),
                    insightsBlock(max: 2),
                  ],
                  AppLayoutPreset.categoryRadar => <Widget>[
                    categoryWidget(),
                    const SizedBox(height: AppSpacing.md),
                    cardsWidget(),
                    const SizedBox(height: AppSpacing.md),
                    totalsPair(),
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(),
                    insightsBlock(max: 3),
                  ],
                  AppLayoutPreset.investorFirst => <Widget>[
                    InvestorFirstHomeCard(
                      balanceCents: invSnap.balanceCents,
                      monthlySurplusCents: investment.monthlySurplusFor(
                        selectedMonth,
                      ),
                      annualRateLabel: formatRate(
                        investment.effectiveAnnualRateBps.value,
                      ),
                      isEstimated: invSnap.isEstimated,
                      sparklinePoints: [
                        AppSparklinePoint(
                          label: invSnap.isEstimated ? selectedMonth.label : 'Hoje',
                          valueCents: invSnap.balanceCents.toDouble(),
                        ),
                        for (final p in investment.projectionFrom(selectedMonth))
                          AppSparklinePoint(
                            label: '${p.years}a',
                            valueCents: p.balanceCents.toDouble(),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(),
                    const SizedBox(height: AppSpacing.md),
                    cardsWidget(),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    insightsBlock(max: 2),
                  ],
                  AppLayoutPreset.cashflowPulse => <Widget>[
                    CashflowPulseCard(summary: s),
                    const SizedBox(height: AppSpacing.md),
                    totalsPair(),
                    const SizedBox(height: AppSpacing.md),
                    cardsWidget(),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    insightsBlock(max: 2),
                  ],
                  AppLayoutPreset.minimalZen => <Widget>[
                    MinimalZenSummaryCard(summary: s),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                  ],
                  AppLayoutPreset.detailed => <Widget>[
                    cardsWidget(),
                    const SizedBox(height: AppSpacing.md),
                    totalsPair(),
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(expanded: true),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    insightsBlock(max: 5),
                    latestEntriesBlock(),
                  ],
                  AppLayoutPreset.visual => <Widget>[
                    _VisualAllocationCard(
                      expensesCents: s.expensesCents,
                      invoicesCents: s.invoicesCents,
                      balanceCents: s.forecastBalanceCents,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    cardsWidget(),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    totalsPair(),
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(),
                    insightsBlock(max: 3),
                  ],
                  AppLayoutPreset.budgetEnvelope => <Widget>[
                    BudgetEnvelopesCard(summary: s),
                    const SizedBox(height: AppSpacing.md),
                    cardsWidget(),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(),
                    insightsBlock(max: 2),
                  ],
                  AppLayoutPreset.aiCoach => <Widget>[
                    insightsBlock(max: 5),
                    if (insights.isNotEmpty) const SizedBox(height: AppSpacing.sm),
                    cardsWidget(),
                    if (showCategories) ...[
                      const SizedBox(height: AppSpacing.md),
                      categoryWidget(),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    summaryTile(expanded: true),
                    const SizedBox(height: AppSpacing.md),
                    totalsPair(),
                  ],
                };

                return ListView(
                  key: Key('home-mode-${layout.name}'),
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
                    ...bodySections,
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

class _MonthSummaryTile extends StatelessWidget {
  const _MonthSummaryTile({
    required this.summary,
    required this.layoutName,
    this.expanded = false,
    this.isFuture = false,
    this.isPast = false,
  });

  final MonthSummary summary;
  final String layoutName;
  final bool expanded;
  final bool isFuture;
  final bool isPast;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final caption = isFuture
        ? 'Comparativo: meta × já comprometido'
        : isPast
        ? 'Comparativo: meta × executado'
        : 'Comparativo: meta × executado até agora';
    return AppCard(
      child: ExpansionTile(
        key: ValueKey('summary-tile-$layoutName'),
        initiallyExpanded: expanded,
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
            Text(
              caption,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ValueRow(
              'Receita − gasto até agora',
              summary.availableNowCents,
              bold: true,
              color: balanceColor(context, summary.availableNowCents),
            ),
            ValueRow(
              'Receita − gasto previsto',
              summary.forecastBalanceCents,
              bold: true,
              color: balanceColor(context, summary.forecastBalanceCents),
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
          ValueRow('Receita (meta)', summary.incomesCents),
          if (!isFuture)
            ValueRow('Receita executada', summary.receivedIncomesCents),
          ValueRow('Despesas (meta)', summary.expensesCents),
          if (!isFuture)
            ValueRow('Despesas executadas', summary.paidExpensesCents),
          ValueRow('Faturas dos cartões (meta)', summary.invoicesCents),
          ValueRow(
            'Faturas (${isFuture ? 'já comprometido' : 'gasto atual'})',
            summary.cardsSpentCents,
          ),
          ValueRow('Gasto até agora', summary.spentCents),
          ValueRow('Gasto previsto', summary.forecastSpentCents),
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
