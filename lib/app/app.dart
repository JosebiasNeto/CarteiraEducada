import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../design_system/design_system.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/security/screens/lock_screen.dart';
import '../features/security/store/app_lock_store.dart';
import '../features/security/widgets/privacy_shield.dart';
import '../features/settings/store/base_store.dart';
import 'app_shell.dart';
import 'setup.dart';

class CarteiraEducadaApp extends StatefulWidget {
  const CarteiraEducadaApp({super.key});

  @override
  State<CarteiraEducadaApp> createState() => _CarteiraEducadaAppState();
}

class _CarteiraEducadaAppState extends State<CarteiraEducadaApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    getIt<AppLockStore>().onLifecycleChanged(state);
  }

  @override
  Widget build(BuildContext context) {
    final base = getIt<BaseStore>();
    final lock = getIt<AppLockStore>();
    return MaterialApp(
      title: 'Carteira Educada',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      builder: (context, child) {
        return SignalBuilder(
          builder: (context) {
            final onboarded = base.settings.value.onboardingCompleted;
            final showLock = onboarded && lock.isLocked.value;
            final showShield = lock.isPrivacyShieldVisible.value;
            return Stack(
              children: <Widget>[
                ExcludeSemantics(
                  excluding: showLock || showShield,
                  child: IgnorePointer(
                    ignoring: showLock || showShield,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                if (showLock)
                  Positioned.fill(
                    child: Overlay(
                      initialEntries: <OverlayEntry>[
                        OverlayEntry(builder: (_) => const LockScreen()),
                      ],
                    ),
                  ),
                if (showShield) const Positioned.fill(child: PrivacyShield()),
              ],
            );
          },
        );
      },
      home: SignalBuilder(
        builder: (context) {
          return base.settings.value.onboardingCompleted
              ? const AppShell()
              : const OnboardingScreen();
        },
      ),
    );
  }
}
