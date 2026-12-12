import 'dart:math';

import 'package:carteira_educada/domain/rules/app_lock_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Regras de PIN', () {
    test('aceita somente exatamente 6 dígitos numéricos', () {
      expect(isValidPin('123456'), isTrue);
      expect(isValidPin('000000'), isTrue);
      expect(isValidPin('12345'), isFalse);
      expect(isValidPin('1234567'), isFalse);
      expect(isValidPin('12345a'), isFalse);
      expect(isValidPin(''), isFalse);
    });

    test('generatePinSalt produz salts diferentes e não vazios', () {
      final s1 = generatePinSalt(Random(1));
      final s2 = generatePinSalt(Random(2));
      expect(s1, isNotEmpty);
      expect(s2, isNotEmpty);
      expect(s1, isNot(equals(s2)));
    });

    test('hashPin e verifyPin validam PIN sem armazenar texto puro', () {
      const pin = '246810';
      const saltA = 'c2FsdC1h';
      const saltB = 'c2FsdC1i';

      final hashA = hashPin(pin, saltA);
      final hashB = hashPin(pin, saltB);

      expect(hashA, isNot(contains(pin)));
      expect(hashA, isNot(equals(hashB)));
      expect(verifyPin(pin, salt: saltA, expectedHash: hashA), isTrue);
      expect(verifyPin('246811', salt: saltA, expectedHash: hashA), isFalse);
      expect(verifyPin('123', salt: saltA, expectedHash: hashA), isFalse);
    });

    test('AppLockConfig.hasPin exige pinEnabled, hash e salt preenchidos', () {
      expect(const AppLockConfig.disabled().hasPin, isFalse);
      expect(
        const AppLockConfig(
          pinEnabled: true,
          pinHash: '',
          pinSalt: 'abc',
        ).hasPin,
        isFalse,
      );
      expect(
        const AppLockConfig(
          pinEnabled: true,
          pinHash: 'hash',
          pinSalt: 'salt',
        ).hasPin,
        isTrue,
      );
    });
  });
}
