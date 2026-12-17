import { describe, expect, it } from 'vitest';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';

describe('MutationEngine — ciclo completo MCP + Undo em cascata', () => {
  const fixedNow = () => new Date('2026-12-17T15:00:00.000Z');

  it('monta mês base, atualiza fatura e desfaz cartão em cascata sem apagar aluguel', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_1', clientName: 'ChatGPT' };

    const statusBefore = await engine.getOnboardingStatus('user_1');
    expect(statusBefore.onboardingState).toBe('not_started');
    expect(statusBefore.missingSteps.length).toBeGreaterThanOrEqual(4);

    await engine.setInitialInvestment(ctx, {
      initialInvestmentCents: 1000000,
      firstMonth: '2026-12',
      openFinanceGuidanceStatus: 'manual_statements',
    });

    const salaryMut = await engine.upsertRecurringItem(ctx, {
      kind: 'income',
      name: 'Salário',
      amountCents: 800000,
    });
    expect(salaryMut.result.amountCents).toBe(800000);

    await engine.upsertRecurringItem(ctx, {
      kind: 'expense',
      name: 'Aluguel',
      amountCents: 220000,
    });

    const cardMut = await engine.upsertCard(ctx, {
      nickname: 'Nubank',
      lastDigits: '1234',
      goalCents: 250000,
    });

    await engine.updateCardInvoice(ctx, {
      cardId: cardMut.result.id,
      month: '2026-12',
      actualCents: 210000,
      status: 'done',
      note: 'Assinaturas R$ 150 + compras',
    });

    const overview = await engine.getFinancialOverview('user_1', '2026-12');
    expect(overview.baseTotals.monthlySurplusToInvestCents).toBe(330000); // 8000 - 2200 - 2500
    expect(overview.investmentBalanceCents).toBe(790000); // 10000 - 2100 (fatura paga)

    // Preview de desfazer a criação do cartão deve incluir a fatura primeiro!
    const preview = await engine.previewUndo('user_1', undefined, cardMut.mutation.id);
    expect(preview.map((m) => m.toolName)).toEqual(['update_card_invoice', 'upsert_card']);

    // Executa Undo em cascata
    const undone = await engine.undoMutation('user_1', undefined, cardMut.mutation.id);
    expect(undone).toHaveLength(2);
    expect(undone.every((m) => m.status === 'undone')).toBe(true);

    // Cartão sumiu, mas Salário e Aluguel continuam intactos!
    const baseAfter = await engine.listBaseMonth('user_1');
    expect(baseAfter.cards).toHaveLength(0);
    expect(baseAfter.recurringIncomes).toHaveLength(1);
    expect(baseAfter.recurringExpenses).toHaveLength(1);
    expect(baseAfter.baseTotals.monthlySurplusToInvestCents).toBe(580000);
  });
});
