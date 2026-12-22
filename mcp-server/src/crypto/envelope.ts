import {
  createCipheriv,
  createDecipheriv,
  createHmac,
  hkdfSync,
  randomBytes,
} from 'node:crypto';

/**
 * Formato v1 da criptografia por usuário. O app Flutter lê o mesmo formato
 * (`lib/data/crypto/`); os vetores comuns ficam em `test/fixtures/crypto_vectors.json`.
 */
const VERSION = 1;
const NONCE_BYTES = 12;
const TAG_BYTES = 16;
export const KEY_BYTES = 32;
const PREF_KEY_PREFIX = 'enc1:';

export type PrefColorField = 'cardColors' | 'categoryColors';

export interface UserKeys {
  /** Cifra o conteúdo. É a única chave que o app recebe. */
  encKey: Buffer;
  /** Embaralha os IDs dos documentos. Nunca sai do servidor. */
  idKey: Buffer;
}

export interface DocumentPayload {
  id: string;
  data: Record<string, unknown>;
}

/** Mensagem sempre genérica: nunca inclui conteúdo nem caminho do usuário. */
export class DecryptionError extends Error {
  constructor() {
    super('Não foi possível abrir um dado criptografado.');
    this.name = 'DecryptionError';
  }
}

export function deriveUserKeys(dek: Buffer): UserKeys {
  if (dek.length !== KEY_BYTES) throw new Error('Chave de usuário com tamanho inválido.');
  const derive = (info: string) =>
    Buffer.from(hkdfSync('sha256', dek, Buffer.alloc(0), info, KEY_BYTES));
  return { encKey: derive('ce/enc/v1'), idKey: derive('ce/id/v1') };
}

function seal(key: Buffer, aad: string, plaintext: string, nonce: Buffer): Buffer {
  const cipher = createCipheriv('aes-256-gcm', key, nonce, { authTagLength: TAG_BYTES });
  cipher.setAAD(Buffer.from(aad, 'utf8'));
  const ct = Buffer.concat([cipher.update(plaintext, 'utf8'), cipher.final()]);
  return Buffer.concat([nonce, ct, cipher.getAuthTag()]);
}

function open(key: Buffer, aad: string, sealed: Buffer): string {
  if (sealed.length < NONCE_BYTES + TAG_BYTES) throw new DecryptionError();
  try {
    const decipher = createDecipheriv('aes-256-gcm', key, sealed.subarray(0, NONCE_BYTES), {
      authTagLength: TAG_BYTES,
    });
    decipher.setAAD(Buffer.from(aad, 'utf8'));
    decipher.setAuthTag(sealed.subarray(sealed.length - TAG_BYTES));
    return Buffer.concat([
      decipher.update(sealed.subarray(NONCE_BYTES, sealed.length - TAG_BYTES)),
      decipher.final(),
    ]).toString('utf8');
  } catch {
    throw new DecryptionError();
  }
}

/** Recusa o que o JSON perderia em silêncio (Timestamp, Date, bytes, NaN). */
function assertJsonValue(value: unknown): void {
  if (value === null || value === undefined) return;
  if (typeof value === 'string' || typeof value === 'boolean') return;
  if (typeof value === 'number') {
    if (Number.isFinite(value)) return;
  } else if (Array.isArray(value)) {
    if (value.some((v) => v === undefined)) throw new Error('Lista com valor indefinido.');
    value.forEach(assertJsonValue);
    return;
  } else if (typeof value === 'object') {
    const proto = Object.getPrototypeOf(value) as unknown;
    if (proto === null || proto === Object.prototype) {
      Object.values(value).forEach(assertJsonValue);
      return;
    }
  }
  throw new Error('Documento com um tipo de valor que não pode ser criptografado.');
}

const documentAad = (docPath: string) => `ce1|${docPath}`;

export function encryptDocument(
  encKey: Buffer,
  docPath: string,
  payload: DocumentPayload,
  nonce: Buffer = randomBytes(NONCE_BYTES),
): Buffer {
  assertJsonValue(payload.data);
  const sealed = seal(encKey, documentAad(docPath), JSON.stringify(payload), nonce);
  return Buffer.concat([Buffer.from([VERSION]), sealed]);
}

export function decryptDocument(
  encKey: Buffer,
  docPath: string,
  bytes: Uint8Array,
): DocumentPayload {
  const buf = Buffer.from(bytes);
  if (buf.length === 0 || buf[0] !== VERSION) throw new DecryptionError();
  const parsed = JSON.parse(open(encKey, documentAad(docPath), buf.subarray(1))) as DocumentPayload;
  if (typeof parsed.id !== 'string' || typeof parsed.data !== 'object' || parsed.data === null) {
    throw new DecryptionError();
  }
  return parsed;
}

/** ID do documento sem o nome do item (hoje `expense-aluguel` revelaria a conta). */
export function physicalDocId(idKey: Buffer, collection: string, logicalId: string): string {
  const mac = createHmac('sha256', idKey).update(`${collection}|${logicalId}`, 'utf8').digest();
  return `x${mac.toString('base64url')}`.slice(0, 32);
}

export function isEncryptedPrefKey(key: string): boolean {
  return key.startsWith(PREF_KEY_PREFIX);
}

export function encryptPrefKey(
  encKey: Buffer,
  field: PrefColorField,
  key: string,
  nonce: Buffer = randomBytes(NONCE_BYTES),
): string {
  return PREF_KEY_PREFIX + seal(encKey, `ce1|pref|${field}`, key, nonce).toString('base64url');
}

export function decryptPrefKey(encKey: Buffer, field: PrefColorField, key: string): string {
  const sealed = Buffer.from(key.slice(PREF_KEY_PREFIX.length), 'base64url');
  return open(encKey, `ce1|pref|${field}`, sealed);
}
