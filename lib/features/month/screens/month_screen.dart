import 'package:flutter/material.dart';

import '../../../app/setup.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../home/store/month_store.dart';
import '../../incomes/screens/incomes_screen.dart';
import '../../shared/widgets/month_header.dart';

/// Mês atual: receitas e despesas do mês selecionado, previstas e avulsas. Os
/// cartões só aparecem no Início.
class MonthScreen extends StatelessWidget {
  const MonthScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mês atual')),
    body: Column(
      children: [
        MonthHeader(store: getIt<MonthStore>()),
        const Expanded(
          // Sem lista preguiçosa: ela esqueceria as seções recolhidas.
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: 24),
            child: Column(children: [IncomesSections(), ExpensesSections()]),
          ),
        ),
      ],
    ),
  );
}
