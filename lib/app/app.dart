import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../design_system/design_system.dart';
import '../domain/models/ai_models.dart';
import '../features/auth/screens/auth_screen.dart';
import '../features/auth/store/auth_store.dart';
import '../features/security/screens/lock_screen.dart';
import '../features/security/store/app_lock_store.dart';
import '../features/security/widgets/privacy_shield.dart';
import '../features/settings/store/ui_preferences_store.dart';
import '../features/welcome/screens/welcome_screen.dart';
import '../features/welcome/store/welcome_store.dart';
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
    final auth = getIt<AuthStore>();
    final uiPrefs = getIt<UiPreferencesStore>();
    final lock = getIt<AppLockStore>();
    final welcome = getIt<WelcomeStore>();

    return SignalBuilder(
      builder: (context) {
        final prefs = uiPrefs.preferences.value;
        final themeMode = switch (prefs.themeMode) {
          AppThemePreference.system => ThemeMode.system,
          AppThemePreference.light => ThemeMode.light,
          AppThemePreference.dark => ThemeMode.dark,
        };

        return MaterialApp(
          title: 'Carteira Educada',
          debugShowCheckedModeBanner: false,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: themeMode,
          theme: AppTheme.light(
            preset: prefs.colorPreset,
            density: prefs.density,
            variancePositiveHex: prefs.variancePositiveHex,
            varianceWarningHex: prefs.varianceWarningHex,
            varianceNegativeHex: prefs.varianceNegativeHex,
          ),
          darkTheme: AppTheme.dark(
            preset: prefs.colorPreset,
            density: prefs.density,
            variancePositiveHex: prefs.variancePositiveHex,
            varianceWarningHex: prefs.varianceWarningHex,
            varianceNegativeHex: prefs.varianceNegativeHex,
          ),
          builder: (context, child) {
            return SignalBuilder(
              builder: (context) {
                final authenticated = auth.isAuthenticated.value;
                final showLock = authenticated && lock.isLocked.value;
                final showShield = lock.isPrivacyShieldVisible.value;
                return Stack(
                  children: <Widget>[
                    child ?? const SizedBox.shrink(),
                    if (showLock)
                      Positioned.fill(
                        child: Overlay(
                          initialEntries: [
                            OverlayEntry(builder: (_) => const LockScreen()),
                          ],
                        ),
                      ),
                    if (showShield)
                      const Positioned.fill(child: PrivacyShield()),
                  ],
                );
              },
            );
          },
          home: SignalBuilder(
            builder: (context) {
              if (!welcome.seen.value) return const WelcomeScreen();
              return auth.isAuthenticated.value
                  ? const AppShell()
                  : const AuthScreen();
            },
          ),
        );
      },
    );
  }
}
