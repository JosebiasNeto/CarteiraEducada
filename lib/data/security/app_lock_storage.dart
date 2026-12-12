import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/rules/app_lock_rules.dart';

/// Armazenamento local exclusivo do dispositivo para credenciais do bloqueio.
/// Nunca compartilha dados com SQLite ou JSON de backup.
abstract interface class LockStorage {
  /// Lê a configuração salva de bloqueio.
  Future<AppLockConfig> read();

  /// Persiste a configuração de bloqueio.
  Future<void> save(AppLockConfig config);

  /// Remove completamente o PIN e as preferências de bloqueio.
  Future<void> clear();
}

/// Implementação baseada no Keychain (iOS) e Keystore (Android).
class SecureLockStorage implements LockStorage {
  /// Cria o armazenamento seguro com opção de injetar [FlutterSecureStorage].
  SecureLockStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _keyPinEnabled = 'ce_lock_pin_enabled';
  static const _keyPinHash = 'ce_lock_pin_hash';
  static const _keyPinSalt = 'ce_lock_pin_salt';
  static const _keyBiometricEnabled = 'ce_lock_biometric_enabled';

  @override
  Future<AppLockConfig> read() async {
    try {
      final results = await Future.wait<String?>(<Future<String?>>[
        _storage.read(key: _keyPinEnabled),
        _storage.read(key: _keyPinHash),
        _storage.read(key: _keyPinSalt),
        _storage.read(key: _keyBiometricEnabled),
      ]);
      final pinEnabled = results[0] == 'true';
      final pinHash = results[1];
      final pinSalt = results[2];
      final biometricEnabled = results[3] == 'true';
      final config = AppLockConfig(
        pinEnabled: pinEnabled,
        pinHash: pinHash,
        pinSalt: pinSalt,
        biometricEnabled: biometricEnabled,
      );
      return config.hasPin ? config : const AppLockConfig.disabled();
    } on PlatformException {
      return const AppLockConfig.disabled();
    }
  }

  @override
  Future<void> save(AppLockConfig config) async {
    await Future.wait<void>(<Future<void>>[
      _storage.write(
        key: _keyPinEnabled,
        value: config.pinEnabled ? 'true' : 'false',
      ),
      if (config.pinHash != null)
        _storage.write(key: _keyPinHash, value: config.pinHash)
      else
        _storage.delete(key: _keyPinHash),
      if (config.pinSalt != null)
        _storage.write(key: _keyPinSalt, value: config.pinSalt)
      else
        _storage.delete(key: _keyPinSalt),
      _storage.write(
        key: _keyBiometricEnabled,
        value: config.biometricEnabled ? 'true' : 'false',
      ),
    ]);
  }

  @override
  Future<void> clear() async {
    await Future.wait<void>(<Future<void>>[
      _storage.delete(key: _keyPinEnabled),
      _storage.delete(key: _keyPinHash),
      _storage.delete(key: _keyPinSalt),
      _storage.delete(key: _keyBiometricEnabled),
    ]);
  }
}

/// Implementação em memória para testes automatizados.
class MemoryLockStorage implements LockStorage {
  AppLockConfig _config = const AppLockConfig.disabled();

  @override
  Future<AppLockConfig> read() async => _config;

  @override
  Future<void> save(AppLockConfig config) async {
    _config = config;
  }

  @override
  Future<void> clear() async {
    _config = const AppLockConfig.disabled();
  }
}
