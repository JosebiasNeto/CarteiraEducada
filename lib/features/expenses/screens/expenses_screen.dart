import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/entry_sheets.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/month_header.dart';
import '../../shared/widgets/one_off_sheet.dart';

/// Despesas do mês: cartões (com o detalhe pago neles), contas e não previstas.
class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final base = getIt<BaseStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Despesas')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'expense-fab',
        icon: const Icon(Icons.add),
        label: const Text('Despesa avulsa'),
        onPressed: () {
          final month = store.selectedMonth.value;
          final activeCards = [
            for (final c in base.cards.value)
              if (c.at(month) != null) c.at(month)!,
          ];
          showOneOffSheet(
            context,
            store,
            kind: EntryKind.expense,
            cards: activeCards,
          );
        },
      ),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            child: Watch((context) {
              final summary = store.summary.value;
              final expenses = store.expenses.value;
              final bills =
                  expenses
                      .where(
                        (e) =>
                            e.kind == EntryKind.expense &&
                            e.isFromBase &&
                            !e.isCardDetail,
                      )
                      .toList()
                    ..sort((a, b) => (a.day ?? 0).compareTo(b.day ?? 0));
              final others = expenses
                  .where(
                    (e) =>
                        e.kind == EntryKind.expense &&
                        !e.isFromBase &&
                        !e.isCardDetail,
                  )
                  .toList();
              return ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  SectionHeader('Total', totalCents: summary.expensesCents),
                  if (summary.cards.isNotEmpty)
                    SectionHeader(
                      'Cartões de crédito',
                      totalCents: summary.cardsTotalCents,
                    ),
                  for (final c in summary.cards) ...[
                    EntryTile(
                      entry: c.entry,
                      subtitle:
                          'meta ${formatCents(c.goalCents)} · saldo ${formatCents(c.balanceCents)}',
                      onTap: () => showCardSheet(context, store, c.entry),
                      onConfirm: () => store.confirm(c.entry),
                    ),
                    for (final d in expenses.where(
                      (e) =>
                          e.isCardDetail &&
                          e.paidWithCardId == c.entry.sourceId &&
                          e.effectiveReferenceMonth ==
                              c.entry.effectiveReferenceMonth,
                    ))
                      Padding(
                        padding: const EdgeInsets.only(left: 32),
                        child: EntryTile(
                          entry: d,
                          subtitle: 'detalhe da fatura',
                          onTap: () => showEntrySheet(context, store, d),
                        ),
                      ),
                    if (c.detailExceedsInvoice)
                      const Padding(
                        padding: EdgeInsets.only(left: 48, bottom: 8),
                        child: Text(
                          'As despesas no cartão passam do valor da fatura.',
                        ),
                      ),
                  ],
                  if (bills.isNotEmpty) const SectionHeader('Contas'),
                  for (final e in bills)
                    EntryTile(
                      entry: e,
                      subtitle: _tags(e),
                      onTap: () => showEntrySheet(context, store, e),
                      onConfirm: () => store.confirm(e),
                    ),
                  if (others.isNotEmpty) const SectionHeader('Não previstas'),
                  for (final e in others)
                    EntryTile(
                      entry: e,
                      subtitle: _tags(e),
                      onTap: () => showEntrySheet(context, store, e),
                      onConfirm: () => store.confirm(e),
                    ),
                  if (expenses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Nenhuma despesa neste mês. Cadastre as fixas e os '
                        'cartões em Configurações ou adicione uma avulsa.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  String? _tags(MonthEntry e) {
    final tags = [
      if (e.isInvestmentMove) 'depósito no investimento',
      if (e.source == EntrySource.annual) 'anual',
      if (e.source == EntrySource.adjustment) 'ajuste',
    ];
    return tags.isEmpty ? null : tags.join(' · ');
  }
}
