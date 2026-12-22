import { createCipheriv, createDecipheriv, randomBytes } from 'node:crypto';
import { GoogleAuth } from 'google-auth-library';
import type { DataStore } from '../engine/store.js';
import { deriveUserKeys, KEY_BYTES, UserKeys } from './envelope.js';

/** Tranca e destranca a chave de cada usuário com a chave mestra. */
export interface KeyWrapper {
  wrap(dek: Buffer, aad: string): Promise<string>;
  unwrap(wrapped: string, aad: string): Promise<Buffer>;
}

/** Chave mestra no Cloud KMS: ela nunca sai do cofre do Google. */
export class KmsKeyWrapper implements KeyWrapper {
  private readonly auth = new GoogleAuth({
    scopes: ['https://www.googleapis.com/auth/cloudkms'],
  });

  constructor(private readonly kekName: string) {
    if (!/^projects\/[^/]+\/locations\/[^/]+\/keyRings\/[^/]+\/cryptoKeys\/[^/]+$/.test(kekName)) {
      throw new Error('DATA_KEK_NAME inválido.');
    }
  }

  private async call(
    action: 'encrypt' | 'decrypt',
    data: Record<string, string>,
  ): Promise<{ ciphertext?: string; plaintext?: string }> {
    try {
      const client = await this.auth.getClient();
      const res = await client.request<{ ciphertext?: string; plaintext?: string }>({
        url: `https://cloudkms.googleapis.com/v1/${this.kekName}:${action}`,
        method: 'POST',
        data,
        timeout: 10_000,
      });
      return res.data;
    } catch (err) {
      // O erro original traz o corpo da requisição, que no encrypt contém a chave.
      const status = (err as { response?: { status?: number } }).response?.status;
      throw new Error(`Falha no cofre de chaves (${action}, ${status ?? 'sem resposta'}).`);
    }
  }

  async wrap(dek: Buffer, aad: string): Promise<string> {
    const { ciphertext } = await this.call('encrypt', {
      plaintext: dek.toString('base64'),
      additionalAuthenticatedData: Buffer.from(aad, 'utf8').toString('base64'),
    });
    if (!ciphertext) throw new Error('Resposta inválida do cofre de chaves.');
    return ciphertext;
  }

  async unwrap(wrapped: string, aad: string): Promise<Buffer> {
    const { plaintext } = await this.call('decrypt', {
      ciphertext: wrapped,
      additionalAuthenticatedData: Buffer.from(aad, 'utf8').toString('base64'),
    });
    if (!plaintext) throw new Error('Resposta inválida do cofre de chaves.');
    return Buffer.from(plaintext, 'base64');
  }
}

/** Só para testes e desenvolvimento local, sem Google Cloud. */
export class LocalKeyWrapper implements KeyWrapper {
  constructor(private readonly kek: Buffer) {}

  async wrap(dek: Buffer, aad: string): Promise<string> {
    const nonce = randomBytes(12);
    const cipher = createCipheriv('aes-256-gcm', this.kek, nonce);
    cipher.setAAD(Buffer.from(aad, 'utf8'));
    return Buffer.concat([nonce, cipher.update(dek), cipher.final(), cipher.getAuthTag()]).toString(
      'base64',
    );
  }

  async unwrap(wrapped: string, aad: string): Promise<Buffer> {
    const buf = Buffer.from(wrapped, 'base64');
    const decipher = createDecipheriv('aes-256-gcm', this.kek, buf.subarray(0, 12));
    decipher.setAAD(Buffer.from(aad, 'utf8'));
    decipher.setAuthTag(buf.subarray(buf.length - 16));
    return Buffer.concat([decipher.update(buf.subarray(12, buf.length - 16)), decipher.final()]);
  }
}

interface CacheItem {
  keys: UserKeys;
  expiresAt: number;
}

const MAX_CACHED_USERS = 500;

/** Cria, guarda (trancada) e abre a chave de cada usuário. */
export class UserKeyRing {
  private readonly cache = new Map<string, CacheItem>();
  private readonly inFlight = new Map<string, Promise<UserKeys | null>>();
  private readonly store: DataStore;
  private readonly wrapper: KeyWrapper;
  private readonly ttlMs: number;
  private readonly now: () => number;

  constructor(params: {
    store: DataStore;
    wrapper: KeyWrapper;
    ttlMs?: number;
    now?: () => number;
  }) {
    this.store = params.store;
    this.wrapper = params.wrapper;
    this.ttlMs = params.ttlMs ?? 10 * 60 * 1000;
    this.now = params.now ?? Date.now;
  }

  static path(uid: string): string {
    return `userKeys/${uid}`;
  }

  async getOrCreate(uid: string): Promise<UserKeys> {
    const existing = await this.getExisting(uid);
    if (existing) return existing;
    const dek = randomBytes(KEY_BYTES);
    const wrappedDek = await this.wrapper.wrap(dek, this.aad(uid));
    const created = await this.store.createIfAbsent(UserKeyRing.path(uid), {
      v: 1,
      wrappedDek,
      createdAt: new Date(this.now()).toISOString(),
    });
    if (created) return this.remember(uid, deriveUserKeys(dek));
    // Outra requisição criou primeiro: vale a chave dela.
    const winner = await this.getExisting(uid);
    if (!winner) throw new Error('Chave do usuário indisponível.');
    return winner;
  }

  /** `null` só quando o usuário não tem chave. Falha ao abrir é sempre erro. */
  async getExisting(uid: string): Promise<UserKeys | null> {
    const hit = this.cache.get(uid);
    if (hit && hit.expiresAt > this.now()) return hit.keys;
    const running = this.inFlight.get(uid);
    if (running) return running;
    const load = this.load(uid).finally(() => {
      if (this.inFlight.get(uid) === load) this.inFlight.delete(uid);
    });
    this.inFlight.set(uid, load);
    return load;
  }

  evict(uid: string): void {
    this.cache.delete(uid);
    this.inFlight.delete(uid);
  }

  private async load(uid: string): Promise<UserKeys | null> {
    const doc = await this.store.get(UserKeyRing.path(uid));
    if (!doc) return null;
    if (doc.v !== 1 || typeof doc.wrappedDek !== 'string') {
      throw new Error('Registro de chave do usuário inválido.');
    }
    return this.remember(uid, deriveUserKeys(await this.wrapper.unwrap(doc.wrappedDek, this.aad(uid))));
  }

  private aad(uid: string): string {
    return `ce1|dek|${uid}`;
  }

  private remember(uid: string, keys: UserKeys): UserKeys {
    this.cache.delete(uid);
    if (this.cache.size >= MAX_CACHED_USERS) {
      const oldest = this.cache.keys().next().value;
      if (oldest !== undefined) this.cache.delete(oldest);
    }
    this.cache.set(uid, { keys, expiresAt: this.now() + this.ttlMs });
    return keys;
  }
}
