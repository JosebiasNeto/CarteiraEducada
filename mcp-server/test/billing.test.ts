import { AddressInfo } from 'node:net';
import Stripe from 'stripe';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { createBillingRouter } from '../src/billing/http.js';
import { BillingPaymentDoc, PaymentLedger } from '../src/billing/payments.js';
import { PLANS } from '../src/billing/plans.js';
import {
  LAST_FREE_PERIOD_NOTICE,
  PlanRequiredError,
  UsageStatusDoc,
} from '../src/domain/usage_periods.js';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';
import { createMcpExpressApp } from '../src/http/app.js';
import { OAuthService } from '../src/oauth/oauth_service.js';

const WEBHOOK_SECRET = 'whsec_test_secret_123';
const START = '2026-12-01T12:00:00.000Z';
const ctx = { uid: 'u1', clientName: 'Claude' };
const card = { nickname: 'Nubank', lastDigits: '1234', goalCents: 100000 };

function createEngineSetup(options?: { meterUsage?: boolean; enforcePlan?: boolean }) {
  const store = new InMemoryDataStore();
  const clock = { now: START };
  const nowFn = () => new Date(clock.now);
  const engine = new MutationEngine(store, nowFn, options);
  const ledger = new PaymentLedger(store, nowFn);
  const status = async () =>
    (await store.get('users/u1/billing/status')) as UsageStatusDoc | null;
  const payment = async (id: string) =>
    (await store.get(`billingPayments/${id}`)) as BillingPaymentDoc | null;
  return { store, clock, nowFn, engine, ledger, status, payment };
}

interface TestServer {
  baseUrl: string;
  close: () => Promise<void>;
}

const openServers: TestServer[] = [];

afterEach(async () => {
  vi.restoreAllMocks();
  while (openServers.length > 0) {
    const srv = openServers.pop();
    if (srv) await srv.close();
  }
});

async function startServer(params: {
  store: InMemoryDataStore;
  engine: MutationEngine;
  ledger: PaymentLedger;
  stripe: Stripe | null;
  webhookSecret: string | null;
  testMode?: boolean;
  verifyIdToken?: (token: string) => Promise<string>;
}): Promise<TestServer> {
  const oauth = new OAuthService(params.store, { allowDevAuth: true });
  const billingRouter = createBillingRouter({
    stripe: params.stripe,
    webhookSecret: params.webhookSecret,
    ledger: params.ledger,
    verifyIdToken:
      params.verifyIdToken ??
      (async (token) => {
        if (token === 'valid-token') return 'u1';
        throw new Error('token inválido');
      }),
    publicBaseUrl: 'https://carteiraeducada.web.app',
    testMode: params.testMode,
  });
  const app = createMcpExpressApp({
    engine: params.engine,
    oauth,
    billingRouter,
  });
  const server = await new Promise<ReturnType<typeof app.listen>>((resolve) => {
    const s = app.listen(0, () => resolve(s));
  });
  const { port } = server.address() as AddressInfo;
  const handle: TestServer = {
    baseUrl: `http://127.0.0.1:${port}`,
    close: () =>
      new Promise<void>((resolve, reject) => {
        server.close((err) => (err ? reject(err) : resolve()));
      }),
  };
  openServers.push(handle);
  return handle;
}

function signWebhook(stripe: Stripe, payloadObj: Record<string, unknown>) {
  const payload = JSON.stringify(payloadObj);
  const signature = stripe.webhooks.generateTestHeaderString({
    payload,
    secret: WEBHOOK_SECRET,
  });
  return { payload, signature };
}

interface CheckoutSessionSpec {
  id?: string;
  paymentStatus: 'paid' | 'unpaid' | 'no_payment_required';
  paymentIntent?: string | { id: string; latest_charge?: { refunded?: boolean; disputed?: boolean } | string | null };
  app?: string | null;
  uid?: string;
  planId?: string;
  currency?: string;
  amountTotal?: number;
}

function buildCheckoutSession(params: CheckoutSessionSpec) {
  const metadata: Record<string, string> = {
    uid: params.uid ?? 'u1',
    planId: params.planId ?? 'month',
  };
  if (params.app === undefined) {
    metadata.app = 'carteiraeducada';
  } else if (params.app !== null) {
    metadata.app = params.app;
  }

  return {
    id: params.id ?? 'cs_test_1',
    object: 'checkout.session',
    mode: 'payment',
    payment_status: params.paymentStatus,
    payment_intent: params.paymentIntent ?? 'pi_test_1',
    currency: params.currency ?? 'brl',
    amount_total: params.amountTotal ?? PLANS.month.amountCents,
    livemode: false,
    metadata,
  };
}

function buildCheckoutEvent(
  params: CheckoutSessionSpec & {
    type: 'checkout.session.completed' | 'checkout.session.async_payment_succeeded';
  },
) {
  return {
    id: 'evt_test_1',
    object: 'event',
    type: params.type,
    livemode: false,
    data: {
      object: buildCheckoutSession(params),
    },
  };
}

