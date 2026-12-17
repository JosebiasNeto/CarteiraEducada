import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../design_system/design_system.dart';
import '../features/base/screens/base_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/investments/screens/investments_screen.dart';
import '../features/month/screens/month_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/settings/store/base_store.dart';
import 'setup.dart';

/// As 5 abas somente leitura, com `IndexedStack` para preservar o estado de cada uma.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var _index = 0;
  EffectCleanup? _noticeCleanup;

  @override
  void initState() {
    super.initState();
    final base = getIt<BaseStore>();

    // Avisos das stores (ex.: simulação SELIC ou undo concluído) viram SnackBar.
    _noticeCleanup = effect(() {
      final message = base.notice.value;
      if (message == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        base.clearNotice();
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
    final colors = context.appColors;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onOpenBase: () => setState(() => _index = 2),
            onOpenSettings: () => setState(() => _index = 4),
          ),
          const MonthScreen(),
          const BaseScreen(),
          const InvestmentsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Início',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Mês atual',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_repeat_outlined),
              selectedIcon: Icon(Icons.event_repeat),
              label: 'Mês base',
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
      ),
    );
  }
}
