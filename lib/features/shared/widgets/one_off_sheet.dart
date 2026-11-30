import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import 'form_fields.dart';

/// "+ Receita avulsa" ou "+ Despesa avulsa": só neste mês, sem mexer no
/// mês base. Despesa pode ser paga no cartão ou ser depósito no
/// investimento; receita pode ser saque do investimento.
Future<void> showOneOffSheet(
  BuildContext context,
  MonthStore store, {
  required EntryKind kind,
  List<CreditCard> cards = const [],
}) {
  final name = TextEditingController();
  final value = TextEditingController();
  final day = TextEditingController(text: '${DateTime.now().day}');
  final formKey = GlobalKey<FormState>();
  final isIncome = kind == EntryKind.income;
  int? cardId;
  var investmentMove = false;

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
            if (!isIncome && cards.isNotEmpty && !investmentMove)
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
                contentPadding: EdgeInsets.zero,
                title: Text(
                  isIncome
                      ? 'Saque do investimento'
                      : 'Depósito no investimento',
                ),
                value: investmentMove,
                onChanged: (v) => setState(() => investmentMove = v),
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
                  isInvestmentMove: investmentMove,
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
