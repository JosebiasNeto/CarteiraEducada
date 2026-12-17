import type { Firestore } from 'firebase-admin/firestore';

export type DocRecord = Record<string, unknown>;

export interface StoreTransaction {
  get(path: string): Promise<DocRecord | null>;
  listCollection(collectionPath: string): Promise<Array<{ id: string; data: DocRecord }>>;
  set(path: string, data: DocRecord): void;
  delete(path: string): void;
}

export interface DataStore {
  get(path: string): Promise<DocRecord | null>;
  listCollection(collectionPath: string): Promise<Array<{ id: string; data: DocRecord }>>;
  set(path: string, data: DocRecord): Promise<void>;
  delete(path: string): Promise<void>;
  runTransaction<T>(fn: (tx: StoreTransaction) => Promise<T>): Promise<T>;
}

function clone<T>(value: T): T {
  return structuredClone(value);
}

function normalizePath(path: string): string {
  return path.replace(/^\/+|\/+$/g, '');
}

function parentCollection(docPath: string): string {
  const parts = normalizePath(docPath).split('/');
  parts.pop();
  return parts.join('/');
}

function docId(docPath: string): string {
  const parts = normalizePath(docPath).split('/');
  return parts[parts.length - 1] ?? '';
}

/**
 * Implementação transacional 100% em memória para testes e desenvolvimento rápido sem Java/Emulator.
 */
export class InMemoryDataStore implements DataStore {
  private docs = new Map<string, DocRecord>();

  async get(path: string): Promise<DocRecord | null> {
    const val = this.docs.get(normalizePath(path));
    return val ? clone(val) : null;
  }

  async listCollection(collectionPath: string): Promise<Array<{ id: string; data: DocRecord }>> {
    const prefix = normalizePath(collectionPath);
    const out: Array<{ id: string; data: DocRecord }> = [];
    for (const [k, v] of this.docs.entries()) {
      if (parentCollection(k) === prefix) {
        out.push({ id: docId(k), data: clone(v) });
      }
    }
    return out;
  }

  async set(path: string, data: DocRecord): Promise<void> {
    this.docs.set(normalizePath(path), clone(data));
  }

  async delete(path: string): Promise<void> {
    this.docs.delete(normalizePath(path));
  }

  async runTransaction<T>(fn: (tx: StoreTransaction) => Promise<T>): Promise<T> {
    const staging = new Map(this.docs);
    const tx: StoreTransaction = {
      get: async (path: string) => {
        const val = staging.get(normalizePath(path));
        return val ? clone(val) : null;
      },
      listCollection: async (collectionPath: string) => {
        const prefix = normalizePath(collectionPath);
        const out: Array<{ id: string; data: DocRecord }> = [];
        for (const [k, v] of staging.entries()) {
          if (parentCollection(k) === prefix) {
            out.push({ id: docId(k), data: clone(v) });
          }
        }
        return out;
      },
      set: (path: string, data: DocRecord) => {
        staging.set(normalizePath(path), clone(data));
      },
      delete: (path: string) => {
        staging.delete(normalizePath(path));
      },
    };

    const result = await fn(tx);
    this.docs = staging;
    return result;
  }
}

/**
 * Implementação sobre Cloud Firestore Admin SDK (funciona em produção e no Firebase Emulator).
 */
export class FirestoreDataStore implements DataStore {
  constructor(private readonly db: Firestore) {}

  async get(path: string): Promise<DocRecord | null> {
    const snap = await this.db.doc(normalizePath(path)).get();
    return snap.exists ? (snap.data() as DocRecord) : null;
  }

  async listCollection(collectionPath: string): Promise<Array<{ id: string; data: DocRecord }>> {
    const snap = await this.db.collection(normalizePath(collectionPath)).get();
    return snap.docs.map((d) => ({ id: d.id, data: d.data() as DocRecord }));
  }

  async set(path: string, data: DocRecord): Promise<void> {
    await this.db.doc(normalizePath(path)).set(data);
  }

  async delete(path: string): Promise<void> {
    await this.db.doc(normalizePath(path)).delete();
  }

  async runTransaction<T>(fn: (tx: StoreTransaction) => Promise<T>): Promise<T> {
    return this.db.runTransaction(async (fsTx) => {
      const readsCache = new Map<string, DocRecord | null>();
      const pendingWrites: Array<() => void> = [];

      const tx: StoreTransaction = {
        get: async (path: string) => {
          const clean = normalizePath(path);
          if (readsCache.has(clean)) {
            const cached = readsCache.get(clean);
            return cached ? clone(cached) : null;
          }
          const snap = await fsTx.get(this.db.doc(clean));
          const val = snap.exists ? (snap.data() as DocRecord) : null;
          readsCache.set(clean, val);
          return val ? clone(val) : null;
        },
        listCollection: async (collectionPath: string) => {
          const clean = normalizePath(collectionPath);
          const snap = await fsTx.get(this.db.collection(clean));
          const items: Array<{ id: string; data: DocRecord }> = [];
          for (const d of snap.docs) {
            const data = d.data() as DocRecord;
            readsCache.set(`${clean}/${d.id}`, data);
            items.push({ id: d.id, data: clone(data) });
          }
          return items;
        },
        set: (path: string, data: DocRecord) => {
          const clean = normalizePath(path);
          const copy = clone(data);
          readsCache.set(clean, copy);
          pendingWrites.push(() => fsTx.set(this.db.doc(clean), copy));
        },
        delete: (path: string) => {
          const clean = normalizePath(path);
          readsCache.set(clean, null);
          pendingWrites.push(() => fsTx.delete(this.db.doc(clean)));
        },
      };

      const result = await fn(tx);
      for (const write of pendingWrites) {
        write();
      }
      return result;
    });
  }
}
