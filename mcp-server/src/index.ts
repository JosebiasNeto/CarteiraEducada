import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { onRequest } from 'firebase-functions/v2/https';
import Stripe from 'stripe';
import { createBillingRouter } from './billing/http.js';
import { PaymentLedger } from './billing/payments.js';
import { MutationEngine } from './engine/mutation_engine.js';
import { KmsKeyWrapper, UserKeyRing } from './crypto/key_ring.js';
import { EncryptedDataStore } from './engine/encrypted_store.js';
import { DataStore, FirestoreDataStore } from './engine/store.js';
import { createMcpExpressApp } from './http/app.js';
import { OAuthService } from './oauth/oauth_service.js';

if (getApps().length === 0) {
  initializeApp();
}

const firestore = getFirestore();
const auth = getAuth();
const store = new FirestoreDataStore(firestore);

// Sem DATA_KEK_NAME, tudo funciona como antes, sem a criptografia por usuário.
// DATA_ENCRYPTION_WRITE só pode virar 'true' depois que o app que lê o formato novo
// estiver publicado (docs/CRIPTOGRAFIA.md).
const kekName = process.env.DATA_KEK_NAME?.trim();
const writeEncrypted = process.env.DATA_ENCRYPTION_WRITE === 'true';
if (writeEncrypted && !kekName) {
  throw new Error('DATA_ENCRYPTION_WRITE exige DATA_KEK_NAME.');
}
const keyRing = kekName ? new UserKeyRing({ store, wrapper: new KmsKeyWrapper(kekName) }) : null;
const dataStore: DataStore = keyRing
  ? new EncryptedDataStore({ inner: store, keyRing, writeEncrypted })
  : store;
const engine = new MutationEngine(dataStore, undefined, {
  meterUsage: process.env.USAGE_METERING === 'true',
  enforcePlan: process.env.PLAN_ENFORCEMENT === 'true',
});
const oauth = new OAuthService(store, {
  firebaseAuth: auth,
  allowDevAuth: process.env.ALLOW_DEV_AUTH === 'true',
});

const publicBaseUrl = process.env.MCP_PUBLIC_BASE_URL ?? 'https://carteiraeducada.web.app';
const stripeSecretKey = process.env.STRIPE_SECRET_KEY?.trim() || '';
const stripeWebhookSecret = process.env.STRIPE_WEBHOOK_SECRET?.trim() || '';
const isTestKey = stripeSecretKey.startsWith('sk_test_') || stripeSecretKey.startsWith('rk_test_');
const blockedTestInCloud =
  Boolean(process.env.K_SERVICE) && isTestKey && process.env.BILLING_ALLOW_TEST_MODE !== 'true';
const billingActive = Boolean(stripeSecretKey && stripeWebhookSecret && !blockedTestInCloud);

const ledger = new PaymentLedger(store);
const billingRouter = createBillingRouter({
  stripe: billingActive ? new Stripe(stripeSecretKey) : null,
  webhookSecret: billingActive ? stripeWebhookSecret : null,
  ledger,
  verifyIdToken: async (token) => (await auth.verifyIdToken(token, true)).uid,
  publicBaseUrl,
  testMode: billingActive && isTestKey,
});

const expressApp = createMcpExpressApp({
  engine,
  oauth,
  publicBaseUrl,
  allowDevAuth: process.env.ALLOW_DEV_AUTH === 'true',
  firebaseWebConfig: {
    apiKey: 'AIzaSyCrS49zjUKKFADieuezPek7gUcsLQprok0',
    authDomain: 'carteiraeducada.firebaseapp.com',
    projectId: 'carteiraeducada',
    appId: '1:473273191234:web:caaea557d79ae99485d6db',
  },
  billingRouter,
});

export const mcpApi = onRequest({ region: 'southamerica-east1', cors: true }, expressApp);

export const previewUndoMutation = onCall({ region: 'southamerica-east1' }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Faça login para visualizar o desfazer.');
  }
  const mutationId = String(request.data?.mutationId ?? '');
  const reportId = request.data?.reportId ? String(request.data.reportId) : undefined;
  if (!mutationId) {
    throw new HttpsError('invalid-argument', 'mutationId é obrigatório.');
  }
  try {
    const cascade = await engine.previewUndo(uid, reportId, mutationId);
    return { cascade };
  } catch (err) {
    throw new HttpsError('failed-precondition', (err as Error).message);
  }
});

export const undoMutation = onCall({ region: 'southamerica-east1' }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Faça login para desfazer ações da IA.');
  }
  const mutationId = String(request.data?.mutationId ?? '');
  const reportId = request.data?.reportId ? String(request.data.reportId) : undefined;
  if (!mutationId) {
    throw new HttpsError('invalid-argument', 'mutationId é obrigatório.');
  }
  try {
    const undone = await engine.undoMutation(uid, reportId, mutationId);
    return { undone };
  } catch (err) {
    throw new HttpsError('failed-precondition', (err as Error).message);
  }
});

/** Entrega ao app a chave que abre os dados da própria pessoa autenticada. */
export const getDataKey = onCall({ region: 'southamerica-east1' }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Faça login para abrir seus dados.');
  }
  if (!keyRing) return { v: 1, key: null };
  try {
    const keys = writeEncrypted ? await keyRing.getOrCreate(uid) : await keyRing.getExisting(uid);
    return { v: 1, key: keys ? keys.encKey.toString('base64') : null };
  } catch {
    throw new HttpsError('unavailable', 'Não foi possível obter sua chave agora. Tente de novo.');
  }
});

export const deleteAccount = onCall({ region: 'southamerica-east1' }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Faça login para excluir sua conta.');
  }
  // Primeiro as conexões, para nenhuma IA gravar durante a exclusão.
  for (const colName of ['oauthCodes', 'oauthTokens']) {
    const snap = await firestore.collection(colName).where('uid', '==', uid).get();
    for (const doc of snap.docs) {
      await doc.ref.delete();
    }
  }
  // Desvincula o usuário dos registros de pagamento, preservando os dados fiscais mínimos.
  const paymentsSnap = await firestore
    .collection('billingPayments')
    .where('uid', '==', uid)
    .get();
  for (const doc of paymentsSnap.docs) {
    await doc.ref.update({ uid: null });
  }
  await firestore.recursiveDelete(firestore.doc(`users/${uid}`));
  await firestore.doc(UserKeyRing.path(uid)).delete();
  keyRing?.evict(uid);
  try {
    await auth.deleteUser(uid);
  } catch (err) {
    if ((err as { code?: string }).code !== 'auth/user-not-found') {
      throw err;
    }
  }
  return { deleted: true };
});
