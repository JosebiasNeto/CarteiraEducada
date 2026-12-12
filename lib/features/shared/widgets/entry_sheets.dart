import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import 'form_fields.dart';

/// Painel de uma receita ou despesa do mês: ajustar, marcar como executada,
/// mover para outro mês e remover só deste mês (ou excluir, se for avulsa).
Future<void> showEntrySheet(
  BuildContext context,
  MonthStore store,
  MonthEntry entry,
) {
  final name = TextEditingController(text: entry.name);
  final value = TextEditingController(text: formatCents(entry.valueCents));
  final formKey = GlobalKey<FormState>();

  return showFormSheet<void>(
    context,
    title: entry.name,
    builder: (context) {
      if (entry.isSkipped) return _RestoreButton(store: store, entry: entry);

      /// Salva o formulário e fecha o painel. Se o valor mudou num item que
      /// vem do mês base, antes pergunta se o mês base também deve mudar.
      Future<void> submit(
        Future<void> Function(MonthEntry entry, int cents) action, {
        bool offerBase = true,
      }) async {
        if (!formKey.currentState!.validate()) return;
        final cents = parseCents(value.text)!;
        var current = entry.copyWith(name: name.text.trim());
        if (offerBase &&
            cents != entry.valueCents &&
            store.suggestsBaseChange(entry, cents)) {
          final change = await _askBaseChange(context, entry, cents);
          if (change == null) return; // cancelou
          if (change) current = await store.updateBaseValue(current, cents);
        }
        await action(current, cents);
        if (context.mounted) Navigator.pop(context);
      }

      return Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (entry.isFromBase) ...[
              AppSheetNotice(
                'Valor do mês base: ${formatCents(entry.baseCents)}',
              ),
              const SizedBox(height: AppSpacing.md),
            ] else ...[
              TextFormField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  helperText: dueDateHint,
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Informe a descrição'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (entry.isMoved) ...[
              AppSheetNotice(
                'Origem: ${entry.referenceMonthKey!.label}',
                tone: AppBadgeTone.gold,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            MoneyField(key: const Key('entry-value'), controller: value),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              key: const Key('entry-save'),
              child: const Text('Salvar'),
              onPressed: () =>
                  submit((e, cents) => store.adjust(e, valueCents: cents)),
            ),
            if (!entry.isDone) ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                key: const Key('entry-confirm'),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Salvar como executada'),
                onPressed: () =>
                    submit((e, cents) => store.confirm(e, valueCents: cents)),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              key: const Key('entry-move-next'),
              child: Text('Mover para ${entry.monthKey.next.label}'),
              onPressed: () => submit(
                (_, _) => store.moveToNextMonth(entry),
                offerBase: false,
              ),
            ),
            if (entry.isMoved) _MoveBackButton(store: store, entry: entry),
            _RemoveButton(store: store, entry: entry),
          ],
        ),
      );
    },
  );
}

/// Pergunta se o novo valor também vale para o mês base. `true`: mudar o mês
/// base; `false`: só neste mês; `null`: cancelar.
Future<bool?> _askBaseChange(
  BuildContext context,
  MonthEntry entry,
  int newCents,
) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Mudar também o mês base?'),
    content: Text(
      '"${entry.name}" vem do mês base com ${formatCents(entry.baseCents)}. '
      'Quer que ${formatCents(newCents)} valha também a partir de '
      '${entry.monthKey.label}, nos meses seguintes?',
    ),
    actions: [
      TextButton(
        key: const Key('base-change-cancel'),
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      TextButton(
        key: const Key('base-change-only-month'),
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Só neste mês'),
      ),
      FilledButton(
        key: const Key('base-change-update'),
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Mudar o mês base'),
      ),
    ],
  ),
);

/// Painel da fatura, no Início: atualiza o valor atual, marca como paga (ou
/// desfaz) e remove do mês.
Future<void> showCardSheet(
  BuildContext context,
  MonthStore store,
  MonthEntry card,
) {
  final actual = TextEditingController(
    text: card.actualCents == null ? '' : formatCents(card.actualCents!),
  );
  final goal = card.goalCents ?? card.baseCents;

  return showFormSheet<void>(
    context,
    title: card.name,
    builder: (context) {
      if (card.isSkipped) return _RestoreButton(store: store, entry: card);

      Future<void> run(Future<void> Function() action) async {
        await action();
        if (context.mounted) Navigator.pop(context);
      }

      int? cents() => parseCents(actual.text);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetNotice(
            'Meta: ${formatCents(goal)}',
            icon: Icons.credit_card_rounded,
            tone: AppBadgeTone.gold,
          ),
          if (card.isMoved) ...[
            const SizedBox(height: AppSpacing.sm),
            AppSheetNotice('Origem: ${card.referenceMonthKey!.label}'),
          ],
          const SizedBox(height: AppSpacing.md),
          MoneyField(
            key: const Key('card-actual-field'),
            controller: actual,
            label: 'Valor atual da fatura',
            allowEmpty: true,
            autofocus: true,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('card-save-actual'),
            child: const Text('Salvar'),
            onPressed: () => run(() => store.setCardActual(card, cents())),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (card.isDone)
            TextButton(
              key: const Key('card-undo-paid'),
              child: const Text('Desfazer pagamento'),
              onPressed: () => run(() => store.undo(card)),
            )
          else
            OutlinedButton.icon(
              key: const Key('card-confirm-paid'),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Salvar como paga'),
              onPressed: () => run(
                () => store.confirm(
                  card.copyWith(actualCents: cents),
                  valueCents: cents(),
                ),
              ),
            ),
          if (card.isMoved) _MoveBackButton(store: store, entry: card),
          _RemoveButton(store: store, entry: card),
        ],
      );
    },
  );
}

class _MoveBackButton extends StatelessWidget {
  const _MoveBackButton({required this.store, required this.entry});

  final MonthStore store;
  final MonthEntry entry;

  @override
  Widget build(BuildContext context) => TextButton(
    key: const Key('entry-move-back'),
    child: Text('Voltar para ${entry.referenceMonthKey!.label}'),
    onPressed: () async {
      await store.moveToMonth(entry, entry.referenceMonthKey!);
      if (context.mounted) Navigator.pop(context);
    },
  );
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.store, required this.entry});

  final MonthStore store;
  final MonthEntry entry;

  @override
  Widget build(BuildContext context) => TextButton(
    key: const Key('entry-remove'),
    style: TextButton.styleFrom(
      foregroundColor: context.appColors.negative,
    ),
    child: Text(entry.isFromBase ? 'Remover só deste mês' : 'Excluir'),
    onPressed: () async {
      await (entry.isFromBase ? store.skip(entry) : store.deleteEntry(entry));
      if (context.mounted) Navigator.pop(context);
    },
  );
}

class _RestoreButton extends StatelessWidget {
  const _RestoreButton({required this.store, required this.entry});

  final MonthStore store;
  final MonthEntry entry;

  @override
  Widget build(BuildContext context) => FilledButton(
    key: const Key('entry-restore'),
    child: const Text('Voltar para o mês'),
    onPressed: () async {
      await store.undo(entry);
      if (context.mounted) Navigator.pop(context);
    },
  );
}
