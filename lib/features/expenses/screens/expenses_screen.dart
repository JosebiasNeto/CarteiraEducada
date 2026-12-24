import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/one_off_expenses.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';
import 'expense_detail_screen.dart';

/// Despesas do mês na aba Mês atual: as pagas e as que faltam pagar, com as
/// avulsas numa única linha e os cartões agrupados por banco (sem meta). Cada
/// linha abre o seu detalhamento. O que é pago no cartão já está na fatura.
class ExpensesSections extends StatelessWidget {
  const ExpensesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return SignalBuilder(
      builder: (context) {
        final summary = store.summary.value;
        bool isFixed(MonthEntry e) => !isOneOffExpense(e);
        return EntrySection(
          title: 'Despesas',
          icon: Icons.arrow_downward_rounded,
          tone: AppBadgeTone.negative,
          realizedCents: summary.realizedExpensesCents,
          expectedCents: summary.monthExpectedExpensesCents,
          realized: store.realizedExpenses.value.where(isFixed).toList(),
          pending: store.pendingExpenses.value.where(isFixed).toList(),
          emptyText: 'Nenhuma despesa prevista ou paga neste mês.',
          invoices: store.bankInvoices.value,
          paidEarly: [
            for (final e in store.paidEarly.value)
              if (e.kind == EntryKind.expense) e,
          ],
          oneOffs: store.entries.value.where(isOneOffExpense).toList(),
          onOpen: (title, matches) =>
              ExpenseDetailScreen.open(context, title: title, matches: matches),
        );
      },
    );
  }
}
