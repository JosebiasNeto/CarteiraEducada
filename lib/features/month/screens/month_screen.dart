import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../cards/screens/cards_screen.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../home/store/month_store.dart';
import '../../incomes/screens/incomes_screen.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/month_header.dart';

/// Mês atual: onde se edita, adiciona e remove o que acontece no mês
/// selecionado.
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
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  Watch(
                    (context) => TotalsStrip(
                      summary: store.summary.value,
                      balanceLabel: 'Saldo previsto',
                    ),
                  ),
                  const IncomesSections(),
                  const CardsSection(),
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
