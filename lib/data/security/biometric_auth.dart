import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Abstração de autenticação biométrica local do dispositivo.
abstract interface class BiometricAuth {
  /// Indica se há suporte e biometria cadastrada no aparelho.
  Future<bool> isAvailable();

  /// Solicita validação biométrica ao usuário com o motivo informado.
  Future<bool> authenticate({required String localizedReason});
}

/// Implementação nativa usando `local_auth` para Android e iOS.
class DeviceBiometricAuth implements BiometricAuth {
  /// Cria a integração biométrica nativa.
  DeviceBiometricAuth({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final supported = await _auth.isDeviceSupported();
      if (!canCheck || !supported) return false;
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String localizedReason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Implementação nula para testes sem canais nativos.
class NoOpBiometricAuth implements BiometricAuth {
  /// Cria uma implementação que sempre informa indisponibilidade.
  const NoOpBiometricAuth();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> authenticate({required String localizedReason}) async => false;
}
