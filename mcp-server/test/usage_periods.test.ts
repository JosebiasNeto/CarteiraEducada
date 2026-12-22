import { describe, expect, it } from 'vitest';
import { openPeriodIfNeeded, UsageStatusDoc } from '../src/domain/usage_periods.js';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';

const START = '2026-12-01T12:00:00.000Z';
const END = '2026-12-31T12:00:00.000Z';
const ctx = { uid: 'u1', clientName: 'Claude' };
const card = { nickname: 'Nubank', lastDigits: '1234', goalCents: 100000 };

function setup(meterUsage?: boolean) {
  const store = new InMemoryDataStore();
  const clock = { now: START };
  const engine = new MutationEngine(
    store,
    () => new Date(clock.now),
    meterUsage === undefined ? undefined : { meterUsage },
  );
  const status = () => store.get('users/u1/billing/status');
  return { clock, engine, status };
}

describe('openPeriodIfNeeded', () => {
  const first: UsageStatusDoc = { v: 1, periodsUsed: 1, periodStartedAt: START, periodEndsAt: END };

  it('abre o primeiro período de 30 dias', () => {
    expect(openPeriodIfNeeded(null, START)).toEqual(first);
  });

  it('só abre outro quando o atual termina', () => {
    expect(openPeriodIfNeeded(first, '2026-12-31T11:59:59.999Z')).toBeNull();
    expect(openPeriodIfNeeded(first, END)?.periodsUsed).toBe(2);
  });

  it('não conta os meses parados', () => {
    const later = '2027-06-10T09:00:00.000Z';
    expect(openPeriodIfNeeded(first, later)).toMatchObject({ periodsUsed: 2, periodStartedAt: later });
  });
});

describe('MutationEngine — contagem de uso', () => {
  it('fica desligada por padrão', async () => {
    const { engine, status } = setup();
    await engine.upsertCard(ctx, card);
    expect(await status()).toBeNull();
  });

  it('conta uma vez por período, sem bloquear do terceiro em diante', async () => {
    const { clock, engine, status } = setup(true);
    await engine.upsertCard(ctx, card);
    await engine.upsertCard(ctx, { ...card, nickname: 'Inter', lastDigits: '9999' });
    expect(await status()).toMatchObject({ periodsUsed: 1, periodEndsAt: END });

    for (const [now, periods] of [['2027-01-05T00:00:00.000Z', 2], ['2027-03-01T00:00:00.000Z', 3]] as const) {
      clock.now = now;
      await engine.upsertCard(ctx, { ...card, goalCents: 100000 + periods });
      expect(await status()).toMatchObject({ periodsUsed: periods });
    }
  });

  it('não conta consulta, onboarding, insight nem simulação de importação', async () => {
    const { engine, status } = setup(true);
    await engine.getOnboardingStatus('u1');
    await engine.getMonthDetails('u1', '2026-12');
    await engine.setOnboardingProgress(ctx, { onboardingState: 'in_progress' });
    await engine.publishInsight(ctx, { title: 'Oi', body: 'Teste' });
    const items = [{ date: '2026-11-05', description: 'Pix', amountCents: 100, kind: 'expense' as const }];
    await engine.importTransactions(ctx, { items, dryRun: true });
    expect(await status()).toBeNull();

    await engine.importTransactions(ctx, { items });
    expect(await status()).toMatchObject({ periodsUsed: 1 });
  });

  it('não conta gravação que falha', async () => {
    const { engine, status } = setup(true);
    await expect(engine.archiveCard(ctx, { cardId: 'nao-existe' })).rejects.toThrow();
    expect(await status()).toBeNull();
  });

  it('fica fora do histórico e não muda com o Desfazer', async () => {
    const { clock, engine, status } = setup(true);
    const { mutation } = await engine.upsertCard(ctx, card);
    const before = await status();
    expect(mutation.ops.some((op) => op.path.includes('billing'))).toBe(false);

    clock.now = '2027-02-15T00:00:00.000Z';
    await engine.undoMutation('u1', undefined, mutation.id);
    expect(await status()).toEqual(before);
  });
});
