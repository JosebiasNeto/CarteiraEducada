import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';

/// Receitas do mês na aba Mês atual: as recebidas e as que faltam receber.
class IncomesSections extends StatelessWidget {
  const IncomesSections({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return SignalBuilder(
      builder: (context) => EntrySection(
        title: 'Receitas',
        icon: Icons.arrow_upward_rounded,
        tone: AppBadgeTone.positive,
        realizedCents: store.summary.value.receivedIncomesCents,
        expectedCents: store.summary.value.expectedIncomesCents,
        realized: store.realizedIncomes.value,
        pending: store.pendingIncomes.value,
        paidEarly: [
          for (final e in store.paidEarly.value)
            if (e.kind == EntryKind.income) e,
        ],
        emptyText: 'Nenhuma receita prevista ou recebida neste mês.',
      ),
    );
  }
}
