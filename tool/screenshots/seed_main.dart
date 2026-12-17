// Entrada só para gerar capturas de tela das lojas, usando o Modo Demonstração v2.
// Uso: flutter run -t tool/screenshots/seed_main.dart
import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupDependencies(useDemo: true);
  runApp(const CarteiraEducadaApp());
}
