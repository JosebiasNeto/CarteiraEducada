export type FlowKind = 'income' | 'expense';
export type EntryKind = 'income' | 'expense' | 'card';
export type EntrySource = 'recurring' | 'annual' | 'card' | 'oneOff' | 'adjustment';
export type EntryStatus = 'pending' | 'done' | 'skipped';
export type OnboardingState = 'not_started' | 'in_progress' | 'completed';
export type OpenFinanceGuidanceStatus = 'not_asked' | 'uses_belvo' | 'manual_statements';
export type InsightSeverity = 'info' | 'warning' | 'positive';
export type MutationStatus = 'applied' | 'undone';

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

export function monthRange(from: number, to: number): number[] {
  const out: number[] = [];
  let cur = from;
  while (cur <= to && out.length < 240) {
    out.push(cur);
    cur = nextMonthKey(cur);
  }
  return out;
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
  validFrom: number | null;
  validTo: number | null;
}

export interface RecurringDoc {
  id: string;
  kind: FlowKind;
  name: string;
  amountCents: number;
  isInvestmentMove: boolean;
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
  updatedAt: string;
}

export interface InvestmentMoveDoc {
  id: string;
  monthKey: number;
  amountCents: number;
  note: string | null;
  createdAt: string;
}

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
