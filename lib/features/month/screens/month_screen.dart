import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../home/store/month_store.dart';
import '../../incomes/screens/incomes_screen.dart';
import '../../settings/store/ui_preferences_store.dart';

/// Mês atual (100% leitura): receitas e despesas do mês selecionado, previstas e
/// avulsas, alimentadas pela IA via MCP.
class MonthScreen extends StatelessWidget {
  const MonthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final uiPrefs = getIt<UiPreferencesStore>();
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mês atual'),
        actions: [TodayAppBarAction(store: store)],
      ),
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
                  SignalBuilder(
                    builder: (context) {
                      final layout = uiPrefs.preferences.value.layoutPreset;
                      final incomes = store.realizedIncomesCents.value;
                      final expenses = store.realizedExpensesCents.value;
                      if (layout != AppLayoutPreset.visual ||
                          (incomes == 0 && expenses == 0)) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          AppSpacing.md,
                        ),
                        child: AppCard(
                          padding: AppSpacing.cardPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Realizado no mês',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              AppAllocationBar(
                                segments: [
                                  AppAllocationSegment(
                                    label: 'Despesas pagas',
                                    valueCents: expenses > 0 ? expenses : 0,
                                    color: colors.negative,
                                  ),
                                  AppAllocationSegment(
                                    label: 'Receitas recebidas',
                                    valueCents: incomes > 0 ? incomes : 0,
                                    color: colors.positive,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: SignalBuilder(
                      builder: (context) => TotalCard(
                        'Receitas realizadas',
                        store.realizedIncomesCents.value,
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
                        'Despesas realizadas',
                        store.realizedExpensesCents.value,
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
