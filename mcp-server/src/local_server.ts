import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { MutationEngine } from './engine/mutation_engine.js';
import { DataStore, FirestoreDataStore, InMemoryDataStore } from './engine/store.js';
import { createMcpExpressApp } from './http/app.js';
import { OAuthService } from './oauth/oauth_service.js';

const port = Number(process.env.PORT ?? 8787);
const useEmulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);

let store: DataStore;
if (useEmulator) {
  if (getApps().length === 0) {
    initializeApp({ projectId: process.env.GCLOUD_PROJECT ?? 'carteiraeducada' });
  }
  store = new FirestoreDataStore(getFirestore());
} else {
  store = new InMemoryDataStore();
}

const engine = new MutationEngine(store);
const oauth = new OAuthService(store, { allowDevAuth: true });
const app = createMcpExpressApp({
  engine,
  oauth,
  allowDevAuth: true,
});

app.listen(port, () => {
  console.log(
    `[carteira-educada-mcp] Servidor local rodando em http://localhost:${port}/mcp ` +
      `(${useEmulator ? 'Firestore Emulator' : 'InMemory dev store'})`,
  );
});
