import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import 'form_fields.dart';

/// Receita ou despesa avulsa: só neste mês, sem mexer no mês base.
Future<void> showOneOffSheet(
  BuildContext context,
  MonthStore store, {
  required EntryKind kind,
}) {
  final name = TextEditingController();
  final value = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final isIncome = kind == EntryKind.income;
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
              decoration: const InputDecoration(
                labelText: 'Descrição',
                helperText: dueDateHint,
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Informe a descrição' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            MoneyField(controller: value),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              key: const Key('oneoff-done'),
              contentPadding: EdgeInsets.zero,
              title: Text(isIncome ? 'Já recebi' : 'Já paguei'),
              value: isDone,
              onChanged: (v) => setState(() => isDone = v),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              key: const Key('oneoff-save'),
              child: const Text('Adicionar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.addOneOff(
                  kind: kind,
                  name: name.text.trim(),
                  amountCents: parseCents(value.text)!,
                  isDone: isDone,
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
