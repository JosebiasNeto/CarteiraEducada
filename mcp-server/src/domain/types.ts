export type FlowKind = 'income' | 'expense';
export type EntryKind = 'income' | 'expense' | 'card';
export type EntrySource = 'recurring' | 'annual' | 'card' | 'oneOff' | 'adjustment';
export type EntryStatus = 'pending' | 'done' | 'skipped';
export type OnboardingState = 'not_started' | 'in_progress' | 'completed';
export type OpenFinanceGuidanceStatus = 'not_asked' | 'uses_belvo' | 'manual_statements';
export type InsightSeverity = 'info' | 'warning' | 'positive';
export type MutationStatus = 'applied' | 'undone';

export type ThemeMode = 'system' | 'light' | 'dark';
export type ColorPreset = 'gold' | 'emerald' | 'sapphire' | 'terracotta' | 'violet' | 'slate';
export type LayoutPreset =
  | 'executive'
  | 'cardFocus'
  | 'categoryRadar'
  | 'investorFirst'
  | 'cashflowPulse'
  | 'minimalZen'
  | 'detailed'
  | 'visual'
  | 'budgetEnvelope'
  | 'aiCoach';
export type UiDensity = 'comfortable' | 'compact';

export const LAYOUT_PRESETS: readonly LayoutPreset[] = [
  'executive',
  'cardFocus',
  'categoryRadar',
  'investorFirst',
  'cashflowPulse',
  'minimalZen',
  'detailed',
  'visual',
  'budgetEnvelope',
  'aiCoach',
];

/** Analisadores da aba Início, na ordem padrão. */
export const HOME_ANALYZERS = [
  { id: 'momentQuestion', label: 'Pergunta do momento', description: 'A dúvida mais importante para resolver com a IA.' },
  { id: 'spendable', label: 'Quanto ainda posso gastar', description: 'Metas dos cartões menos o gasto atual e as despesas avulsas.' },
  { id: 'dailySpendable', label: 'Quanto por dia', description: 'O que ainda dá para gastar, dividido pelos dias que faltam.' },
  { id: 'incomes', label: 'Receitas', description: 'O que entrou, quando, se estava previsto e a que se refere.' },
  { id: 'cards', label: 'Cartões', description: 'Gasto contra a meta de cada cartão, por banco.' },
  { id: 'bills', label: 'Contas', description: 'Contas a vencer, atrasadas e já pagas adiantado.' },
  { id: 'oneOffs', label: 'Despesas avulsas', description: 'Débito, Pix e tudo que saiu da conta fora das contas fixas.' },
  { id: 'categories', label: 'Categorias', description: 'Gastos somados por categoria.' },
  { id: 'extraIncome', label: 'Dinheiro a mais', description: 'Receitas que não estavam no Mês base.' },
  { id: 'toInvest', label: 'Para investir', description: 'Sobra esperada, depósito ou saque previsto e valor investido.' },
  { id: 'monthComparison', label: 'Comparação entre meses', description: 'O gasto real dos últimos meses, lado a lado.' },
  { id: 'recurringSpends', label: 'Gastos que se repetem', description: 'Despesas avulsas com o mesmo nome em dois ou mais meses.' },
  { id: 'monthPace', label: 'Como o mês deve fechar', description: 'Estimativa do gasto do mês mantendo o ritmo atual.' },
  { id: 'aiInsights', label: 'Recados da IA', description: 'O que a IA publicou com publish_insight.' },
] as const;

const HOME_ANALYZER_IDS: readonly string[] = HOME_ANALYZERS.map((a) => a.id);

export interface HomeAnalyzersPrefs {
  order: string[];
  hidden: string[];
  /** Perguntas do momento dispensadas no app. A IA só as preserva. */
  dismissed?: string[];
}

/** Ordem completa: a guardada, com os analisadores novos perto do vizinho padrão. */
export function normalizeHomeAnalyzers(
  stored: { order?: unknown; hidden?: unknown; dismissed?: unknown } | null | undefined,
): HomeAnalyzersPrefs {
  const known = (raw: unknown): string[] =>
    Array.isArray(raw)
      ? [...new Set(raw.filter((id): id is string => HOME_ANALYZER_IDS.includes(id as string)))]
      : [];
  const order = known(stored?.order);
  HOME_ANALYZER_IDS.forEach((id, index) => {
    if (order.includes(id)) return;
    const previous = HOME_ANALYZER_IDS.slice(0, index).reverse().find((p) => order.includes(p));
    order.splice(previous ? order.indexOf(previous) + 1 : 0, 0, id);
  });
  const dismissed = Array.isArray(stored?.dismissed)
    ? stored.dismissed.filter((id): id is string => typeof id === 'string').slice(-20)
    : [];
  return {
    order,
    hidden: known(stored?.hidden),
    ...(dismissed.length > 0 ? { dismissed } : {}),
  };
}

/** Recusa id que não existe, em vez de ignorar em silêncio. */
export function assertHomeAnalyzerIds(ids: string[]): void {
  const unknown = ids.filter((id) => !HOME_ANALYZER_IDS.includes(id));
  if (unknown.length > 0) {
    throw new Error(
      `Analisador desconhecido: ${unknown.join(', ')}. Use: ${HOME_ANALYZER_IDS.join(', ')}.`,
    );
  }
}

