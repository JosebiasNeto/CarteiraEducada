import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../settings/store/base_store.dart';
import '../../settings/widgets/base_item_sheets.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/form_fields.dart';

/// Mês base: o modelo que gera cada mês.
class BaseScreen extends StatelessWidget {
  const BaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<BaseStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mês base')),
      body: Watch((context) {
        final recurring = store.activeRecurring.value;
        final incomes = recurring.where((i) => i.kind == FlowKind.income);
        final expenses = recurring.where((i) => i.kind == FlowKind.expense);
        final goal = store.settings.value.monthlyInvestmentGoalCents;
        final totals = store.totals.value;
        // Sem lista preguiçosa: ela esqueceria as seções recolhidas.
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              TotalsStrip(summary: totals, balanceLabel: 'Sobra para investir'),
              CollapsibleSection(
                title: 'Cartões',
                hint: 'Meta de gasto. Não é despesa fixa.',
                totalCents: totals.invoicesCents,
                children: [
                  for (final c in store.activeCards.value)
                    _cardTile(context, store, c),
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
                  for (final i in expenses) _recurringTile(context, store, i),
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
                  for (final i in incomes) _recurringTile(context, store, i),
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
              CollapsibleSection(
                title: 'Meta de investimento',
                totalCents: goal,
                children: [
                  ListTile(
                    key: const Key('monthly-goal'),
                    leading: const Icon(Icons.flag_outlined),
                    title: const Text('Meta de investimento mensal'),
                    trailing: Text(formatCents(goal)),
                    onTap: () => _editGoal(context, store, goal),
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
    final shown = item.currentOrNext(store.today);
    final activeNow = item.at(store.today) != null;
    final nextChange = activeNow ? item.nextChangeAfter(store.today) : null;
    final parts = [
      if (shown.day != null) 'dia ${shown.day}',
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
      subtitle: parts.isEmpty ? null : Text(parts.join(' · ')),
      trailing: Text(formatCents(shown.amountCents)),
      onTap: () =>
          showRecurringSheet(context, store, kind: item.kind, item: item),
    );
  }

  Widget _cardTile(BuildContext context, BaseStore store, CreditCard card) {
    final shown = card.currentOrNext(store.today);
    final activeNow = card.at(store.today) != null;
    final nextChange = activeNow ? card.nextChangeAfter(store.today) : null;
    final parts = [
      'paga dia ${shown.paymentDay}',
      if (!activeNow && shown.validFrom != null)
        'só soma a partir de ${shown.validFrom!.label}',
      if (nextChange != null)
        'muda em ${nextChange.validFrom!.label} '
            '(meta ${formatCents(nextChange.goalCents)})',
    ];
    return ListTile(
      leading: const Icon(Icons.credit_card),
      title: Text(shown.label),
      subtitle: Text(parts.join(' · ')),
      trailing: Text(formatCents(shown.goalCents)),
      onTap: () => showCardEditSheet(context, store, card: card),
    );
  }

  Future<void> _editGoal(BuildContext context, BaseStore store, int goal) {
    final value = TextEditingController(
      text: goal == 0 ? '' : formatCents(goal),
    );
    return showFormSheet<void>(
      context,
      title: 'Meta de investimento mensal',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Quanto você quer investir por mês. Entra na projeção.'),
          MoneyField(
            key: const Key('monthly-goal-field'),
            controller: value,
            allowEmpty: true,
            autofocus: true,
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('monthly-goal-save'),
            child: const Text('Salvar'),
            onPressed: () async {
              await store.setMonthlyInvestmentGoal(parseCents(value.text) ?? 0);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
