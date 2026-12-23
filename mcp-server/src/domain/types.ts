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

export const LAYOUT_PRESET_CATALOG: Record<
  LayoutPreset,
  { label: string; description: string; bestFor: string }
> = {
  executive: {
    label: 'Executivo',
    description: 'Foco equilibrado em metas dos cartões, totais do mês, sobra e alertas curtos.',
    bestFor: 'Quem quer abrir o app e entender o mês em 10 segundos.',
  },
  cardFocus: {
    label: 'Foco no Cartão',
    description: 'Mostra o gasto fechado dos cartões e quanto ainda falta gastar na meta em destaque.',
    bestFor: 'Quem não curte categorizar gastos e controla a vida pelo teto do cartão.',
  },
  categoryRadar: {
    label: 'Radar de Categorias',
    description: 'Coloca o categorizador de gastos no topo com barra proporcional e lista colorida.',
    bestFor: 'Quem gosta de classificar e acompanhar cada categoria de gasto.',
  },
  investorFirst: {
    label: 'Investidor',
    description: 'Destaca valor investido, sobra para investir e curva de projeção.',
    bestFor: 'Quem prioriza acompanhar patrimônio por banco, histórico de investimentos e projeção.',
  },
  cashflowPulse: {
    label: 'Pulso do Caixa',
    description: 'Contrasta o que já entrou/saiu até agora versus o saldo livre restante do mês.',
    bestFor: 'Quem prefere acompanhar o dinheiro real que ainda sobra na conta.',
  },
  minimalZen: {
    label: 'Minimalista',
    description: 'Apenas os 3 números essenciais do mês, sem excesso de cards ou listas.',
    bestFor: 'Quem busca zero ruído visual e leitura ultra rápida.',
  },
  detailed: {
    label: 'Detalhado',
    description: 'Resumo expandido, últimos lançamentos e até 5 leituras da IA na tela inicial.',
    bestFor: 'Quem gosta de conferir linha por linha antes de tomar decisões.',
  },
  visual: {
    label: 'Visual',
    description: 'Gráfico/barra de alocação proporcional no topo combinando despesas, cartões e sobra.',
    bestFor: 'Quem entende melhor finanças vendo proporções e barras visuais.',
  },
  budgetEnvelope: {
    label: 'Envelopes / Orçamento',
    description: 'Divide a renda em blocos claros: Essenciais do caixa, Cartões e Sobra p/ investir.',
    bestFor: 'Quem gosta de pensar em tetos por bloco de orçamento.',
  },
  aiCoach: {
    label: 'Copiloto IA',
    description: 'Coloca os insights, alertas e sugestões da sua IA no topo junto com o resumo.',
    bestFor: 'Quem quer o app funcionando como um painel de acompanhamento guiado pela IA.',
  },
};

export interface UiPreferencesDoc {
  themeMode: ThemeMode;
  colorPreset: ColorPreset;
  layoutPreset: LayoutPreset;
  density: UiDensity;
  showCategoryBreakdown?: boolean;
  variancePositiveHex?: string | null;
  varianceWarningHex?: string | null;
  varianceNegativeHex?: string | null;
  cardColors?: Record<string, string>;
  categoryColors?: Record<string, string>;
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
  ops: MutationOp[];
  status: MutationStatus;
  undoneAt: string | null;
  undoneByRootId: string | null;
}
