import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { MutationEngine } from './engine/mutation_engine.js';
import { DataStore, FirestoreDataStore, InMemoryDataStore } from './engine/store.js';
import { createCarteiraMcpServer } from './mcp/server.js';

const uid = process.env.MCP_DEV_UID ?? 'demo-user';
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
const server = createCarteiraMcpServer({ engine, uid, clientName: 'Stdio Local' });
const transport = new StdioServerTransport();

await server.connect(transport);
