import { randomBytes } from 'node:crypto';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import express, { type Request, type Response } from 'express';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import Stripe from 'stripe';
import { createBillingRouter } from '../src/billing/http.js';
import { PaymentLedger } from '../src/billing/payments.js';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { FirestoreDataStore } from '../src/engine/store.js';
import { createMcpExpressApp } from '../src/http/app.js';
import { OAuthService } from '../src/oauth/oauth_service.js';

if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  console.error(
    'Erro: FIRESTORE_EMULATOR_HOST e FIREBASE_AUTH_EMULATOR_HOST precisam estar definidos.',
  );
  process.exit(1);
}

const MCP_PORT = Number(process.env.E2E_MCP_PORT ?? 8787);
const STRIPE_PORT = Number(process.env.E2E_STRIPE_PORT ?? 8788);
const PUBLIC_BASE_URL = (process.env.MCP_PUBLIC_BASE_URL ?? `http://127.0.0.1:${MCP_PORT}`).replace(
  /\/+$/,
  '',
);
const WEBHOOK_SECRET = process.env.E2E_STRIPE_WEBHOOK_SECRET ?? 'whsec_ficticia_e2e';
const PROJECT_ID = process.env.GCLOUD_PROJECT ?? 'carteiraeducada';

const __dirname = dirname(fileURLToPath(import.meta.url));
const SITE_DIR = resolve(__dirname, '../../site');

interface FakeSession {
  id: string;
  mode: string;
  currency: string;
  amountTotal: number;
  clientReferenceId: string;
  metadata: Record<string, string>;
  successUrl: string;
  cancelUrl: string;
  paymentIntentId: string;
  chargeId: string;
  paid: boolean;
}

function asRecord(value: unknown): Record<string, unknown> {
  return value && typeof value === 'object' ? (value as Record<string, unknown>) : {};
}

function readLineItems(body: Record<string, unknown>): { currency: string; amountTotal: number } {
  const raw = body.line_items;
  const items = Array.isArray(raw)
    ? raw
    : raw && typeof raw === 'object'
      ? Object.values(raw as Record<string, unknown>)
      : [];
  let currency = 'brl';
  let amountTotal = 0;
  for (const item of items) {
    const it = asRecord(item);
    const qty = Number(it.quantity ?? 1) || 1;
    const price = asRecord(it.price_data);
    if (typeof price.currency === 'string' && price.currency) {
      currency = price.currency.toLowerCase();
    }
    const unit = Number(price.unit_amount ?? 0);
    if (Number.isFinite(unit)) amountTotal += unit * qty;
  }
  return { currency, amountTotal };
}

function readMetadata(value: unknown): Record<string, string> {
  const out: Record<string, string> = {};
  for (const [k, v] of Object.entries(asRecord(value))) {
    if (v !== undefined && v !== null) out[k] = String(v);
  }
  return out;
}

