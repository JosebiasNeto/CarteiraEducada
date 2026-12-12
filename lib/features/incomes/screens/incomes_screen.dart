import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';
import '../../shared/widgets/one_off_sheet.dart';

/// Receitas previstas e avulsas, na aba Mês atual.
class IncomesSections extends StatelessWidget {
  const IncomesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return SignalBuilder(
      builder: (context) {
      final incomes = store.entries.value.where(
        (e) => e.kind == EntryKind.income,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EntrySection(
            title: 'Receitas previstas',
            emptyText: 'Cadastre as receitas fixas em Mês base.',
            entries: incomes.where((e) => e.isFromBase),
          ),
          EntrySection(
            title: 'Receitas avulsas',
            entries: incomes.where((e) => !e.isFromBase),
            addLabel: 'Adicionar receita avulsa',
            onAdd: () =>
                showOneOffSheet(context, store, kind: EntryKind.income),
          ),
        ],
      );
    });
  }
}
