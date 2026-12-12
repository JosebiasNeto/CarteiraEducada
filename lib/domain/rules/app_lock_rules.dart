import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Quantidade fixa de dígitos do PIN de bloqueio do app.
const int pinLength = 6;

/// Quantidade máxima de tentativas seguidas antes da pausa temporária.
const int maxPinAttempts = 5;

/// Duração da pausa temporária após exceder [maxPinAttempts].
const Duration pinCooldownDuration = Duration(seconds: 30);

const int _pinHashRounds = 10000;
const int _saltByteLength = 16;

/// Configuração persistida do bloqueio local do aplicativo.
class AppLockConfig {
  /// Cria uma configuração de bloqueio local.
  const AppLockConfig({
    required this.pinEnabled,
    this.pinHash,
    this.pinSalt,
    this.biometricEnabled = false,
  });

  /// Estado padrão sem bloqueio configurado.
  const AppLockConfig.disabled()
    : pinEnabled = false,
      pinHash = null,
      pinSalt = null,
      biometricEnabled = false;

  /// Se o bloqueio por PIN está ativo.
  final bool pinEnabled;

  /// Resumo criptográfico do PIN.
  final String? pinHash;

  /// Salt aleatório associado ao PIN.
  final String? pinSalt;

  /// Se o desbloqueio por biometria está habilitado junto ao PIN.
  final bool biometricEnabled;

  /// Verdadeiro quando o PIN está ativado e possui hash e salt válidos.
  bool get hasPin =>
      pinEnabled &&
      pinHash != null &&
      pinHash!.isNotEmpty &&
      pinSalt != null &&
      pinSalt!.isNotEmpty;

  /// Retorna uma cópia desta configuração com os campos alterados.
  AppLockConfig copyWith({
    bool? pinEnabled,
    String? pinHash,
    String? pinSalt,
    bool? biometricEnabled,
  }) {
    return AppLockConfig(
      pinEnabled: pinEnabled ?? this.pinEnabled,
      pinHash: pinHash ?? this.pinHash,
      pinSalt: pinSalt ?? this.pinSalt,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    );
  }
}

/// Verifica se [pin] possui exatamente [pinLength] dígitos numéricos.
bool isValidPin(String pin) {
  if (pin.length != pinLength) return false;
  for (var i = 0; i < pin.length; i++) {
    final code = pin.codeUnitAt(i);
    if (code < 0x30 || code > 0x39) {
      return false;
    }
  }
  return true;
}

/// Gera um salt aleatório em Base64URL para derivação do PIN.
String generatePinSalt([Random? random]) {
  final source = random ?? Random.secure();
  final bytes = List<int>.generate(
    _saltByteLength,
    (_) => source.nextInt(256),
    growable: false,
  );
  return base64UrlEncode(bytes);
}

/// Deriva um resumo hexadecimal do [pin] usando SHA-256 iterado com [salt].
String hashPin(String pin, String salt) {
  final saltBytes = utf8.encode(salt);
  var digest = sha256.convert(utf8.encode('$salt:$pin')).bytes;
  for (var i = 1; i < _pinHashRounds; i++) {
    digest = sha256.convert(<int>[...digest, ...saltBytes]).bytes;
  }
  return digest.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Valida o [pin] informado comparando em tempo constante com [expectedHash].
bool verifyPin(
  String pin, {
  required String salt,
  required String expectedHash,
}) {
  if (!isValidPin(pin) || salt.isEmpty || expectedHash.isEmpty) {
    return false;
  }
  final computed = hashPin(pin, salt);
  return _constantTimeEquals(computed, expectedHash);
}

bool _constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
