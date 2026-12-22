import 'dart:async';

import 'package:carteira_educada/data/crypto/user_key_store.dart';
import 'package:carteira_educada/data/security/local_data_wiper.dart';
import 'package:flutter_test/flutter_test.dart';

import '../crypto/fakes.dart';

void main() {
  late MemorySecretStorage storage;
  late UserKeyStore keys;
  setUp(() {
    storage = MemorySecretStorage();
    storage.values[UserKeyStore.storageKey('a')] = encodedKey;
    keys = UserKeyStore(storage: storage, fetch: () async => encodedKey);
  });

  LocalDataWiper wiper(Future<void> Function() clear) => LocalDataWiper(
    keys: keys,
    storage: storage,
    clearCache: clear,
    timeout: const Duration(milliseconds: 20),
  );

  test('sem saída pendente, não apaga nada', () async {
    var clears = 0;
    await wiper(() async => clears++).wipeIfPending();
    expect(clears, 0);
    expect(storage.values, hasLength(1));
  });

  test('apaga a chave e a cópia local, e só então tira a marca', () async {
    final w = wiper(() async {
      expect(storage.values, {LocalDataWiper.pendingKey: 'a'});
    });
    await w.markPending('a');
    await w.wipeIfPending();
    expect(storage.values, isEmpty);
  });

  test('falha ou demora não trava a saída e é refeita na abertura', () async {
    for (final broken in <Future<void> Function()>[
      () async => throw Exception('ocupado'),
      () => Completer<void>().future,
    ]) {
      final w = wiper(broken);
      await w.markPending('a');
      await w.wipeIfPending();
      expect(storage.values, {LocalDataWiper.pendingKey: 'a'});
    }
    await wiper(() async {}).wipeIfPending();
    expect(storage.values, isEmpty);
  });

  test('um novo login espera a limpeza em andamento', () async {
    final gate = Completer<void>();
    var clears = 0;
    final w = wiper(() {
      clears++;
      return gate.future;
    });
    await w.markPending('a');
    final first = w.wipeIfPending();
    final second = w.wipeIfPending();
    gate.complete();
    await Future.wait([first, second]);
    expect(clears, 1);
  });
}
