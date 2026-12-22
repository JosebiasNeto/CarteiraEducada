import { FREE_PERIODS, UsageStatusDoc } from '../domain/usage_periods.js';
import { DataStore, DocRecord, StoreTransaction } from '../engine/store.js';
import { PLANS, PlanId } from './plans.js';

const DAY_MS = 24 * 60 * 60 * 1000;

export interface BillingPaymentDoc {
  uid: string | null;
  planId: PlanId;
  days: number;
  amountCents: number;
  livemode: boolean;
  status: 'paid' | 'refunded' | 'disputed';
  paidAt: string;
  refundedAt?: string;
  disputedAt?: string;
}

export interface ApplyPaymentInput {
  paymentIntentId: string;
  uid: string;
  planId: PlanId;
  livemode: boolean;
  disputed?: boolean;
}

/** Livro de pagamentos processados pela Stripe, com idempotência por PaymentIntent. */
export class PaymentLedger {
  constructor(
    private readonly store: DataStore,
    private readonly nowFn: () => Date = () => new Date(),
  ) {}

  async applyPayment(input: ApplyPaymentInput): Promise<boolean> {
    const plan = PLANS[input.planId];
    const nowIso = this.nowFn().toISOString();
    const nowMs = Date.parse(nowIso);

    return this.store.runTransaction(async (tx) => {
      // Todas as leituras acontecem antes das escritas.
      const paymentPath = `billingPayments/${input.paymentIntentId}`;
      const existing = (await tx.get(paymentPath)) as BillingPaymentDoc | null;
      if (existing) return false;

      if (input.disputed) {
        const payment: BillingPaymentDoc = {
          uid: input.uid,
          planId: input.planId,
          days: plan.days,
          amountCents: plan.amountCents,
          livemode: input.livemode,
          status: 'disputed',
          paidAt: nowIso,
          disputedAt: nowIso,
        };
        tx.set(paymentPath, payment as unknown as DocRecord);
        return true;
      }

      const statusPath = `users/${input.uid}/billing/status`;
      const current = (await tx.get(statusPath)) as UsageStatusDoc | null;

      let baseMs = nowMs;
      if (current?.planEndsAt) {
        const currentPlanEnd = Date.parse(current.planEndsAt);
        if (!Number.isNaN(currentPlanEnd) && currentPlanEnd > baseMs) {
          baseMs = currentPlanEnd;
        }
      }
      if (current && current.periodsUsed <= FREE_PERIODS && current.periodEndsAt) {
        const freePeriodEnd = Date.parse(current.periodEndsAt);
        if (!Number.isNaN(freePeriodEnd) && freePeriodEnd > baseMs) {
          baseMs = freePeriodEnd;
        }
      }

      const nextPlanEndsAt = new Date(baseMs + plan.days * DAY_MS).toISOString();
      const nextStatus: UsageStatusDoc = current
        ? { ...current, planEndsAt: nextPlanEndsAt }
        : {
            v: 1,
            periodsUsed: 0,
            periodStartedAt: null,
            periodEndsAt: null,
            planEndsAt: nextPlanEndsAt,
          };

      const payment: BillingPaymentDoc = {
        uid: input.uid,
        planId: input.planId,
        days: plan.days,
        amountCents: plan.amountCents,
        livemode: input.livemode,
        status: 'paid',
        paidAt: nowIso,
      };

      tx.set(statusPath, nextStatus as unknown as DocRecord);
      tx.set(paymentPath, payment as unknown as DocRecord);
      return true;
    });
  }

  /** Desconta os dias do pagamento em `planEndsAt` dentro da transação. */
  private async revokePaymentDays(tx: StoreTransaction, payment: BillingPaymentDoc): Promise<void> {
    if (!payment.uid) return;
    const statusPath = `users/${payment.uid}/billing/status`;
    const status = (await tx.get(statusPath)) as UsageStatusDoc | null;
    if (!status?.planEndsAt) return;

    const currentPlanEnd = Date.parse(status.planEndsAt);
    if (Number.isNaN(currentPlanEnd)) return;

    const nextPlanEndsAt = new Date(currentPlanEnd - payment.days * DAY_MS).toISOString();
    tx.set(statusPath, { ...status, planEndsAt: nextPlanEndsAt } as unknown as DocRecord);
  }

