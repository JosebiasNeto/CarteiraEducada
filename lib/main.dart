import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupDependencies();
  runApp(const CarteiraEducadaApp());
}
