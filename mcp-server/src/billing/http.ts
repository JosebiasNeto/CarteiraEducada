import express, { Request, Response } from 'express';
import Stripe from 'stripe';
import { PaymentLedger } from './payments.js';
import { isPlanId, PLANS } from './plans.js';

export interface BillingRouterParams {
  stripe: Stripe | null;
  webhookSecret: string | null;
  ledger: PaymentLedger;
  verifyIdToken: (token: string) => Promise<string>;
  publicBaseUrl?: string;
  testMode?: boolean;
}

const BILLING_APP_ID = 'carteiraeducada';

const DISPUTE_EVENTS = new Set([
  'charge.dispute.created',
  'charge.dispute.funds_withdrawn',
  'charge.dispute.funds_reinstated',
  'charge.dispute.closed',
]);

function resolveBaseUrl(req: Request, publicBaseUrl?: string): string {
  if (publicBaseUrl && publicBaseUrl.trim().length > 0) {
    return publicBaseUrl.replace(/\/+$/, '');
  }
  const proto = req.header('x-forwarded-proto') || req.protocol || 'http';
  const host = req.header('x-forwarded-host') || req.header('host') || 'localhost:8787';
  return `${proto}://${host}`;
}

function extractPaymentIntentId(value: string | Stripe.PaymentIntent | null): string | null {
  if (typeof value === 'string' && value.trim().length > 0) {
    return value.trim();
  }
  if (value && typeof value === 'object' && typeof value.id === 'string' && value.id.trim().length > 0) {
    return value.id.trim();
  }
  return null;
}

function getLatestCharge(
  paymentIntent: string | Stripe.PaymentIntent | null,
): Stripe.Charge | null {
  if (!paymentIntent || typeof paymentIntent !== 'object') return null;
  const charge = paymentIntent.latest_charge;
  if (!charge || typeof charge !== 'object') return null;
  return charge;
}

function extractErrorType(err: unknown): string {
  if (err && typeof err === 'object') {
    const maybeType = (err as { type?: unknown }).type;
    if (typeof maybeType === 'string' && maybeType.length > 0) return maybeType;
  }
  if (err instanceof Error && err.name) return err.name;
  return 'unknown_error';
}

async function authenticateRequest(
  req: Request,
  res: Response,
  verifyIdToken: (token: string) => Promise<string>,
): Promise<string | null> {
  const authHeader = req.header('authorization') ?? '';
  const token = authHeader.toLowerCase().startsWith('bearer ')
    ? authHeader.slice(7).trim()
    : '';
  if (!token) {
    res.status(401).json({ error: 'unauthorized', message: 'Faça login para continuar.' });
    return null;
  }

  try {
    const uid = (await verifyIdToken(token)).trim();
    if (!uid) {
      res.status(401).json({ error: 'unauthorized', message: 'Sessão inválida.' });
      return null;
    }
    return uid;
  } catch {
    res.status(401).json({ error: 'unauthorized', message: 'Sessão inválida ou expirada.' });
    return null;
  }
}

