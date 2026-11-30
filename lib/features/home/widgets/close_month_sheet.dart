import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../core/money/money.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/month_store.dart';

/// Conferência do fechamento: mostra o saldo esperado do investimento, o
/// usuário confirma ou informa o real, e o app sugere o ajuste se não bater.
Future<void> showCloseMonthSheet(BuildContext context, MonthStore store) {
  final informed = TextEditingController(
    text: centsToInput(store.expectedBalance.value),
  );

  return showFormSheet<void>(
    context,
    title: 'Fechar ${store.selectedMonth.value.label}',
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Watch((context) {
        final informedCents = parseCents(informed.text);
        final check = store.checkClose(informedBalanceCents: informedCents);
        final adjustment = check.adjustment;
        final error = Theme.of(context).colorScheme.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ValueRow('Vai para o investimento', check.deltaCents),
            ValueRow('Saldo esperado', check.expectedBalanceCents, bold: true),
            const SizedBox(height: 8),
            MoneyField(
              key: const Key('informed-balance'),
              controller: informed,
              label: 'Saldo real do investimento',
              onChanged: (_) => setState(() {}),
            ),
            for (final b in check.blockers)
              ListTile(
                leading: Icon(Icons.block, color: error),
                title: Text(b),
              ),
            for (final w in check.warnings)
              ListTile(leading: const Icon(Icons.info_outline), title: Text(w)),
            if (adjustment != null) ...[
              ListTile(
                leading: const Icon(Icons.tune),
                title: Text(
                  'O saldo não bate. Sugestão: ${adjustment.label.toLowerCase()} '
                  'de ${formatCents(adjustment.amountCents)}.',
                ),
                subtitle: const Text(
                  'Perda entra como despesa extra. Se for rendimento, use '
                  '"Adicionar rendimento" em Investimentos.',
                ),
              ),
              FilledButton.tonal(
                key: const Key('add-adjustment'),
                onPressed: () => store.addAdjustment(adjustment),
                child: Text('Lançar ${adjustment.label.toLowerCase()}'),
              ),
            ],
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('confirm-close'),
              onPressed: check.canClose
                  ? () async {
                      final result = await store.close(
                        informedBalanceCents: informedCents,
                      );
                      if (context.mounted && result.canClose) {
                        Navigator.pop(context);
                      }
                    }
                  : null,
              child: const Text('Fechar mês'),
            ),
          ],
        );
      }),
    ),
  );
}
