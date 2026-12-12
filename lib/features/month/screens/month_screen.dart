import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../home/store/month_store.dart';
import '../../incomes/screens/incomes_screen.dart';

/// Mês atual: receitas e despesas do mês selecionado, previstas e avulsas, cada
/// grupo com o seu total. Os cartões só aparecem no Início.
class MonthScreen extends StatelessWidget {
  const MonthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mês atual')),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            // Sem lista preguiçosa: ela esqueceria as seções recolhidas.
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: AppSpacing.sm,
                bottom: 28,
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: SignalBuilder(
                      builder: (context) => TotalCard(
                        'Receitas totais',
                        store.summary.value.incomesCents,
                        icon: Icons.arrow_upward_rounded,
                        tone: AppTotalTone.income,
                      ),
                    ),
                  ),
                  const IncomesSections(),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: SignalBuilder(
                      builder: (context) => TotalCard(
                        'Despesas gerais',
                        store.summary.value.expensesCents,
                        icon: Icons.arrow_downward_rounded,
                        tone: AppTotalTone.expense,
                      ),
                    ),
                  ),
                  const ExpensesSections(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