export function createBillingRouter(params: BillingRouterParams): express.Router {
  const router = express.Router();
  const enabled = params.stripe !== null && Boolean(params.webhookSecret);
  const testMode = enabled && Boolean(params.testMode);

  router.get('/billing/config', (_req: Request, res: Response) => {
    res.setHeader('Cache-Control', 'no-store');
    res.json({ enabled, testMode });
  });

  router.get('/billing/status', async (req: Request, res: Response) => {
    res.setHeader('Cache-Control', 'no-store');
    if (!params.stripe || !params.webhookSecret) {
      res.status(503).json({
        error: 'billing_disabled',
        message: 'A cobrança ainda não está ativa.',
      });
      return;
    }

    const uid = await authenticateRequest(req, res, params.verifyIdToken);
    if (!uid) return;

    try {
      const planEndsAt = await params.ledger.getPlanEndsAt(uid);
      res.json({ planEndsAt });
    } catch (err) {
      console.error('Erro ao consultar status billing:', extractErrorType(err));
      res.status(500).json({ error: 'internal_error' });
    }
  });

  router.post('/billing/checkout', async (req: Request, res: Response) => {
    if (!params.stripe || !params.webhookSecret) {
      res.status(503).json({
        error: 'billing_disabled',
        message: 'A cobrança ainda não está ativa.',
      });
      return;
    }

    const uid = await authenticateRequest(req, res, params.verifyIdToken);
    if (!uid) return;

    const rawPlan = req.body?.plan;
    if (!isPlanId(rawPlan)) {
      res.status(400).json({ error: 'invalid_plan', message: 'Plano inválido.' });
      return;
    }

    const plan = PLANS[rawPlan];
    const base = resolveBaseUrl(req, params.publicBaseUrl);

    try {
      // Valor e moeda vêm sempre do servidor; não enviamos payment_method_types nem e-mail.
      const session = await params.stripe.checkout.sessions.create({
        mode: 'payment',
        ui_mode: 'hosted_page',
        locale: 'pt-BR',
        line_items: [
          {
            quantity: 1,
            price_data: {
              currency: 'brl',
              unit_amount: plan.amountCents,
              product_data: { name: plan.name },
            },
          },
        ],
        integration_identifier: 'carteira_educada_plano_qzhvtmka',
        client_reference_id: uid,
        metadata: { app: BILLING_APP_ID, uid, planId: rawPlan },
        success_url: `${base}/assinar.html?status=sucesso`,
        cancel_url: `${base}/assinar.html?status=cancelado`,
      });

      if (!session.url) {
        console.error('Erro Stripe checkout:', 'missing_session_url');
        res.status(502).json({
          error: 'payment_provider_error',
          message: 'Não foi possível iniciar o pagamento agora. Tente novamente.',
        });
        return;
      }

      res.json({ url: session.url });
    } catch (err) {
      console.error('Erro Stripe checkout:', extractErrorType(err));
      res.status(502).json({
        error: 'payment_provider_error',
        message: 'Não foi possível iniciar o pagamento agora. Tente novamente.',
      });
    }
  });

  router.post('/billing/webhook', async (req: Request, res: Response) => {
    if (!params.stripe || !params.webhookSecret) {
      res.status(503).json({ error: 'billing_disabled' });
      return;
    }

    const sig = req.header('stripe-signature');
    const rawBody = (req as Request & { rawBody?: Buffer | string }).rawBody;
    if (!sig || (!Buffer.isBuffer(rawBody) && typeof rawBody !== 'string')) {
      res.status(400).json({ error: 'invalid_signature' });
      return;
    }

    let event: Stripe.Event;
    try {
      event = params.stripe.webhooks.constructEvent(rawBody, sig, params.webhookSecret);
    } catch {
      res.status(400).json({ error: 'invalid_signature' });
      return;
    }

    try {
      if (
        event.type === 'checkout.session.completed' ||
        event.type === 'checkout.session.async_payment_succeeded'
      ) {
        const eventSession = event.data.object as Stripe.Checkout.Session;
        // A conta Stripe pode ter outros produtos; ignora em silêncio.
        if (eventSession.metadata?.app !== BILLING_APP_ID) {
          res.status(200).json({ received: true });
          return;
        }

        const session = await params.stripe.checkout.sessions.retrieve(eventSession.id, {
          expand: ['payment_intent.latest_charge'],
        });
        if (session.metadata?.app !== BILLING_APP_ID) {
          res.status(200).json({ received: true });
          return;
        }
        const latestCharge = getLatestCharge(session.payment_intent);
        if (latestCharge?.refunded === true) {
          res.status(200).json({ received: true });
          return;
        }

        const uid = session.metadata?.uid?.trim();
        const planId = session.metadata?.planId;
        const paymentIntentId = extractPaymentIntentId(session.payment_intent);

        if (
          session.mode === 'payment' &&
          session.payment_status === 'paid' &&
          uid &&
          isPlanId(planId) &&
          session.currency === 'brl' &&
          session.amount_total === PLANS[planId].amountCents &&
          paymentIntentId
        ) {
          await params.ledger.applyPayment({
            paymentIntentId,
            uid,
            planId,
            livemode: Boolean(session.livemode ?? event.livemode),
            ...(latestCharge?.disputed === true ? { disputed: true } : {}),
          });
        } else if (session.payment_status === 'paid') {
          // Pago, mas não liberado: precisa de conferência manual no painel da Stripe.
          console.error('Pagamento Stripe não reconhecido:', session.id);
        }
      } else if (event.type === 'charge.refunded') {
        const charge = event.data.object as Stripe.Charge;
        if (charge.refunded === true) {
          const paymentIntentId = extractPaymentIntentId(charge.payment_intent);
          if (paymentIntentId) {
            await params.ledger.refundPayment(paymentIntentId);
          }
        }
      } else if (DISPUTE_EVENTS.has(event.type)) {
        const eventDispute = event.data.object as Stripe.Dispute;
        const dispute = await params.stripe.disputes.retrieve(eventDispute.id);
        const paymentIntentId = extractPaymentIntentId(dispute.payment_intent);
        if (paymentIntentId) {
          // Consulta sem perda de dinheiro (warning_) ou contestação ganha devolve o plano.
          if (
            dispute.status === 'won' ||
            dispute.status === 'prevented' ||
            dispute.status.startsWith('warning_')
          ) {
            await params.ledger.restorePayment(paymentIntentId);
          } else {
            await params.ledger.disputePayment(paymentIntentId);
          }
        }
      }

      res.status(200).json({ received: true });
    } catch (err) {
      console.error('Erro interno webhook billing:', extractErrorType(err));
      res.status(500).json({ error: 'internal_error' });
    }
  });

  return router;
}
