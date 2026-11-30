import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_sheets.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/month_header.dart';
import '../../shared/widgets/one_off_sheet.dart';

/// Receitas do mês: do mês base, anuais, saques e não previstas.
class IncomesScreen extends StatelessWidget {
  const IncomesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Receitas')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'income-fab',
        icon: const Icon(Icons.add),
        label: const Text('Receita avulsa'),
        onPressed: () =>
            showOneOffSheet(context, store, kind: EntryKind.income),
      ),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            child: Watch((context) {
              final incomes = store.incomes.value;
              final fromBase = incomes.where((e) => e.isFromBase).toList();
              final others = incomes.where((e) => !e.isFromBase).toList();
              if (incomes.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Nenhuma receita neste mês. Cadastre as fixas em '
                      'Configurações ou adicione uma avulsa.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  SectionHeader(
                    'Total',
                    totalCents: store.summary.value.incomesCents,
                  ),
                  if (fromBase.isNotEmpty) const SectionHeader('Do mês base'),
                  for (final e in fromBase) _tile(context, store, e),
                  if (others.isNotEmpty) const SectionHeader('Não previstas'),
                  for (final e in others) _tile(context, store, e),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, MonthStore store, MonthEntry e) =>
      EntryTile(
        entry: e,
        subtitle: [
          if (e.isInvestmentMove) 'saque do investimento',
          if (e.source == EntrySource.annual) 'anual',
          if (e.source == EntrySource.adjustment) 'ajuste',
        ].join(' · ').ifNotEmpty,
        onTap: () => showEntrySheet(context, store, e),
        onConfirm: () => store.confirm(e),
      );
}

extension on String {
  String? get ifNotEmpty => isEmpty ? null : this;
}
