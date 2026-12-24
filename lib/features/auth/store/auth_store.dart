import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../data/auth/auth_service.dart';

/// Estado de autenticação (conta Firebase ou Modo Demonstração local).
class AuthStore {
  AuthStore({required AuthService service})
    : _service = service,
      _user = signal<AuthUser?>(service.currentUser);

  final AuthService _service;

  final Signal<AuthUser?> _user;
  final _busy = signal<bool>(false);
  final _error = signal<String?>(null);

  late final ReadonlySignal<AuthUser?> user = _user.readonly();
  late final ReadonlySignal<bool> isBusy = _busy.readonly();
  late final ReadonlySignal<String?> errorMessage = _error.readonly();
  late final isAuthenticated = computed(() => _user.value != null);
  late final isDemo = computed(() => _user.value?.isDemo ?? false);

  StreamSubscription<AuthUser?>? _sub;
  var _isDisposed = false;

  void startListening() {
    if (_isDisposed || _sub != null) return;
    _sub = _service.watchUser().listen((u) {
      if (!_isDisposed) _user.value = u;
    });
  }

  void clearError() {
    if (!_isDisposed) _error.value = null;
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) => _run(() => _service.signInWithEmail(email: email, password: password));

  Future<bool> registerWithEmail({
    required String email,
    required String password,
  }) => _run(() => _service.registerWithEmail(email: email, password: password));

  Future<bool> enterDemoMode() => _run(_service.enterDemoMode);

  Future<void> signOut() async {
    if (_isDisposed || _busy.value) return;
    _busy.value = true;
    _error.value = null;
    try {
      await _service.signOut();
    } catch (e) {
      if (!_isDisposed) _error.value = _friendlyError(e);
    } finally {
      if (!_isDisposed) _busy.value = false;
    }
  }

  Future<bool> deleteAccount() async {
    if (_isDisposed || _busy.value) return false;
    _busy.value = true;
    _error.value = null;
    try {
      await _service.deleteAccount();
      if (!_isDisposed) _user.value = null;
      return true;
    } catch (e) {
      if (!_isDisposed) _error.value = _friendlyError(e);
      return false;
    } finally {
      if (!_isDisposed) _busy.value = false;
    }
  }

  Future<bool> _run(Future<AuthUser> Function() action) async {
    if (_isDisposed || _busy.value) return false;
    _busy.value = true;
    _error.value = null;
    try {
      final logged = await action();
      if (!_isDisposed) _user.value = logged;
      return true;
    } catch (e) {
      if (!_isDisposed) _error.value = _friendlyError(e);
      return false;
    } finally {
      if (!_isDisposed) _busy.value = false;
    }
  }

  String _friendlyError(Object e) {
    final text = e.toString();
    if (text.contains('user-not-found') ||
        text.contains('wrong-password') ||
        text.contains('invalid-credential')) {
      return 'E-mail ou senha inválidos.';
    }
    if (text.contains('email-already-in-use')) {
      return 'Este e-mail já possui uma conta.';
    }
    if (text.contains('weak-password')) {
      return 'Escolha uma senha com pelo menos 6 caracteres.';
    }
    if (text.contains('invalid-email')) {
      return 'Informe um e-mail válido.';
    }
    if (text.startsWith('Bad state: ')) {
      return text.substring('Bad state: '.length);
    }
    return 'Não foi possível concluir a autenticação. Tente novamente.';
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    unawaited(_sub?.cancel());
    _sub = null;
  }
}
