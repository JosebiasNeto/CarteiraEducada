import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../crypto/user_key_store.dart';

/// O Firestore só apaga a cópia local quando está parado.
Future<void> clearFirestoreCache() async {
  final db = FirebaseFirestore.instance;
  await db.terminate();
  await db.clearPersistence();
}

/// Apaga do aparelho a cópia local dos dados e a chave de quem saiu da conta.
///
/// Uma marca no cofre do aparelho garante que, se o app fechar no meio ou a
/// limpeza falhar, ela seja refeita antes do próximo uso.
class LocalDataWiper {
  LocalDataWiper({
    required this._keys,
    this._storage = const DeviceSecretStorage(),
    this._clearCache = clearFirestoreCache,
    this._timeout = const Duration(seconds: 10),
  });

  static const pendingKey = 'ce_wipe_pending';

  final UserKeyStore _keys;
  final SecretStorage _storage;
  final Future<void> Function() _clearCache;
  final Duration _timeout;
  Future<void>? _running;

  /// Chamar antes de sair, enquanto ainda se sabe quem é a pessoa.
  Future<void> markPending(String uid) async {
    try {
      await _storage.write(pendingKey, uid);
    } catch (_) {
      // Sair da conta nunca pode depender da limpeza.
    }
  }

  /// Não lança: em falha, a marca continua e a limpeza é refeita depois.
  Future<void> wipeIfPending() =>
      _running ??= _wipe().whenComplete(() => _running = null);

  Future<void> _wipe() async {
    try {
      final uid = await _storage.read(pendingKey);
      if (uid == null) return;
      await _keys.delete(uid);
      await _clearCache().timeout(_timeout);
      await _storage.delete(pendingKey);
    } catch (_) {
      // Tenta de novo no próximo login ou na próxima abertura do app.
    }
  }
}
