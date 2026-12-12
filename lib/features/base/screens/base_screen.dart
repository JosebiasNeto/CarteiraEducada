import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../settings/store/base_store.dart';
import '../../settings/widgets/base_item_sheets.dart';

/// Mês base: o modelo que gera cada mês.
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
        final cards = store.activeCards.value;
        final totals = store.totals.value;
        // Sem lista preguiçosa: ela esqueceria as seções recolhidas.
        return SingleChildScrollView(
          padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 28),
          child: Column(
            children: [
              TotalsStrip(summary: totals, balanceLabel: 'Sobra para investir'),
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
                  if (cards.isNotEmpty)
                    Divider(height: 1, color: colors.border),
                  AddTile(
                    key: const Key('add-card'),
                    label: 'Adicionar cartão',
                    onTap: () => showCardEditSheet(context, store),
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
                  if (expenses.isNotEmpty)
                    Divider(height: 1, color: colors.border),
                  AddTile(
                    key: const Key('add-expense'),
                    label: 'Adicionar despesa fixa',
                    onTap: () => showRecurringSheet(
                      context,
                      store,
                      kind: FlowKind.expense,
                    ),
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
                  if (incomes.isNotEmpty)
                    Divider(height: 1, color: colors.border),
                  AddTile(
                    key: const Key('add-income'),
                    label: 'Adicionar receita fixa',
                    onTap: () => showRecurringSheet(
                      context,
                      store,
                      kind: FlowKind.income,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }),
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
      onTap: () =>
          showRecurringSheet(context, store, kind: item.kind, item: item),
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
      onTap: () => showCardEditSheet(context, store, card: card),
    );
  }
}
