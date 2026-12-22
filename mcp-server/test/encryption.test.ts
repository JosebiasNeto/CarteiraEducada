import { readFileSync } from 'node:fs';
import { randomBytes } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import {
  decryptDocument,
  decryptPrefKey,
  deriveUserKeys,
  encryptDocument,
  encryptPrefKey,
  physicalDocId,
  PrefColorField,
} from '../src/crypto/envelope.js';
import { KmsKeyWrapper, LocalKeyWrapper, UserKeyRing } from '../src/crypto/key_ring.js';
import { EncryptedDataStore } from '../src/engine/encrypted_store.js';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';
import { migrateUser } from '../src/tools/migrate_encryption.js';

const UID = 'user_1';
const R = `users/${UID}/reports/default`;
const now = () => new Date('2026-12-17T15:00:00.000Z');
const ctx = { uid: UID, clientName: 'ChatGPT' };

function setup(raw = new InMemoryDataStore(), kek = Buffer.alloc(32, 7)) {
  const ring = () => new UserKeyRing({ store: raw, wrapper: new LocalKeyWrapper(kek) });
  const enc = (writeEncrypted = true) =>
    new EncryptedDataStore({ inner: raw, keyRing: ring(), writeEncrypted });
  return { raw, ring, enc };
}

type Docs = Map<string, Record<string, unknown>>;
const docsOf = (raw: InMemoryDataStore) => (raw as unknown as { docs: Docs }).docs;

/** Tudo o que alguém veria no painel do Firebase, com os bytes como texto. */
function dump(raw: InMemoryDataStore): string {
  return JSON.stringify([...docsOf(raw)], (_k, v: unknown) =>
    v instanceof Uint8Array ? Buffer.from(v).toString('latin1') : v,
  );
}

async function fillAccount(engine: MutationEngine) {
  const card = await engine.upsertCard(ctx, {
    nickname: 'Roxinho',
    lastDigits: '9182',
    goalCents: 254321,
  });
  await engine.upsertRecurringItem(ctx, { kind: 'income', name: 'Salário', amountCents: 812345 });
  await engine.upsertRecurringItem(ctx, { kind: 'expense', name: 'Aluguel', amountCents: 223344 });
  await engine.upsertAnnualItem(ctx, {
    kind: 'expense',
    name: 'Matrícula',
    monthOfYear: 12,
    amountCents: 134567,
  });
  await engine.updateCardInvoice(ctx, {
    cardId: card.result.id,
    month: '2026-12',
    actualCents: 187654,
    note: 'Dentista 3/5',
    categoryTotals: { Saúde: 45678 },
  });
  await engine.updateInvestmentBalance(ctx, {
    month: '2026-12',
    banks: [{ name: 'Corretora Azul', amountCents: 9876543 }],
  });
  await engine.publishInsight(ctx, {
    title: 'Sobra prevista',
    body: 'Você deve investir 777',
    severity: 'positive',
  });
  await engine.importTransactions(ctx, {
    items: [
      { date: '2026-12-03', description: 'Padaria Central', amountCents: 3456, kind: 'expense' },
    ],
  });
  return card.result.id;
}

/** Visão lógica da conta, sem os trechos aleatórios de cada execução. */
async function logicalView(engine: MutationEngine) {
  const view = {
    overview: await engine.getFinancialOverview(UID),
    month: await engine.getMonthDetails(UID, '2026-12'),
    base: await engine.listBaseMonth(UID),
  };
  return JSON.parse(JSON.stringify(view).replace(/(ins|mut_\d+|import)([_:])[0-9a-f]{6,8}/g, '$1')) as unknown;
}

