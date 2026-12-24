import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../data/crypto/user_key_store.dart';

/// Lembra se a pessoa já passou pelas boas-vindas neste aparelho.
class WelcomeStore {
  WelcomeStore({
    this._storage = const DeviceSecretStorage(),
    bool initiallySeen = false,
  }) : _seen = signal(initiallySeen);

  static const storageKey = 'ce_welcome_seen_v1';

  final SecretStorage _storage;
  final Signal<bool> _seen;
  var _isDisposed = false;

  late final ReadonlySignal<bool> seen = _seen.readonly();

  Future<void> load() async {
    var stored = false;
    try {
      stored = await _storage.read(storageKey) == 'true';
    } catch (_) {
      // Cofre ilegível: mostrar de novo é melhor do que não explicar.
    }
    if (_isDisposed) return;
    _seen.value = stored;
  }

  Future<void> finish() async {
    if (_isDisposed) return;
    _seen.value = true;
    try {
      await _storage.write(storageKey, 'true');
    } catch (_) {
      // A tela volta a aparecer na próxima abertura, sem travar esta.
    }
  }

  void dispose() {
    _isDisposed = true;
    _seen.dispose();
  }
}
