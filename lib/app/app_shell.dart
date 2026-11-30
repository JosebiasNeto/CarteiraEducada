import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../features/expenses/screens/expenses_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/incomes/screens/incomes_screen.dart';
import '../features/investments/screens/investments_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/settings/store/base_store.dart';
import 'setup.dart';

/// As 5 abas, com `IndexedStack` para preservar o estado de cada uma.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var _index = 0;
  void Function()? _noticeCleanup;

  @override
  void initState() {
    super.initState();
    final base = getIt<BaseStore>();
    // Avisos das stores (ex.: meses reabertos, item movido) viram SnackBar.
    _noticeCleanup = effect(() {
      final message = base.notice.value;
      if (message == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        base.notice.value = null;
      });
    });
  }

  @override
  void dispose() {
    _noticeCleanup?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onOpenSettings: () => setState(() => _index = 4)),
          const IncomesScreen(),
          const ExpensesScreen(),
          const InvestmentsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.south_west),
            label: 'Receitas',
          ),
          NavigationDestination(
            icon: Icon(Icons.north_east),
            label: 'Despesas',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Investimentos',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Configurações',
          ),
        ],
      ),
    );
  }
}
