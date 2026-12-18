import {
  AnnualDoc,
  AnnualVersionDoc,
  CardDoc,
  CardVersionDoc,
  inRange,
  InvestmentMoveDoc,
  MonthEntryDoc,
  monthRange,
  RecurringDoc,
  RecurringVersionDoc,
  SettingsDoc,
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

export interface MonthSummary {
  incomesCents: number;
  expensesCents: number;
  invoicesCents: number;
  spentCents: number;
  forecastSpentCents: number;
  availableNowCents: number;
  forecastBalanceCents: number;
}

export function computeMonthSummary(entries: MonthEntryDoc[]): MonthSummary {
  let incomesCents = 0;
  let expensesCents = 0;
  let invoicesCents = 0;
  let spentCents = 0;

  for (const e of entries) {
    if (e.status === 'skipped') continue;
    if (e.kind === 'income') {
      incomesCents += entryForecastCents(e);
    } else if (e.kind === 'expense') {
      expensesCents += entryForecastCents(e);
      if (e.status === 'done') {
        spentCents += entryValueCents(e);
      }
    } else if (e.kind === 'card') {
      invoicesCents += entryForecastCents(e);
      spentCents += e.status === 'done' ? entryValueCents(e) : (e.actualCents ?? 0);
    }
  }

  const forecastSpentCents = expensesCents + invoicesCents;
  return {
    incomesCents,
    expensesCents,
    invoicesCents,
    spentCents,
    forecastSpentCents,
    availableNowCents: incomesCents - spentCents,
    forecastBalanceCents: incomesCents - forecastSpentCents,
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

export function computeInvestmentBalance(params: {
  settings: SettingsDoc;
  entries: MonthEntryDoc[];
  moves: InvestmentMoveDoc[];
  untilMonthKey: number;
}): number {
  const { settings, entries, moves, untilMonthKey } = params;
  if (untilMonthKey < settings.firstMonth) return 0;

  let balance = settings.initialInvestmentCents;
  for (const m of monthRange(settings.firstMonth, untilMonthKey)) {
    for (const e of entries) {
      if (e.monthKey !== m || e.status !== 'done') continue;
      if (e.isInvestmentMove) continue;
      const val = entryValueCents(e);
      if (e.kind === 'income') balance += val;
      else balance -= val;
    }
    for (const mv of moves) {
      if (mv.monthKey === m) balance += mv.amountCents;
    }
  }
  return balance;
}
