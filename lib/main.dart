import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupDependencies(initializeFirebase: true);
  runApp(const CarteiraEducadaApp());
}