describe('formato v1', () => {
  const { encKey, idKey } = deriveUserKeys(Buffer.alloc(32, 1));
  const path = `${R}/cards/abc`;
  const payload = { id: 'roxinho-9182', data: { name: 'Ação 💳', cents: 1 } };

  it('confere os vetores compartilhados com o app', () => {
    const v = JSON.parse(
      readFileSync(new URL('../../test/fixtures/crypto_vectors.json', import.meta.url), 'utf8'),
    ) as {
      dek: string;
      encKey: string;
      documents: Array<{
        path: string;
        nonce: string;
        payload: string;
        id: string;
        data: Record<string, unknown>;
      }>;
      prefKeys: Array<{ field: PrefColorField; nonce: string; encrypted: string; plain: string }>;
      ids: Array<{ collection: string; id: string; physical: string }>;
    };
    const keys = deriveUserKeys(Buffer.from(v.dek, 'base64'));
    expect(keys.encKey.toString('base64')).toBe(v.encKey);
    for (const d of v.documents) {
      const bytes = Buffer.from(d.payload, 'base64');
      expect(decryptDocument(keys.encKey, d.path, bytes)).toEqual({ id: d.id, data: d.data });
      expect(
        encryptDocument(keys.encKey, d.path, { id: d.id, data: d.data }, Buffer.from(d.nonce, 'base64')),
      ).toEqual(bytes);
    }
    for (const p of v.prefKeys) {
      expect(decryptPrefKey(keys.encKey, p.field, p.encrypted)).toBe(p.plain);
      expect(encryptPrefKey(keys.encKey, p.field, p.plain, Buffer.from(p.nonce, 'base64'))).toBe(p.encrypted);
    }
    for (const i of v.ids) expect(physicalDocId(keys.idKey, i.collection, i.id)).toBe(i.physical);
  });

  it('recusa adulteração, troca de documento e chave de outra pessoa', () => {
    const bytes = encryptDocument(encKey, path, payload);
    expect(decryptDocument(encKey, path, bytes)).toEqual(payload);
    for (const i of [0, 1, 20, bytes.length - 1]) {
      const bad = Buffer.from(bytes);
      bad[i] ^= 1;
      expect(() => decryptDocument(encKey, path, bad)).toThrow('Não foi possível abrir');
    }
    expect(() => decryptDocument(encKey, `${R}/cards/outro`, bytes)).toThrow();
    expect(() => decryptDocument(deriveUserKeys(randomBytes(32)).encKey, path, bytes)).toThrow();
    expect(() => decryptDocument(encKey, path, bytes.subarray(0, 10))).toThrow();
  });

  it('usa nonce novo a cada gravação, ID estável e recusa tipos fora do JSON', () => {
    expect(encryptDocument(encKey, path, payload)).not.toEqual(encryptDocument(encKey, path, payload));
    expect(physicalDocId(idKey, 'cards', 'a')).toBe(physicalDocId(idKey, 'cards', 'a'));
    expect(physicalDocId(idKey, 'cards', 'a')).not.toBe(physicalDocId(idKey, 'annual', 'a'));
    for (const bad of [new Date(), NaN, Buffer.from('x')]) {
      expect(() => encryptDocument(encKey, path, { id: 'a', data: { bad } })).toThrow();
    }
  });
});

describe('UserKeyRing', () => {
  it('cria uma só chave em pedidos simultâneos de servidores diferentes', async () => {
    const { ring } = setup();
    const all = await Promise.all(Array.from({ length: 8 }, () => ring().getOrCreate(UID)));
    expect(new Set(all.map((k) => k.encKey.toString('hex'))).size).toBe(1);
  });

  it('não troca a chave quando o cofre falha e não guarda o erro', async () => {
    const { raw, ring } = setup();
    const before = await ring().getOrCreate(UID);
    const stored = await raw.get(`userKeys/${UID}`);
    const wrongKek = new UserKeyRing({ store: raw, wrapper: new LocalKeyWrapper(Buffer.alloc(32, 9)) });
    await expect(wrongKek.getOrCreate(UID)).rejects.toThrow();
    expect(await raw.get(`userKeys/${UID}`)).toEqual(stored);
    expect((await ring().getOrCreate(UID)).encKey).toEqual(before.encKey);

    let fail = true;
    const local = new LocalKeyWrapper(Buffer.alloc(32, 7));
    const flaky = new UserKeyRing({
      store: raw,
      wrapper: {
        wrap: (d, a) => local.wrap(d, a),
        unwrap: (w, a) => (fail ? Promise.reject(new Error('fora do ar')) : local.unwrap(w, a)),
      },
    });
    await expect(flaky.getExisting(UID)).rejects.toThrow('fora do ar');
    fail = false;
    expect((await flaky.getExisting(UID))?.encKey).toEqual(before.encKey);
  });

  it('a chave trancada de uma pessoa não serve para outra', async () => {
    const { raw, ring } = setup();
    await ring().getOrCreate(UID);
    await raw.set('userKeys/outra', (await raw.get(`userKeys/${UID}`))!);
    await expect(ring().getExisting('outra')).rejects.toThrow();
  });

  it('recusa nome de chave mestra inválido', () => {
    expect(() => new KmsKeyWrapper('chave')).toThrow('DATA_KEK_NAME');
  });
});

