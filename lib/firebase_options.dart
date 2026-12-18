// File generated manually from official `firebase apps:sdkconfig` outputs
// for Firebase project `carteiraeducada` (Android, iOS, Web).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Configurações padrão do Firebase por plataforma para o Carteira Educada.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      TargetPlatform.macOS => macos,
      TargetPlatform.windows => throw UnsupportedError(
        'DefaultFirebaseOptions não configurado para Windows.',
      ),
      TargetPlatform.linux => throw UnsupportedError(
        'DefaultFirebaseOptions não configurado para Linux.',
      ),
      TargetPlatform.fuchsia => throw UnsupportedError(
        'DefaultFirebaseOptions não configurado para Fuchsia.',
      ),
    };
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCrS49zjUKKFADieuezPek7gUcsLQprok0',
    appId: '1:473273191234:web:caaea557d79ae99485d6db',
    messagingSenderId: '473273191234',
    projectId: 'carteiraeducada',
    authDomain: 'carteiraeducada.firebaseapp.com',
    storageBucket: 'carteiraeducada.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDJ9hoR33Wv_abBb4Edw0iHwGo5DQo0Cd0',
    appId: '1:473273191234:android:bd50eb65baab66ad85d6db',
    messagingSenderId: '473273191234',
    projectId: 'carteiraeducada',
    storageBucket: 'carteiraeducada.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBn_7CYUiPplWKtbLaInhNN0qP-EyM_-ZU',
    appId: '1:473273191234:ios:53dac61ddd2d800a85d6db',
    messagingSenderId: '473273191234',
    projectId: 'carteiraeducada',
    storageBucket: 'carteiraeducada.firebasestorage.app',
    iosBundleId: 'app.web.carteiraeducada',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBn_7CYUiPplWKtbLaInhNN0qP-EyM_-ZU',
    appId: '1:473273191234:ios:53dac61ddd2d800a85d6db',
    messagingSenderId: '473273191234',
    projectId: 'carteiraeducada',
    storageBucket: 'carteiraeducada.firebasestorage.app',
    iosBundleId: 'app.web.carteiraeducada',
  );
}
