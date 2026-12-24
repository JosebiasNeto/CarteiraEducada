import { isDeepStrictEqual } from 'node:util';
import { pathToFileURL } from 'node:url';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { KmsKeyWrapper, UserKeyRing } from '../crypto/key_ring.js';
import { EncryptedDataStore } from '../engine/encrypted_store.js';
import { DataStore, FirestoreDataStore } from '../engine/store.js';

const REPORT_COLLECTIONS = [
  'settings',
  'cards',
  'recurring',
  'annual',
  'investmentMoves',
  'investmentSnapshots',
  'insights',
  'questions',
  'mutations',
];

/** Só contagens: o relatório da migração nunca mostra conteúdo. */
export interface MigrationResult {
  plain: number;
  alreadyEncrypted: number;
  migrated: number;
}

/**
 * Regrava criptografados os documentos em claro de um usuário. Pode ser repetida
 * ou retomada: o que já está criptografado é pulado.
 */
export async function migrateUser(params: {
  rawStore: DataStore;
  encryptedStore: DataStore;
  uid: string;
  apply: boolean;
}): Promise<MigrationResult> {
  const { rawStore, encryptedStore, uid, apply } = params;
  const result: MigrationResult = { plain: 0, alreadyEncrypted: 0, migrated: 0 };

  const migrateDoc = async (path: string, raw: Record<string, unknown>) => {
    if ('enc' in raw) {
      result.alreadyEncrypted += 1;
      return;
    }
    result.plain += 1;
    if (!apply) return;
    // Relê dentro da transação: a IA pode ter gravado desde a listagem.
    const written = await encryptedStore.runTransaction(async (tx) => {
      const current = await tx.get(path);
      if (current) tx.set(path, current);
      return current;
    });
    if (!written) return;
    const after = await encryptedStore.get(path);
    // O JSON descarta campos `undefined`, que o Firestore também não guarda.
    const expected: unknown = JSON.parse(JSON.stringify(written));
    if (after && !isDeepStrictEqual(after, expected) && after.updatedAt === written.updatedAt) {
      throw new Error('Conferência falhou: o dado relido difere do original.');
    }
    result.migrated += 1;
  };

  const migrateCollection = async (collection: string) => {
    for (const row of await rawStore.listCollection(collection)) {
      await migrateDoc(`${collection}/${row.id}`, row.data);
    }
  };

  const reports = `users/${uid}/reports`;
  for (const report of await rawStore.listCollection(reports)) {
    const base = `${reports}/${report.id}`;
    for (const name of REPORT_COLLECTIONS) await migrateCollection(`${base}/${name}`);
    for (const month of await rawStore.listCollection(`${base}/months`)) {
      await migrateCollection(`${base}/months/${month.id}/entries`);
    }
    await migrateDoc(base, report.data);
  }

  const prefsPath = `users/${uid}/preferences/ui`;
  const prefs = await rawStore.get(prefsPath);
  const colorKeys = [prefs?.cardColors, prefs?.categoryColors].flatMap((m) =>
    Object.keys((m as Record<string, unknown> | undefined) ?? {}),
  );
  if (colorKeys.some((k) => !k.startsWith('enc1:'))) {
    result.plain += 1;
    if (apply) {
      const open = await encryptedStore.get(prefsPath);
      if (open) await encryptedStore.set(prefsPath, open);
      result.migrated += 1;
    }
  }
  return result;
}

async function main(argv: string[]): Promise<void> {
  const uid = argv.find((a) => a.startsWith('--uid='))?.slice('--uid='.length);
  const all = argv.includes('--all');
  const apply = argv.includes('--apply');
  if (Boolean(uid) === all) throw new Error('Informe --uid=<uid> ou --all (apenas um).');
  if (apply && !argv.includes('--backup-confirmed')) {
    throw new Error('Para gravar, faça antes a cópia de segurança e use --backup-confirmed.');
  }
  const kekName = process.env.DATA_KEK_NAME;
  if (!kekName) throw new Error('Defina DATA_KEK_NAME.');

  if (getApps().length === 0) initializeApp();
  const firestore = getFirestore();
  const rawStore = new FirestoreDataStore(firestore);
  const encryptedStore = new EncryptedDataStore({
    inner: rawStore,
    keyRing: new UserKeyRing({ store: rawStore, wrapper: new KmsKeyWrapper(kekName) }),
    writeEncrypted: true,
  });
  // listDocuments inclui usuários que só têm subcoleções.
  const uids = uid ? [uid] : (await firestore.collection('users').listDocuments()).map((d) => d.id);

  const total: MigrationResult = { plain: 0, alreadyEncrypted: 0, migrated: 0 };
  for (const id of uids) {
    const r = await migrateUser({ rawStore, encryptedStore, uid: id, apply });
    total.plain += r.plain;
    total.alreadyEncrypted += r.alreadyEncrypted;
    total.migrated += r.migrated;
  }
  console.log(
    `${apply ? 'Migração' : 'Simulação (nada foi gravado)'}: ${uids.length} usuário(s), ` +
      `${total.plain} em claro, ${total.alreadyEncrypted} já criptografados, ${total.migrated} migrados.`,
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main(process.argv.slice(2)).catch((err: Error) => {
    console.error(err.message);
    process.exitCode = 1;
  });
}
