import {
  AnnualDoc,
  AnnualVersionDoc,
  CardDoc,
  CardVersionDoc,
  inRange,
  InvestmentForecastType,
  InvestmentSnapshotDoc,
  MonthEntryDoc,
  RecurringDoc,
  RecurringVersionDoc,
  SettingsDoc,
  slugId,
} from './types.js';

export function resolveCardAt(card: CardDoc, monthKey: number): CardVersionDoc | null {
  const versions = card.versions.length > 0
    ? card.versions
    : [{
        nickname: card.nickname,
        lastDigits: card.lastDigits,
        goalCents: card.goalCents,
        validFrom: card.validFrom,
        validTo: card.validTo,
      }];
  return versions.find((v) => inRange(monthKey, v.validFrom, v.validTo)) ?? null;
}

export function resolveRecurringAt(item: RecurringDoc, monthKey: number): RecurringVersionDoc | null {
  const versions = item.versions.length > 0
    ? item.versions
    : [{
        name: item.name,
        amountCents: item.amountCents,
        isInvestmentMove: item.isInvestmentMove,
        category: item.category ?? null,
        validFrom: item.validFrom,
        validTo: item.validTo,
      }];
  return versions.find((v) => inRange(monthKey, v.validFrom, v.validTo)) ?? null;
}

export function resolveAnnualAt(item: AnnualDoc, monthKey: number): AnnualVersionDoc | null {
  const versions = item.versions.length > 0
    ? item.versions
    : [{
        kind: item.kind,
        name: item.name,
        monthOfYear: item.monthOfYear,
        amountCents: item.amountCents,
        isInvestmentMove: item.isInvestmentMove,
        validFrom: item.validFrom,
        validTo: item.validTo,
      }];
  return versions.find((v) => inRange(monthKey, v.validFrom, v.validTo)) ?? null;
}

export function cardLabel(nickname: string, lastDigits: string | null): string {
  return lastDigits && lastDigits.trim().length > 0 ? `${nickname} •${lastDigits}` : nickname;
}

export function generateMonthEntries(params: {
  monthKey: number;
  recurring: RecurringDoc[];
  annual: AnnualDoc[];
  cards: CardDoc[];
  nowIso: string;
}): MonthEntryDoc[] {
  const { monthKey, recurring, annual, cards, nowIso } = params;
  const entries: MonthEntryDoc[] = [];
  const monthOfYear = monthKey % 100;

  const sortedRecurring = [...recurring].sort((a, b) => a.sortOrder - b.sortOrder);
  for (const item of sortedRecurring) {
    const active = resolveRecurringAt(item, monthKey);
    if (!active) continue;
    entries.push({
      id: `recurring_${item.id}`,
      monthKey,
      referenceMonthKey: null,
      kind: item.kind,
      source: 'recurring',
      sourceId: item.id,
      name: active.name,
      baseCents: active.amountCents,
      plannedCents: active.amountCents,
      actualCents: null,
      goalCents: null,
      isInvestmentMove: active.isInvestmentMove,
      status: 'pending',
      note: null,
      category: active.category ?? item.category ?? null,
      updatedAt: nowIso,
    });
  }

  for (const item of annual) {
    const active = resolveAnnualAt(item, monthKey);
    if (!active || active.monthOfYear !== monthOfYear) continue;
    entries.push({
      id: `annual_${item.id}`,
      monthKey,
      referenceMonthKey: null,
      kind: active.kind,
      source: 'annual',
      sourceId: item.id,
      name: active.name,
      baseCents: active.amountCents,
      plannedCents: active.amountCents,
      actualCents: null,
      goalCents: null,
      isInvestmentMove: active.isInvestmentMove,
      status: 'pending',
      note: null,
      updatedAt: nowIso,
    });
  }

  const sortedCards = [...cards].sort((a, b) => a.sortOrder - b.sortOrder);
  for (const card of sortedCards) {
    const active = resolveCardAt(card, monthKey);
    if (!active) continue;
    entries.push({
      id: `card_${card.id}`,
      monthKey,
      referenceMonthKey: null,
      kind: 'card',
      source: 'card',
      sourceId: card.id,
      name: cardLabel(active.nickname, active.lastDigits),
      baseCents: active.goalCents,
      plannedCents: active.goalCents,
      actualCents: null,
      goalCents: active.goalCents,
      isInvestmentMove: false,
      status: 'pending',
      note: null,
      updatedAt: nowIso,
    });
  }

  return entries;
}

