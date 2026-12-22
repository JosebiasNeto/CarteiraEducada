/** Duração de cada período de uso do MCP. */
export const USAGE_PERIOD_DAYS = 30;

const PERIOD_MS = USAGE_PERIOD_DAYS * 24 * 60 * 60 * 1000;

/** Documento `users/{uid}/billing/status`. Datas em ISO UTC. */
export interface UsageStatusDoc {
  v: 1;
  periodsUsed: number;
  periodStartedAt: string;
  periodEndsAt: string;
}

/** Só a gravação de dados financeiros conta como uso. */
export const USAGE_TOOLS: ReadonlySet<string> = new Set([
  'update_investment_balance',
  'upsert_card',
  'archive_card',
  'update_card_invoice',
  'batch_update_card_invoices',
  'schedule_card_series',
  'upsert_recurring_item',
  'archive_recurring_item',
  'upsert_annual_item',
  'archive_annual_item',
  'upsert_month_entry',
  'mark_entry_status',
  'import_transactions',
]);

/**
 * Novo estado quando a gravação abre um período, ou `null` se o atual ainda vale.
 * O tempo parado entre dois períodos não conta.
 */
export function openPeriodIfNeeded(
  current: UsageStatusDoc | null,
  nowIso: string,
): UsageStatusDoc | null {
  const now = Date.parse(nowIso);
  if (current && now < Date.parse(current.periodEndsAt)) return null;
  return {
    v: 1,
    periodsUsed: (current?.periodsUsed ?? 0) + 1,
    periodStartedAt: nowIso,
    periodEndsAt: new Date(now + PERIOD_MS).toISOString(),
  };
}
