import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';

/// Receitas efetivamente recebidas na aba Mês atual (100% leitura via MCP).
class IncomesSections extends StatelessWidget {
  const IncomesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return SignalBuilder(
      builder: (context) {
        final incomes = store.realizedIncomes.value;
        final isFuture = store.isFuture.value;
        return EntrySection(
          title: 'Receitas recebidas',
          realizedOnly: true,
          emptyText: isFuture
              ? 'Meses futuros ficam zerados aqui. Esta aba mostra apenas receitas que já aconteceram.'
              : 'Nenhuma receita recebida registrada neste mês.',
          entries: incomes,
        );
      },
    );
  }
}
