import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../data/security/app_lock_storage.dart';
import '../../../data/security/biometric_auth.dart';
import '../../../domain/rules/app_lock_rules.dart';

/// Estado reativo do bloqueio local do aplicativo (PIN, biometria e privacidade).
class AppLockStore {
  /// Cria o store de bloqueio recebendo armazenamento e provedor biométrico.
  AppLockStore({
    required this._storage,
    required this._biometricAuth,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final LockStorage _storage;
  final BiometricAuth _biometricAuth;
  final DateTime Function() _now;

  final _config = signal<AppLockConfig>(const AppLockConfig.disabled());
  final _isLocked = signal<bool>(false);
  final _biometricAvailable = signal<bool>(false);
  final _failedAttempts = signal<int>(0);
  final _cooldownUntil = signal<DateTime?>(null);
  final _isPrivacyShieldVisible = signal<bool>(false);
  final _isAuthenticating = signal<bool>(false);

  bool _isDisposed = false;
  int _suspendRelockDepth = 0;
  bool _biometricInProgress = false;

  /// Configuração atual persistida.
  ReadonlySignal<AppLockConfig> get config => _config.readonly();

  /// Se o bloqueio por PIN está ativo.
  bool get isPinEnabled => _config.value.hasPin;

  /// Se o desbloqueio biométrico está habilitado.
  bool get isBiometricEnabled =>
      _config.value.hasPin && _config.value.biometricEnabled;

  /// Se a tela de bloqueio deve impedir o acesso ao app agora.
  ReadonlySignal<bool> get isLocked => _isLocked.readonly();

  /// Se o aparelho tem biometria cadastrada disponível.
  ReadonlySignal<bool> get biometricAvailable => _biometricAvailable.readonly();

  /// Tentativas erradas consecutivas nesta sessão de bloqueio.
  ReadonlySignal<int> get failedAttempts => _failedAttempts.readonly();

  /// Horário limite da pausa temporária após exceder tentativas.
  ReadonlySignal<DateTime?> get cooldownUntil => _cooldownUntil.readonly();

  /// Se a cortina de privacidade deve cobrir a interface no seletor de apps.
  ReadonlySignal<bool> get isPrivacyShieldVisible =>
      _isPrivacyShieldVisible.readonly();

  /// Se há autenticação biométrica acontecendo neste momento.
  ReadonlySignal<bool> get isAuthenticating => _isAuthenticating.readonly();

  /// Carrega o estado inicial do armazenamento seguro e verifica biometria.
  Future<void> load() async {
    final loaded = await _storage.read();
    final bioAvailable = await _biometricAuth.isAvailable();
    if (_isDisposed) return;

    batch(() {
      _config.value = loaded;
      _biometricAvailable.value = bioAvailable;
      _isLocked.value = loaded.hasPin;
      _failedAttempts.value = 0;
      _cooldownUntil.value = null;
      _isPrivacyShieldVisible.value = false;
    });
  }

  /// Atualiza a disponibilidade biométrica do aparelho.
  Future<void> refreshBiometricAvailability() async {
    final available = await _biometricAuth.isAvailable();
    if (_isDisposed) return;
    _biometricAvailable.value = available;
  }

  /// Executa [action] sem disparar rebloqueio ao abrir seletores do sistema
  /// (por exemplo, exportação ou restauração de backup).
  Future<T> runWithoutRelock<T>(Future<T> Function() action) async {
    _suspendRelockDepth += 1;
    _isPrivacyShieldVisible.value = false;
    try {
      return await action();
    } finally {
      _suspendRelockDepth -= 1;
    }
  }

  /// Ativa o bloqueio com um novo [pin] de 6 dígitos.
  Future<void> enablePin(String pin, {bool enableBiometric = false}) async {
    if (!isValidPin(pin)) {
      throw ArgumentError.value(pin, 'pin', 'PIN deve ter $pinLength dígitos.');
    }
    final salt = generatePinSalt();
    final hash = hashPin(pin, salt);
    final next = AppLockConfig(
      pinEnabled: true,
      pinHash: hash,
      pinSalt: salt,
      biometricEnabled: enableBiometric && _biometricAvailable.value,
    );
    await _storage.save(next);
    if (_isDisposed) return;

    batch(() {
      _config.value = next;
      _isLocked.value = false;
      _failedAttempts.value = 0;
      _cooldownUntil.value = null;
    });
  }

  /// Confere se [pin] corresponde ao PIN atual configurado, sem efeitos colaterais.
  bool verifyCurrentPin(String pin) {
    final current = _config.value;
    if (!current.hasPin) return false;
    return verifyPin(pin, salt: current.pinSalt!, expectedHash: current.pinHash!);
  }

  /// Valida o [pin] atual respeitando o limite de tentativas e a pausa.
  bool checkPin(String pin) {
    if (isInCooldown()) return false;
    if (verifyCurrentPin(pin)) {
      batch(() {
        _failedAttempts.value = 0;
        _cooldownUntil.value = null;
      });
      return true;
    }
    _registerFailedAttempt();
    return false;
  }

  /// Substitui o PIN atual mantendo a preferência biométrica existente.
  Future<void> changePin(String newPin) async {
    if (!isValidPin(newPin)) {
      throw ArgumentError.value(
        newPin,
        'newPin',
        'PIN deve ter $pinLength dígitos.',
      );
    }
    final salt = generatePinSalt();
    final hash = hashPin(newPin, salt);
    final next = _config.value.copyWith(
      pinEnabled: true,
      pinHash: hash,
      pinSalt: salt,
    );
    await _storage.save(next);
    if (_isDisposed) return;

    batch(() {
      _config.value = next;
      _failedAttempts.value = 0;
      _cooldownUntil.value = null;
    });
  }

  /// Ativa ou desativa a biometria mantendo o PIN atual.
  Future<void> setBiometricEnabled(bool enabled) async {
    final current = _config.value;
    if (!current.hasPin) return;
    final next = current.copyWith(
      biometricEnabled: enabled && _biometricAvailable.value,
    );
    await _storage.save(next);
    if (_isDisposed) return;
    _config.value = next;
  }

  /// Desativa o bloqueio após confirmar o [pin] atual.
  Future<bool> disableWithPin(String pin) async {
    if (isInCooldown()) return false;
    if (!verifyCurrentPin(pin)) {
      _registerFailedAttempt();
      return false;
    }
    await _storage.clear();
    if (_isDisposed) return true;

    batch(() {
      _config.value = const AppLockConfig.disabled();
      _isLocked.value = false;
      _failedAttempts.value = 0;
      _cooldownUntil.value = null;
      _isPrivacyShieldVisible.value = false;
    });
    return true;
  }

  /// Desativa o bloqueio após autenticação biométrica bem-sucedida.
  Future<bool> disableWithBiometrics() async {
    if (!isBiometricEnabled || _biometricInProgress) return false;
    _biometricInProgress = true;
    _isAuthenticating.value = true;
    try {
      final ok = await _biometricAuth.authenticate(
        localizedReason: 'Confirme sua identidade para desativar o bloqueio',
      );
      if (_isDisposed || !ok) return false;
      await _storage.clear();
      if (_isDisposed) return true;

      batch(() {
        _config.value = const AppLockConfig.disabled();
        _isLocked.value = false;
        _failedAttempts.value = 0;
        _cooldownUntil.value = null;
        _isPrivacyShieldVisible.value = false;
      });
      return true;
    } finally {
      _biometricInProgress = false;
      if (!_isDisposed) {
        _isAuthenticating.value = false;
      }
    }
  }

  /// Verdadeiro enquanto o bloqueio temporário por tentativas está ativo.
  bool isInCooldown() {
    final until = _cooldownUntil.value;
    if (until == null) return false;
    return _now().isBefore(until);
  }

  /// Segundos restantes até liberar novas tentativas de PIN.
  int remainingCooldownSeconds() {
    final until = _cooldownUntil.value;
    if (until == null) return 0;
    final diff = until.difference(_now());
    if (diff <= Duration.zero) return 0;
    return (diff.inMilliseconds / 1000).ceil();
  }

  /// Tenta desbloquear o aplicativo com o [pin] informado.
  bool unlockWithPin(String pin) {
    if (isInCooldown()) return false;
    final current = _config.value;
    if (!current.hasPin) {
      _isLocked.value = false;
      return true;
    }
    if (verifyPin(pin, salt: current.pinSalt!, expectedHash: current.pinHash!)) {
      batch(() {
        _isLocked.value = false;
        _isPrivacyShieldVisible.value = false;
        _failedAttempts.value = 0;
        _cooldownUntil.value = null;
      });
      return true;
    }
    _registerFailedAttempt();
    return false;
  }

  /// Tenta desbloquear o aplicativo com a biometria do aparelho.
  Future<bool> unlockWithBiometrics() async {
    final current = _config.value;
    if (!current.hasPin) {
      _isLocked.value = false;
      return true;
    }
    if (!current.biometricEnabled ||
        !_biometricAvailable.value ||
        _biometricInProgress) {
      return false;
    }
    _biometricInProgress = true;
    _isAuthenticating.value = true;
    try {
      final ok = await _biometricAuth.authenticate(
        localizedReason: 'Desbloqueie o Carteira Educada',
      );
      if (_isDisposed || !ok) return false;
      batch(() {
        _isLocked.value = false;
        _isPrivacyShieldVisible.value = false;
        _failedAttempts.value = 0;
        _cooldownUntil.value = null;
      });
      return true;
    } finally {
      _biometricInProgress = false;
      if (!_isDisposed) {
        _isAuthenticating.value = false;
      }
    }
  }

  /// Reage às mudanças de ciclo de vida para proteger a tela e rebloquear.
  void onLifecycleChanged(AppLifecycleState state) {
    if (_isDisposed || !_config.value.hasPin) return;
    if (_suspendRelockDepth > 0 || _biometricInProgress) {
      if (state == AppLifecycleState.resumed) {
        _isPrivacyShieldVisible.value = false;
      }
      return;
    }

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        _isPrivacyShieldVisible.value = true;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        batch(() {
          _isPrivacyShieldVisible.value = true;
          _isLocked.value = true;
        });
      case AppLifecycleState.resumed:
        _isPrivacyShieldVisible.value = false;
    }
  }

  void _registerFailedAttempt() {
    final nextAttempts = _failedAttempts.value + 1;
    if (nextAttempts >= maxPinAttempts) {
      batch(() {
        _failedAttempts.value = 0;
        _cooldownUntil.value = _now().add(pinCooldownDuration);
      });
      return;
    }
    _failedAttempts.value = nextAttempts;
  }

  /// Libera os recursos do store.
  void dispose() {
    _isDisposed = true;
    _config.dispose();
    _isLocked.dispose();
    _biometricAvailable.dispose();
    _failedAttempts.dispose();
    _cooldownUntil.dispose();
    _isPrivacyShieldVisible.dispose();
    _isAuthenticating.dispose();
  }
}
