import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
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
  final applyFromChoices = applyFromOptions(
    store.today,
    earliest: store.settings.value.firstMonth,
  );
  final current = item?.currentOrNext(store.today);
  final name = TextEditingController(text: current?.name ?? '');
  final value = TextEditingController(
    text: current == null ? '' : formatCents(current.amountCents),
  );
  final formKey = GlobalKey<FormState>();
  final isIncome = kind == FlowKind.income;
  int? cardId = current?.paidWithCardId;
  var move = current?.isInvestmentMove ?? false;
  var applyFrom = _initialApplyFrom(
    current?.validFrom,
    applyFromChoices,
    store.today,
  );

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
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  helperText: dueDateHint,
                ),
                validator: _required,
              ),
              const SizedBox(height: AppSpacing.md),
              MoneyField(key: const Key('base-value'), controller: value),
              if (!isIncome && !move && cardsAtMonth.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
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
              ],
              // Só em itens antigos: hoje a sobra já entra no investimento.
              if (current?.isInvestmentMove ?? false) ...[
                const SizedBox(height: AppSpacing.sm),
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
              ],
              const SizedBox(height: AppSpacing.md),
              _ApplyFromField(
                value: applyFrom,
                choices: applyFromChoices,
                onChanged: (m) => setState(() => applyFrom = m),
              ),
              const SizedBox(height: AppSpacing.md),
              const AppSheetNotice(
                'Meses anteriores ao escolhido não mudam. Num mês que já passou, o item só vale depois de confirmado. Nos outros, só muda o que ainda está previsto e sem ajuste.',
              ),
              const SizedBox(height: AppSpacing.lg),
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
              if (item != null) ...[
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  key: const Key('base-archive'),
                  style: TextButton.styleFrom(
                    foregroundColor: context.appColors.negative,
                  ),
                  onPressed: () async {
                    await store.archiveRecurring(item, endFrom: applyFrom);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text('Encerrar a partir de ${applyFrom.label}'),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

/// Cartão: apelido, final, meta e "Aplicar a partir de" (D6).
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
  final formKey = GlobalKey<FormState>();
  var applyFrom = _initialApplyFrom(
    current?.validFrom,
    applyFromChoices,
    store.today,
  );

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
            const SizedBox(height: AppSpacing.md),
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
            const SizedBox(height: AppSpacing.md),
            MoneyField(
              key: const Key('card-goal'),
              controller: goal,
              label: 'Meta mensal',
            ),
            const SizedBox(height: AppSpacing.md),
            _ApplyFromField(
              value: applyFrom,
              choices: applyFromChoices,
              onChanged: (m) => setState(() => applyFrom = m),
            ),
            const SizedBox(height: AppSpacing.md),
            const AppSheetNotice('Meses anteriores mantêm a meta antiga.'),
            const SizedBox(height: AppSpacing.lg),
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
                    validFrom: card?.validFrom,
                    validTo: card?.validTo,
                    sortOrder: card?.sortOrder ?? 0,
                  ),
                  applyFrom: applyFrom,
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (card != null) ...[
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                key: const Key('card-archive'),
                style: TextButton.styleFrom(
                  foregroundColor: context.appColors.negative,
                ),
                onPressed: () async {
                  await store.archiveCard(card, endFrom: applyFrom);
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text('Encerrar a partir de ${applyFrom.label}'),
              ),
            ],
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
  final applyFromChoices = applyFromOptions(
    store.today,
    earliest: store.settings.value.firstMonth,
  );
  final current = item?.currentOrNext(store.today);
  final name = TextEditingController(text: current?.name ?? '');
  final value = TextEditingController(
    text: current == null ? '' : formatCents(current.amountCents),
  );
  final formKey = GlobalKey<FormState>();
  var kind = current?.kind ?? newKind;
  var monthOfYear = current?.monthOfYear ?? store.today.month;
  var applyFrom = _initialApplyFrom(
    current?.validFrom,
    applyFromChoices,
    store.today,
  );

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
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('annual-name'),
              controller: name,
              decoration: const InputDecoration(
                labelText: 'Nome (ex.: IPVA)',
                helperText: dueDateHint,
              ),
              validator: _required,
            ),
            const SizedBox(height: AppSpacing.md),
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
            const SizedBox(height: AppSpacing.md),
            MoneyField(
              key: const Key('annual-value'),
              controller: value,
              label: 'Valor inteiro',
            ),
            const SizedBox(height: AppSpacing.md),
            _ApplyFromField(
              value: applyFrom,
              choices: applyFromChoices,
              onChanged: (m) => setState(() => applyFrom = m),
            ),
            const SizedBox(height: AppSpacing.lg),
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
            if (item != null) ...[
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: context.appColors.negative,
                ),
                onPressed: () async {
                  await store.archiveAnnual(item, endFrom: applyFrom);
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text('Encerrar a partir de ${applyFrom.label}'),
              ),
            ],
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

MonthKey _initialApplyFrom(
  MonthKey? itemStart,
  List<MonthKey> choices,
  MonthKey today,
) {
  if (itemStart != null &&
      itemStart.isAfter(today) &&
      choices.contains(itemStart)) {
    return itemStart;
  }
  return today;
}

String? _required(String? v) =>
    v == null || v.trim().isEmpty ? 'Campo obrigatório' : null;
