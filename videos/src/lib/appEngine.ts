/**
 * Espelho em TypeScript das regras de negócio do Carteira Educada:
 * - lib/core/money/money.dart
 * - lib/domain/rules/card_rules.dart
 * - lib/domain/rules/month_summary.dart
 */

export type GoalLevel = "ok" | "near" | "over";

export const NEAR_GOAL_PERCENT = 80;

export type GoalProgress = {
  spentCents: number;
  goalCents: number;
  remainingCents: number;
  percent: number | null;
  fraction: number;
  level: GoalLevel;
};

export type AppFlowItem = {
  name: string;
  amountCents: number;
  isDone: boolean;
  isCardDetail?: boolean;
  isSkipped?: boolean;
};

export type AppCardState = {
  id: number;
  name: string;
  goalCents: number;
  actualCents: number | null;
  isDone: boolean;
  isSkipped?: boolean;
};

export type AppCardSummary = {
  card: AppCardState;
  goalCents: number;
  actualCents: number | null;
  spentCents: number;
  forecastCents: number;
  progress: GoalProgress;
};

export type AppMonthInput = {
  incomes: AppFlowItem[];
  expenses: AppFlowItem[];
  cards: AppCardState[];
};

export type AppMonthSummary = {
  incomesCents: number;
  expensesCents: number;
  invoicesCents: number;
  spentCents: number;
  forecastSpentCents: number;
  availableNowCents: number;
  forecastBalanceCents: number;
  cards: AppCardSummary[];
  cardsProgress: GoalProgress;
};

export type AppBaseTotals = {
  incomesCents: number;
  expensesCents: number;
  invoicesCents: number;
  sobraParaInvestirCents: number;
};

/** Formata centavos inteiros exatamente como `formatCents` em Dart (`R$ 1.234,56`). */
export function formatCents(cents: number, withSymbol = true): string {
  const rounded = Math.trunc(cents);
  const negative = rounded < 0;
  const abs = Math.abs(rounded);
  const reais = Math.floor(abs / 100);
  const centavos = String(abs % 100).padStart(2, "0");
  const digits = String(reais);
  let grouped = "";
  for (let i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 === 0) {
      grouped += ".";
    }
    grouped += digits[i];
  }
  const number = `${grouped},${centavos}`;
  const text = withSymbol ? `R$ ${number}` : number;
  return negative ? `-${text}` : text;
}

/** Espelho exato de `GoalProgress` (`lib/domain/rules/card_rules.dart`). */
export function computeGoalProgress(spentCents: number, goalCents: number): GoalProgress {
  const remainingCents = goalCents - spentCents;
  const percent = goalCents <= 0 ? null : Math.trunc((spentCents * 100) / goalCents);
  const fraction =
    goalCents <= 0
      ? spentCents > 0
        ? 1
        : 0
      : Math.max(0, Math.min(1, spentCents / goalCents));
  const level: GoalLevel =
    spentCents > goalCents
      ? "over"
      : percent !== null && percent >= NEAR_GOAL_PERCENT
        ? "near"
        : "ok";

  return {
    spentCents,
    goalCents,
    remainingCents,
    percent,
    fraction,
    level,
  };
}

/**
 * Regra de gasto real da fatura até agora (`CardStatus.spentCents`).
 * Paga sem valor informado fica em zero; em aberto mostra `actualCents ?? 0`.
 */
export function cardSpentCents(card: AppCardState): number {
  return card.actualCents ?? 0;
}

/**
 * Regra de previsão da fatura (`MonthEntry.forecastCents`):
 * - Paga (`isDone`): vale o valor real (`actualCents ?? 0`), mesmo abaixo da meta.
 * - Em aberto: usa o maior entre a meta e o valor atual informado.
 */
export function cardForecastCents(card: AppCardState): number {
  if (card.isDone) {
    return card.actualCents ?? 0;
  }
  return Math.max(card.goalCents, card.actualCents ?? 0);
}

/** Espelho exato de `MonthSummary.of` (`lib/domain/rules/month_summary.dart`). */
export function computeMonthSummary(input: AppMonthInput): AppMonthSummary {
  const activeIncomes = input.incomes.filter((i) => !i.isSkipped && !i.isCardDetail);
  const activeExpenses = input.expenses.filter((e) => !e.isSkipped && !e.isCardDetail);
  const activeCards = input.cards.filter((c) => !c.isSkipped);

  const incomesCents = activeIncomes.reduce((sum, i) => sum + i.amountCents, 0);
  const expensesCents = activeExpenses.reduce((sum, e) => sum + e.amountCents, 0);
  const paidExpenses = activeExpenses
    .filter((e) => e.isDone)
    .reduce((sum, e) => sum + e.amountCents, 0);

  const cards: AppCardSummary[] = activeCards.map((card) => {
    const spent = cardSpentCents(card);
    const forecast = cardForecastCents(card);
    return {
      card,
      goalCents: card.goalCents,
      actualCents: card.actualCents,
      spentCents: spent,
      forecastCents: forecast,
      progress: computeGoalProgress(spent, card.goalCents),
    };
  });

  const invoicesCents = cards.reduce((sum, c) => sum + c.forecastCents, 0);
  const spentCents = cards.reduce((sum, c) => sum + c.spentCents, paidExpenses);
  const forecastSpentCents = expensesCents + invoicesCents;

  const totalCardSpent = cards.reduce((sum, c) => sum + c.spentCents, 0);
  const totalCardGoal = cards.reduce((sum, c) => sum + c.goalCents, 0);

  return {
    incomesCents,
    expensesCents,
    invoicesCents,
    spentCents,
    forecastSpentCents,
    availableNowCents: incomesCents - spentCents,
    forecastBalanceCents: incomesCents - forecastSpentCents,
    cards,
    cardsProgress: computeGoalProgress(totalCardSpent, totalCardGoal),
  };
}

/** Espelho exato dos totais da aba Mês base e "Sobra para investir". */
export function computeBaseTotals(
  incomes: Array<{amountCents: number}>,
  expenses: Array<{amountCents: number; isCardDetail?: boolean}>,
  cards: Array<{goalCents: number}>,
): AppBaseTotals {
  const incomesCents = incomes.reduce((sum, i) => sum + i.amountCents, 0);
  const expensesCents = expenses
    .filter((e) => !e.isCardDetail)
    .reduce((sum, e) => sum + e.amountCents, 0);
  const invoicesCents = cards.reduce((sum, c) => sum + c.goalCents, 0);
  return {
    incomesCents,
    expensesCents,
    invoicesCents,
    sobraParaInvestirCents: incomesCents - expensesCents - invoicesCents,
  };
}