describe('EncryptedDataStore com o MutationEngine', () => {
  it('não deixa valor, nome, nota ou final de cartão legível no banco', async () => {
    const { raw, enc } = setup();
    const engine = new MutationEngine(enc(), now);
    await fillAccount(engine);
    await engine.updateUiPreferences(ctx, {
      cardColors: { 'Roxinho •9182': '#820AD1' },
      categoryColors: { Saúde: '#112233' },
    });
    const text = dump(raw).toLowerCase();
    for (const secret of [
      'roxinho', '9182', '254321', 'sal', '812345', 'aluguel', '223344', 'matr', '134567',
      '187654', 'dentista', '45678', 'corretora', '9876543', 'sobra', 'padaria', '3456',
      'chatgpt', 'upsert_card',
    ]) {
      // 'sal' e 'matr' curtos podem surgir nos bytes aleatórios; confere a palavra inteira.
      const word = secret === 'sal' ? 'salario' : secret === 'matr' ? 'matricula' : secret;
      expect(text.includes(word), word).toBe(false);
    }
    expect((await engine.getUiPreferences(UID)).preferences.cardColors).toEqual({
      'Roxinho •9182': '#820AD1',
    });
  });

  it('dá o mesmo resultado que sem criptografia, inclusive ao desfazer', async () => {
    const plain = new MutationEngine(new InMemoryDataStore(), now);
    const { enc } = setup();
    const secret = new MutationEngine(enc(), now);
    for (const e of [plain, secret]) await fillAccount(e);
    expect(await logicalView(secret)).toEqual(await logicalView(plain));

    for (const e of [plain, secret]) {
      const list = await e.listRecentMutations(UID, undefined, 50);
      const target = list.find((m) => m.toolName === 'upsert_card')!;
      const undone = await e.undoMutation(UID, undefined, target.id);
      expect(undone.length).toBe(2);
    }
    expect(await logicalView(secret)).toEqual(await logicalView(plain));
  });

  it('lê conta antiga em claro, grava por cima sem duplicar e desfaz ação antiga', async () => {
    const { raw, enc } = setup();
    const old = new MutationEngine(raw, now);
    await fillAccount(old);
    const before = await logicalView(old);
    const engine = new MutationEngine(enc(), now);
    expect(await logicalView(engine)).toEqual(before);

    await engine.upsertRecurringItem(ctx, { kind: 'expense', name: 'Aluguel', amountCents: 250000 });
    const rows = await enc().listCollection(`${R}/recurring`);
    expect(rows.map((r) => r.id)).toEqual(['expense-aluguel', 'income-salario']);
    expect(await raw.get(`${R}/recurring/expense-aluguel`)).toBeNull();

    const list = await engine.listRecentMutations(UID, undefined, 50);
    // A lista vem da mais nova para a mais antiga: a última é a ação feita em claro.
    const target = list.filter((m) => m.summary.includes('Adicionou despesa fixa')).at(-1)!;
    await engine.undoMutation(UID, undefined, target.id);
    expect((await enc().listCollection(`${R}/recurring`)).map((r) => r.id)).toEqual(['income-salario']);
  });

  it('isola as pessoas e nunca trata dado que não abre como inexistente', async () => {
    const { raw, enc } = setup();
    await enc().set(`${R}/settings/main`, { a: 1 });
    await enc().set('users/outra/reports/default/settings/main', { a: 2 });
    await raw.set('users/outra/reports/default/settings/main', (await raw.get(`${R}/settings/main`))!);
    await expect(enc().get('users/outra/reports/default/settings/main')).rejects.toThrow();
  });

  it('volta a gravar em claro quando a gravação criptografada é desligada', async () => {
    const { raw, enc } = setup();
    await fillAccount(new MutationEngine(enc(), now));
    const off = new MutationEngine(enc(false), now);
    await off.upsertRecurringItem(ctx, { kind: 'expense', name: 'Aluguel', amountCents: 1 });
    expect((await raw.get(`${R}/recurring/expense-aluguel`))?.amountCents).toBe(1);
    expect((await enc(false).listCollection(`${R}/recurring`)).length).toBe(2);
  });

  it('com a gravação desligada, não cria chave para quem nunca teve', async () => {
    const { raw, enc } = setup();
    await fillAccount(new MutationEngine(enc(false), now));
    expect(await raw.get(`userKeys/${UID}`)).toBeNull();
    expect(dump(raw)).toContain('Roxinho');
  });

  it('dentro da transação, lê o que acabou de gravar', async () => {
    const { enc } = setup();
    const store = enc();
    await store.runTransaction(async (tx) => {
      expect(await tx.get(`${R}/cards/a-1`)).toBeNull();
      tx.set(`${R}/cards/a-1`, { id: 'a-1', sortOrder: 0 });
      expect(await tx.get(`${R}/cards/a-1`)).toEqual({ id: 'a-1', sortOrder: 0 });
      tx.delete(`${R}/cards/a-1`);
      expect(await tx.get(`${R}/cards/a-1`)).toBeNull();
    });
    await expect(
      store.runTransaction(async (tx) => tx.set(`${R}/cards/a-1`, {})),
    ).rejects.toThrow('Leia um documento');
  });
});