export function entryValueCents(e: MonthEntryDoc): number {
  return e.actualCents ?? e.plannedCents;
}

export function entryForecastCents(e: MonthEntryDoc): number {
  const val = entryValueCents(e);
  if (e.kind === 'card' && e.status !== 'done' && val < e.plannedCents) {
    return e.plannedCents;
  }
  return val;
}

/**
 * Despesas avulsas do mês: tudo que saiu (ou vai sair) do caixa sem ser fixo
 * nem anual do Mês Base. O app mostra o grupo como uma única despesa.
 */
export function groupOneOffExpenses(entries: MonthEntryDoc[]) {
  const list = entries.filter(
    (e) =>
      e.kind === 'expense' &&
      (e.source === 'oneOff' || e.source === 'adjustment') &&
      e.status !== 'skipped' &&
      !e.isInvestmentMove,
  );
  const paid = list.filter((e) => e.status === 'done');
  const sum = (items: MonthEntryDoc[]) => items.reduce((acc, e) => acc + entryForecastCents(e), 0);
  return {
    label: 'Despesas avulsas',
    totalCents: sum(list),
    paidCents: sum(paid),
    paidCount: paid.length,
    pendingCount: list.length - paid.length,
    entries: list,
  };
}

export interface MonthSummary {
  incomesCents: number;
  expensesCents: number;
  invoicesCents: number;
  spentCents: number;
  forecastSpentCents: number;
  availableNowCents: number;
  forecastBalanceCents: number;
  expectedIncomesCents: number;
  realizedIncomesCents: number;
  expectedExpensesCents: number;
  realizedExpensesCents: number;
  currentBalanceCents: number;
  unplannedIncomesCents: number;
  unplannedExpensesCents: number;
  investmentForecastCents: number;
  investmentForecastType: InvestmentForecastType;
}

export function computeMonthSummary(entries: MonthEntryDoc[]): MonthSummary {
  let incomesCents = 0;
  let expensesCents = 0;
  let invoicesCents = 0;
  let spentCents = 0;
  let expectedIncomesCents = 0;
  let realizedIncomesCents = 0;
  let expectedExpensesCents = 0;
  let realizedExpensesCents = 0;
  let unplannedIncomesCents = 0;
  let unplannedExpensesCents = 0;
  let investmentForecastCents = 0;

  for (const e of entries) {
    if (e.status === 'skipped') continue;
    // Conta de outro mês paga adiantada não era esperada neste.
    const isPlanned =
      (e.referenceMonthKey === null || e.referenceMonthKey === e.monthKey) &&
      (e.source === 'recurring' ||
        e.source === 'annual' ||
        e.source === 'card' ||
        e.status === 'pending');
    const isUnplanned = e.source === 'oneOff' || e.source === 'adjustment';
    const forecast = entryForecastCents(e);
    const value = entryValueCents(e);

    if (e.kind === 'income') {
      incomesCents += forecast;
      if (isPlanned) {
        expectedIncomesCents += e.plannedCents;
      }
      if (e.status === 'done') {
        realizedIncomesCents += value;
      }
      if (isUnplanned && !e.isInvestmentMove) {
        unplannedIncomesCents += forecast;
      }
      if (!e.isInvestmentMove) {
        investmentForecastCents += forecast;
      }
    } else if (e.kind === 'expense') {
      expensesCents += forecast;
      if (e.status === 'done') {
        spentCents += value;
        realizedExpensesCents += value;
      }
      if (isPlanned) {
        expectedExpensesCents += e.plannedCents;
      }
      if (isUnplanned && !e.isInvestmentMove) {
        unplannedExpensesCents += forecast;
      }
      if (!e.isInvestmentMove) {
        investmentForecastCents -= forecast;
      }
    } else if (e.kind === 'card') {
      // Maior entre a meta e o gasto, mesmo com a fatura paga.
      const expected = Math.max(e.goalCents ?? e.baseCents, e.actualCents ?? 0);
      invoicesCents += expected;
      spentCents += e.status === 'done' ? value : (e.actualCents ?? 0);
      expectedExpensesCents += expected;
      if (e.status === 'done') {
        realizedExpensesCents += value;
      }
      if (!e.isInvestmentMove) {
        investmentForecastCents -= expected;
      }
    }
  }

  const forecastSpentCents = expensesCents + invoicesCents;
  const investmentForecastType: InvestmentForecastType =
    investmentForecastCents > 0
      ? 'deposito'
      : investmentForecastCents < 0
        ? 'saque'
        : 'neutro';

  return {
    incomesCents,
    expensesCents,
    invoicesCents,
    spentCents,
    forecastSpentCents,
    availableNowCents: incomesCents - spentCents,
    forecastBalanceCents: incomesCents - forecastSpentCents,
    expectedIncomesCents,
    realizedIncomesCents,
    expectedExpensesCents,
    realizedExpensesCents,
    currentBalanceCents: realizedIncomesCents - realizedExpensesCents,
    unplannedIncomesCents,
    unplannedExpensesCents,
    investmentForecastCents,
    investmentForecastType,
  };
}

