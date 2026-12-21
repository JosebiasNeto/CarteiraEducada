import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { onRequest } from 'firebase-functions/v2/https';
import { MutationEngine } from './engine/mutation_engine.js';
import { FirestoreDataStore } from './engine/store.js';
import { createMcpExpressApp } from './http/app.js';
import { OAuthService } from './oauth/oauth_service.js';

if (getApps().length === 0) {
  initializeApp();
}

const firestore = getFirestore();
const auth = getAuth();
const store = new FirestoreDataStore(firestore);
const engine = new MutationEngine(store);
const oauth = new OAuthService(store, {
  firebaseAuth: auth,
  allowDevAuth: process.env.ALLOW_DEV_AUTH === 'true',
});

const expressApp = createMcpExpressApp({
  engine,
  oauth,
  publicBaseUrl: process.env.MCP_PUBLIC_BASE_URL ?? 'https://carteiraeducada.web.app',
  allowDevAuth: process.env.ALLOW_DEV_AUTH === 'true',
  firebaseWebConfig: {
    apiKey: 'AIzaSyCrS49zjUKKFADieuezPek7gUcsLQprok0',
    authDomain: 'carteiraeducada.firebaseapp.com',
    projectId: 'carteiraeducada',
    appId: '1:473273191234:web:caaea557d79ae99485d6db',
  },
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

export const deleteAccount = onCall({ region: 'southamerica-east1' }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Faça login para excluir sua conta.');
  }
  await firestore.recursiveDelete(firestore.doc(`users/${uid}`));
  for (const colName of ['oauthCodes', 'oauthTokens']) {
    const snap = await firestore.collection(colName).where('uid', '==', uid).get();
    for (const doc of snap.docs) {
      await doc.ref.delete();
    }
  }
  try {
    await auth.deleteUser(uid);
  } catch (err) {
    if ((err as { code?: string }).code !== 'auth/user-not-found') {
      throw err;
    }
  }
  return { deleted: true };
});