describe('migração', () => {
  it('simula sem gravar, migra tudo, pode repetir e retomar', async () => {
    const { raw, enc } = setup();
    const old = new MutationEngine(raw, now);
    await fillAccount(old);
    await old.updateUiPreferences(ctx, { cardColors: { 'Roxinho •9182': '#820AD1' } });
    const before = await logicalView(old);
    const snapshot = dump(raw);

    const dry = await migrateUser({ rawStore: raw, encryptedStore: enc(), uid: UID, apply: false });
    expect(dry.migrated).toBe(0);
    expect(dry.plain).toBeGreaterThan(10);
    expect(dump(raw)).toBe(snapshot);

    // Interrompe no meio, como numa queda de conexão.
    const flaky = enc();
    let left = 5;
    const run = flaky.runTransaction.bind(flaky);
    flaky.runTransaction = (fn) =>
      left-- > 0 ? run(fn) : Promise.reject(new Error('conexão caiu'));
    await expect(
      migrateUser({ rawStore: raw, encryptedStore: flaky, uid: UID, apply: true }),
    ).rejects.toThrow('conexão caiu');
    expect(await logicalView(new MutationEngine(enc(), now))).toEqual(before);

    const rest = await migrateUser({ rawStore: raw, encryptedStore: enc(), uid: UID, apply: true });
    expect(rest.alreadyEncrypted).toBe(5);
    expect(rest.migrated).toBe(dry.plain - 5);
    expect(await logicalView(new MutationEngine(enc(), now))).toEqual(before);
    expect(dump(raw)).not.toContain('Roxinho');
    expect(dump(raw)).not.toContain('aluguel');

    const again = await migrateUser({ rawStore: raw, encryptedStore: enc(), uid: UID, apply: true });
    expect(again).toMatchObject({ plain: 0, migrated: 0 });
  });
});
