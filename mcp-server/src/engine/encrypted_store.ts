import {
  decryptDocument,
  decryptPrefKey,
  encryptDocument,
  encryptPrefKey,
  isEncryptedPrefKey,
  physicalDocId,
  PrefColorField,
  UserKeys,
} from '../crypto/envelope.js';
import type { UserKeyRing } from '../crypto/key_ring.js';
import type { DataStore, DocRecord, StoreTransaction } from './store.js';

const PREF_FIELDS: PrefColorField[] = ['cardColors', 'categoryColors'];

/** Campos que continuam legíveis porque o app ordena ou filtra por eles. */
const CLEAR_FIELDS: Record<string, readonly string[]> = {
  reports: [],
  settings: [],
  cards: ['sortOrder'],
  recurring: ['sortOrder'],
  annual: [],
  entries: ['monthKey'],
  investmentMoves: [],
  investmentSnapshots: [],
  insights: ['dismissed', 'createdAt'],
  questions: [],
  mutations: ['seq'],
};

/** Coleções cujo ID é feito com o nome do item. */
const SCRAMBLED_IDS = new Set(['cards', 'recurring', 'annual', 'entries', 'questions']);

const normalize = (path: string) => path.replace(/^\/+|\/+$/g, '');

interface CollectionInfo {
  uid: string;
  name: string;
  path: string;
}

/** Diz se a coleção guarda conteúdo que precisa ser criptografado. */
function encryptedCollection(collectionPath: string): CollectionInfo | null {
  const path = normalize(collectionPath);
  const p = path.split('/');
  if (p[0] !== 'users' || p[2] !== 'reports') return null;
  const isReports = p.length === 3;
  const isReportChild = p.length === 5 && p[4] !== 'months' && p[4] !== 'entries';
  const isEntries = p.length === 7 && p[4] === 'months' && p[6] === 'entries';
  if (!isReports && !isReportChild && !isEntries) return null;
  const name = p[p.length - 1];
  return name in CLEAR_FIELDS ? { uid: p[1], name, path } : null;
}

type Target =
  | { kind: 'plain'; path: string }
  | { kind: 'prefs'; uid: string; path: string }
  | { kind: 'doc'; uid: string; path: string; col: CollectionInfo; id: string };

function classify(docPath: string): Target {
  const path = normalize(docPath);
  const cut = path.lastIndexOf('/');
  const p = path.split('/');
  if (p.length === 4 && p[0] === 'users' && p[2] === 'preferences' && p[3] === 'ui') {
    return { kind: 'prefs', uid: p[1], path };
  }
  const col = encryptedCollection(path.slice(0, cut));
  return col
    ? { kind: 'doc', uid: col.uid, path, col, id: path.slice(cut + 1) }
    : { kind: 'plain', path };
}

type Reader = Pick<StoreTransaction, 'get' | 'listCollection'>;
type Write = { op: 'set'; path: string; data: DocRecord } | { op: 'delete'; path: string };

/**
 * Criptografa o conteúdo do usuário antes de gravar e abre ao ler. Quem usa o
 * store continua vendo caminhos e IDs lógicos; o Firestore só recebe os físicos.
 *
 * Aceita documentos antigos em claro, então a migração pode ser gradual. Com
 * `writeEncrypted: false`, continua lendo os dois formatos e volta a gravar em claro.
 */
export class EncryptedDataStore implements DataStore {
  private readonly inner: DataStore;
  private readonly keyRing: UserKeyRing;
  private readonly writeEncrypted: boolean;

  constructor(params: { inner: DataStore; keyRing: UserKeyRing; writeEncrypted: boolean }) {
    this.inner = params.inner;
    this.keyRing = params.keyRing;
    this.writeEncrypted = params.writeEncrypted;
  }

  private keysFor(uid: string): Promise<UserKeys | null> {
    return this.writeEncrypted ? this.keyRing.getOrCreate(uid) : this.keyRing.getExisting(uid);
  }

  private physicalPath(t: Extract<Target, { kind: 'doc' }>, keys: UserKeys | null): string {
    if (!keys || !SCRAMBLED_IDS.has(t.col.name)) return t.path;
    return `${t.col.path}/${physicalDocId(keys.idKey, t.col.name, t.id)}`;
  }

  private openDoc(keys: UserKeys | null, path: string, id: string, raw: DocRecord) {
    if (!('enc' in raw)) return { id, data: raw, encrypted: false };
    if (!keys || !(raw.enc instanceof Uint8Array)) {
      throw new Error('Dado criptografado sem chave disponível.');
    }
    return { ...decryptDocument(keys.encKey, path, raw.enc), encrypted: true };
  }

  private async read(reader: Reader, docPath: string): Promise<DocRecord | null> {
    const t = classify(docPath);
    if (t.kind === 'plain') return reader.get(t.path);
    const keys = await this.keysFor(t.uid);
    if (t.kind === 'prefs') {
      const raw = await reader.get(t.path);
      return raw && this.openPrefs(keys, raw);
    }
    const physical = this.physicalPath(t, keys);
    let path = physical;
    let raw = await reader.get(physical);
    if (!raw && physical !== t.path) {
      path = t.path;
      raw = await reader.get(t.path);
    }
    return raw && this.openDoc(keys, path, t.id, raw).data;
  }

