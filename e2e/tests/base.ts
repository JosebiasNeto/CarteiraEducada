import { randomBytes } from 'node:crypto';
import { type Page, type Route, test as base, expect } from '@playwright/test';

export { expect };

export const BASE_URL = (process.env.BASE_URL || 'http://127.0.0.1:8787').replace(/\/+$/, '');
export const STRIPE_URL = (process.env.E2E_STRIPE_URL || 'http://127.0.0.1:8788').replace(/\/+$/, '');
const AUTH_EMU = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const DB_EMU = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
const PROJECT_ID = process.env.GCLOUD_PROJECT || 'carteiraeducada';
const API_KEY = 'AIzaSyCrS49zjUKKFADieuezPek7gUcsLQprok0';
const RAIZ_DOCS = `http://${DB_EMU}/v1/projects/${PROJECT_ID}/databases/(default)/documents`;

const HOSTS_EXTERNOS_PERMITIDOS = new Set([
  'www.gstatic.com',
  'fonts.googleapis.com',
  'fonts.gstatic.com',
]);

export interface ContaE2e {
  uid: string;
  email: string;
  senha: string;
  idToken: string;
}

export interface ValorFirestore {
  nullValue?: null;
  booleanValue?: boolean;
  integerValue?: string;
  doubleValue?: number;
  stringValue?: string;
  timestampValue?: string;
}

export interface DocumentoFirestore {
  name: string;
  fields?: Record<string, ValorFirestore>;
}

export const test = base.extend({
  page: async ({ page }, use) => {
    // Bloqueia hosts externos desconhecidos (registrado primeiro: as rotas abaixo têm prioridade).
    await page.route('**/*', (rota) => {
      const url = new URL(rota.request().url());
      if (url.protocol === 'data:' || url.protocol === 'blob:') {
        return rota.continue();
      }
      const host = url.hostname.toLowerCase();
      if (host === '127.0.0.1' || host === 'localhost' || HOSTS_EXTERNOS_PERMITIDOS.has(host)) {
        return rota.continue();
      }
      return rota.abort('blockedbyclient');
    });

    // continue() não aceita trocar https por http; por isso busca no emulador e devolve a resposta.
    const redirecionarParaEmulador = async (rota: Route) => {
      const u = new URL(rota.request().url());
      const response = await rota.fetch({ url: `http://${AUTH_EMU}/${u.host}${u.pathname}${u.search}` });
      return rota.fulfill({ response });
    };
    await page.route('https://identitytoolkit.googleapis.com/**', redirecionarParaEmulador);
    await page.route('https://securetoken.googleapis.com/**', redirecionarParaEmulador);

    await use(page);
  },
});

async function anexarTela(page: Page, titulo: string): Promise<void> {
  if (page.isClosed()) return;
  const png = await page.screenshot().catch(() => null);
  if (png) await test.info().attach(titulo, { body: png, contentType: 'image/png' });
}

/** Roda um passo do teste e anexa um screenshot PNG ao fim (inclusive se falhar). */
export async function passo<T>(page: Page, titulo: string, acao: () => Promise<T>): Promise<T> {
  return test.step(titulo, async () => {
    try {
      const retorno = await acao();
      await anexarTela(page, titulo);
      return retorno;
    } catch (erro) {
      await anexarTela(page, titulo);
      throw erro;
    }
  });
}

export async function criarContaEmulador(): Promise<ContaE2e> {
  const hex = randomBytes(6).toString('hex');
  const email = `e2e+${hex}@example.com`;
  const senha = `SenhaE2e!${hex}`;
  const res = await fetch(
    `http://${AUTH_EMU}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ email, password: senha, returnSecureToken: true }),
    },
  );
  const body = (await res.json()) as {
    localId?: string;
    idToken?: string;
    error?: { message?: string };
  };
  if (!res.ok || !body.localId || !body.idToken) {
    throw new Error(`Falha ao criar conta no emulador: ${body.error?.message ?? res.status}`);
  }
  return { uid: body.localId, email, senha, idToken: body.idToken };
}

export async function lerDocAdmin(caminho: string): Promise<DocumentoFirestore | null> {
  const res = await fetch(`${RAIZ_DOCS}/${caminho}`, {
    headers: { authorization: 'Bearer owner' },
  });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`lerDocAdmin ${caminho}: ${res.status} ${await res.text()}`);
  return (await res.json()) as DocumentoFirestore;
}

export async function listarColAdmin(colecao: string): Promise<DocumentoFirestore[]> {
  const res = await fetch(`${RAIZ_DOCS}/${colecao}?pageSize=100`, {
    headers: { authorization: 'Bearer owner' },
  });
  if (res.status === 404) return [];
  if (!res.ok) throw new Error(`listarColAdmin ${colecao}: ${res.status} ${await res.text()}`);
  const body = (await res.json()) as { documents?: DocumentoFirestore[] };
  return body.documents ?? [];
}
