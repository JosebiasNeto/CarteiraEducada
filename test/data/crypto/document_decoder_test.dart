import 'dart:convert';

import 'package:carteira_educada/data/crypto/document_decoder.dart';
import 'package:carteira_educada/data/crypto/payload_cipher.dart';
import 'package:carteira_educada/data/crypto/user_key_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  final vector = (vectors['documents'] as List).first as Map<String, dynamic>;
  final path = vector['path'] as String;
  final encrypted = StoredDoc(
    id: path.split('/').last,
    path: path,
    data: const {'sortOrder': 0},
    encrypted: base64.decode(vector['payload'] as String),
  );
  late MemorySecretStorage storage;
  late int calls;
  setUp(() {
    storage = MemorySecretStorage();
    calls = 0;
  });

  DocumentDecoder decoder(Future<String?> Function() fetch) {
    final d = DocumentDecoder(
      uid: 'a',
      keys: UserKeyStore(
        storage: storage,
        fetch: () {
          calls++;
          return fetch();
        },
      ),
      retryDelays: const [Duration(milliseconds: 1)],
    );
    addTearDown(d.dispose);
    return d;
  }

  test('conta em claro passa direto e nunca pede a chave', () async {
    final d = decoder(() async => encodedKey);
    const doc = StoredDoc(id: 'x', path: 'p/x', data: {'name': 'Aluguel'});
    expect(await d.newListDecoder()([doc]), [doc]);
    const prefs = {
      'cardColors': {'Nubank': '#820AD1'},
    };
    expect(await d.decodePreferences(prefs), prefs);
    expect(await d.encodePreferences(prefs, accountEncrypted: false), prefs);
    expect(calls, 0);
  });

  test('abre o criptografado e usa o ID verdadeiro', () async {
    final decode = decoder(() async => encodedKey).newListDecoder();
    final first = (await decode([encrypted])).single;
    expect(first.id, vector['id']);
    expect(first.data, vector['data']);
    // Sem mudança nos bytes, não abre de novo.
    expect((await decode([encrypted])).single, same(first));
  });

  test('na migração, o criptografado vale sobre o antigo repetido', () async {
    final legacy = StoredDoc(
      id: vector['id'] as String,
      path: 'p/antigo',
      data: const {'name': 'Antigo'},
    );
    final d = decoder(() async => encodedKey);
    for (final docs in [
      [legacy, encrypted],
      [encrypted, legacy],
    ]) {
      final opened = (await d.newListDecoder()(docs)).single;
      expect(opened.data, vector['data']);
    }
  });

  test(
    'sem internet, espera a chave em vez de entregar dados vazios',
    () async {
      final d = decoder(() async {
        if (calls < 3) throw Exception('sem internet');
        return encodedKey;
      });
      final opened = await d.newListDecoder()([encrypted]);
      expect(opened.single.data, vector['data']);
      expect(calls, 3);
    },
  );

  test('chave guardada antiga é trocada uma vez', () async {
    storage.values[UserKeyStore.storageKey('a')] = otherKey;
    final d = decoder(() async => encodedKey);
    expect((await d.newListDecoder()([encrypted])).single.id, vector['id']);
    expect(calls, 1);
  });

  test('chave que não abre nem depois da troca vira erro', () async {
    final d = decoder(() async => otherKey);
    await expectLater(
      d.newListDecoder()([encrypted]),
      throwsA(isA<PayloadCipherException>()),
    );
    expect(calls, 2);
  });

  test(
    'preferências vão e voltam, com chave antiga e chave ilegível',
    () async {
      final d = decoder(() async => encodedKey);
      const prefs = {
        'theme': 'dark',
        'cardColors': {'Nubank': '#820AD1'},
        'categoryColors': {'Moradia': '#2563EB'},
      };
      final saved = await d.encodePreferences(prefs, accountEncrypted: true);
      expect(jsonEncode(saved), isNot(contains('Nubank')));
      expect(jsonEncode(saved), isNot(contains('Moradia')));
      final cards = saved['cardColors']! as Map<Object?, Object?>;
      final read = await d.decodePreferences({
        ...saved,
        'cardColors': {...cards, 'Itaú': '#1E293B', 'enc1:AAAA': '#000000'},
      });
      expect(read, {
        ...prefs,
        'cardColors': {'Nubank': '#820AD1', 'Itaú': '#1E293B'},
      });
    },
  );
}
