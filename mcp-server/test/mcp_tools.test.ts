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
    expect(statusBefore.assistantGuidance.confirmationRule).toContain('NUNCA grave');
    expect(statusBefore.assistantGuidance.dataCollectionFunnel.step2_recommendBelvo).toContain('Belvo');

    await engine.setInitialInvestment(ctx, {
      initialInvestmentCents: 1000000,
      firstMonth: '2026-12',
      openFinanceGuidanceStatus: 'manual_statements',
    });

    const salaryMut = await engine.upsertRecurringItem(ctx, {
      kind: 'income',
      name: 'Salário',
      amountCents: 800000,
      category: 'Renda',
    });
    expect(salaryMut.result.amountCents).toBe(800000);
    expect(salaryMut.result.category).toBe('Renda');

    await engine.upsertRecurringItem(ctx, {
      kind: 'expense',
      name: 'Aluguel',
      amountCents: 220000,
      category: 'Moradia',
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
      categoryTotals: { Assinaturas: 15000, Alimentação: 195000 },
    });

    const overview = await engine.getFinancialOverview('user_1', '2026-12');
    expect(overview.baseTotals.monthlySurplusToInvestCents).toBe(330000); // 8000 - 2200 - 2500
    expect(overview.investmentBalanceCents).toBe(790000); // 10000 - 2100 (fatura paga)
    expect(overview.cards[0].categoryTotals).toEqual({
      Assinaturas: 15000,
      Alimentação: 195000,
    });
    expect(overview.assistantGuidance.personalizationQuestions.length).toBeGreaterThanOrEqual(3);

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

  it('persiste personalização dos 10 modos, categorizador e cores granulares via MCP', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_2', clientName: 'Claude' };

    const initial = await engine.getUiPreferences('user_2');
    expect(Object.keys(initial.availableLayouts)).toHaveLength(10);
    expect(initial.preferences.layoutPreset).toBe('executive');
    expect(initial.preferences.showCategoryBreakdown).toBe(false);

    const updated = await engine.updateUiPreferences(ctx, {
      layoutPreset: 'categoryRadar',
      showCategoryBreakdown: true,
      variancePositiveHex: '#22c55e',
      varianceWarningHex: '#eab308',
      varianceNegativeHex: '#ef4444',
      cardColors: { 'Nubank •1234': '#820ad1' },
      categoryColors: { Alimentação: '#f97316' },
    });

    expect(updated.layoutPreset).toBe('categoryRadar');
    expect(updated.showCategoryBreakdown).toBe(true);
    expect(updated.variancePositiveHex).toBe('#22C55E');
    expect(updated.cardColors).toEqual({ 'Nubank •1234': '#820AD1' });
    expect(updated.categoryColors).toEqual({ Alimentação: '#F97316' });

    await expect(
      engine.updateUiPreferences(ctx, { variancePositiveHex: 'verde' }),
    ).rejects.toThrow();
  });
});