export interface UiPreferencesDoc {
  themeMode: ThemeMode;
  colorPreset: ColorPreset;
  /** Sem efeito desde a D45. Continua gravado porque apps antigos o exigem. */
  layoutPreset: LayoutPreset;
  density: UiDensity;
  showCategoryBreakdown?: boolean;
  variancePositiveHex?: string | null;
  varianceWarningHex?: string | null;
  varianceNegativeHex?: string | null;
  cardColors?: Record<string, string>;
  categoryColors?: Record<string, string>;
  /** Ordem e analisadores escondidos no Início. Ausente = padrão. */
  homeAnalyzers?: HomeAnalyzersPrefs | null;
  updatedAt?: string;
}

export const DEFAULT_UI_PREFERENCES: UiPreferencesDoc = {
  themeMode: 'system',
  colorPreset: 'gold',
  layoutPreset: 'executive',
  density: 'comfortable',
  showCategoryBreakdown: false,
  variancePositiveHex: null,
  varianceWarningHex: null,
  varianceNegativeHex: null,
  cardColors: {},
  categoryColors: {},
};

export const DEFAULT_ANNUAL_RATE_BPS = 1375;

/** Converte "AAAA-MM" (ex.: "2026-12") para inteiro yyyymm (ex.: 202612). */
export function parseMonth(input: string): number {
  const match = /^(\d{4})-(\d{2})$/.exec(input.trim());
  if (!match) {
    throw new Error(`Mês inválido "${input}". Use o formato AAAA-MM (ex.: 2026-12).`);
  }
  const year = Number(match[1]);
  const month = Number(match[2]);
  if (year < 2000 || year > 2100 || month < 1 || month > 12) {
    throw new Error(`Mês fora do intervalo permitido: "${input}".`);
  }
  return year * 100 + month;
}

/** Converte inteiro yyyymm (ex.: 202612) para "AAAA-MM". */
export function formatMonth(monthKey: number): string {
  const year = Math.floor(monthKey / 100);
  const month = monthKey % 100;
  return `${year}-${String(month).padStart(2, '0')}`;
}

/** Valida o dia do pagamento ("AAAA-MM-DD"): data real e nunca futura. */
export function parsePaidOn(input: string, nowIso: string): string {
  const value = input.trim();
  const parsed = /^\d{4}-\d{2}-\d{2}$/.test(value) ? new Date(`${value}T00:00:00.000Z`) : null;
  if (!parsed || Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== value) {
    throw new Error(`Dia do pagamento inválido "${input}". Use uma data real no formato AAAA-MM-DD.`);
  }
  if (value > nowIso.slice(0, 10)) {
    throw new Error(`Dia do pagamento no futuro: "${input}". Informe paidOn só do que já foi pago.`);
  }
  return value;
}

/** Data de vencimento no mês ("AAAA-MM-DD"). Dia que não existe vira o último. */
export function dueDateIn(monthKey: number, dueDay: number): string {
  const year = Math.floor(monthKey / 100);
  const month = monthKey % 100;
  const lastDay = new Date(Date.UTC(year, month, 0)).getUTCDate();
  return `${formatMonth(monthKey)}-${String(Math.min(dueDay, lastDay)).padStart(2, '0')}`;
}

export function currentMonthKey(now: Date = new Date()): number {
  return now.getFullYear() * 100 + (now.getMonth() + 1);
}

export function previousMonthKey(monthKey: number): number {
  const year = Math.floor(monthKey / 100);
  const month = monthKey % 100;
  return month === 1 ? (year - 1) * 100 + 12 : year * 100 + (month - 1);
}

export function nextMonthKey(monthKey: number): number {
  const year = Math.floor(monthKey / 100);
  const month = monthKey % 100;
  return month === 12 ? (year + 1) * 100 + 1 : year * 100 + (month + 1);
}

export function formatCents(cents: number): string {
  const neg = cents < 0;
  const abs = Math.abs(cents);
  const reais = Math.floor(abs / 100);
  const rem = abs % 100;
  const reaisFormatted = reais.toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.');
  return `${neg ? '- ' : ''}R$ ${reaisFormatted},${String(rem).padStart(2, '0')}`;
}

export function slugId(input: string): string {
  return input
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 48) || 'item';
}

export function inRange(month: number, validFrom: number | null, validTo: number | null): boolean {
  if (validFrom !== null && month < validFrom) return false;
  if (validTo !== null && month > validTo) return false;
  return true;
}

export interface UserProfileDoc {
  activeReportId: string;
  createdAt: string;
  updatedAt: string;
}

export interface ReportDoc {
  id: string;
  name: string;
  lastSeq: number;
  createdAt: string;
  updatedAt: string;
}

export interface SettingsDoc {
  firstMonth: number;
  initialInvestmentCents: number;
  annualRateBps: number;
  selicUpdatedAt: string | null;
  onboardingState: OnboardingState;
  openFinanceGuidanceStatus: OpenFinanceGuidanceStatus;
}

