import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../data/backup/backup_io.dart';
import '../data/backup/backup_service.dart';
import '../design_system/design_system.dart';
import '../features/base/screens/base_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/investments/screens/investments_screen.dart';
import '../features/month/screens/month_screen.dart';
import '../features/security/store/app_lock_store.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/settings/store/base_store.dart';
import '../features/settings/widgets/import_flow.dart';
import 'setup.dart';

/// As 5 abas, com `IndexedStack` para preservar o estado de cada uma.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var _index = 0;
  EffectCleanup? _noticeCleanup;
  EffectCleanup? _unlockCleanup;
  StreamSubscription<PickedBackup>? _incomingSub;
  PickedBackup? _pendingIncoming;
  var _handlingIncoming = false;

  @override
  void initState() {
    super.initState();
    final base = getIt<BaseStore>();
    final backup = getIt<BackupService>();
    final lock = getIt<AppLockStore>();

    // Avisos das stores (ex.: item movido) viram SnackBar.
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

    _unlockCleanup = effect(() {
      if (!lock.isLocked.value && _pendingIncoming != null) {
        final next = _pendingIncoming!;
        _pendingIncoming = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(_handleIncomingFile(next));
          }
        });
      }
    });

    _incomingSub = backup.incomingFiles.listen((file) {
      unawaited(_handleIncomingFile(file));
    });
    unawaited(_checkInitialIncomingFile());
  }

  Future<void> _checkInitialIncomingFile() async {
    final file = await getIt<BackupService>().takeInitialIncomingFile();
    if (file != null && mounted) {
      await _handleIncomingFile(file);
    }
  }

  Future<void> _handleIncomingFile(PickedBackup file) async {
    if (!mounted) return;
    final lock = getIt<AppLockStore>();
    if (lock.isLocked.value) {
      _pendingIncoming = file;
      return;
    }
    if (_handlingIncoming) return;
    _handlingIncoming = true;
    final backup = getIt<BackupService>();
    final store = getIt<BaseStore>();
    try {
      final plan = await backup.previewFromFile(file);
      if (!mounted) return;
      await runImportPlan(context, store, backup, plan);
    } on InvalidBackupException catch (e) {
      if (!mounted) return;
      await showImportErrorDialog(
        context,
        'Arquivo inválido',
        e.message,
        canCopy: true,
      );
    } catch (e) {
      if (!mounted) return;
      await showImportErrorDialog(context, 'Não foi possível importar', '$e');
    } finally {
      _handlingIncoming = false;
    }
  }

  @override
  void dispose() {
    _noticeCleanup?.call();
    _unlockCleanup?.call();
    unawaited(_incomingSub?.cancel());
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
