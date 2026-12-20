import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../settings/store/base_store.dart';

/// Mês base (100% leitura): o modelo recorrente e anual configurado via IA/MCP.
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
          final annual = store.activeAnnual.value;
          final incomes = recurring
              .where((i) => i.kind == FlowKind.income)
              .toList();
          final expenses = recurring
              .where((i) => i.kind == FlowKind.expense)
              .toList();
          final annualExpenses = annual
              .where((a) => a.currentOrNext(store.today).kind == FlowKind.expense)
              .toList();
          final annualIncomes = annual
              .where((a) => a.currentOrNext(store.today).kind == FlowKind.income)
              .toList();
          final cards = store.activeCards.value;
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
                  title: 'Cartões',
                  hint: 'Meta de gasto. Não é despesa fixa.',
                  totalCents: totals.invoicesCents,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 68, color: colors.border),
                      _cardTile(context, store, cards[i]),
                    ],
                    if (cards.isEmpty)
                      _emptyHint(
                        context,
                        'Peça à sua IA para cadastrar seus cartões e metas.',
                      ),
                  ],
                ),
                CollapsibleSection(
                  title: 'Despesas fixas',
                  hint: 'Contas de todo mês, sem os cartões',
                  totalCents: totals.expensesCents,
                  children: [
                    for (var i = 0; i < expenses.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 16, color: colors.border),
                      _recurringTile(context, store, expenses[i]),
                    ],
                    if (expenses.isEmpty)
                      _emptyHint(
                        context,
                        'Nenhuma despesa fixa registrada ainda.',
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
                CollapsibleSection(
                  key: const Key('base-annual-expenses'),
                  title: 'Despesas anuais',
                  hint: 'Contas pontuais do ano (IPVA, IPTU, seguros)',
                  totalCents: annualExpenses.fold<int>(
                    0,
                    (sum, a) => sum + a.currentOrNext(store.today).amountCents,
                  ),
                  children: [
                    for (var i = 0; i < annualExpenses.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 16, color: colors.border),
                      _annualTile(context, store, annualExpenses[i]),
                    ],
                    if (annualExpenses.isEmpty)
                      _emptyHint(
                        context,
                        'Nenhuma despesa anual registrada ainda.',
                      ),
                  ],
                ),
                CollapsibleSection(
                  key: const Key('base-annual-incomes'),
                  title: 'Receitas anuais',
                  hint: 'Entradas pontuais do ano (13º, bônus, restituição)',
                  totalCents: annualIncomes.fold<int>(
                    0,
                    (sum, a) => sum + a.currentOrNext(store.today).amountCents,
                  ),
                  children: [
                    for (var i = 0; i < annualIncomes.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 16, color: colors.border),
                      _annualTile(context, store, annualIncomes[i]),
                    ],
                    if (annualIncomes.isEmpty)
                      _emptyHint(
                        context,
                        'Nenhuma receita anual registrada ainda.',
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

  Widget _cardTile(BuildContext context, BaseStore store, CreditCard card) {
    final colors = context.appColors;
    final shown = card.currentOrNext(store.today);
    final activeNow = card.at(store.today) != null;
    final nextChange = activeNow ? card.nextChangeAfter(store.today) : null;
    final parts = [
      if (!activeNow && shown.validFrom != null)
        'só soma a partir de ${shown.validFrom!.label}',
      if (nextChange != null)
        'muda em ${nextChange.validFrom!.label} '
            '(meta ${formatCents(nextChange.goalCents)})',
    ];
    return ListTile(
      leading: const AppIconBadge(
        Icons.credit_card_rounded,
        tone: AppBadgeTone.gold,
      ),
      title: Text(shown.label),
      subtitle: parts.isEmpty
          ? null
          : Text(
              parts.join(' · '),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
      trailing: Text(
        formatCents(shown.goalCents),
        style: AppTypography.moneyMedium(colors.textPrimary),
      ),
    );
  }

  Widget _annualTile(BuildContext context, BaseStore store, AnnualItem item) {
    final colors = context.appColors;
    final shown = item.currentOrNext(store.today);
    final activeNow = item.at(store.today) != null;
    final parts = [
      MonthKey.monthNames[shown.monthOfYear - 1],
      if (!activeNow && shown.validFrom != null)
        'a partir de ${shown.validFrom!.label}',
    ];
    return ListTile(
      title: Text(shown.name),
      subtitle: Text(
        parts.join(' · '),
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: colors.textSecondary),
      ),
      trailing: Text(
        formatCents(shown.amountCents),
        style: AppTypography.moneyMedium(colors.textPrimary),
      ),
    );
  }
}
