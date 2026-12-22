import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';

/// Despesas do mês na aba Mês atual: as pagas e as que faltam pagar, com os
/// cartões consolidados numa única linha. O que é pago no cartão já está na
/// fatura.
class ExpensesSections extends StatelessWidget {
  const ExpensesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return SignalBuilder(
      builder: (context) {
        final summary = store.summary.value;
        return EntrySection(
          title: 'Despesas',
          icon: Icons.arrow_downward_rounded,
          tone: AppBadgeTone.negative,
          realizedCents: summary.realizedExpensesCents,
          expectedCents: summary.expectedExpensesCents,
          realized: store.realizedExpenses.value,
          pending: store.pendingExpenses.value,
          emptyText: 'Nenhuma despesa prevista ou paga neste mês.',
          cards: summary,
        );
      },
    );
  }
}
