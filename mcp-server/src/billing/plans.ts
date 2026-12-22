export interface PlanSpec {
  readonly days: number;
  readonly amountCents: number;
  readonly name: string;
}

export const PLANS = {
  month: {
    days: 30,
    amountCents: 990,
    name: 'Carteira Educada: 30 dias de atualização pela IA',
  },
  year: {
    days: 365,
    amountCents: 9900,
    name: 'Carteira Educada: 1 ano de atualização pela IA',
  },
} as const satisfies Record<string, PlanSpec>;

export type PlanId = keyof typeof PLANS;

export function isPlanId(value: unknown): value is PlanId {
  return typeof value === 'string' && Object.hasOwn(PLANS, value);
}
