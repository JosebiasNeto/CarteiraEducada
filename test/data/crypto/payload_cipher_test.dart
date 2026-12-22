import 'dart:convert';
import 'dart:typed_data';

import 'package:carteira_educada/data/crypto/payload_cipher.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  final cipher = PayloadCipher(base64.decode(encodedKey));
  final documents = (vectors['documents'] as List).cast<Map<String, dynamic>>();
  final prefKeys = (vectors['prefKeys'] as List).cast<Map<String, dynamic>>();
  final throwsCipher = throwsA(isA<PayloadCipherException>());

  test('abre os documentos gravados pelo servidor', () {
    expect(documents, isNotEmpty);
    for (final doc in documents) {
      final opened = cipher.decryptDocument(
        doc['path'] as String,
        base64.decode(doc['payload'] as String),
      );
      expect(opened.id, doc['id']);
      expect(opened.data, doc['data']);
    }
  });

  test('abre as chaves de cor gravadas pelo servidor', () {
    expect(prefKeys, isNotEmpty);
    for (final pref in prefKeys) {
      expect(
        cipher.decryptPrefKey(
          pref['field'] as String,
          pref['encrypted'] as String,
        ),
        pref['plain'],
      );
    }
  });

  test(
    'recusa dado alterado, copiado de lugar, truncado ou de outra chave',
    () {
      final path = documents.first['path'] as String;
      final bytes = base64.decode(documents.first['payload'] as String);
      for (final i in [0, 1, 20, bytes.length - 1]) {
        final changed = Uint8List.fromList(bytes)..[i] ^= 1;
        expect(() => cipher.decryptDocument(path, changed), throwsCipher);
      }
      expect(() => cipher.decryptDocument('$path/x', bytes), throwsCipher);
      for (final length in [0, 1, 28]) {
        expect(
          () => cipher.decryptDocument(path, bytes.sublist(0, length)),
          throwsCipher,
        );
      }
      final other = PayloadCipher(base64.decode(otherKey));
      expect(() => other.decryptDocument(path, bytes), throwsCipher);
    },
  );

  test(
    'chave de cor vai e volta, muda a cada gravação e não troca de mapa',
    () {
      const name = 'Itaú Black •8899 🏖️';
      final a = cipher.encryptPrefKey('cardColors', name);
      final b = cipher.encryptPrefKey('cardColors', name);
      expect(a, isNot(b));
      expect(a, isNot(contains('=')));
      expect(cipher.decryptPrefKey('cardColors', a), name);
      expect(() => cipher.decryptPrefKey('categoryColors', a), throwsCipher);
      expect(
        () => cipher.decryptPrefKey('cardColors', 'enc1:%%'),
        throwsCipher,
      );
    },
  );
}