export interface CardVersionDoc {
  nickname: string;
  lastDigits: string | null;
  goalCents: number;
  validFrom: number | null;
  validTo: number | null;
}

export interface CardDoc {
  id: string;
  nickname: string;
  lastDigits: string | null;
  goalCents: number;
  validFrom: number | null;
  validTo: number | null;
  /** Banco da fatura: cartões do mesmo banco são uma fatura só. */
  bank?: string | null;
  sortOrder: number;
  versions: CardVersionDoc[];
}

export interface RecurringVersionDoc {
  name: string;
  amountCents: number;
  isInvestmentMove: boolean;
  category?: string | null;
  validFrom: number | null;
  validTo: number | null;
}

export interface RecurringDoc {
  id: string;
  kind: FlowKind;
  name: string;
  amountCents: number;
  isInvestmentMove: boolean;
  category?: string | null;
  validFrom: number | null;
  validTo: number | null;
  /** Dia do vencimento (1 a 31; em mês curto, o último dia). Ausente = sem vencimento. */
  dueDay?: number | null;
  sortOrder: number;
  versions: RecurringVersionDoc[];
}

export interface AnnualVersionDoc {
  kind: FlowKind;
  name: string;
  monthOfYear: number;
  amountCents: number;
  isInvestmentMove: boolean;
  validFrom: number | null;
  validTo: number | null;
}

export interface AnnualDoc {
  id: string;
  kind: FlowKind;
  name: string;
  monthOfYear: number;
  amountCents: number;
  isInvestmentMove: boolean;
  validFrom: number | null;
  validTo: number | null;
  versions: AnnualVersionDoc[];
}

export interface MonthDoc {
  monthKey: number;
  generatedAt: string;
}

/** A que se refere uma receita. Só rótulo: o dinheiro conta no mês em que entrou. */
export interface IncomeReference {
  monthKey: number | null;
  description: string | null;
}

/** Parte (depósito/pagamento importado) que compõe um item fixo. */
export interface EntryPart {
  id: string;
  cents: number;
  paidOn: string | null;
  externalId?: string | null;
}

export type QuestionReason = 'fixed_paid_again' | 'due_day' | 'income_reference';
export type QuestionStatus = 'open' | 'answered' | 'dismissed';

export interface QuestionOption {
  id: string;
  label: string;
  needs?: string;
}

export interface QuestionDoc {
  id: string;
  reason: QuestionReason;
  status: QuestionStatus;
  monthKey: number | null;
  entryId: string | null;
  itemId: string | null;
  question: string;
  options: QuestionOption[];
  suggestion?: number | null;
  answer: string | null;
  /** `fixed_paid_again`: a conta fixa que já estava paga. */
  fixedMonthKey?: number;
  fixedEntryId?: string;
  /** Transação que a resposta `same_payment` juntou à conta; a importação a trata como já lançada. */
  absorbed?: AbsorbedPayment | null;
  createdAt: string;
  answeredAt: string | null;
}

export interface AbsorbedPayment {
  id: string;
  monthKey: number;
  kind: EntryKind;
  name: string;
  cents: number;
  paidOn: string | null;
  externalId: string | null;
}

export interface MonthEntryDoc {
  id: string;
  monthKey: number;
  referenceMonthKey: number | null;
  kind: EntryKind;
  source: EntrySource;
  sourceId: string | null;
  name: string;
  baseCents: number;
  plannedCents: number;
  actualCents: number | null;
  goalCents: number | null;
  isInvestmentMove: boolean;
  status: EntryStatus;
  note: string | null;
  category?: string | null;
  categoryTotals?: Record<string, number> | null;
  /** Dia em que foi pago ou recebido (AAAA-MM-DD). Só informativo: não entra em cálculo. */
  paidOn?: string | null;
  /** Mês em que foi paga adiantada. Só em lançamento `skipped`, que aqui vale zero. */
  paidInMonthKey?: number | null;
  incomeReference?: IncomeReference | null;
  parts?: EntryPart[] | null;
  externalId?: string | null;
  updatedAt: string;
}

export interface InvestmentBankPosition {
  name: string;
  amountCents: number;
}

export interface InvestmentSnapshotDoc {
  monthKey: number;
  totalCents: number;
  banks: InvestmentBankPosition[];
  updatedAt: string;
}

export type InvestmentForecastType = 'deposito' | 'saque' | 'neutro';

export interface InsightDoc {
  id: string;
  title: string;
  body: string;
  severity: InsightSeverity;
  monthKey: number | null;
  createdAt: string;
  dismissed: boolean;
}

export interface MutationOp {
  path: string;
  before: Record<string, unknown> | null;
  after: Record<string, unknown> | null;
}

export interface MutationDoc {
  id: string;
  seq: number;
  createdAt: string;
  toolName: string;
  clientName: string;
  summary: string;
  entityKey: string;
  dependsOnEntities: string[];
  touches?: string[];
  ops: MutationOp[];
  status: MutationStatus;
  undoneAt: string | null;
  undoneByRootId: string | null;
}
