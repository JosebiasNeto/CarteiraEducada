import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../home/store/month_store.dart';
import '../../incomes/screens/incomes_screen.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/month_header.dart';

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
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Watch(
                      (context) => TotalCard(
                        'Receitas totais',
                        store.summary.value.incomesCents,
                      ),
                    ),
                  ),
                  const IncomesSections(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Watch(
                      (context) => TotalCard(
                        'Despesas gerais',
                        store.summary.value.expensesCents,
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
