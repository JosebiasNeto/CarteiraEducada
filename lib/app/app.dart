import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:signals/signals_flutter.dart';

import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/settings/store/base_store.dart';
import 'app_shell.dart';
import 'setup.dart';

class CarteiraEducadaApp extends StatelessWidget {
  const CarteiraEducadaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1B6E4C);
    // "Configurações" precisa caber numa linha com 5 abas.
    const navigationBar = NavigationBarThemeData(
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 10.5, letterSpacing: 0),
      ),
    );
    final base = getIt<BaseStore>();
    return MaterialApp(
      title: 'Carteira Educada',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorSchemeSeed: seed,
        useMaterial3: true,
        navigationBarTheme: navigationBar,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: seed,
        brightness: Brightness.dark,
        useMaterial3: true,
        navigationBarTheme: navigationBar,
      ),
      home: Watch((context) {
        return base.settings.value.onboardingCompleted
            ? const AppShell()
            : const OnboardingScreen();
      }),
    );
  }
}
