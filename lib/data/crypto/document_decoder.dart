import 'dart:async';
import 'dart:typed_data';

import 'payload_cipher.dart';
import 'user_key_store.dart';

/// Documento do Firestore antes ou depois de aberto. `encrypted` traz os bytes
/// do campo `enc`, quando houver.
class StoredDoc {
  const StoredDoc({
    required this.id,
    required this.path,
    required this.data,
    this.encrypted,
  });

  final String id;
  final String path;
  final Map<String, dynamic> data;
  final Uint8List? encrypted;
}

/// Abre os documentos de uma pessoa, aceitando o formato antigo (em claro) e o
/// criptografado ao mesmo tempo. Conta em claro nunca chama o servidor.
class DocumentDecoder {
  DocumentDecoder({
    required this.uid,
    required this._keys,
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(seconds: 30),
    ],
  });

  final String uid;
  final UserKeyStore _keys;
  final List<Duration> retryDelays;
  final _disposed = Completer<void>();

  /// Um cache por listener: só reabre o que mudou desde o último snapshot.
  Future<List<StoredDoc>> Function(List<StoredDoc>) newListDecoder() {
    var cache = <String, (Uint8List, StoredDoc)>{};
    return (docs) async {
      final next = <String, (Uint8List, StoredDoc)>{};
      final byId = <String, StoredDoc>{};
      final encryptedIds = <String>{};
      for (final doc in docs) {
        final bytes = doc.encrypted;
        if (bytes == null) {
          byId.putIfAbsent(doc.id, () => doc);
          continue;
        }
        final hit = cache[doc.path];
        final opened = hit != null && _sameBytes(hit.$1, bytes)
            ? hit.$2
            : await _open(doc, bytes);
        next[doc.path] = (bytes, opened);
        // Durante a migração, o criptografado vale sobre o antigo.
        if (encryptedIds.add(opened.id)) byId[opened.id] = opened;
      }
      cache = next;
      return byId.values.toList();
    };
  }

  /// Abre os nomes de cartões e categorias usados como chave nos mapas de cor.
  Future<Map<String, dynamic>?> decodePreferences(
    Map<String, dynamic>? data,
  ) async {
    if (data == null || !hasEncryptedPreferences(data)) return data;
    final cipher = await _keyWithRetry(_keys.cachedOrFetch);
    return {
      ...data,
      for (final field in _prefFields)
        if (data[field] case final Map<Object?, Object?> colors)
          field: {
            for (final e in colors.entries)
              ?_openPrefKey(cipher, field, '${e.key}'): e.value,
          },
    };
  }

  static bool hasEncryptedPreferences(Map<String, dynamic> data) =>
      _prefFields.any((field) {
        final colors = data[field];
        return colors is Map &&
            colors.keys.any((k) => PayloadCipher.isEncryptedPrefKey('$k'));
      });

  /// Só criptografa se a conta já usa criptografia; não chama o servidor.
  Future<Map<String, Object?>> encodePreferences(
    Map<String, Object?> data, {
    required bool accountEncrypted,
  }) async {
    final cipher = accountEncrypted
        ? await _keys.cachedOrFetch(uid)
        : await _keys.cached(uid);
    if (cipher == null) return data;
    return {
      ...data,
      for (final field in _prefFields)
        if (data[field] case final Map<Object?, Object?> colors)
          field: {
            for (final e in colors.entries)
              cipher.encryptPrefKey(field, '${e.key}'): e.value,
          },
    };
  }

  void dispose() {
    if (!_disposed.isCompleted) _disposed.complete();
  }

  static const _prefFields = ['cardColors', 'categoryColors'];

  static String? _openPrefKey(PayloadCipher cipher, String field, String key) {
    if (!PayloadCipher.isEncryptedPrefKey(key)) return key;
    try {
      return cipher.decryptPrefKey(field, key);
    } on PayloadCipherException {
      return null; // Uma cor a menos não pode impedir o resto.
    }
  }

  Future<StoredDoc> _open(StoredDoc doc, Uint8List bytes) async {
    StoredDoc decrypt(PayloadCipher cipher) {
      final opened = cipher.decryptDocument(doc.path, bytes);
      return StoredDoc(id: opened.id, path: doc.path, data: opened.data);
    }

    final cipher = await _keyWithRetry(_keys.cachedOrFetch);
    try {
      return decrypt(cipher);
    } on PayloadCipherException {
      // A chave guardada pode ser de antes de a conta ser recriada.
      return decrypt(await _keyWithRetry(_keys.refresh));
    }
  }

  /// Sem a chave, espera e tenta de novo: mostrar zeros enganaria a pessoa.
  Future<PayloadCipher> _keyWithRetry(
    Future<PayloadCipher> Function(String uid) load,
  ) async {
    for (var attempt = 0; ; attempt++) {
      if (_disposed.isCompleted) throw const PayloadCipherException();
      try {
        return await load(uid);
      } catch (_) {
        final last = retryDelays.length - 1;
        final delay = retryDelays[attempt < last ? attempt : last];
        final timer = Completer<void>();
        final t = Timer(delay, timer.complete);
        await Future.any([timer.future, _disposed.future]);
        t.cancel();
      }
    }
  }

  static bool _sameBytes(Uint8List a, Uint8List b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
