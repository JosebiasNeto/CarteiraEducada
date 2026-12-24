import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

/// Inicializa o Firebase (ou conecta aos Emulators locais) sem quebrar o app
/// quando `google-services.json` / `GoogleService-Info.plist` ainda não foram gerados.
abstract final class FirebaseBootstrap {
  static const useEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
  static const _emulatorHostOverride = String.fromEnvironment('EMULATOR_HOST');
  static const _functionsPort = int.fromEnvironment(
    'EMULATOR_FUNCTIONS_PORT',
    defaultValue: 5001,
  );

  static String get emulatorHost {
    if (_emulatorHostOverride.isNotEmpty) return _emulatorHostOverride;
    if (Platform.isAndroid) return '10.0.2.2';
    return 'localhost';
  }

  static Future<bool> tryInitialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      if (useEmulator) {
        final host = emulatorHost;
        await FirebaseAuth.instance.useAuthEmulator(host, 9099);
        FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
        FirebaseFunctions.instanceFor(
          region: 'southamerica-east1',
        ).useFunctionsEmulator(host, _functionsPort);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
