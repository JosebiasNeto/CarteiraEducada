import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import 'form_fields.dart';

/// Painel de uma receita ou despesa: confirmar, ajustar, alterar o
/// previsto, mover para outro mês, "não ocorreu", desfazer e excluir (avulsos).
Future<void> showEntrySheet(
  BuildContext context,
  MonthStore store,
  MonthEntry entry,
) {
  final value = TextEditingController(text: centsToInput(entry.valueCents));
  final day = TextEditingController(text: entry.day?.toString() ?? '');
  final formKey = GlobalKey<FormState>();

  return showFormSheet<void>(
    context,
    title: entry.name,
    builder: (context) {
      Future<void> run(Future<void> Function() action) async {
        await action();
        if (context.mounted) Navigator.pop(context);
      }

      bool valid() => formKey.currentState!.validate();
      return Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Valor do mês base: ${formatCents(entry.baseCents)}'),
            if (entry.isMoved)
              Text('Origem: ${entry.referenceMonthKey!.label}'),
            const SizedBox(height: 8),
            MoneyField(controller: value),
            DayField(controller: day),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('entry-confirm'),
              icon: const Icon(Icons.check),
              label: const Text('Confirmar'),
              onPressed: () {
                if (!valid()) return;
                run(
                  () => store.confirm(
                    entry,
                    valueCents: parseCents(value.text),
                    day: parseDay(day.text),
                  ),
                );
              },
            ),
            OutlinedButton(
              child: const Text('Só alterar o previsto'),
              onPressed: () {
                if (!valid()) return;
                run(
                  () => store.savePlanned(
                    entry.copyWith(
                      status: EntryStatus.pending,
                      actualCents: () => null,
                    ),
                    plannedCents: parseCents(value.text)!,
                    day: parseDay(day.text),
                  ),
                );
              },
            ),
            OutlinedButton.icon(
              key: const Key('entry-move-next'),
              icon: const Icon(Icons.arrow_forward),
              label: Text('Mover para ${entry.monthKey.next.label}'),
              onPressed: () {
                if (!valid()) return;
                run(
                  () => store.moveToNextMonth(
                    entry,
                    day: parseDay(day.text),
                  ),
                );
              },
            ),
            if (entry.isMoved)
              TextButton.icon(
                key: const Key('entry-move-back'),
                icon: const Icon(Icons.undo),
                label: Text('Voltar para ${entry.referenceMonthKey!.label}'),
                onPressed: () => run(
                  () => store.moveToMonth(
                    entry,
                    entry.referenceMonthKey!,
                    day: parseDay(day.text),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => run(() => store.skip(entry)),
                    child: const Text('Não ocorreu'),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => run(() => store.undo(entry)),
                    child: const Text('Desfazer'),
                  ),
                ),
                if (!entry.isFromBase && entry.id != null)
                  Expanded(
                    child: TextButton(
                      onPressed: () => run(() => store.deleteEntry(entry)),
                      child: const Text('Excluir'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Painel da fatura: meta, total real, "+ Somar compra", dia, mover e pagamento.
Future<void> showCardSheet(
  BuildContext context,
  MonthStore store,
  MonthEntry card,
) {
  final actual = TextEditingController(
    text: card.actualCents == null ? '' : centsToInput(card.actualCents!),
  );
  final purchase = TextEditingController();
  final day = TextEditingController(text: card.day?.toString() ?? '');
  final formKey = GlobalKey<FormState>();
  final goal = card.goalCents ?? card.baseCents;

  return showFormSheet<void>(
    context,
    title: card.name,
    builder: (context) {
      Future<void> run(Future<void> Function() action) async {
        await action();
        if (context.mounted) Navigator.pop(context);
      }

      int? actualOrNull() =>
          actual.text.trim().isEmpty ? null : parseCents(actual.text);
      return Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Meta: ${formatCents(goal)}'),
            if (card.isMoved) Text('Origem: ${card.referenceMonthKey!.label}'),
            const Text('Sem o real, a fatura vale a meta.'),
            MoneyField(
              key: const Key('card-actual-field'),
              controller: actual,
              label: 'Total real da fatura',
              allowEmpty: true,
            ),
            DayField(controller: day, label: 'Dia do pagamento'),
            Row(
              children: [
                Expanded(
                  child: MoneyField(
                    key: const Key('card-purchase-field'),
                    controller: purchase,
                    label: 'Somar compra',
                    allowEmpty: true,
                  ),
                ),
                IconButton.filledTonal(
                  key: const Key('card-add-purchase'),
                  tooltip: 'Somar compra',
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    final cents = parseCents(purchase.text);
                    if (cents == null) return;
                    run(() => store.addToCard(card, cents));
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('card-save-actual'),
              child: const Text('Salvar total real'),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                run(
                  () => store.savePlanned(
                    card.copyWith(actualCents: actualOrNull),
                    plannedCents: card.plannedCents,
                    day: parseDay(day.text),
                  ),
                );
              },
            ),
            OutlinedButton.icon(
              key: const Key('card-confirm-paid'),
              icon: const Icon(Icons.check),
              label: const Text('Marcar fatura como paga'),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                run(
                  () => store.confirm(
                    card,
                    valueCents: actualOrNull() ?? card.valueCents,
                    day: parseDay(day.text),
                  ),
                );
              },
            ),
            OutlinedButton.icon(
              key: const Key('card-move-next'),
              icon: const Icon(Icons.arrow_forward),
              label: Text('Mover fatura para ${card.monthKey.next.label}'),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                run(
                  () => store.moveToNextMonth(card, day: parseDay(day.text)),
                );
              },
            ),
            if (card.isMoved)
              TextButton.icon(
                key: const Key('card-move-back'),
                icon: const Icon(Icons.undo),
                label: Text('Voltar para ${card.referenceMonthKey!.label}'),
                onPressed: () => run(
                  () => store.moveToMonth(
                    card,
                    card.referenceMonthKey!,
                    day: parseDay(day.text),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => run(() => store.skip(card)),
                    child: const Text('Não ocorreu'),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => run(() => store.undo(card)),
                    child: const Text('Desfazer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