function escapeHtml(text: string): string {
  return text
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function formatCents(cents: number): string {
  const reais = Math.floor(cents / 100);
  const rem = String(cents % 100).padStart(2, '0');
  return `R$ ${reais.toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.')},${rem}`;
}

function serializeSession(s: FakeSession, expandPaymentIntent: boolean) {
  return {
    id: s.id,
    object: 'checkout.session',
    mode: s.mode,
    livemode: false,
    payment_status: s.paid ? 'paid' : 'unpaid',
    status: s.paid ? 'complete' : 'open',
    currency: s.currency,
    amount_total: s.amountTotal,
    client_reference_id: s.clientReferenceId,
    metadata: s.metadata,
    success_url: s.successUrl,
    cancel_url: s.cancelUrl,
    url: `http://127.0.0.1:${STRIPE_PORT}/pagar/${s.id}`,
    payment_intent: expandPaymentIntent
      ? {
          id: s.paymentIntentId,
          object: 'payment_intent',
          status: s.paid ? 'succeeded' : 'requires_payment_method',
          latest_charge: {
            id: s.chargeId,
            object: 'charge',
            paid: s.paid,
            refunded: false,
            disputed: false,
            payment_intent: s.paymentIntentId,
          },
        }
      : s.paymentIntentId,
  };
}

if (getApps().length === 0) {
  initializeApp({ projectId: PROJECT_ID });
}

const firestore = getFirestore();
const auth = getAuth();
const store = new FirestoreDataStore(firestore);
const engine = new MutationEngine(store);
const oauth = new OAuthService(store, { firebaseAuth: auth, allowDevAuth: false });
const ledger = new PaymentLedger(store);

const stripe = new Stripe('sk_test_ficticia', {
  host: '127.0.0.1',
  port: STRIPE_PORT,
  protocol: 'http',
});

const billingRouter = createBillingRouter({
  stripe,
  webhookSecret: WEBHOOK_SECRET,
  ledger,
  verifyIdToken: async (token) => (await auth.verifyIdToken(token, true)).uid,
  publicBaseUrl: PUBLIC_BASE_URL,
  testMode: true,
});

const mcpApp = createMcpExpressApp({
  engine,
  oauth,
  publicBaseUrl: PUBLIC_BASE_URL,
  allowDevAuth: false,
  firebaseWebConfig: {
    apiKey: 'AIzaSyCrS49zjUKKFADieuezPek7gUcsLQprok0',
    authDomain: 'carteiraeducada.firebaseapp.com',
    projectId: 'carteiraeducada',
    appId: '1:473273191234:web:caaea557d79ae99485d6db',
  },
  billingRouter,
});
mcpApp.use(express.static(SITE_DIR));

// Stripe de mentira no mesmo processo para testar o fluxo de pagamento localmente.
const sessions = new Map<string, FakeSession>();
let ultimoWebhook: { payload: string; sig: string } | null = null;

const fakeStripe = express();
fakeStripe.use(express.urlencoded({ extended: true }));
fakeStripe.use(express.json());

fakeStripe.post('/v1/checkout/sessions', (req: Request, res: Response) => {
  const body = asRecord(req.body);
  const { currency, amountTotal } = readLineItems(body);
  const suffix = randomBytes(6).toString('hex');
  const session: FakeSession = {
    id: `cs_test_${suffix}`,
    mode: String(body.mode ?? 'payment'),
    currency,
    amountTotal,
    clientReferenceId: String(body.client_reference_id ?? ''),
    metadata: readMetadata(body.metadata),
    successUrl: String(body.success_url ?? `${PUBLIC_BASE_URL}/assinar.html?status=sucesso`),
    cancelUrl: String(body.cancel_url ?? `${PUBLIC_BASE_URL}/assinar.html?status=cancelado`),
    paymentIntentId: `pi_test_${suffix}`,
    chargeId: `ch_test_${suffix}`,
    paid: false,
  };
  sessions.set(session.id, session);
  res.json(serializeSession(session, false));
});

fakeStripe.get('/v1/checkout/sessions/:id', (req: Request, res: Response) => {
  const session = sessions.get(String(req.params.id));
  if (!session) {
    res.status(404).json({ error: { message: 'Sessão não encontrada.' } });
    return;
  }
  res.json(serializeSession(session, true));
});

fakeStripe.get('/pagar/:id', (req: Request, res: Response) => {
  const session = sessions.get(String(req.params.id));
  if (!session) {
    res.status(404).type('text').send('Sessão não encontrada.');
    return;
  }
  res.type('html').send(`<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><title>Pagamento de teste</title></head>
<body style="font:16px/1.5 system-ui,sans-serif;max-width:480px;margin:3rem auto;padding:0 1rem">
  <h1>Pagamento de teste</h1>
  <p>Valor fictício: <strong>${escapeHtml(formatCents(session.amountTotal))}</strong></p>
  <form method="post" action="/pagar/${escapeHtml(session.id)}/confirmar">
    <button type="submit" style="padding:.6rem 1.2rem;font:inherit;font-weight:600;cursor:pointer">Pagar</button>
  </form>
  <p><a href="${escapeHtml(session.cancelUrl)}">Cancelar</a></p>
</body></html>`);
});

fakeStripe.post('/pagar/:id/confirmar', async (req: Request, res: Response) => {
  const session = sessions.get(String(req.params.id));
  if (!session) {
    res.status(404).type('text').send('Sessão não encontrada.');
    return;
  }
  session.paid = true;
  const payload = JSON.stringify({
    id: `evt_test_${randomBytes(6).toString('hex')}`,
    object: 'event',
    type: 'checkout.session.completed',
    livemode: false,
    data: {
      object: {
        id: session.id,
        object: 'checkout.session',
        mode: session.mode,
        payment_status: 'paid',
        metadata: session.metadata,
        payment_intent: session.paymentIntentId,
      },
    },
  });
  const sig = stripe.webhooks.generateTestHeaderString({
    payload,
    secret: WEBHOOK_SECRET,
  });
  ultimoWebhook = { payload, sig };

  try {
    const hookRes = await fetch(`${PUBLIC_BASE_URL}/billing/webhook`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'stripe-signature': sig,
      },
      body: payload,
    });
    if (!hookRes.ok) {
      res.status(502).type('text').send(`Webhook falhou (${hookRes.status}).`);
      return;
    }
    res.redirect(303, session.successUrl);
  } catch (err) {
    res.status(502).type('text').send(`Erro ao enviar webhook: ${(err as Error).message}`);
  }
});

fakeStripe.get('/e2e/ultimo-webhook', (_req: Request, res: Response) => {
  if (!ultimoWebhook) {
    res.status(404).json({ error: 'nenhum_webhook' });
    return;
  }
  res.json(ultimoWebhook);
});

const stripeServer = fakeStripe.listen(STRIPE_PORT, '127.0.0.1', () => {
  console.log(`[e2e] Stripe fictício em http://127.0.0.1:${STRIPE_PORT}`);
});
const mcpServer = mcpApp.listen(MCP_PORT, '127.0.0.1', () => {
  console.log(`[e2e] Servidor MCP + site em ${PUBLIC_BASE_URL}`);
});

function encerrar() {
  stripeServer.close();
  mcpServer.close();
  process.exit(0);
}
process.on('SIGINT', encerrar);
process.on('SIGTERM', encerrar);
