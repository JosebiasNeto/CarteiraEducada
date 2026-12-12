import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';
import '../../shared/widgets/one_off_sheet.dart';

/// Despesas previstas e avulsas, na aba Mês atual. O que é pago no cartão já
/// está na fatura, no Início, e não aparece aqui.
class ExpensesSections extends StatelessWidget {
  const ExpensesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return SignalBuilder(
      builder: (context) {
      final expenses = store.entries.value.where(
        (e) => e.kind == EntryKind.expense && !e.isCardDetail,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EntrySection(
            title: 'Despesas previstas',
            emptyText: 'Cadastre as despesas fixas em Mês base.',
            entries: expenses.where((e) => e.isFromBase),
          ),
          EntrySection(
            title: 'Despesas avulsas',
            entries: expenses.where((e) => !e.isFromBase),
            addLabel: 'Adicionar despesa avulsa',
            onAdd: () =>
                showOneOffSheet(context, store, kind: EntryKind.expense),
          ),
        ],
      );
    });
  }
}
