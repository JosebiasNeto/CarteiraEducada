import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/month_header.dart';
import '../store/investment_store.dart';
import '../widgets/projection_card.dart';

/// Investimentos: o valor no mês (calculado), rendimentos, prejuízos e projeção.
class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<InvestmentStore>();
    final monthStore = getIt<MonthStore>();
    final base = getIt<BaseStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Investimentos')),
      body: Column(
        children: [
          MonthHeader(store: monthStore),
          Expanded(
            child: Watch((context) {
              final month = monthStore.selectedMonth.value;
              final settings = base.settings.value;
              final moves = store.moves.value.where((m) => m.monthKey == month);
              if (!store.ledger.value.counts(month)) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Seu investimento começa em ${settings.firstMonth.label}. '
                      'Para mudar, edite o valor investido inicial em '
                      'Configurações.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _BalanceCard(store: store, month: month),
                  const SectionHeader('Rendimentos e prejuízos'),
                  for (final m in moves) _moveTile(context, store, m),
                  AddTile(
                    key: const Key('add-move'),
                    label: 'Lançar rendimento ou prejuízo',
                    onTap: () =>
                        _addMove(context, store, month, monthStore.now.day),
                  ),
                  ProjectionCard(
                    store: store,
                    settings: settings,
                    month: month,
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _moveTile(
    BuildContext context,
    InvestmentStore store,
    InvestmentMove move,
  ) => ListTile(
    title: Text(move.amountCents < 0 ? 'Prejuízo' : 'Rendimento'),
    subtitle: Text(['dia ${move.day}', ?move.note].join(' · ')),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(formatCents(move.amountCents)),
        IconButton(
          tooltip: 'Excluir',
          icon: const Icon(Icons.delete_outline, size: 20),
          onPressed: () => _confirmDelete(context, store, move),
        ),
      ],
    ),
  );

  Future<void> _confirmDelete(
    BuildContext context,
    InvestmentStore store,
    InvestmentMove move,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          move.amountCents < 0 ? 'Excluir prejuízo?' : 'Excluir rendimento?',
        ),
        content: const Text('O valor investido é recalculado.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm-delete-move'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) await store.deleteMove(move);
  }

  Future<void> _addMove(
    BuildContext context,
    InvestmentStore store,
    MonthKey month,
    int today,
  ) {
    final value = TextEditingController();
    final day = TextEditingController(text: '${month.clampDay(today)}');
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var isLoss = false;
    return showFormSheet<void>(
      context,
      title: 'Lançar em ${month.label}',
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Rendimento')),
                  ButtonSegment(value: true, label: Text('Prejuízo')),
                ],
                selected: {isLoss},
                onSelectionChanged: (s) => setState(() => isLoss = s.single),
              ),
              MoneyField(
                key: const Key('move-value'),
                controller: value,
                autofocus: true,
              ),
              DayField(controller: day, required: true),
              TextFormField(
                key: const Key('move-note'),
                controller: note,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('move-save'),
                child: const Text('Lançar'),
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final cents = parseCents(value.text)!;
                  final noteText = note.text.trim();
                  await store.addMove(
                    month,
                    parseDay(day.text)!,
                    isLoss ? -cents : cents,
                    note: noteText.isEmpty ? null : noteText,
                  );
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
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
    final ledger = store.ledger.value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Investimento em ${month.label}'),
            Text(
              formatCents(ledger.balanceAtEndOf(month)),
              key: const Key('investment-balance'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            ValueRow('No começo do mês', ledger.balanceAtStartOf(month)),
            ValueRow('Receitas executadas', ledger.incomesIn(month)),
            ValueRow('Despesas executadas', -ledger.expensesIn(month)),
            ValueRow('Faturas pagas', -ledger.invoicesIn(month)),
            ValueRow('Rendimentos e prejuízos', ledger.movesIn(month)),
          ],
        ),
      ),
    );
  }
}
