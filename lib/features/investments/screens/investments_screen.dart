import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/investment_balance.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/investment_store.dart';

/// Investimento: saldo, previsão do mês selecionado, extrato e rendimento.
class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<InvestmentStore>();
    final month = getIt<MonthStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Investimentos')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-yield-fab'),
        heroTag: 'yield-fab',
        icon: const Icon(Icons.trending_up),
        label: const Text('Adicionar rendimento'),
        onPressed: () => _addYield(context, store, month),
      ),
      body: Watch((context) {
        final summary = month.summary.value;
        final statement = store.statement.value;
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Investimento'),
                    Text(
                      formatCents(store.currentBalance.value),
                      key: const Key('investment-balance'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Previsão de ${month.selectedMonth.value.label}'),
                    const SizedBox(height: 8),
                    ValueRow('Depósitos', summary.depositsCents),
                    ValueRow('Saques', -summary.withdrawalsCents),
                    ValueRow(
                      summary.balanceCents >= 0 ? 'Sobra' : 'Déficit',
                      summary.balanceCents,
                    ),
                    const Divider(),
                    ValueRow(
                      'Saldo esperado após fechar',
                      month.expectedBalance.value,
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 16, 4, 4),
              child: Text('Extrato'),
            ),
            for (final line in statement)
              ListTile(
                dense: true,
                title: Text(_lineTitle(line)),
                subtitle: Text(line.monthKey.label),
                trailing: line.type == StatementLineType.yield && line.move != null
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(formatCents(line.amountCents)),
                          IconButton(
                            key: Key('delete-yield-${line.move!.id}'),
                            tooltip: 'Excluir rendimento',
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () =>
                                _confirmDeleteYield(context, store, line.move!),
                          ),
                        ],
                      )
                    : Text(formatCents(line.amountCents)),
              ),
          ],
        );
      }),
    );
  }

  String _lineTitle(StatementLine line) => switch (line.type) {
    StatementLineType.initial => 'Valor investido inicial',
    StatementLineType.monthResult => 'Resultado do mês',
    StatementLineType.yield =>
      'Rendimento${line.day == null ? '' : ' (dia ${line.day})'}'
          '${line.note == null || line.note!.isEmpty ? '' : ' · ${line.note}'}',
  };

  Future<void> _confirmDeleteYield(
    BuildContext context,
    InvestmentStore store,
    InvestmentMove move,
  ) async {
    final isClosed = store.recordOf(move.monthKey)?.isClosed ?? false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir rendimento?'),
        content: Text(
          'O rendimento de ${formatCents(move.amountCents)} em '
          '${move.monthKey.label} será removido do saldo.'
          '${isClosed ? '\n\nComo o mês está fechado, ele (e os fechados depois dele) serão reabertos para conferir de novo.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm-delete-yield'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await store.deleteYield(move);
    }
  }

  Future<void> _addYield(
    BuildContext context,
    InvestmentStore store,
    MonthStore month,
  ) {
    final value = TextEditingController();
    final day = TextEditingController(text: '${month.now.day}');
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final selected = month.selectedMonth.value;
    return showFormSheet<void>(
      context,
      title: 'Rendimento em ${selected.label}',
      builder: (context) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Soma direto no saldo e não entra nas receitas do mês. '
              'Perda entra como despesa extra.',
            ),
            MoneyField(
              key: const Key('yield-value'),
              controller: value,
              autofocus: true,
            ),
            DayField(
              key: const Key('yield-day'),
              controller: day,
              required: true,
            ),
            TextFormField(
              key: const Key('yield-note'),
              controller: note,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('yield-save'),
              child: const Text('Adicionar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final noteText = note.text.trim();
                await store.addYield(
                  selected,
                  parseDay(day.text)!,
                  parseCents(value.text)!,
                  note: noteText.isEmpty ? null : noteText,
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
