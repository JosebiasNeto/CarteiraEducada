import 'dart:async';

import 'package:carteira_educada/data/crypto/payload_cipher.dart';
import 'package:carteira_educada/data/crypto/user_key_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late MemorySecretStorage storage;
  setUp(() => storage = MemorySecretStorage());

  test('busca uma vez, guarda no aparelho e reaproveita', () async {
    var calls = 0;
    Future<String?> fetch() async {
      calls++;
      return encodedKey;
    }

    final keys = UserKeyStore(storage: storage, fetch: fetch);
    await Future.wait([keys.cachedOrFetch('a'), keys.cachedOrFetch('a')]);
    await UserKeyStore(storage: storage, fetch: fetch).cachedOrFetch('a');
    expect(calls, 1);
    expect(storage.values, {UserKeyStore.storageKey('a'): encodedKey});
  });

  test('conta sem chave e chave inválida não são guardadas', () async {
    for (final answer in [null, 'AAAA', '###']) {
      final keys = UserKeyStore(storage: storage, fetch: () async => answer);
      await expectLater(
        keys.cachedOrFetch('a'),
        throwsA(isA<PayloadCipherException>()),
      );
    }
    expect(storage.values, isEmpty);
  });

  test('busca que termina depois da saída não regrava a chave', () async {
    final answer = Completer<String?>();
    final keys = UserKeyStore(storage: storage, fetch: () => answer.future);
    final pending = keys.refresh('a');
    final check = expectLater(pending, throwsA(isA<PayloadCipherException>()));
    await keys.delete('a');
    answer.complete(encodedKey);
    await check;
    expect(storage.values, isEmpty);
    expect(await keys.cached('a'), isNull);
  });
}
