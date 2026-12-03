import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/base_versioning.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/base_store.dart';

/// Receita ou despesa recorrente do mês base, com "Aplicar a partir de" (D6).
/// `item == null` cria.
Future<void> showRecurringSheet(
  BuildContext context,
  BaseStore store, {
  required FlowKind kind,
  RecurringItem? item,
}) {
  final applyFromChoices = applyFromOptions(store.today);
  final current = item?.currentOrNext(store.today);
  final name = TextEditingController(text: current?.name ?? '');
  final value = TextEditingController(
    text: current == null ? '' : formatCents(current.amountCents),
  );
  final day = TextEditingController(text: current?.day?.toString() ?? '');
  final formKey = GlobalKey<FormState>();
  final isIncome = kind == FlowKind.income;
  int? cardId = current?.paidWithCardId;
  var move = current?.isInvestmentMove ?? false;
  var applyFrom = _initialApplyFrom(current?.validFrom, applyFromChoices);

  return showFormSheet<void>(
    context,
    title:
        '${item == null ? 'Nova' : 'Editar'} ${isIncome ? 'receita' : 'despesa'} fixa',
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final cardsAtMonth = [
          for (final c in store.cards.value)
            if (c.at(applyFrom) != null) c.at(applyFrom)!,
        ];
        final validCardId = cardsAtMonth.any((c) => c.id == cardId)
            ? cardId
            : null;
        return Form(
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
              MoneyField(key: const Key('base-value'), controller: value),
              DayField(
                key: const Key('base-day'),
                controller: day,
                required: !isIncome,
              ),
              if (!isIncome && !move && cardsAtMonth.isNotEmpty)
                DropdownButtonFormField<int?>(
                  initialValue: validCardId,
                  decoration: const InputDecoration(labelText: 'Pagamento'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('No caixa'),
                    ),
                    for (final c in cardsAtMonth)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text('Paga no cartão ${c.label}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => cardId = v),
                ),
              // Só em itens antigos: hoje a sobra já entra no investimento.
              if (current?.isInvestmentMove ?? false)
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
              _ApplyFromField(
                value: applyFrom,
                choices: applyFromChoices,
                onChanged: (m) => setState(() => applyFrom = m),
              ),
              const SizedBox(height: 6),
              const Text(
                'Meses anteriores não mudam. Nos outros, só muda o que ainda está previsto e sem ajuste.',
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
                      paidWithCardId: move ? null : validCardId,
                      isInvestmentMove: move,
                      validFrom: item?.validFrom,
                      validTo: item?.validTo,
                      sortOrder: item?.sortOrder ?? 0,
                    ),
                    applyFrom: applyFrom,
                  );
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              if (item != null)
                TextButton(
                  key: const Key('base-archive'),
                  onPressed: () async {
                    await store.archiveRecurring(item, endFrom: applyFrom);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text('Encerrar a partir de ${applyFrom.label}'),
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// Cartão: apelido, final, meta, dia de pagamento e "Aplicar a partir de" (D6).
Future<void> showCardEditSheet(
  BuildContext context,
  BaseStore store, {
  CreditCard? card,
}) {
  final applyFromChoices = applyFromOptions(store.today);
  final current = card?.currentOrNext(store.today);
  final name = TextEditingController(text: current?.nickname ?? '');
  final digits = TextEditingController(text: current?.lastDigits ?? '');
  final goal = TextEditingController(
    text: current == null ? '' : formatCents(current.goalCents),
  );
  final day = TextEditingController(text: current?.paymentDay.toString() ?? '');
  final formKey = GlobalKey<FormState>();
  var applyFrom = _initialApplyFrom(current?.validFrom, applyFromChoices);

  return showFormSheet<void>(
    context,
    title: card == null ? 'Novo cartão' : 'Editar cartão',
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Form(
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
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: const InputDecoration(
                labelText: 'Últimos 4 dígitos (opcional)',
              ),
            ),
            MoneyField(
              key: const Key('card-goal'),
              controller: goal,
              label: 'Meta mensal',
            ),
            DayField(
              key: const Key('card-day'),
              controller: day,
              label: 'Dia de pagamento',
              required: true,
            ),
            _ApplyFromField(
              value: applyFrom,
              choices: applyFromChoices,
              onChanged: (m) => setState(() => applyFrom = m),
            ),
            const SizedBox(height: 6),
            const Text(
              'Meses anteriores mantêm a meta e o dia antigos.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('card-save'),
              child: const Text('Salvar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.saveCard(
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
                  applyFrom: applyFrom,
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (card != null)
              TextButton(
                key: const Key('card-archive'),
                onPressed: () async {
                  await store.archiveCard(card, endFrom: applyFrom);
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text('Encerrar a partir de ${applyFrom.label}'),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Item anual: entra inteiro no mês dele, com "Aplicar a partir de" (D6).
Future<void> showAnnualSheet(
  BuildContext context,
  BaseStore store, {
  FlowKind newKind = FlowKind.expense,
  AnnualItem? item,
}) {
  final applyFromChoices = applyFromOptions(store.today);
  final current = item?.currentOrNext(store.today);
  final name = TextEditingController(text: current?.name ?? '');
  final value = TextEditingController(
    text: current == null ? '' : formatCents(current.amountCents),
  );
  final day = TextEditingController(text: current?.day?.toString() ?? '');
  final formKey = GlobalKey<FormState>();
  var kind = current?.kind ?? newKind;
  var monthOfYear = current?.monthOfYear ?? store.today.month;
  var applyFrom = _initialApplyFrom(current?.validFrom, applyFromChoices);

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
              key: const Key('annual-name'),
              controller: name,
              decoration: const InputDecoration(labelText: 'Nome (ex.: IPVA)'),
              validator: _required,
            ),
            DropdownButtonFormField<int>(
              initialValue: monthOfYear,
              decoration: const InputDecoration(labelText: 'Mês de pagamento'),
              items: [
                for (var m = 1; m <= 12; m++)
                  DropdownMenuItem(
                    value: m,
                    child: Text(MonthKey.monthNames[m - 1]),
                  ),
              ],
              onChanged: (v) => setState(() => monthOfYear = v ?? monthOfYear),
            ),
            MoneyField(
              key: const Key('annual-value'),
              controller: value,
              label: 'Valor inteiro',
            ),
            DayField(controller: day),
            _ApplyFromField(
              value: applyFrom,
              choices: applyFromChoices,
              onChanged: (m) => setState(() => applyFrom = m),
            ),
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
                    paidWithCardId: current?.paidWithCardId,
                    isInvestmentMove: current?.isInvestmentMove ?? false,
                    validFrom: item?.validFrom,
                    validTo: item?.validTo,
                  ),
                  applyFrom: applyFrom,
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (item != null)
              TextButton(
                onPressed: () async {
                  await store.archiveAnnual(item, endFrom: applyFrom);
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text('Encerrar a partir de ${applyFrom.label}'),
              ),
          ],
        ),
      ),
    ),
  );
}

class _ApplyFromField extends StatelessWidget {
  const _ApplyFromField({
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final MonthKey value;
  final List<MonthKey> choices;
  final ValueChanged<MonthKey> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<MonthKey>(
      key: const Key('apply-from-dropdown'),
      initialValue: value,
      decoration: const InputDecoration(labelText: 'Aplicar a partir de'),
      items: [
        for (final m in choices)
          DropdownMenuItem(value: m, child: Text(m.label)),
      ],
      onChanged: (m) {
        if (m != null) onChanged(m);
      },
    );
  }
}

MonthKey _initialApplyFrom(MonthKey? itemStart, List<MonthKey> choices) {
  if (itemStart != null &&
      itemStart.isAfter(choices.first) &&
      choices.contains(itemStart)) {
    return itemStart;
  }
  return choices.first;
}

String? _required(String? v) =>
    v == null || v.trim().isEmpty ? 'Campo obrigatório' : null;
