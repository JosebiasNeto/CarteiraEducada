import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';

/// Despesas efetivamente pagas na aba Mês atual (100% leitura via MCP).
/// O que é pago no cartão já aparece na fatura, no Início.
class ExpensesSections extends StatelessWidget {
  const ExpensesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return SignalBuilder(
      builder: (context) {
        final expenses = store.realizedExpenses.value;
        final isFuture = store.isFuture.value;
        return EntrySection(
          title: 'Despesas pagas',
          realizedOnly: true,
          emptyText: isFuture
              ? 'Meses futuros ficam zerados aqui. Esta aba mostra apenas despesas que já aconteceram.'
              : 'Nenhuma despesa paga registrada neste mês.',
          entries: expenses,
        );
      },
    );
  }
}
