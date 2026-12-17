import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';

/// Despesas previstas e avulsas na aba Mês atual (100% leitura via MCP).
/// O que é pago no cartão já aparece na fatura, no Início.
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
              emptyText: 'Peça à sua IA para cadastrar despesas no Mês base.',
              entries: expenses.where((e) => e.isFromBase),
            ),
            EntrySection(
              title: 'Despesas avulsas',
              emptyText: 'Nenhuma despesa avulsa neste mês.',
              entries: expenses.where((e) => !e.isFromBase),
            ),
          ],
        );
      },
    );
  }
}
