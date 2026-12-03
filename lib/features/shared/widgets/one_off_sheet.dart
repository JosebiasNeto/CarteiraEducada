import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import 'form_fields.dart';

/// Receita ou despesa avulsa: só neste mês, sem mexer no mês base.
Future<void> showOneOffSheet(
  BuildContext context,
  MonthStore store, {
  required EntryKind kind,
  List<CreditCard> cards = const [],
}) {
  final name = TextEditingController();
  final value = TextEditingController();
  final day = TextEditingController(text: '${store.now.day}');
  final formKey = GlobalKey<FormState>();
  final isIncome = kind == EntryKind.income;
  int? cardId;
  // Num mês que já começou, o normal é lançar o que acabou de acontecer.
  var isDone = !store.selectedMonth.value.isAfter(store.today);

  return showFormSheet<void>(
    context,
    title: isIncome ? 'Receita avulsa' : 'Despesa avulsa',
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('oneoff-name'),
              controller: name,
              decoration: const InputDecoration(labelText: 'Descrição'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Informe a descrição' : null,
            ),
            MoneyField(controller: value),
            DayField(controller: day),
            if (!isIncome && cards.isNotEmpty)
              DropdownButtonFormField<int?>(
                initialValue: cardId,
                decoration: const InputDecoration(labelText: 'Pagamento'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('No caixa')),
                  for (final c in cards)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text('No cartão ${c.label}'),
                    ),
                ],
                onChanged: (v) => setState(() => cardId = v),
              ),
            if (cardId == null)
              SwitchListTile(
                key: const Key('oneoff-done'),
                contentPadding: EdgeInsets.zero,
                title: Text(isIncome ? 'Já recebi' : 'Já paguei'),
                value: isDone,
                onChanged: (v) => setState(() => isDone = v),
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('oneoff-save'),
              child: const Text('Adicionar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.addOneOff(
                  kind: kind,
                  name: name.text.trim(),
                  amountCents: parseCents(value.text)!,
                  day: parseDay(day.text),
                  paidWithCardId: cardId,
                  isDone: isDone && cardId == null,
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
