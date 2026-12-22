import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'payload_cipher.dart';

/// Guarda pequenos segredos no cofre do aparelho (Keychain ou Keystore).
abstract interface class SecretStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class DeviceSecretStorage implements SecretStorage {
  const DeviceSecretStorage([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Busca no servidor a chave da pessoa autenticada, em base64.
typedef DataKeyFetcher = Future<String?> Function();

Future<String?> fetchDataKey() async {
  final callable = FirebaseFunctions.instanceFor(region: 'southamerica-east1')
      .httpsCallable('getDataKey');
  final resp = await callable.call<Map<String, dynamic>>();
  return resp.data['key'] as String?;
}

/// Chave que abre os dados da pessoa: vem do servidor uma vez, no primeiro dado
/// criptografado, e fica no cofre do aparelho para funcionar sem internet.
class UserKeyStore {
  UserKeyStore({
    this._storage = const DeviceSecretStorage(),
    this._fetch = fetchDataKey,
  });

  final SecretStorage _storage;
  final DataKeyFetcher _fetch;
  final _inFlight = <String, Future<PayloadCipher>>{};
  final _loaded = <String, PayloadCipher>{};

  /// Muda a cada `delete`, para uma busca antiga não regravar a chave apagada.
  var _generation = 0;

  static String storageKey(String uid) => 'ce_data_key_v1_$uid';

  /// Só o que já está no aparelho; nunca chama o servidor.
  Future<PayloadCipher?> cached(String uid) async {
    final loaded = _loaded[uid];
    if (loaded != null) return loaded;
    final generation = _generation;
    String? stored;
    try {
      stored = await _storage.read(storageKey(uid));
    } on PlatformException {
      return null; // Cofre ilegível (ex.: aparelho restaurado): busca de novo.
    }
    final cipher = _parse(stored);
    if (cipher != null && generation == _generation) _loaded[uid] = cipher;
    return cipher;
  }

  Future<PayloadCipher> cachedOrFetch(String uid) async =>
      await cached(uid) ?? await refresh(uid);

  /// Busca no servidor mesmo que já exista uma chave guardada.
  Future<PayloadCipher> refresh(String uid) =>
      _inFlight[uid] ??= _download(uid).whenComplete(() {
        _inFlight.remove(uid);
      });

  Future<void> delete(String uid) async {
    _generation++;
    _loaded.remove(uid);
    await _storage.delete(storageKey(uid));
  }

  Future<PayloadCipher> _download(String uid) async {
    final generation = _generation;
    final encoded = await _fetch();
    final cipher = _parse(encoded);
    if (encoded == null || cipher == null || generation != _generation) {
      throw const PayloadCipherException();
    }
    _loaded[uid] = cipher;
    try {
      await _storage.write(storageKey(uid), encoded);
      // Saiu da conta durante a gravação: não deixa a chave para trás.
      if (generation != _generation) await _storage.delete(storageKey(uid));
    } on PlatformException {
      // Sem cofre, a chave vale só até fechar o app.
    }
    return cipher;
  }

  static PayloadCipher? _parse(String? encoded) {
    if (encoded == null) return null;
    try {
      final key = base64.decode(encoded);
      return key.length == PayloadCipher.keyBytes
          ? PayloadCipher(Uint8List.fromList(key))
          : null;
    } on FormatException {
      return null;
    }
  }
}
