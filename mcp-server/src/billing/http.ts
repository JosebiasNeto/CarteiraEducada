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

function extractErrorType(err: unknown): string {
  if (err && typeof err === 'object') {
    const maybeType = (err as { type?: unknown }).type;
    if (typeof maybeType === 'string' && maybeType.length > 0) return maybeType;
  }
  if (err instanceof Error && err.name) return err.name;
  return 'unknown_error';
}

export function createBillingRouter(params: BillingRouterParams): express.Router {
  const router = express.Router();
  const enabled = params.stripe !== null && Boolean(params.webhookSecret);
  const testMode = enabled && Boolean(params.testMode);

  router.get('/billing/config', (_req: Request, res: Response) => {
    res.setHeader('Cache-Control', 'no-store');
    res.json({ enabled, testMode });
  });

  router.post('/billing/checkout', async (req: Request, res: Response) => {
    if (!params.stripe || !params.webhookSecret) {
      res.status(503).json({
        error: 'billing_disabled',
        message: 'A cobrança ainda não está ativa.',
      });
      return;
    }

    const authHeader = req.header('authorization') ?? '';
    const token = authHeader.toLowerCase().startsWith('bearer ')
      ? authHeader.slice(7).trim()
      : '';
    if (!token) {
      res.status(401).json({ error: 'unauthorized', message: 'Faça login para continuar.' });
      return;
    }

    let uid: string;
    try {
      uid = (await params.verifyIdToken(token)).trim();
      if (!uid) {
        res.status(401).json({ error: 'unauthorized', message: 'Sessão inválida.' });
        return;
      }
    } catch {
      res.status(401).json({ error: 'unauthorized', message: 'Sessão inválida ou expirada.' });
      return;
    }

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
        metadata: { uid, planId: rawPlan },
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
        const session = event.data.object as Stripe.Checkout.Session;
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
      }

      res.status(200).json({ received: true });
    } catch (err) {
      console.error('Erro interno webhook billing:', extractErrorType(err));
      res.status(500).json({ error: 'internal_error' });
    }
  });

  return router;
}
