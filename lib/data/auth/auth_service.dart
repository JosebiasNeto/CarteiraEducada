import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../security/local_data_wiper.dart';

/// Usuário autenticado no aplicativo (conta Firebase ou modo demonstração).
class AuthUser {
  const AuthUser({
    required this.uid,
    this.email,
    this.displayName,
    this.isDemo = false,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final bool isDemo;
}

/// Contrato de autenticação suportando Firebase Auth real e modo demonstração/testes.
abstract class AuthService {
  AuthUser? get currentUser;
  Stream<AuthUser?> watchUser();

  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> enterDemoMode();

  Future<void> signOut();

  Future<void> deleteAccount();

  void dispose();
}

/// Implementação usando `firebase_auth`, com fallback seguro para modo demonstração local.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({required this.firebaseAvailable, this.wiper}) {
    if (firebaseAvailable) {
      _sub = fb.FirebaseAuth.instance.authStateChanges().listen((user) {
        if (_demoActive && user == null) return;
        _controller.add(_mapUser(user));
      });
    }
  }

  final bool firebaseAvailable;

  /// Apaga a cópia local dos dados ao sair ou excluir a conta.
  final LocalDataWiper? wiper;
  final _controller = StreamController<AuthUser?>.broadcast();
  StreamSubscription<fb.User?>? _sub;
  var _demoActive = false;

  static const _demoUser = AuthUser(
    uid: 'demo-user',
    email: 'demo@carteiraeducada.web.app',
    displayName: 'Modo Demonstração',
    isDemo: true,
  );

  AuthUser? _mapUser(fb.User? u) {
    if (u == null) return _demoActive ? _demoUser : null;
    return AuthUser(
      uid: u.uid,
      email: u.email,
      displayName: u.displayName,
      isDemo: false,
    );
  }

  @override
  AuthUser? get currentUser {
    if (_demoActive) return _demoUser;
    if (!firebaseAvailable) return null;
    return _mapUser(fb.FirebaseAuth.instance.currentUser);
  }

  @override
  Stream<AuthUser?> watchUser() async* {
    yield currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!firebaseAvailable) {
      throw StateError(
        'Firebase ainda não foi configurado neste aparelho. Use o Modo Demonstração para testar.',
      );
    }
    _demoActive = false;
    // Os dados de quem saiu não podem se misturar com os de quem entra.
    await wiper?.wipeIfPending();
    final cred = await fb.FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final mapped = _mapUser(cred.user)!;
    _controller.add(mapped);
    return mapped;
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  }) async {
    if (!firebaseAvailable) {
      throw StateError(
        'Firebase ainda não foi configurado neste aparelho. Use o Modo Demonstração para testar.',
      );
    }
    _demoActive = false;
    // Os dados de quem saiu não podem se misturar com os de quem entra.
    await wiper?.wipeIfPending();
    final cred = await fb.FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final mapped = _mapUser(cred.user)!;
    _controller.add(mapped);
    return mapped;
  }

  @override
  Future<AuthUser> enterDemoMode() async {
    _demoActive = true;
    _controller.add(_demoUser);
    return _demoUser;
  }

  @override
  Future<void> signOut() async {
    final wasDemo = _demoActive;
    _demoActive = false;
    if (!firebaseAvailable) {
      _controller.add(null);
      return;
    }
    final uid = wasDemo ? null : fb.FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) await wiper?.markPending(uid);
    await fb.FirebaseAuth.instance.signOut();
    _controller.add(null);
    if (uid != null) await _wipeAfterSignOut();
  }

  @override
  Future<void> deleteAccount() async {
    if (_demoActive || !firebaseAvailable) {
      await signOut();
      return;
    }
    final uid = fb.FirebaseAuth.instance.currentUser?.uid;
    final callable = FirebaseFunctions.instanceFor(region: 'southamerica-east1')
        .httpsCallable('deleteAccount');
    await callable.call<Map<String, dynamic>>();
    if (uid != null) await wiper?.markPending(uid);
    _demoActive = false;
    try {
      await fb.FirebaseAuth.instance.signOut();
    } catch (_) {
      // A sessão pode já ter sido invalidada pela exclusão no servidor.
    }
    _controller.add(null);
    if (uid != null) await _wipeAfterSignOut();
  }

  /// Espera o app soltar a fonte de dados antiga antes de parar o Firestore.
  Future<void> _wipeAfterSignOut() async {
    await Future<void>.delayed(Duration.zero);
    await wiper?.wipeIfPending();
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    unawaited(_controller.close());
  }
}

/// Implementação em memória determinística para testes automatizados.
class DemoAuthService implements AuthService {
  DemoAuthService({AuthUser? initialUser}) : _current = initialUser;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> watchUser() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _current = AuthUser(uid: 'test-uid', email: email, isDemo: false);
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  }) => signInWithEmail(email: email, password: password);

  @override
  Future<AuthUser> enterDemoMode() async {
    _current = const AuthUser(
      uid: 'demo-user',
      email: 'demo@carteiraeducada.web.app',
      displayName: 'Modo Demonstração',
      isDemo: true,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    _current = null;
    _controller.add(null);
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
