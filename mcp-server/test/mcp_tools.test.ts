import { describe, expect, it } from 'vitest';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';
import { buildDataImportGuide } from '../src/guides/data_import.js';
import { createCarteiraMcpServer } from '../src/mcp/server.js';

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

  it('batchUpdateCardInvoices atualiza vários meses/cartões em 1 transação e desfaz em cascata', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_batch', clientName: 'Claude' };

    const c1 = await engine.upsertCard(ctx, { nickname: 'Parcelas', lastDigits: '6760', goalCents: 187847 });
    const c2 = await engine.upsertCard(ctx, { nickname: 'Assinaturas', lastDigits: '0061', goalCents: 115000 });

    const batch = await engine.batchUpdateCardInvoices(ctx, {
      items: [
        { cardId: c1.result.id, month: '2027-01', actualCents: 187847, note: 'Fatura C6 jan' },
        { cardId: c1.result.id, month: '2027-02', actualCents: 133521, note: 'Fatura C6 fev' },
        { cardId: c2.result.id, month: '2027-01', actualCents: 9980, note: 'Assinaturas jan' },
      ],
    });

    expect(batch.result.updatedCount).toBe(3);
    const jan = await engine.getMonthDetails('user_batch', '2027-01');
    const c1Jan = jan.cardInvoices.find((e) => e.sourceId === c1.result.id);
    const c2Jan = jan.cardInvoices.find((e) => e.sourceId === c2.result.id);
    expect(c1Jan?.actualCents).toBe(187847);
    expect(c1Jan?.note).toBe('Fatura C6 jan');
    expect(c2Jan?.actualCents).toBe(9980);

    // Desfazer o cartão c1 inclui o lote inteiro em cascata.
    const preview = await engine.previewUndo('user_batch', undefined, c1.mutation.id);
    expect(preview.map((m) => m.toolName)).toEqual(['batch_update_card_invoices', 'upsert_card']);
  });

  it('scheduleCardSeries agenda parcelas numeradas e encerra cartão automaticamente após o último mês', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_series', clientName: 'Claude' };

    const card = await engine.upsertCard(ctx, {
      nickname: 'Nubank',
      lastDigits: '6536',
      goalCents: 72500,
      applyFrom: '2026-12',
    });

    const scheduled = await engine.scheduleCardSeries(ctx, {
      cardId: card.result.id,
      startMonth: '2027-01',
      monthsCount: 6,
      amountCents: 72500,
      notePrefix: 'App Coders',
      startInstallmentNumber: 7,
      totalInstallments: 12,
      archiveAfterLastMonth: true,
    });

    expect(scheduled.result.scheduledMonths).toEqual([
      '2027-01',
      '2027-02',
      '2027-03',
      '2027-04',
      '2027-05',
      '2027-06',
    ]);
    expect(scheduled.result.archivedFrom).toBe('2027-07');
    expect(scheduled.result.entries[0].note).toBe('App Coders 7/12');
    expect(scheduled.result.entries[5].note).toBe('App Coders 12/12');

    // Cartão não aparece mais a partir de 2027-07.
    const jul = await engine.getMonthDetails('user_series', '2027-07');
    expect(jul.cardInvoices.filter((e) => e.sourceId === card.result.id)).toHaveLength(0);

    // Undo atômico reverte série e arquivamento.
    const undone = await engine.undoMutation('user_series', undefined, scheduled.mutation.id);
    expect(undone).toHaveLength(1);
    const baseAfter = await engine.listBaseMonth('user_series');
    expect(baseAfter.cards[0].validTo).toBeNull();
  });

  it('getOnboardingStatus cobra itens anuais e insights, e MCP não expõe switch_or_create_report', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_check', clientName: 'Claude' };

    await engine.setInitialInvestment(ctx, {
      initialInvestmentCents: 500000,
      firstMonth: '2026-12',
      openFinanceGuidanceStatus: 'uses_belvo',
    });
    await engine.upsertCard(ctx, { nickname: 'C6', goalCents: 100000 });

    const status = await engine.getOnboardingStatus('user_check');
    expect(status.counts.insights).toBe(0);
    expect(status.missingSteps.some((s) => s.includes('despesas anuais'))).toBe(true);
    expect(status.missingSteps.some((s) => s.includes('publish_insight'))).toBe(true);
    expect(status.assistantGuidance.virtualCardsPattern).toContain('cardFocus');
    expect(status.assistantGuidance.postSetupChecklist.length).toBeGreaterThanOrEqual(3);

    const server = createCarteiraMcpServer({ engine, uid: 'user_check', clientName: 'Claude' }) as unknown as {
      _registeredTools?: Record<string, unknown>;
    };
    const tools = Object.keys(server._registeredTools ?? {});
    expect(tools).not.toContain('switch_or_create_report');
    expect(tools).toContain('batch_update_card_invoices');
    expect(tools).toContain('schedule_card_series');
  });
  it('import_transactions faz dryRun, importa em lote, e deduplica', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_imp', clientName: 'Claude' };
    const items = [
      { date: '2026-11-05', description: 'Pix Mercado', amountCents: 12000, kind: 'expense' as const },
      { date: '2026-11-05', description: 'Pix Mercado', amountCents: 12000, kind: 'expense' as const },
      { date: '2026-11-30', description: 'Salário', amountCents: 800000, kind: 'income' as const },
      { date: '2027-03-01', description: 'Futuro', amountCents: 100, kind: 'expense' as const },
      { date: '05/11/2026', description: 'Data ruim', amountCents: 100, kind: 'expense' as const },
    ];

    const dry = await engine.importTransactions(ctx, { items, dryRun: true });
    expect(dry.mutation).toBeNull();
    expect(dry.result.importedCount).toBe(3);
    expect(dry.result.skippedCount).toBe(2);
    expect(dry.result.expenseCents).toBe(24000);
    expect((await engine.getMonthDetails('user_imp', '2026-11')).entries ?? []).toHaveLength(0);

    const first = await engine.importTransactions(ctx, { items });
    expect(first.result.importedCount).toBe(3);
    expect(first.mutation?.toolName).toBe('import_transactions');

    const again = await engine.importTransactions(ctx, { items });
    expect(again.result.importedCount).toBe(0);
    expect(again.result.duplicateCount).toBe(3);

    const server = createCarteiraMcpServer({ engine, uid: 'user_imp', clientName: 'Claude' }) as unknown as {
      _registeredTools?: Record<string, unknown>;
    };
    const tools = Object.keys(server._registeredTools ?? {});
    expect(tools).toContain('import_transactions');
    expect(tools).toContain('get_data_import_guide');
    const guide = buildDataImportGuide();
    expect(guide).toContain('https://mcp.cumbuca.com/mcp');
    expect(guide).toContain('https://panorama-mcp.belvo.com/mcp');
    expect(guide).toContain('UPX');
    expect(guide).toContain('mais de um conector');
  });
});