function buildDisputeEvent(params: {
  type:
    | 'charge.dispute.created'
    | 'charge.dispute.funds_withdrawn'
    | 'charge.dispute.funds_reinstated'
    | 'charge.dispute.closed';
  id?: string;
  paymentIntent?: string;
  status?: string;
}) {
  return {
    id: `evt_dp_${params.type}`,
    object: 'event',
    type: params.type,
    livemode: false,
    data: {
      object: {
        id: params.id ?? 'dp_test_1',
        object: 'dispute',
        payment_intent: params.paymentIntent ?? 'pi_dispute',
        status: params.status ?? 'needs_response',
      },
    },
  };
}

describe('controle de planos no MutationEngine', () => {
  it('avisa só ao abrir o 2º período, bloqueia o 3º sem gravar e mantém leitura livre', async () => {
    const { store, clock, engine, status } = createEngineSetup({
      meterUsage: true,
      enforcePlan: true,
    });

    const first = await engine.upsertCard(ctx, card);
    expect('notice' in first).toBe(false);
    expect(await status()).toMatchObject({ periodsUsed: 1 });

    clock.now = '2027-01-05T12:00:00.000Z';
    const secondOpen = await engine.upsertCard(ctx, { ...card, goalCents: 120000 });
    expect(secondOpen.notice).toBe(LAST_FREE_PERIOD_NOTICE);
    expect(await status()).toMatchObject({ periodsUsed: 2 });

    clock.now = '2027-01-10T12:00:00.000Z';
    const secondSame = await engine.upsertCard(ctx, { ...card, goalCents: 130000 });
    expect('notice' in secondSame).toBe(false);

    const mutationsBefore = await store.listCollection('users/u1/reports/default/mutations');
    const cardsBefore = await store.listCollection('users/u1/reports/default/cards');

    clock.now = '2027-02-10T12:00:00.000Z';
    await expect(
      engine.upsertCard(ctx, { nickname: 'Inter', lastDigits: '9999', goalCents: 50000 }),
    ).rejects.toSatisfy((err: unknown) => {
      return (
        err instanceof PlanRequiredError &&
        err.message.includes('https://carteiraeducada.web.app/planos.html') &&
        !err.message.includes('9,90') &&
        !err.message.includes('99')
      );
    });

    expect(await status()).toMatchObject({ periodsUsed: 2 });
    expect(await store.listCollection('users/u1/reports/default/mutations')).toEqual(
      mutationsBefore,
    );
    expect(await store.listCollection('users/u1/reports/default/cards')).toEqual(cardsBefore);

    // Leituras continuam liberadas mesmo após o bloqueio.
    expect(await engine.getOnboardingStatus('u1')).toBeDefined();
    expect(await engine.getMonthDetails('u1', '2027-02')).toBeDefined();
    expect(await engine.listBaseMonth('u1')).toBeDefined();
  });

  it('libera gravação com plano ativo sem consumir período', async () => {
    const { clock, engine, ledger, status } = createEngineSetup({
      meterUsage: true,
      enforcePlan: true,
    });

    await engine.upsertCard(ctx, card);
    clock.now = '2027-01-05T12:00:00.000Z';
    await engine.upsertCard(ctx, { ...card, goalCents: 120000 });
    expect(await status()).toMatchObject({ periodsUsed: 2 });

    clock.now = '2027-03-01T12:00:00.000Z';
    await ledger.applyPayment({
      paymentIntentId: 'pi_active',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });

    const write = await engine.upsertCard(ctx, {
      nickname: 'Inter',
      lastDigits: '8888',
      goalCents: 80000,
    });
    expect('notice' in write).toBe(false);
    expect(await status()).toMatchObject({
      periodsUsed: 2,
      planEndsAt: '2027-03-31T12:00:00.000Z',
    });
  });

  it('não consome período para usuário novo com plano ativo', async () => {
    const { engine, ledger, status } = createEngineSetup({
      meterUsage: true,
      enforcePlan: true,
    });

    await ledger.applyPayment({
      paymentIntentId: 'pi_new_user',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });
    await engine.upsertCard(ctx, card);

    expect(await status()).toMatchObject({
      periodsUsed: 0,
      periodStartedAt: null,
      periodEndsAt: null,
      planEndsAt: '2026-12-31T12:00:00.000Z',
    });
  });
});

