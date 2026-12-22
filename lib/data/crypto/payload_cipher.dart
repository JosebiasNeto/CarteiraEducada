import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Um dado criptografado não abriu. Nunca carrega conteúdo na mensagem.
class PayloadCipherException implements Exception {
  const PayloadCipherException();

  @override
  String toString() => 'Não foi possível abrir um dado criptografado.';
}

/// Abre os dados no formato v1 gravado pelo servidor
/// (`mcp-server/src/crypto/envelope.ts`): AES-256-GCM com a chave da pessoa.
class PayloadCipher {
  PayloadCipher(Uint8List key) : _key = KeyParameter(key) {
    if (key.length != keyBytes) throw const PayloadCipherException();
  }

  static const keyBytes = 32;
  static const _version = 1;
  static const _nonceBytes = 12;
  static const _tagBytes = 16;
  static const _prefPrefix = 'enc1:';
  static final _random = Random.secure();

  final KeyParameter _key;

  static bool isEncryptedPrefKey(String key) => key.startsWith(_prefPrefix);

  /// `path` é o caminho completo do documento: um dado copiado para outro
  /// lugar do banco não abre.
  ({String id, Map<String, dynamic> data}) decryptDocument(
    String path,
    Uint8List bytes,
  ) {
    if (bytes.isEmpty || bytes[0] != _version) {
      throw const PayloadCipherException();
    }
    final text = _open('ce1|$path', Uint8List.sublistView(bytes, 1));
    final json = jsonDecode(text);
    if (json case {
      'id': final String id,
      'data': final Map<String, dynamic> data,
    }) {
      return (id: id, data: data);
    }
    throw const PayloadCipherException();
  }

  /// `field`: `cardColors` ou `categoryColors`.
  String encryptPrefKey(String field, String key) {
    final nonce = Uint8List.fromList(
      List.generate(_nonceBytes, (_) => _random.nextInt(256)),
    );
    final sealed = _cipher(
      true,
      'ce1|pref|$field',
      nonce,
    ).process(utf8.encode(key));
    final encoded = base64Url.encode([...nonce, ...sealed]);
    return '$_prefPrefix${encoded.replaceAll('=', '')}';
  }

  String decryptPrefKey(String field, String key) {
    final Uint8List sealed;
    try {
      sealed = base64Url.decode(
        base64Url.normalize(key.substring(_prefPrefix.length)),
      );
    } on FormatException {
      throw const PayloadCipherException();
    }
    return _open('ce1|pref|$field', sealed);
  }

  String _open(String aad, Uint8List sealed) {
    if (sealed.length < _nonceBytes + _tagBytes) {
      throw const PayloadCipherException();
    }
    try {
      final nonce = Uint8List.sublistView(sealed, 0, _nonceBytes);
      final body = Uint8List.sublistView(sealed, _nonceBytes);
      return utf8.decode(_cipher(false, aad, nonce).process(body));
    } on InvalidCipherTextException {
      throw const PayloadCipherException();
    }
  }

  GCMBlockCipher _cipher(bool encrypt, String aad, Uint8List nonce) =>
      GCMBlockCipher(AESEngine())..init(
        encrypt,
        AEADParameters(_key, _tagBytes * 8, nonce, utf8.encode(aad)),
      );
}
