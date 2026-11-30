import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../domain/models/models.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/base_store.dart';
import '../widgets/base_item_sheets.dart';

/// Configurações: mês base, cartões, anuais, investimento inicial e
/// primeiro mês.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<BaseStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: Watch((context) {
        final recurring = store.activeRecurring.value;
        final incomes = recurring.where((i) => i.kind == FlowKind.income);
        final expenses = recurring.where((i) => i.kind == FlowKind.expense);
        final cards = store.activeCards.value;
        final annual = store.activeAnnual.value;
        final settings = store.settings.value;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SectionHeader('Receitas fixas (mês base)'),
            for (final i in incomes)
              ListTile(
                title: Text(i.name),
                subtitle: Text(
                  [
                    if (i.day != null) 'dia ${i.day}',
                    if (i.isInvestmentMove) 'saque do investimento',
                  ].join(' · '),
                ),
                trailing: Text(formatCents(i.amountCents)),
                onTap: () =>
                    showRecurringSheet(context, store, kind: i.kind, item: i),
              ),
            _AddTile(
              key: const Key('add-income'),
              label: 'Adicionar receita fixa',
              onTap: () =>
                  showRecurringSheet(context, store, kind: FlowKind.income),
            ),
            const SectionHeader('Despesas fixas (mês base)'),
            for (final i in expenses)
              ListTile(
                title: Text(i.name),
                subtitle: Text(
                  [
                    if (i.day != null) 'dia ${i.day}',
                    if (i.paidWithCardId != null)
                      'no cartão ${store.cardName(i.paidWithCardId) ?? ''}',
                    if (i.isInvestmentMove) 'depósito no investimento',
                  ].join(' · '),
                ),
                trailing: Text(formatCents(i.amountCents)),
                onTap: () =>
                    showRecurringSheet(context, store, kind: i.kind, item: i),
              ),
            _AddTile(
              key: const Key('add-expense'),
              label: 'Adicionar despesa fixa',
              onTap: () =>
                  showRecurringSheet(context, store, kind: FlowKind.expense),
            ),
            SectionHeader('Cartões (${cards.length} de 5)'),
            for (final c in cards)
              ListTile(
                leading: const Icon(Icons.credit_card),
                title: Text(c.label),
                subtitle: Text(
                  'meta ${formatCents(c.goalCents)} · paga dia ${c.paymentDay}',
                ),
                onTap: () => showCardEditSheet(context, store, card: c),
              ),
            if (store.canAddCard.value)
              _AddTile(
                key: const Key('add-card'),
                label: 'Adicionar cartão',
                onTap: () => showCardEditSheet(context, store),
              ),
            const SectionHeader('Itens anuais'),
            for (final a in annual)
              ListTile(
                title: Text(a.name),
                subtitle: Text(
                  '${MonthKey.monthNames[a.monthOfYear - 1]} · '
                  '${a.kind == FlowKind.income ? 'receita' : 'despesa'}',
                ),
                trailing: Text(formatCents(a.amountCents)),
                onTap: () => showAnnualSheet(context, store, item: a),
              ),
            _AddTile(
              label: 'Adicionar item anual',
              onTap: () => showAnnualSheet(context, store),
            ),
            const SectionHeader('Investimento'),
            ListTile(
              key: const Key('initial-investment'),
              leading: const Icon(Icons.savings_outlined),
              title: const Text('Valor investido inicial'),
              subtitle: Text('No começo de ${settings.firstMonth.label}'),
              trailing: Text(formatCents(settings.initialInvestmentCents)),
              onTap: () => _editInitial(context, store, settings),
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('Primeiro mês do app'),
              subtitle: const Text(
                'Meses antes dele não contam no investimento',
              ),
              trailing: Text(settings.firstMonth.label),
              onTap: () => _editFirstMonth(context, store, settings),
            ),
            const SectionHeader('Backup'),
            const ListTile(
              leading: Icon(Icons.backup_outlined),
              title: Text('Exportar e restaurar'),
              subtitle: Text('Em breve'),
              enabled: false,
            ),
          ],
        );
      }),
    );
  }

  Future<void> _editInitial(
    BuildContext context,
    BaseStore store,
    AppSettings settings,
  ) {
    final value = TextEditingController(
      text: centsToInput(settings.initialInvestmentCents),
    );
    final formKey = GlobalKey<FormState>();
    return showFormSheet<void>(
      context,
      title: 'Valor investido inicial',
      builder: (context) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Mudar este valor reabre os meses fechados para conferir de novo.',
            ),
            MoneyField(
              key: const Key('initial-field'),
              controller: value,
              autofocus: true,
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('initial-save'),
              child: const Text('Salvar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.setInitialInvestment(parseCents(value.text)!);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editFirstMonth(
    BuildContext context,
    BaseStore store,
    AppSettings settings,
  ) async {
    final options = MonthKey(
      store.today.year - 2,
      store.today.month,
    ).rangeTo(store.today).reversed.toList();
    final chosen = await showDialog<MonthKey>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Primeiro mês do app'),
        children: [
          for (final m in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, m),
              child: Text(
                m.label,
                style: m == settings.firstMonth
                    ? const TextStyle(fontWeight: FontWeight.bold)
                    : null,
              ),
            ),
        ],
      ),
    );
    if (chosen != null && chosen != settings.firstMonth) {
      await store.setFirstMonth(chosen);
    }
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.add),
    title: Text(label),
    onTap: onTap,
  );
}