export function computeBaseTotals(params: {
  monthKey: number;
  recurring: RecurringDoc[];
  cards: CardDoc[];
}): MonthSummary {
  const entries = generateMonthEntries({
    monthKey: params.monthKey,
    recurring: params.recurring,
    annual: [],
    cards: params.cards,
    nowIso: '',
  });
  return computeMonthSummary(entries);
}

export function effectiveInvestmentSnapshots(
  settings: Pick<SettingsDoc, 'firstMonth' | 'initialInvestmentCents'> | null | undefined,
  snapshots: InvestmentSnapshotDoc[],
): InvestmentSnapshotDoc[] {
  const list = [...snapshots];
  if (
    settings &&
    settings.initialInvestmentCents > 0 &&
    !list.some((s) => s.monthKey === settings.firstMonth)
  ) {
    list.push({
      monthKey: settings.firstMonth,
      totalCents: settings.initialInvestmentCents,
      banks: [],
      updatedAt: '',
    });
  }
  return list.sort((a, b) => a.monthKey - b.monthKey);
}

export function investedAt(
  snapshots: InvestmentSnapshotDoc[],
  monthKey: number,
): InvestmentSnapshotDoc | null {
  let latest: InvestmentSnapshotDoc | null = null;
  for (const s of snapshots) {
    if (s.monthKey <= monthKey && (!latest || s.monthKey > latest.monthKey)) {
      latest = s;
    }
  }
  return latest;
}

/** Faturas somadas por banco, só com o valor real. Cartões sem banco ficam juntos. */
export function groupInvoicesByBank(
  invoices: MonthEntryDoc[],
  cards: CardDoc[],
): Array<{ bank: string | null; actualCents: number; cards: string[] }> {
  const groups = new Map<string, { bank: string | null; actualCents: number; cards: string[] }>();
  for (const e of invoices) {
    if (e.status === 'skipped') continue;
    const bank = cards.find((c) => c.id === e.sourceId)?.bank ?? null;
    const key = bank ? slugId(bank) : '';
    const group = groups.get(key) ?? { bank, actualCents: 0, cards: [] };
    group.actualCents += e.actualCents ?? 0;
    group.cards.push(e.name);
    groups.set(key, group);
  }
  return [...groups.values()];
}

/** Diferença máxima para um nome parecido ainda ser tratado como a conta fixa. */
const NEAR_VALUE_RATIO = 0.1;

/**
 * A transação do extrato parece um item fixo do mês? Mesmo nome ou, com valor
 * igual ou próximo, um nome contido no outro (por palavras inteiras).
 */
export function looksLikeFixedEntry(
  transaction: { name: string; cents: number },
  entry: MonthEntryDoc,
): boolean {
  const a = slugId(transaction.name);
  const b = slugId(entry.name);
  if (a === b) return true;
  const [short, long] = a.length <= b.length ? [a, b] : [b, a];
  if (short.length < 3 || !`-${long}-`.includes(`-${short}-`)) return false;
  const expected = entryValueCents(entry);
  return Math.abs(transaction.cents - expected) <= expected * NEAR_VALUE_RATIO;
}
