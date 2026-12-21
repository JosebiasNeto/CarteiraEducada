import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';
import '../../../domain/rules/month_summary.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../home/store/month_store.dart';
import '../../incomes/screens/incomes_screen.dart';
import '../../settings/store/ui_preferences_store.dart';

/// Mês atual (100% leitura): como está o mês selecionado, com o que já foi
/// recebido e pago, o que falta e o saldo até agora.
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
                      final incomes = store.summary.value.receivedIncomesCents;
                      final expenses = store.summary.value.realizedExpensesCents;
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
                  const IncomesSections(),
                  const SizedBox(height: AppSpacing.md),
                  const ExpensesSections(),
                  const SizedBox(height: AppSpacing.md),
                  SignalBuilder(
                    builder: (context) =>
                        _CurrentBalanceCard(summary: store.summary.value),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// O que sobrou até agora: só o que já foi recebido e pago.
class _CurrentBalanceCard extends StatelessWidget {
  const _CurrentBalanceCard({required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final balance = summary.realizedBalanceCents;
    return AppCard(
      key: const Key('month-current-balance'),
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueRow(
            'Saldo atual',
            balance,
            bold: true,
            large: true,
            labelColor: colors.textPrimary,
            color: balanceColor(context, balance),
          ),
          Text(
            'Receitas realizadas − despesas realizadas',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
