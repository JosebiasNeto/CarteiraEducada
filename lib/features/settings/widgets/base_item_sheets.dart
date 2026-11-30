import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../domain/models/models.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/base_store.dart';

/// Receita ou despesa recorrente do mês base. `item == null` cria.
Future<void> showRecurringSheet(
  BuildContext context,
  BaseStore store, {
  required FlowKind kind,
  RecurringItem? item,
}) {
  final name = TextEditingController(text: item?.name ?? '');
  final value = TextEditingController(
    text: item == null ? '' : centsToInput(item.amountCents),
  );
  final day = TextEditingController(text: item?.day?.toString() ?? '');
  final formKey = GlobalKey<FormState>();
  final isIncome = kind == FlowKind.income;
  int? cardId = item?.paidWithCardId;
  var move = item?.isInvestmentMove ?? false;
  final cards = store.activeCards.value;

  return showFormSheet<void>(
    context,
    title:
        '${item == null ? 'Nova' : 'Editar'} ${isIncome ? 'receita' : 'despesa'} fixa',
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('base-name'),
              controller: name,
              decoration: const InputDecoration(labelText: 'Nome'),
              validator: _required,
            ),
            MoneyField(controller: value),
            DayField(controller: day, required: !isIncome),
            if (!isIncome && !move && cards.isNotEmpty)
              DropdownButtonFormField<int?>(
                initialValue: cards.any((c) => c.id == cardId) ? cardId : null,
                decoration: const InputDecoration(labelText: 'Pagamento'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('No caixa')),
                  for (final c in cards)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text('Paga no cartão ${c.label}'),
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
                value: move,
                onChanged: (v) => setState(() => move = v),
              ),
            const Text(
              'Vale a partir do mês atual. Meses já confirmados não mudam.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('base-save'),
              child: const Text('Salvar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.saveRecurring(
                  RecurringItem(
                    id: item?.id ?? 0,
                    kind: kind,
                    name: name.text.trim(),
                    amountCents: parseCents(value.text)!,
                    day: parseDay(day.text),
                    paidWithCardId: move ? null : cardId,
                    isInvestmentMove: move,
                    validFrom: item?.validFrom,
                    validTo: item?.validTo,
                    sortOrder: item?.sortOrder ?? 0,
                  ),
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (item != null)
              TextButton(
                onPressed: () async {
                  await store.archiveRecurring(item);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Encerrar a partir deste mês'),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Cartão: apelido, final, meta e dia de pagamento.
Future<void> showCardEditSheet(
  BuildContext context,
  BaseStore store, {
  CreditCard? card,
}) {
  final name = TextEditingController(text: card?.nickname ?? '');
  final digits = TextEditingController(text: card?.lastDigits ?? '');
  final goal = TextEditingController(
    text: card == null ? '' : centsToInput(card.goalCents),
  );
  final day = TextEditingController(text: card?.paymentDay.toString() ?? '');
  final formKey = GlobalKey<FormState>();

  return showFormSheet<void>(
    context,
    title: card == null ? 'Novo cartão' : 'Editar cartão',
    builder: (context) => Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('card-name'),
            controller: name,
            decoration: const InputDecoration(labelText: 'Apelido'),
            validator: _required,
          ),
          TextFormField(
            controller: digits,
            maxLength: 4,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Últimos 4 dígitos (opcional)',
            ),
          ),
          MoneyField(controller: goal, label: 'Meta mensal (R\$)'),
          DayField(controller: day, label: 'Dia de pagamento', required: true),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('card-save'),
            child: const Text('Salvar'),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final ok = await store.saveCard(
                CreditCard(
                  id: card?.id ?? 0,
                  nickname: name.text.trim(),
                  lastDigits: digits.text.trim().isEmpty
                      ? null
                      : digits.text.trim(),
                  goalCents: parseCents(goal.text)!,
                  paymentDay: parseDay(day.text)!,
                  validFrom: card?.validFrom,
                  validTo: card?.validTo,
                  sortOrder: card?.sortOrder ?? 0,
                ),
              );
              if (!context.mounted) return;
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Máximo de 5 cartões ativos.')),
                );
              }
              Navigator.pop(context);
            },
          ),
          if (card != null)
            TextButton(
              onPressed: () async {
                await store.archiveCard(card);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Encerrar a partir deste mês'),
            ),
        ],
      ),
    ),
  );
}

/// Item anual: entra inteiro no mês dele.
Future<void> showAnnualSheet(
  BuildContext context,
  BaseStore store, {
  AnnualItem? item,
}) {
  final name = TextEditingController(text: item?.name ?? '');
  final value = TextEditingController(
    text: item == null ? '' : centsToInput(item.amountCents),
  );
  final day = TextEditingController(text: item?.day?.toString() ?? '');
  final formKey = GlobalKey<FormState>();
  var kind = item?.kind ?? FlowKind.expense;
  var monthOfYear = item?.monthOfYear ?? store.today.month;

  return showFormSheet<void>(
    context,
    title: item == null ? 'Novo item anual' : 'Editar item anual',
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<FlowKind>(
              segments: const [
                ButtonSegment(value: FlowKind.expense, label: Text('Despesa')),
                ButtonSegment(value: FlowKind.income, label: Text('Receita')),
              ],
              selected: {kind},
              onSelectionChanged: (s) => setState(() => kind = s.single),
            ),
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nome (ex.: IPVA)'),
              validator: _required,
            ),
            DropdownButtonFormField<int>(
              initialValue: monthOfYear,
              decoration: const InputDecoration(labelText: 'Mês'),
              items: [
                for (var m = 1; m <= 12; m++)
                  DropdownMenuItem(
                    value: m,
                    child: Text(MonthKey.monthNames[m - 1]),
                  ),
              ],
              onChanged: (v) => setState(() => monthOfYear = v ?? monthOfYear),
            ),
            MoneyField(controller: value, label: 'Valor inteiro (R\$)'),
            DayField(controller: day),
            const SizedBox(height: 12),
            FilledButton(
              child: const Text('Salvar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.saveAnnual(
                  AnnualItem(
                    id: item?.id ?? 0,
                    kind: kind,
                    name: name.text.trim(),
                    monthOfYear: monthOfYear,
                    amountCents: parseCents(value.text)!,
                    day: parseDay(day.text),
                    validFrom: item?.validFrom,
                    validTo: item?.validTo,
                  ),
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (item != null)
              TextButton(
                onPressed: () async {
                  await store.archiveAnnual(item);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Encerrar a partir deste mês'),
              ),
          ],
        ),
      ),
    ),
  );
}

String? _required(String? v) =>
    v == null || v.trim().isEmpty ? 'Campo obrigatório' : null;
