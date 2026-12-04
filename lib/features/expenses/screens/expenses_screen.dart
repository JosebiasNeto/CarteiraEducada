import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/entry_section.dart';
import '../../shared/widgets/one_off_sheet.dart';

/// Despesas previstas e avulsas, na aba Mês atual. As faturas ficam em Cartões.
class ExpensesSections extends StatelessWidget {
  const ExpensesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final base = getIt<BaseStore>();
    return Watch((context) {
      final month = store.selectedMonth.value;
      final expenses = store.entries.value.where(
        (e) => e.kind == EntryKind.expense,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EntrySection(
            title: 'Despesas previstas',
            hint: 'Fixas e anuais, sem os cartões',
            emptyText: 'Cadastre as despesas fixas em Mês base.',
            entries: expenses.where((e) => e.isFromBase),
          ),
          EntrySection(
            title: 'Despesas avulsas',
            entries: expenses.where((e) => !e.isFromBase),
            addLabel: 'Adicionar despesa avulsa',
            onAdd: () => showOneOffSheet(
              context,
              store,
              kind: EntryKind.expense,
              cards: [for (final c in base.cards.value) ?c.at(month)],
            ),
          ),
        ],
      );
    });
  }
}