  async refundPayment(paymentIntentId: string): Promise<boolean> {
    const nowIso = this.nowFn().toISOString();

    return this.store.runTransaction(async (tx) => {
      // Todas as leituras acontecem antes das escritas.
      const paymentPath = `billingPayments/${paymentIntentId}`;
      const payment = (await tx.get(paymentPath)) as BillingPaymentDoc | null;
      if (!payment || payment.status === 'refunded') return false;

      // Se já estava contestado, os dias já foram descontados.
      if (payment.status === 'paid') {
        await this.revokePaymentDays(tx, payment);
      }

      const refunded: BillingPaymentDoc = {
        ...payment,
        status: 'refunded',
        refundedAt: nowIso,
      };
      tx.set(paymentPath, refunded as unknown as DocRecord);
      return true;
    });
  }

  async disputePayment(paymentIntentId: string): Promise<boolean> {
    const nowIso = this.nowFn().toISOString();

    return this.store.runTransaction(async (tx) => {
      // Todas as leituras acontecem antes das escritas.
      const paymentPath = `billingPayments/${paymentIntentId}`;
      const payment = (await tx.get(paymentPath)) as BillingPaymentDoc | null;
      if (!payment || payment.status !== 'paid') return false;

      await this.revokePaymentDays(tx, payment);

      const disputed: BillingPaymentDoc = {
        ...payment,
        status: 'disputed',
        disputedAt: nowIso,
      };
      tx.set(paymentPath, disputed as unknown as DocRecord);
      return true;
    });
  }

  async restorePayment(paymentIntentId: string): Promise<boolean> {
    const nowIso = this.nowFn().toISOString();
    const nowMs = Date.parse(nowIso);

    return this.store.runTransaction(async (tx) => {
      // Todas as leituras acontecem antes das escritas.
      const paymentPath = `billingPayments/${paymentIntentId}`;
      const payment = (await tx.get(paymentPath)) as BillingPaymentDoc | null;
      if (!payment || payment.status !== 'disputed') return false;

      if (payment.uid) {
        const statusPath = `users/${payment.uid}/billing/status`;
        const current = (await tx.get(statusPath)) as UsageStatusDoc | null;

        let baseMs = nowMs;
        if (current?.planEndsAt) {
          const currentPlanEnd = Date.parse(current.planEndsAt);
          if (!Number.isNaN(currentPlanEnd) && currentPlanEnd > baseMs) {
            baseMs = currentPlanEnd;
          }
        }

        const nextPlanEndsAt = new Date(baseMs + payment.days * DAY_MS).toISOString();
        const nextStatus: UsageStatusDoc = current
          ? { ...current, planEndsAt: nextPlanEndsAt }
          : {
              v: 1,
              periodsUsed: 0,
              periodStartedAt: null,
              periodEndsAt: null,
              planEndsAt: nextPlanEndsAt,
            };
        tx.set(statusPath, nextStatus as unknown as DocRecord);
      }

      // Remove disputedAt sem gravar undefined no Firestore.
      const { disputedAt: _removed, ...rest } = payment;
      const restored: BillingPaymentDoc = {
        ...rest,
        status: 'paid',
      };
      tx.set(paymentPath, restored as unknown as DocRecord);
      return true;
    });
  }

  async getPlanEndsAt(uid: string): Promise<string | null> {
    const status = (await this.store.get(`users/${uid}/billing/status`)) as UsageStatusDoc | null;
    return typeof status?.planEndsAt === 'string' && status.planEndsAt.length > 0
      ? status.planEndsAt
      : null;
  }
}
