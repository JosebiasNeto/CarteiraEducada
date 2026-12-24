/** Duração de cada período de uso do MCP. */
export const USAGE_PERIOD_DAYS = 30;

/** Quantidade de períodos gratuitos de atualização pela IA. */
export const FREE_PERIODS = 2;

const PERIOD_MS = USAGE_PERIOD_DAYS * 24 * 60 * 60 * 1000;

/** Documento `users/{uid}/billing/status`. Datas em ISO UTC. */
export interface UsageStatusDoc {
  v: 1;
  periodsUsed: number;
  periodStartedAt: string | null;
  periodEndsAt: string | null;
  planEndsAt?: string | null;
}

const PLAN_REQUIRED_MESSAGE =
  'O período gratuito de atualização pela IA terminou, então nada foi gravado. Os dados continuam no app e ainda podem ser consultados aqui. Para voltar a atualizar, é preciso um plano. Saiba mais em https://carteiraeducada.web.app/planos.html';

export class PlanRequiredError extends Error {
  constructor(message = PLAN_REQUIRED_MESSAGE) {
    super(message);
    this.name = 'PlanRequiredError';
  }
}

export const LAST_FREE_PERIOD_NOTICE =
  'Este é o último período gratuito de 30 dias de atualização pela IA. Depois dele, consultar continua grátis, mas atualizar exigirá um plano. Avise a pessoa uma vez, sem insistir. Detalhes em https://carteiraeducada.web.app/planos.html';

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
  'register_early_payment',
  'import_transactions',
  'answer_question',
]);

/** Indica se há plano ativo no instante informado. */
export function isPlanActive(
  current: UsageStatusDoc | null | undefined,
  nowIso: string,
): boolean {
  return (
    typeof current?.planEndsAt === 'string' &&
    Date.parse(nowIso) < Date.parse(current.planEndsAt)
  );
}

/**
 * Novo estado quando a gravação abre um período, ou `null` se o atual ainda vale
 * ou se há plano ativo. O tempo parado entre dois períodos não conta.
 */
export function openPeriodIfNeeded(
  current: UsageStatusDoc | null,
  nowIso: string,
): UsageStatusDoc | null {
  if (isPlanActive(current, nowIso)) return null;
  const now = Date.parse(nowIso);
  if (current?.periodEndsAt && now < Date.parse(current.periodEndsAt)) return null;
  const next: UsageStatusDoc = {
    v: 1,
    periodsUsed: (current?.periodsUsed ?? 0) + 1,
    periodStartedAt: nowIso,
    periodEndsAt: new Date(now + PERIOD_MS).toISOString(),
  };
  // Mantém a chave ausente quando indefinida para preservar compatibilidade com testes antigos.
  if (current?.planEndsAt !== undefined) {
    next.planEndsAt = current.planEndsAt;
  }
  return next;
}
