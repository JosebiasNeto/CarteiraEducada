import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../settings/store/base_store.dart';

/// Mês base (100% leitura): o modelo de cada mês, configurado via IA/MCP. Os
/// itens anuais não aparecem aqui: entram só no mês em que ocorrem.
class BaseScreen extends StatelessWidget {
  const BaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<BaseStore>();
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Mês base')),
      body: SignalBuilder(
        builder: (context) {
          final recurring = store.activeRecurring.value;
          final incomes = recurring
              .where((i) => i.kind == FlowKind.income)
              .toList();
          final expenses = recurring
              .where((i) => i.kind == FlowKind.expense)
              .toList();
          // Só os que já valem hoje, os mesmos que entram na soma das metas.
          final cards = store.activeCards.value
              .where((c) => c.at(store.today) != null)
              .toList();
          final totals = store.totals.value;

          // Sem lista preguiçosa: ela esqueceria as seções recolhidas.
          return SingleChildScrollView(
            padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 28),
            child: Column(
              children: [
                TotalsStrip(
                  summary: totals,
                  balanceLabel: 'Sobra para investir',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: AppCard(
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Alocação do Mês base',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppAllocationBar(
                          segments: [
                            AppAllocationSegment(
                              label: 'Despesas fixas',
                              valueCents: totals.expensesCents > 0
                                  ? totals.expensesCents
                                  : 0,
                              color: colors.negative,
                            ),
                            AppAllocationSegment(
                              label: 'Metas cartões',
                              valueCents: totals.invoicesCents > 0
                                  ? totals.invoicesCents
                                  : 0,
                              color: colors.brandGold,
                            ),
                            AppAllocationSegment(
                              label: 'Sobra p/ investir',
                              valueCents: totals.forecastBalanceCents > 0
                                  ? totals.forecastBalanceCents
                                  : 0,
                              color: colors.positive,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                CollapsibleSection(
                  title: 'Despesas',
                  hint: 'Contas de todo mês e a soma das metas dos cartões',
                  totalCents: totals.expensesCents + totals.invoicesCents,
                  children: [
                    for (var i = 0; i < expenses.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 16, color: colors.border),
                      _recurringTile(context, store, expenses[i]),
                    ],
                    if (cards.isNotEmpty) ...[
                      if (expenses.isNotEmpty)
                        Divider(height: 1, indent: 16, color: colors.border),
                      _cardsSummaryTile(
                        context,
                        count: cards.length,
                        totalCents: totals.invoicesCents,
                      ),
                    ],
                    if (expenses.isEmpty && cards.isEmpty)
                      _emptyHint(
                        context,
                        'Peça à sua IA para cadastrar suas despesas fixas e cartões.',
                      ),
                  ],
                ),
                CollapsibleSection(
                  title: 'Receitas fixas',
                  totalCents: totals.incomesCents,
                  children: [
                    for (var i = 0; i < incomes.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 16, color: colors.border),
                      _recurringTile(context, store, incomes[i]),
                    ],
                    if (incomes.isEmpty)
                      _emptyHint(
                        context,
                        'Nenhuma receita fixa registrada ainda.',
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _emptyHint(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: context.appColors.textSecondary),
      ),
    );
  }

  Widget _recurringTile(
    BuildContext context,
    BaseStore store,
    RecurringItem item,
  ) {
    final colors = context.appColors;
    final shown = item.currentOrNext(store.today);
    final activeNow = item.at(store.today) != null;
    final nextChange = activeNow ? item.nextChangeAfter(store.today) : null;
    final parts = [
      if (shown.paidWithCardId != null)
        'já está na fatura: ${store.cardName(shown.paidWithCardId) ?? ''}',
      if (shown.isInvestmentMove)
        shown.kind == FlowKind.income
            ? 'saque do investimento'
            : 'depósito no investimento',
      if (!activeNow && shown.validFrom != null)
        'só soma a partir de ${shown.validFrom!.label}',
      if (nextChange != null)
        'muda em ${nextChange.validFrom!.label} para '
            '${formatCents(nextChange.amountCents)}',
    ];
    return ListTile(
      title: Text(shown.name),
      subtitle: parts.isEmpty
          ? null
          : Text(
              parts.join(' · '),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
      trailing: Text(
        formatCents(shown.amountCents),
        style: AppTypography.moneyMedium(colors.textPrimary),
      ),
    );
  }

  Widget _cardsSummaryTile(
    BuildContext context, {
    required int count,
    required int totalCents,
  }) {
    final colors = context.appColors;
    return ListTile(
      title: const Text('Cartões de crédito'),
      subtitle: Text(
        count == 1 ? 'Meta de 1 cartão' : 'Soma das metas de $count cartões',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: colors.textSecondary,
        ),
      ),
      trailing: Text(
        formatCents(totalCents),
        style: AppTypography.moneyMedium(colors.textPrimary),
      ),
    );
  }
}