describe('PaymentLedger', () => {
  it('soma dias a partir do fim do período grátis e depois do plano ativo', async () => {
    const { clock, engine, ledger, status } = createEngineSetup({
      meterUsage: true,
      enforcePlan: true,
    });

    await engine.upsertCard(ctx, card);
    // Período grátis termina em 2026-12-31T12:00:00.000Z.
    clock.now = '2026-12-10T12:00:00.000Z';
    const first = await ledger.applyPayment({
      paymentIntentId: 'pi_1',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });
    expect(first).toBe(true);
    expect((await status())?.planEndsAt).toBe('2027-01-30T12:00:00.000Z');

    // Novo pagamento estende a partir do planEndsAt atual.
    clock.now = '2026-12-12T12:00:00.000Z';
    const second = await ledger.applyPayment({
      paymentIntentId: 'pi_2',
      uid: 'u1',
      planId: 'year',
      livemode: false,
    });
    expect(second).toBe(true);
    expect((await status())?.planEndsAt).toBe('2028-01-30T12:00:00.000Z');
  });

  it('ignora pagamento repetido sem somar dias duas vezes', async () => {
    const { ledger, status } = createEngineSetup();
    expect(
      await ledger.applyPayment({
        paymentIntentId: 'pi_dup',
        uid: 'u1',
        planId: 'month',
        livemode: false,
      }),
    ).toBe(true);
    const afterFirst = (await status())?.planEndsAt;

    expect(
      await ledger.applyPayment({
        paymentIntentId: 'pi_dup',
        uid: 'u1',
        planId: 'month',
        livemode: false,
      }),
    ).toBe(false);
    expect((await status())?.planEndsAt).toBe(afterFirst);
  });

  it('reembolsa uma única vez e desconta os dias do plano', async () => {
    const { ledger, status, payment } = createEngineSetup();
    await ledger.applyPayment({
      paymentIntentId: 'pi_ref',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });
    expect((await status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');

    expect(await ledger.refundPayment('pi_ref')).toBe(true);
    expect((await status())?.planEndsAt).toBe(START);
    expect((await payment('pi_ref'))?.status).toBe('refunded');

    expect(await ledger.refundPayment('pi_ref')).toBe(false);
    expect((await status())?.planEndsAt).toBe(START);
  });

  it('contesta uma vez, devolve dias ao ganhar e não desconta duas vezes no reembolso', async () => {
    const { clock, ledger, status, payment } = createEngineSetup();
    await ledger.applyPayment({
      paymentIntentId: 'pi_dp',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });
    expect((await status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');

    // Contestação tira os dias uma única vez.
    clock.now = '2026-12-05T12:00:00.000Z';
    expect(await ledger.disputePayment('pi_dp')).toBe(true);
    expect((await status())?.planEndsAt).toBe(START);
    expect((await payment('pi_dp'))?.status).toBe('disputed');
    expect((await payment('pi_dp'))?.disputedAt).toBe('2026-12-05T12:00:00.000Z');

    expect(await ledger.disputePayment('pi_dp')).toBe(false);
    expect((await status())?.planEndsAt).toBe(START);

    // Contestação ganha depois do planEndsAt devolve a partir de agora.
    clock.now = '2026-12-10T12:00:00.000Z';
    expect(await ledger.restorePayment('pi_dp')).toBe(true);
    expect((await status())?.planEndsAt).toBe('2027-01-09T12:00:00.000Z');
    expect((await payment('pi_dp'))?.status).toBe('paid');
    expect((await payment('pi_dp'))?.disputedAt).toBeUndefined();

    // restorePayment em pagamento que não está disputed não soma de novo.
    expect(await ledger.restorePayment('pi_dp')).toBe(false);
    expect((await status())?.planEndsAt).toBe('2027-01-09T12:00:00.000Z');

    // Quando planEndsAt ainda está no futuro, devolve somando ao planEndsAt atual.
    expect(await ledger.disputePayment('pi_dp')).toBe(true);
    expect((await status())?.planEndsAt).toBe('2026-12-10T12:00:00.000Z');
    clock.now = '2026-12-08T12:00:00.000Z';
    expect(await ledger.restorePayment('pi_dp')).toBe(true);
    expect((await status())?.planEndsAt).toBe('2027-01-09T12:00:00.000Z');

    // Reembolso após contestação marca refunded sem tirar os dias duas vezes.
    expect(await ledger.disputePayment('pi_dp')).toBe(true);
    expect((await status())?.planEndsAt).toBe('2026-12-10T12:00:00.000Z');
    expect(await ledger.refundPayment('pi_dp')).toBe(true);
    expect((await status())?.planEndsAt).toBe('2026-12-10T12:00:00.000Z');
    expect((await payment('pi_dp'))?.status).toBe('refunded');
  });

  it('restorePayment com uid nulo muda só o status e getPlanEndsAt lê o plano', async () => {
    const { store, ledger, payment } = createEngineSetup();
    expect(await ledger.getPlanEndsAt('u1')).toBeNull();

    await store.set('billingPayments/pi_null', {
      uid: null,
      planId: 'month',
      days: 30,
      amountCents: PLANS.month.amountCents,
      livemode: false,
      status: 'disputed',
      paidAt: START,
      disputedAt: START,
    });

    expect(await ledger.restorePayment('pi_null')).toBe(true);
    expect((await payment('pi_null'))?.status).toBe('paid');
    expect((await payment('pi_null'))?.disputedAt).toBeUndefined();

    await ledger.applyPayment({
      paymentIntentId: 'pi_get_status',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });
    expect(await ledger.getPlanEndsAt('u1')).toBe('2026-12-31T12:00:00.000Z');
  });
});

describe('rotas HTTP de cobrança (/billing)', () => {
  it('retorna /billing/config com Cache-Control no-store', async () => {
    const setup = createEngineSetup();
    const stripe = new Stripe('sk_test_fake_123');
    const srv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe,
      webhookSecret: WEBHOOK_SECRET,
      testMode: true,
    });

    const res = await fetch(`${srv.baseUrl}/billing/config`);
    expect(res.status).toBe(200);
    expect(res.headers.get('cache-control')).toBe('no-store');
    expect(await res.json()).toEqual({ enabled: true, testMode: true });
  });

  it('valida autenticação e cobrança desligada em /billing/status', async () => {
    const setup = createEngineSetup();
    const stripe = new Stripe('sk_test_fake_123');
    const srv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe,
      webhookSecret: WEBHOOK_SECRET,
    });

    // Sem login → 401
    const noAuth = await fetch(`${srv.baseUrl}/billing/status`);
    expect(noAuth.status).toBe(401);
    expect(noAuth.headers.get('cache-control')).toBe('no-store');

    // Token inválido → 401
    const badAuth = await fetch(`${srv.baseUrl}/billing/status`, {
      headers: { authorization: 'Bearer invalid' },
    });
    expect(badAuth.status).toBe(401);

    // Sem plano → null
    const emptyRes = await fetch(`${srv.baseUrl}/billing/status`, {
      headers: { authorization: 'Bearer valid-token' },
    });
    expect(emptyRes.status).toBe(200);
    expect(emptyRes.headers.get('cache-control')).toBe('no-store');
    expect(await emptyRes.json()).toEqual({ planEndsAt: null });

    // Com plano → data ISO
    await setup.ledger.applyPayment({
      paymentIntentId: 'pi_status',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });
    const activeRes = await fetch(`${srv.baseUrl}/billing/status`, {
      headers: { authorization: 'Bearer valid-token' },
    });
    expect(activeRes.status).toBe(200);
    expect(activeRes.headers.get('cache-control')).toBe('no-store');
    expect(await activeRes.json()).toEqual({ planEndsAt: '2026-12-31T12:00:00.000Z' });

    // Cobrança desligada → 503
    const disabledSrv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe: null,
      webhookSecret: null,
    });
    const disabled = await fetch(`${disabledSrv.baseUrl}/billing/status`, {
      headers: { authorization: 'Bearer valid-token' },
    });
    expect(disabled.status).toBe(503);
    expect(disabled.headers.get('cache-control')).toBe('no-store');
  });

  it('valida autenticação, plano, cobrança desligada e usa valor do servidor no checkout', async () => {
    const setup = createEngineSetup();
    const stripe = new Stripe('sk_test_fake_123');
    const createSpy = vi
      .spyOn(stripe.checkout.sessions, 'create')
      .mockResolvedValue({ url: 'https://checkout.stripe.com/c/pay/cs_test' } as never);

    const srv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe,
      webhookSecret: WEBHOOK_SECRET,
    });

    // Sem login → 401
    const noAuth = await fetch(`${srv.baseUrl}/billing/checkout`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ plan: 'month' }),
    });
    expect(noAuth.status).toBe(401);

    // Token inválido → 401
    const badAuth = await fetch(`${srv.baseUrl}/billing/checkout`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer invalid',
      },
      body: JSON.stringify({ plan: 'month' }),
    });
    expect(badAuth.status).toBe(401);

    // Plano inválido (inclui propriedade do protótipo "constructor") → 400
    for (const badPlan of ['constructor', '__proto__', 'free', '']) {
      const bad = await fetch(`${srv.baseUrl}/billing/checkout`, {
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          authorization: 'Bearer valid-token',
        },
        body: JSON.stringify({ plan: badPlan }),
      });
      expect(bad.status).toBe(400);
    }

    // Valor adulterado enviado pelo cliente é ignorado
    const ok = await fetch(`${srv.baseUrl}/billing/checkout`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer valid-token',
      },
      body: JSON.stringify({ plan: 'month', amountCents: 1, price: 1, currency: 'usd' }),
    });
    expect(ok.status).toBe(200);
    expect(await ok.json()).toEqual({ url: 'https://checkout.stripe.com/c/pay/cs_test' });

    const sentParams = createSpy.mock.calls[0]?.[0];
    expect(sentParams?.mode).toBe('payment');
    expect(sentParams?.ui_mode).toBe('hosted_page');
    expect(sentParams?.locale).toBe('pt-BR');
    expect(sentParams?.client_reference_id).toBe('u1');
    expect(sentParams?.metadata).toEqual({
      app: 'carteiraeducada',
      uid: 'u1',
      planId: 'month',
    });
    expect(sentParams?.line_items?.[0]?.price_data).toMatchObject({
      currency: 'brl',
      unit_amount: PLANS.month.amountCents,
    });
    expect(sentParams?.payment_method_types).toBeUndefined();
    expect(sentParams?.customer_email).toBeUndefined();

    // Erro da Stripe → 502 genérico
    createSpy.mockRejectedValueOnce(new Error('detalhe interno sensível'));
    const errSpy = vi.spyOn(console, 'error').mockImplementation(() => {});
    const fail = await fetch(`${srv.baseUrl}/billing/checkout`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer valid-token',
      },
      body: JSON.stringify({ plan: 'year' }),
    });
    expect(fail.status).toBe(502);
    const failBody = await fail.text();
    expect(failBody).not.toContain('detalhe interno sensível');
    expect(errSpy).toHaveBeenCalledTimes(1);

    // Cobrança desligada → 503
    const disabledSrv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe: null,
      webhookSecret: null,
    });
    const disabled = await fetch(`${disabledSrv.baseUrl}/billing/checkout`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer valid-token',
      },
      body: JSON.stringify({ plan: 'month' }),
    });
    expect(disabled.status).toBe(503);
  });

  it('valida assinatura, pagamento assíncrono, valor/moeda e reembolsos no webhook', async () => {
    const setup = createEngineSetup();
    const stripe = new Stripe('sk_test_fake_123');
    const retrieveSpy = vi.spyOn(stripe.checkout.sessions, 'retrieve');
    const srv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe,
      webhookSecret: WEBHOOK_SECRET,
    });

    const postWebhook = (payload: string, signature?: string) =>
      fetch(`${srv.baseUrl}/billing/webhook`, {
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          ...(signature ? { 'stripe-signature': signature } : {}),
        },
        body: payload,
      });

    // Assinatura inválida → 400
    const invalidSig = await postWebhook('{}', 't=1,v1=invalido');
    expect(invalidSig.status).toBe(400);

    // completed com payment_status 'unpaid' não libera
    const unpaidSpec: CheckoutSessionSpec = {
      paymentStatus: 'unpaid',
      paymentIntent: 'pi_async',
    };
    retrieveSpy.mockResolvedValueOnce(buildCheckoutSession(unpaidSpec) as never);
    const unpaid = signWebhook(
      stripe,
      buildCheckoutEvent({ type: 'checkout.session.completed', ...unpaidSpec }),
    );
    expect((await postWebhook(unpaid.payload, unpaid.signature)).status).toBe(200);
    expect(retrieveSpy).toHaveBeenCalledWith('cs_test_1', {
      expand: ['payment_intent.latest_charge'],
    });
    expect(await setup.status()).toBeNull();

    // Valor diferente não libera
    const wrongAmountSpec: CheckoutSessionSpec = {
      paymentStatus: 'paid',
      paymentIntent: 'pi_wrong_amount',
      amountTotal: 100,
    };
    retrieveSpy.mockResolvedValueOnce(buildCheckoutSession(wrongAmountSpec) as never);
    const wrongAmount = signWebhook(
      stripe,
      buildCheckoutEvent({ type: 'checkout.session.completed', ...wrongAmountSpec }),
    );
    expect((await postWebhook(wrongAmount.payload, wrongAmount.signature)).status).toBe(200);
    expect(await setup.status()).toBeNull();

    // Moeda diferente não libera
    const wrongCurrencySpec: CheckoutSessionSpec = {
      paymentStatus: 'paid',
      paymentIntent: 'pi_wrong_currency',
      currency: 'usd',
    };
    retrieveSpy.mockResolvedValueOnce(buildCheckoutSession(wrongCurrencySpec) as never);
    const wrongCurrency = signWebhook(
      stripe,
      buildCheckoutEvent({ type: 'checkout.session.completed', ...wrongCurrencySpec }),
    );
    expect((await postWebhook(wrongCurrency.payload, wrongCurrency.signature)).status).toBe(200);
    expect(await setup.status()).toBeNull();

    // async_payment_succeeded pago libera
    const asyncPaidSpec: CheckoutSessionSpec = {
      paymentStatus: 'paid',
      paymentIntent: 'pi_async',
    };
    retrieveSpy.mockResolvedValueOnce(buildCheckoutSession(asyncPaidSpec) as never);
    const asyncPaid = signWebhook(
      stripe,
      buildCheckoutEvent({
        type: 'checkout.session.async_payment_succeeded',
        ...asyncPaidSpec,
      }),
    );
    expect((await postWebhook(asyncPaid.payload, asyncPaid.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');

    // Reembolso parcial não tira dias
    const partialRefund = signWebhook(stripe, {
      id: 'evt_refund_partial',
      object: 'event',
      type: 'charge.refunded',
      livemode: false,
      data: {
        object: {
          id: 'ch_1',
          object: 'charge',
          payment_intent: 'pi_async',
          refunded: false,
        },
      },
    });
    expect((await postWebhook(partialRefund.payload, partialRefund.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');

    // Reembolso total tira os dias uma única vez
    const fullRefund = signWebhook(stripe, {
      id: 'evt_refund_full',
      object: 'event',
      type: 'charge.refunded',
      livemode: false,
      data: {
        object: {
          id: 'ch_1',
          object: 'charge',
          payment_intent: 'pi_async',
          refunded: true,
        },
      },
    });
    expect((await postWebhook(fullRefund.payload, fullRefund.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe(START);
    expect((await postWebhook(fullRefund.payload, fullRefund.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe(START);

    // Erro interno → 500 para a Stripe tentar novamente
    const retrySpec: CheckoutSessionSpec = {
      paymentStatus: 'paid',
      paymentIntent: 'pi_retry',
    };
    retrieveSpy.mockResolvedValueOnce(buildCheckoutSession(retrySpec) as never);
    vi.spyOn(setup.ledger, 'applyPayment').mockRejectedValueOnce(new Error('falha transitória'));
    vi.spyOn(console, 'error').mockImplementation(() => {});
    const retryEvt = signWebhook(
      stripe,
      buildCheckoutEvent({ type: 'checkout.session.completed', ...retrySpec }),
    );
    expect((await postWebhook(retryEvt.payload, retryEvt.signature)).status).toBe(500);
  });

  it('filtra sessões de outros apps, valida objeto buscado e trata falha no retrieve', async () => {
    const setup = createEngineSetup();
    const stripe = new Stripe('sk_test_fake_123');
    const retrieveSpy = vi.spyOn(stripe.checkout.sessions, 'retrieve');
    const errSpy = vi.spyOn(console, 'error').mockImplementation(() => {});
    const srv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe,
      webhookSecret: WEBHOOK_SECRET,
    });

    const postWebhook = (payload: string, signature: string) =>
      fetch(`${srv.baseUrl}/billing/webhook`, {
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          'stripe-signature': signature,
        },
        body: payload,
      });

    // Sessão de outro app ou sem metadata.app → 200 sem retrieve e sem log
    for (const app of ['outroapp', null]) {
      const foreign = signWebhook(
        stripe,
        buildCheckoutEvent({
          type: 'checkout.session.completed',
          paymentStatus: 'paid',
          paymentIntent: 'pi_foreign',
          app,
        }),
      );
      expect((await postWebhook(foreign.payload, foreign.signature)).status).toBe(200);
    }
    expect(retrieveSpy).not.toHaveBeenCalled();
    expect(errSpy).not.toHaveBeenCalled();
    expect(await setup.status()).toBeNull();

    // Evento diz pago, mas objeto buscado está unpaid → não libera
    retrieveSpy.mockResolvedValueOnce(
      buildCheckoutSession({ paymentStatus: 'unpaid', paymentIntent: 'pi_spoof_1' }) as never,
    );
    const spoofPaid = signWebhook(
      stripe,
      buildCheckoutEvent({
        type: 'checkout.session.completed',
        paymentStatus: 'paid',
        paymentIntent: 'pi_spoof_1',
      }),
    );
    expect((await postWebhook(spoofPaid.payload, spoofPaid.signature)).status).toBe(200);
    expect(await setup.status()).toBeNull();

    // Evento diz unpaid, mas objeto buscado está pago → libera
    retrieveSpy.mockResolvedValueOnce(
      buildCheckoutSession({ paymentStatus: 'paid', paymentIntent: 'pi_real_paid' }) as never,
    );
    const realPaid = signWebhook(
      stripe,
      buildCheckoutEvent({
        type: 'checkout.session.completed',
        paymentStatus: 'unpaid',
        paymentIntent: 'pi_real_paid',
      }),
    );
    expect((await postWebhook(realPaid.payload, realPaid.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');

    // Cobrança já reembolsada na sessão expandida → 200 e não libera
    retrieveSpy.mockResolvedValueOnce(
      buildCheckoutSession({
        id: 'cs_refunded',
        paymentStatus: 'paid',
        paymentIntent: { id: 'pi_already_refunded', latest_charge: { refunded: true } },
      }) as never,
    );
    const alreadyRefunded = signWebhook(
      stripe,
      buildCheckoutEvent({
        id: 'cs_refunded',
        type: 'checkout.session.completed',
        paymentStatus: 'paid',
        paymentIntent: 'pi_already_refunded',
      }),
    );
    expect((await postWebhook(alreadyRefunded.payload, alreadyRefunded.signature)).status).toBe(
      200,
    );
    expect(await setup.payment('pi_already_refunded')).toBeNull();

    // Cobrança já contestada na sessão expandida → 200, grava como disputed sem somar dias
    retrieveSpy.mockResolvedValueOnce(
      buildCheckoutSession({
        id: 'cs_disputed',
        paymentStatus: 'paid',
        paymentIntent: { id: 'pi_already_disputed', latest_charge: { disputed: true } },
      }) as never,
    );
    const alreadyDisputed = signWebhook(
      stripe,
      buildCheckoutEvent({
        id: 'cs_disputed',
        type: 'checkout.session.completed',
        paymentStatus: 'paid',
        paymentIntent: 'pi_already_disputed',
      }),
    );
    expect((await postWebhook(alreadyDisputed.payload, alreadyDisputed.signature)).status).toBe(
      200,
    );
    expect(await setup.payment('pi_already_disputed')).toMatchObject({
      uid: 'u1',
      planId: 'month',
      days: 30,
      status: 'disputed',
      paidAt: START,
      disputedAt: START,
    });
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');
    expect(errSpy).not.toHaveBeenCalled();

    // Falha ao buscar a sessão → 500
    retrieveSpy.mockRejectedValueOnce(new Error('stripe timeout'));
    const failEvt = signWebhook(
      stripe,
      buildCheckoutEvent({
        id: 'cs_fail',
        type: 'checkout.session.completed',
        paymentStatus: 'paid',
        paymentIntent: 'pi_fail',
      }),
    );
    expect((await postWebhook(failEvt.payload, failEvt.signature)).status).toBe(500);
    expect(errSpy).toHaveBeenCalledTimes(1);
  });

  it('trata eventos de contestação pelo estado atual na Stripe', async () => {
    const setup = createEngineSetup();
    const stripe = new Stripe('sk_test_fake_123');
    const retrieveDisputeSpy = vi.spyOn(stripe.disputes, 'retrieve');
    const srv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe,
      webhookSecret: WEBHOOK_SECRET,
    });

    const postWebhook = (payload: string, signature: string) =>
      fetch(`${srv.baseUrl}/billing/webhook`, {
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          'stripe-signature': signature,
        },
        body: payload,
      });

    await setup.ledger.applyPayment({
      paymentIntentId: 'pi_dispute',
      uid: 'u1',
      planId: 'month',
      livemode: false,
    });
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');

    // Status warning_ não tira os dias.
    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_1',
      payment_intent: 'pi_dispute',
      status: 'warning_needs_response',
    } as never);
    const warningEvt = signWebhook(
      stripe,
      buildDisputeEvent({ type: 'charge.dispute.created', id: 'dp_1', status: 'needs_response' }),
    );
    expect((await postWebhook(warningEvt.payload, warningEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');
    expect((await setup.payment('pi_dispute'))?.status).toBe('paid');

    // Contestação aberta tira os dias uma única vez.
    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_1',
      payment_intent: 'pi_dispute',
      status: 'needs_response',
    } as never);
    const createdEvt = signWebhook(
      stripe,
      buildDisputeEvent({ type: 'charge.dispute.created', id: 'dp_1' }),
    );
    expect((await postWebhook(createdEvt.payload, createdEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe(START);
    expect((await setup.payment('pi_dispute'))?.status).toBe('disputed');

    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_1',
      payment_intent: 'pi_dispute',
      status: 'under_review',
    } as never);
    const withdrawnEvt = signWebhook(
      stripe,
      buildDisputeEvent({ type: 'charge.dispute.funds_withdrawn', id: 'dp_1' }),
    );
    expect((await postWebhook(withdrawnEvt.payload, withdrawnEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe(START);

    // Contestação ganha devolve os dias.
    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_1',
      payment_intent: 'pi_dispute',
      status: 'won',
    } as never);
    const reinstatedEvt = signWebhook(
      stripe,
      buildDisputeEvent({ type: 'charge.dispute.funds_reinstated', id: 'dp_1', status: 'won' }),
    );
    expect((await postWebhook(reinstatedEvt.payload, reinstatedEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');
    expect((await setup.payment('pi_dispute'))?.status).toBe('paid');

    // Evento created atrasado depois de ganha consulta o estado atual (won) e não tira de novo.
    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_1',
      payment_intent: 'pi_dispute',
      status: 'won',
    } as never);
    const lateCreatedEvt = signWebhook(
      stripe,
      buildDisputeEvent({ type: 'charge.dispute.created', id: 'dp_1', status: 'needs_response' }),
    );
    expect((await postWebhook(lateCreatedEvt.payload, lateCreatedEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2026-12-31T12:00:00.000Z');
    expect((await setup.payment('pi_dispute'))?.status).toBe('paid');

    // contestação fechada como perdida tira os dias; reembolso em seguida não tira duas vezes.
    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_1',
      payment_intent: 'pi_dispute',
      status: 'lost',
    } as never);
    const closedEvt = signWebhook(
      stripe,
      buildDisputeEvent({ type: 'charge.dispute.closed', id: 'dp_1', status: 'lost' }),
    );
    expect((await postWebhook(closedEvt.payload, closedEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe(START);
    expect((await setup.payment('pi_dispute'))?.status).toBe('disputed');

    const refundAfterDispute = signWebhook(stripe, {
      id: 'evt_refund_after_dispute',
      object: 'event',
      type: 'charge.refunded',
      livemode: false,
      data: {
        object: {
          id: 'ch_dispute',
          object: 'charge',
          payment_intent: 'pi_dispute',
          refunded: true,
        },
      },
    });
    expect(
      (await postWebhook(refundAfterDispute.payload, refundAfterDispute.signature)).status,
    ).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe(START);
    expect((await setup.payment('pi_dispute'))?.status).toBe('refunded');
  });

  it('grava pagamento já contestado no completed e libera ao ganhar a contestação', async () => {
    const setup = createEngineSetup();
    const stripe = new Stripe('sk_test_fake_123');
    const retrieveSessionSpy = vi.spyOn(stripe.checkout.sessions, 'retrieve');
    const retrieveDisputeSpy = vi.spyOn(stripe.disputes, 'retrieve');
    const srv = await startServer({
      store: setup.store,
      engine: setup.engine,
      ledger: setup.ledger,
      stripe,
      webhookSecret: WEBHOOK_SECRET,
    });

    const postWebhook = (payload: string, signature: string) =>
      fetch(`${srv.baseUrl}/billing/webhook`, {
        method: 'POST',
        headers: {
          'content-type': 'application/json',
          'stripe-signature': signature,
        },
        body: payload,
      });

    // (a) completed com charge.disputed grava 'disputed' sem criar status nem planEndsAt.
    retrieveSessionSpy.mockResolvedValueOnce(
      buildCheckoutSession({
        id: 'cs_disputed_sandbox',
        paymentStatus: 'paid',
        paymentIntent: { id: 'pi_disputed_sandbox', latest_charge: { disputed: true } },
      }) as never,
    );
    const completedEvt = signWebhook(
      stripe,
      buildCheckoutEvent({
        id: 'cs_disputed_sandbox',
        type: 'checkout.session.completed',
        paymentStatus: 'paid',
        paymentIntent: 'pi_disputed_sandbox',
      }),
    );
    expect((await postWebhook(completedEvt.payload, completedEvt.signature)).status).toBe(200);
    expect(await setup.payment('pi_disputed_sandbox')).toMatchObject({
      uid: 'u1',
      planId: 'month',
      days: 30,
      status: 'disputed',
      paidAt: START,
      disputedAt: START,
    });
    expect(await setup.status()).toBeNull();

    // Contestação ganha libera 30 dias uma única vez mesmo com funds_reinstated + closed.
    setup.clock.now = '2026-12-10T12:00:00.000Z';
    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_sandbox',
      payment_intent: 'pi_disputed_sandbox',
      status: 'won',
    } as never);
    const reinstatedEvt = signWebhook(
      stripe,
      buildDisputeEvent({
        type: 'charge.dispute.funds_reinstated',
        id: 'dp_sandbox',
        paymentIntent: 'pi_disputed_sandbox',
        status: 'won',
      }),
    );
    expect((await postWebhook(reinstatedEvt.payload, reinstatedEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2027-01-09T12:00:00.000Z');
    expect((await setup.payment('pi_disputed_sandbox'))?.status).toBe('paid');
    expect((await setup.payment('pi_disputed_sandbox'))?.disputedAt).toBeUndefined();

    retrieveDisputeSpy.mockResolvedValueOnce({
      id: 'dp_sandbox',
      payment_intent: 'pi_disputed_sandbox',
      status: 'won',
    } as never);
    const closedEvt = signWebhook(
      stripe,
      buildDisputeEvent({
        type: 'charge.dispute.closed',
        id: 'dp_sandbox',
        paymentIntent: 'pi_disputed_sandbox',
        status: 'won',
      }),
    );
    expect((await postWebhook(closedEvt.payload, closedEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2027-01-09T12:00:00.000Z');
    expect((await setup.payment('pi_disputed_sandbox'))?.status).toBe('paid');
    expect((await setup.payment('pi_disputed_sandbox'))?.disputedAt).toBeUndefined();

    // (b) Reenviar o completed depois de restaurado não tira nem soma dias.
    retrieveSessionSpy.mockResolvedValueOnce(
      buildCheckoutSession({
        id: 'cs_disputed_sandbox',
        paymentStatus: 'paid',
        paymentIntent: { id: 'pi_disputed_sandbox', latest_charge: { disputed: true } },
      }) as never,
    );
    expect((await postWebhook(completedEvt.payload, completedEvt.signature)).status).toBe(200);
    expect((await setup.status())?.planEndsAt).toBe('2027-01-09T12:00:00.000Z');
    expect((await setup.payment('pi_disputed_sandbox'))?.status).toBe('paid');

    // (c) Cobrança reembolsada (mesmo também contestada) segue ignorada sem registro.
    retrieveSessionSpy.mockResolvedValueOnce(
      buildCheckoutSession({
        id: 'cs_refunded_sandbox',
        paymentStatus: 'paid',
        paymentIntent: {
          id: 'pi_refunded_sandbox',
          latest_charge: { refunded: true, disputed: true },
        },
      }) as never,
    );
    const refundedEvt = signWebhook(
      stripe,
      buildCheckoutEvent({
        id: 'cs_refunded_sandbox',
        type: 'checkout.session.completed',
        paymentStatus: 'paid',
        paymentIntent: 'pi_refunded_sandbox',
      }),
    );
    expect((await postWebhook(refundedEvt.payload, refundedEvt.signature)).status).toBe(200);
    expect(await setup.payment('pi_refunded_sandbox')).toBeNull();
    expect((await setup.status())?.planEndsAt).toBe('2027-01-09T12:00:00.000Z');
  });
});