  private async list(
    reader: Reader,
    collectionPath: string,
  ): Promise<Array<{ id: string; data: DocRecord }>> {
    const col = encryptedCollection(collectionPath);
    if (!col) return reader.listCollection(collectionPath);
    const keys = await this.keysFor(col.uid);
    const rows = await reader.listCollection(col.path);
    const byId = new Map<string, { id: string; data: DocRecord; encrypted: boolean }>();
    for (const row of rows) {
      const doc = this.openDoc(keys, `${col.path}/${row.id}`, row.id, row.data);
      if (doc.encrypted || !byId.has(doc.id)) byId.set(doc.id, doc);
    }
    // Mesma ordem que o Firestore daria com os IDs lógicos.
    return [...byId.values()]
      .sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0))
      .map(({ id, data }) => ({ id, data }));
  }

  private writesForSet(t: Target, keys: UserKeys | null, data: DocRecord): Write[] {
    if (t.kind === 'plain') return [{ op: 'set', path: t.path, data }];
    if (this.writeEncrypted && !keys) throw new Error('Chave do usuário não carregada.');
    if (t.kind === 'prefs') {
      const stored = this.writeEncrypted && keys ? this.sealPrefs(keys, data) : data;
      return [{ op: 'set', path: t.path, data: stored }];
    }
    const physical = this.physicalPath(t, keys);
    if (!this.writeEncrypted || !keys) {
      const writes: Write[] = [{ op: 'set', path: t.path, data }];
      if (physical !== t.path) writes.push({ op: 'delete', path: physical });
      return writes;
    }
    const stored: DocRecord = {
      enc: encryptDocument(keys.encKey, physical, { id: t.id, data }),
    };
    for (const field of CLEAR_FIELDS[t.col.name]) {
      if (data[field] !== undefined) stored[field] = data[field];
    }
    const writes: Write[] = [{ op: 'set', path: physical, data: stored }];
    if (physical !== t.path) writes.push({ op: 'delete', path: t.path });
    return writes;
  }

  private writesForDelete(t: Target, keys: UserKeys | null): Write[] {
    if (t.kind !== 'doc') return [{ op: 'delete', path: t.path }];
    if (this.writeEncrypted && !keys) throw new Error('Chave do usuário não carregada.');
    const physical = this.physicalPath(t, keys);
    return [...new Set([physical, t.path])].map((path) => ({ op: 'delete', path }));
  }

  private mapPrefs(data: DocRecord, fn: (f: PrefColorField, key: string) => string | null) {
    const out: DocRecord = { ...data };
    for (const field of PREF_FIELDS) {
      const map = data[field];
      if (typeof map !== 'object' || map === null) continue;
      const next: Record<string, unknown> = {};
      for (const [key, color] of Object.entries(map)) {
        const mapped = fn(field, key);
        if (mapped !== null) next[mapped] = color;
      }
      out[field] = next;
    }
    return out;
  }

  private sealPrefs(keys: UserKeys, data: DocRecord): DocRecord {
    return this.mapPrefs(data, (f, key) => encryptPrefKey(keys.encKey, f, key));
  }

  private openPrefs(keys: UserKeys | null, data: DocRecord): DocRecord {
    return this.mapPrefs(data, (f, key) => {
      if (!isEncryptedPrefKey(key)) return key;
      try {
        return keys && decryptPrefKey(keys.encKey, f, key);
      } catch {
        return null; // Só uma cor de enfeite: não vale impedir a leitura do resto.
      }
    });
  }

  get(path: string): Promise<DocRecord | null> {
    return this.read(this.inner, path);
  }

  listCollection(collectionPath: string): Promise<Array<{ id: string; data: DocRecord }>> {
    return this.list(this.inner, collectionPath);
  }

  async set(path: string, data: DocRecord): Promise<void> {
    await this.runTransactionFor(path, (tx) => tx.set(path, data));
  }

  async delete(path: string): Promise<void> {
    await this.runTransactionFor(path, (tx) => tx.delete(path));
  }

  async createIfAbsent(path: string, data: DocRecord): Promise<boolean> {
    if (classify(path).kind !== 'plain') {
      throw new Error('createIfAbsent não é usado em documentos criptografados.');
    }
    return this.inner.createIfAbsent(path, data);
  }

  private async runTransactionFor(path: string, write: (tx: StoreTransaction) => void) {
    const t = classify(path);
    if (t.kind !== 'plain') await this.keysFor(t.uid);
    await this.runTransaction(async (tx) => {
      if (t.kind !== 'plain') await tx.get(path);
      write(tx);
    });
  }

  runTransaction<T>(fn: (tx: StoreTransaction) => Promise<T>): Promise<T> {
    return this.inner.runTransaction((innerTx) => {
      // As escritas são síncronas, então usam a chave carregada pelas leituras anteriores.
      const loaded = new Map<string, UserKeys | null>();
      const remember = async (uid: string | null) => {
        if (uid !== null && !loaded.has(uid)) loaded.set(uid, await this.keysFor(uid));
      };
      const uidOf = (t: Target) => (t.kind === 'plain' ? null : t.uid);
      const keysOf = (t: Target): UserKeys | null => {
        if (t.kind === 'plain') return null;
        if (!loaded.has(t.uid)) throw new Error('Leia um documento do usuário antes de gravar.');
        return loaded.get(t.uid) ?? null;
      };
      const apply = (writes: Write[]) => {
        for (const w of writes) {
          if (w.op === 'set') innerTx.set(w.path, w.data);
          else innerTx.delete(w.path);
        }
      };
      return fn({
        get: async (path) => {
          await remember(uidOf(classify(path)));
          return this.read(innerTx, path);
        },
        listCollection: async (path) => {
          await remember(encryptedCollection(path)?.uid ?? null);
          return this.list(innerTx, path);
        },
        set: (path, data) => {
          const t = classify(path);
          apply(this.writesForSet(t, keysOf(t), data));
        },
        delete: (path) => {
          const t = classify(path);
          apply(this.writesForDelete(t, keysOf(t)));
        },
      });
    });
  }
}
