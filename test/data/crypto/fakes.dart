import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:carteira_educada/data/crypto/user_key_store.dart';

/// Vetores fictícios compartilhados com o servidor.
final vectors = jsonDecode(
  File('test/fixtures/crypto_vectors.json').readAsStringSync(),
) as Map<String, dynamic>;

final encodedKey = vectors['encKey'] as String;
final otherKey = base64.encode(Uint8List(32));

class MemorySecretStorage implements SecretStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
