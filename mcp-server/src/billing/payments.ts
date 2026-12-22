import { FREE_PERIODS, UsageStatusDoc } from '../domain/usage_periods.js';
import { DataStore, DocRecord } from '../engine/store.js';
import { PLANS, PlanId } from './plans.js';

const DAY_MS = 24 * 60 * 60 * 1000;

export interface BillingPaymentDoc {
  uid: string | null;
  planId: PlanId;
  days: number;
  amountCents: number;
  livemode: boolean;
  status: 'paid' | 'refunded';
  paidAt: string;
  refundedAt?: string;
}

export interface ApplyPaymentInput {
  paymentIntentId: string;
  uid: string;
  planId: PlanId;
  livemode: boolean;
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

  async refundPayment(paymentIntentId: string): Promise<boolean> {
    const nowIso = this.nowFn().toISOString();

    return this.store.runTransaction(async (tx) => {
      // Todas as leituras acontecem antes das escritas.
      const paymentPath = `billingPayments/${paymentIntentId}`;
      const payment = (await tx.get(paymentPath)) as BillingPaymentDoc | null;
      if (!payment || payment.status === 'refunded') return false;

      const statusPath = payment.uid ? `users/${payment.uid}/billing/status` : null;
      const status = statusPath ? ((await tx.get(statusPath)) as UsageStatusDoc | null) : null;

      if (statusPath && status && status.planEndsAt) {
        const currentPlanEnd = Date.parse(status.planEndsAt);
        if (!Number.isNaN(currentPlanEnd)) {
          const nextPlanEndsAt = new Date(currentPlanEnd - payment.days * DAY_MS).toISOString();
          tx.set(statusPath, { ...status, planEndsAt: nextPlanEndsAt } as unknown as DocRecord);
        }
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
}
