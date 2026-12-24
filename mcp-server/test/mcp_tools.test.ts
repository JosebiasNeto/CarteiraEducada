import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { InMemoryTransport } from '@modelcontextprotocol/sdk/inMemory.js';
import { describe, expect, it } from 'vitest';
import {
  computeMonthSummary,
  effectiveInvestmentSnapshots,
  investedAt,
} from '../src/domain/calculations.js';
import { InvestmentSnapshotDoc, MonthEntryDoc } from '../src/domain/types.js';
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

    await engine.setOnboardingProgress(ctx, {
      onboardingState: 'in_progress',
      openFinanceGuidanceStatus: 'manual_statements',
    });

    await engine.updateInvestmentBalance(ctx, {
      month: '2026-12',
      totalCents: 1000000,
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
    expect(overview.investments.currentTotalCents).toBe(1000000); // fatura paga NÃO altera valor investido
    expect(overview.investments.informedMonth).toBe('2026-12');
    expect(overview.investments.projection).toBeNull();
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

  it('persiste analisadores do Início e cores granulares via MCP, sem perder o que apps antigos gravaram', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_2', clientName: 'Claude' };

    const initial = await engine.getUiPreferences('user_2');
    expect(initial.availableAnalyzers).toHaveLength(14);
    expect(initial.preferences.homeAnalyzers).toEqual({
      order: initial.availableAnalyzers.map((a) => a.id),
      hidden: [],
    });
    await store.runTransaction(async (tx) => {
      tx.set('users/user_2/preferences/ui', { layoutPreset: 'categoryRadar', showCategoryBreakdown: true });
    });

    const updated = await engine.updateUiPreferences(ctx, {
      homeAnalyzers: { order: ['bills', 'cards'], hidden: ['categories'] },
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

    // Os que a pessoa não citou continuam aparecendo, perto do vizinho padrão.
    expect(updated.homeAnalyzers?.order).toHaveLength(14);
    expect(updated.homeAnalyzers?.order.indexOf('bills')).toBeLessThan(
      updated.homeAnalyzers!.order.indexOf('cards'),
    );
    expect(updated.homeAnalyzers?.hidden).toEqual(['categories']);

    const onlyHidden = await engine.updateUiPreferences(ctx, { homeAnalyzers: { hidden: [] } });
    expect(onlyHidden.homeAnalyzers).toEqual({ order: updated.homeAnalyzers?.order, hidden: [] });
    await expect(
      engine.updateUiPreferences(ctx, { homeAnalyzers: { hidden: ['inventado'] } }),
    ).rejects.toThrow('desconhecido');
    const restored = await engine.updateUiPreferences(ctx, { homeAnalyzers: null });
    expect(restored.homeAnalyzers).toEqual(initial.preferences.homeAnalyzers);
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

    await engine.setOnboardingProgress(ctx, {
      openFinanceGuidanceStatus: 'uses_belvo',
    });
    await engine.updateInvestmentBalance(ctx, {
      month: '2026-12',
      totalCents: 500000,
    });
    await engine.upsertCard(ctx, { nickname: 'C6', goalCents: 100000 });

    const status = await engine.getOnboardingStatus('user_check');
    expect(status.counts.insights).toBe(0);
    expect(status.missingSteps.some((s) => s.includes('despesas anuais'))).toBe(true);
    expect(status.missingSteps.some((s) => s.includes('publish_insight'))).toBe(true);
    expect(status.assistantGuidance.virtualCardsPattern).toContain('`bank`');
    expect(status.assistantGuidance.postSetupChecklist.length).toBeGreaterThanOrEqual(3);

    const server = createCarteiraMcpServer({ engine, uid: 'user_check', clientName: 'Claude' }) as unknown as {
      _registeredTools?: Record<string, unknown>;
    };
    const tools = Object.keys(server._registeredTools ?? {});
    expect(tools).not.toContain('switch_or_create_report');
    expect(tools).not.toContain('set_initial_investment');
    expect(tools).not.toContain('add_investment_move');
    expect(tools).toContain('update_investment_balance');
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
    expect(tools).toContain('answer_question');
    const guide = buildDataImportGuide();
    expect(guide).toContain('https://mcp.cumbuca.com/mcp');
    expect(guide).toContain('https://panorama-mcp.belvo.com/mcp');
    expect(guide).toContain('UPX');
    expect(guide).toContain('mais de um conector');
  });
});

describe('computeMonthSummary — esperado × realizado, cartões, avulsas e previsão', () => {
  const makeEntry = (overrides: Partial<MonthEntryDoc> & Pick<MonthEntryDoc, 'id' | 'kind' | 'source' | 'plannedCents'>): MonthEntryDoc => ({
    monthKey: 202612,
    referenceMonthKey: null,
    sourceId: null,
    name: overrides.id,
    baseCents: overrides.plannedCents,
    actualCents: null,
    goalCents: overrides.kind === 'card' ? overrides.plannedCents : null,
    isInvestmentMove: false,
    status: 'pending',
    note: null,
    updatedAt: '2026-12-17T15:00:00.000Z',
    ...overrides,
  });

  it('pendente fixa entra no esperado (não no realizado), paga continua no esperado pelo plannedCents', () => {
    const entries: MonthEntryDoc[] = [
      makeEntry({ id: 'sal', kind: 'income', source: 'recurring', plannedCents: 800000, status: 'pending' }),
      makeEntry({ id: 'aluguel', kind: 'expense', source: 'recurring', plannedCents: 200000, actualCents: 210000, status: 'done' }),
      makeEntry({ id: 'luz', kind: 'expense', source: 'recurring', plannedCents: 30000, status: 'pending' }),
      makeEntry({ id: 'skipped_exp', kind: 'expense', source: 'recurring', plannedCents: 99999, status: 'skipped' }),
    ];

    const summary = computeMonthSummary(entries);
    expect(summary.expectedIncomesCents).toBe(800000);
    expect(summary.realizedIncomesCents).toBe(0);
    expect(summary.expectedExpensesCents).toBe(230000); // 200000 (planned) + 30000 (pending)
    expect(summary.realizedExpensesCents).toBe(210000); // actualCents da paga
    expect(summary.currentBalanceCents).toBe(-210000);
    expect(summary.unplannedIncomesCents).toBe(0);
    expect(summary.unplannedExpensesCents).toBe(0);
    expect(summary.investmentForecastCents).toBe(560000); // 800000 - (210000 + 30000)
    expect(summary.investmentForecastType).toBe('deposito');
  });

  it('cartão abaixo e acima da meta, fatura paga abaixo da meta e avulsas/isInvestmentMove', () => {
    const entries: MonthEntryDoc[] = [
      makeEntry({ id: 'sal', kind: 'income', source: 'recurring', plannedCents: 500000, actualCents: 500000, status: 'done' }),
      makeEntry({ id: 'card_abaixo', kind: 'card', source: 'card', plannedCents: 200000, goalCents: 200000, actualCents: 120000, status: 'pending' }),
      makeEntry({ id: 'card_acima', kind: 'card', source: 'card', plannedCents: 100000, goalCents: 100000, actualCents: 150000, status: 'pending' }),
      makeEntry({ id: 'card_pago', kind: 'card', source: 'card', plannedCents: 100000, goalCents: 100000, actualCents: 80000, status: 'done' }),
      makeEntry({ id: 'avulsa_inc', kind: 'income', source: 'oneOff', plannedCents: 40000, actualCents: 40000, status: 'done' }),
      makeEntry({ id: 'avulsa_exp', kind: 'expense', source: 'adjustment', plannedCents: 25000, actualCents: 25000, status: 'done' }),
      makeEntry({ id: 'aporte', kind: 'expense', source: 'oneOff', plannedCents: 100000, actualCents: 100000, status: 'done', isInvestmentMove: true }),
    ];

    const summary = computeMonthSummary(entries);
    expect(summary.expectedIncomesCents).toBe(500000);
    expect(summary.realizedIncomesCents).toBe(540000);
    // expectedExpenses: card_abaixo max(200k,120k)=200k + card_acima max(100k,150k)=150k + card_pago max(100k,80k)=100k
    expect(summary.expectedExpensesCents).toBe(450000);
    // realizedExpenses: card_pago (80k) + avulsa_exp (25k) + aporte (100k)
    expect(summary.realizedExpensesCents).toBe(205000);
    expect(summary.currentBalanceCents).toBe(335000);
    // unplanned ignora isInvestmentMove
    expect(summary.unplannedIncomesCents).toBe(40000);
    expect(summary.unplannedExpensesCents).toBe(25000);
    // forecast: 500k + 40k - (200k + 150k + 100k + 25k) = 65k (fatura paga conta pela meta; ignora aporte)
    expect(summary.investmentForecastCents).toBe(65000);
    expect(summary.investmentForecastType).toBe('deposito');
  });

  it('classifica saque e neutro em investmentForecastType', () => {
    const saque = computeMonthSummary([
      makeEntry({ id: 'r', kind: 'income', source: 'recurring', plannedCents: 100000 }),
      makeEntry({ id: 'd', kind: 'expense', source: 'recurring', plannedCents: 150000 }),
    ]);
    expect(saque.investmentForecastCents).toBe(-50000);
    expect(saque.investmentForecastType).toBe('saque');

    const neutro = computeMonthSummary([
      makeEntry({ id: 'r', kind: 'income', source: 'recurring', plannedCents: 100000 }),
      makeEntry({ id: 'd', kind: 'expense', source: 'recurring', plannedCents: 100000 }),
    ]);
    expect(neutro.investmentForecastCents).toBe(0);
    expect(neutro.investmentForecastType).toBe('neutro');
  });
});

describe('Investimentos — snapshots informados, compatibilidade, travas, undo e projeção', () => {
  const fixedNow = () => new Date('2026-12-17T15:00:00.000Z');

  it('mantém compatibilidade com initialInvestmentCents gravado direto no store sem apagar dados antigos', async () => {
    const store = new InMemoryDataStore();
    await store.set('users/user_legacy/reports/default/settings/main', {
      firstMonth: 202610,
      initialInvestmentCents: 750000,
      annualRateBps: 1375,
      selicUpdatedAt: null,
      onboardingState: 'in_progress',
      openFinanceGuidanceStatus: 'manual_statements',
    });

    const engine = new MutationEngine(store, fixedNow);
    const status = await engine.getOnboardingStatus('user_legacy');
    expect(status.missingSteps.some((s) => s.includes('update_investment_balance'))).toBe(false);

    const overview = await engine.getFinancialOverview('user_legacy', '2026-12');
    expect(overview.investments.currentTotalCents).toBe(750000);
    expect(overview.investments.informedMonth).toBe('2026-10');
    expect(overview.investments.banks).toEqual([]);
    expect(overview.investments.unallocatedCents).toBe(750000);

    // Funções puras: snapshot no firstMonth substitui compatibilidade
    const settings = { firstMonth: 202610, initialInvestmentCents: 750000 };
    const snap: InvestmentSnapshotDoc = {
      monthKey: 202610,
      totalCents: 900000,
      banks: [{ name: 'XP', amountCents: 900000 }],
      updatedAt: '2026-10-30T00:00:00.000Z',
    };
    const effWithOverride = effectiveInvestmentSnapshots(settings, [snap]);
    expect(effWithOverride).toHaveLength(1);
    expect(investedAt(effWithOverride, 202612)?.totalCents).toBe(900000);
    expect(investedAt(effWithOverride, 202609)).toBeNull();
  });

  it('receitas/despesas done não mudam valor investido; sobrescreve no mesmo mês e guarda histórico', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_inv', clientName: 'Claude' };

    const missingStatus = await engine.getOnboardingStatus('user_inv');
    expect(
      missingStatus.missingSteps.some((s) =>
        s.includes('Perguntar o valor atual investido, total e por banco, e gravar com update_investment_balance.'),
      ),
    ).toBe(true);

    // Histórico: novembro
    await engine.updateInvestmentBalance(ctx, {
      month: '2026-11',
      banks: [
        { name: 'Nubank', amountCents: 300000 },
        { name: 'XP', amountCents: 700000 },
      ],
    });
    // Sobrescreve novembro
    const overwrite = await engine.updateInvestmentBalance(ctx, {
      month: '2026-11',
      banks: [
        { name: 'Nubank', amountCents: 350000 },
        { name: 'XP', amountCents: 750000 },
      ],
    });
    expect(overwrite.result.previousTotalCents).toBe(1000000);
    expect(overwrite.result.snapshot.totalCents).toBe(1100000);

    // Dezembro com soma < total (permitido, gera unallocatedCents)
    const dec = await engine.updateInvestmentBalance(ctx, {
      month: '2026-12',
      totalCents: 1500000,
      banks: [
        { name: 'Nubank', amountCents: 400000 },
        { name: 'XP', amountCents: 0 }, // zerado não é gravado
      ],
    });
    expect(dec.result.snapshot.banks).toEqual([{ name: 'Nubank', amountCents: 400000 }]);

    // Receita done NÃO altera o valor investido
    await engine.upsertMonthEntry(ctx, {
      month: '2026-12',
      kind: 'income',
      name: 'Bônus',
      plannedCents: 500000,
      actualCents: 500000,
      status: 'done',
    });

    const overview = await engine.getFinancialOverview('user_inv', '2026-12');
    expect(overview.investments.currentTotalCents).toBe(1500000);
    expect(overview.investments.informedMonth).toBe('2026-12');
    expect(overview.investments.unallocatedCents).toBe(1100000);
    expect(overview.investments.history).toHaveLength(2);
    expect(overview.investments.history.map((h) => [h.month, h.totalCents])).toEqual([
      ['2026-11', 1100000],
      ['2026-12', 1500000],
    ]);

    // Undo restaura estado anterior (novembro como último valor conhecido)
    const undone = await engine.undoMutation('user_inv', undefined, dec.mutation.id);
    expect(undone).toHaveLength(1);
    const afterUndo = await engine.getFinancialOverview('user_inv', '2026-12');
    expect(afterUndo.investments.currentTotalCents).toBe(1100000);
    expect(afterUndo.investments.informedMonth).toBe('2026-11');
  });

  it('aplica travas de banco faltando, nome duplicado, soma > total e mês futuro', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_rules', clientName: 'Claude' };

    // Mês futuro bloqueado
    await expect(
      engine.updateInvestmentBalance(ctx, { month: '2027-01', totalCents: 100000 }),
    ).rejects.toThrow(/projeção/i);

    // Duplicidade por slugId
    await expect(
      engine.updateInvestmentBalance(ctx, {
        month: '2026-12',
        banks: [
          { name: 'Itaú', amountCents: 100000 },
          { name: 'itau ', amountCents: 200000 },
        ],
      }),
    ).rejects.toThrow(/duplicado/i);

    // Soma > total
    await expect(
      engine.updateInvestmentBalance(ctx, {
        month: '2026-12',
        totalCents: 100000,
        banks: [{ name: 'Nubank', amountCents: 150000 }],
      }),
    ).rejects.toThrow(/maior que o total/i);

    // Grava A e B
    await engine.updateInvestmentBalance(ctx, {
      month: '2026-11',
      banks: [
        { name: 'Nubank', amountCents: 200000 },
        { name: 'Inter', amountCents: 300000 },
      ],
    });

    // Enviar banks sem Inter falha listando Inter
    await expect(
      engine.updateInvestmentBalance(ctx, {
        month: '2026-12',
        banks: [{ name: 'Nubank', amountCents: 250000 }],
      }),
    ).rejects.toThrow(/Inter/);

    // Enviar apenas totalCents (sem banks) NÃO aciona trava
    const onlyTotal = await engine.updateInvestmentBalance(ctx, {
      month: '2026-12',
      totalCents: 600000,
    });
    expect(onlyTotal.result.snapshot.totalCents).toBe(600000);
    expect(onlyTotal.result.snapshot.banks).toEqual([]);
  });

  it('separa projeção de mês futuro do valor atual informado', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const ctx = { uid: 'user_proj', clientName: 'Claude' };

    await engine.updateInvestmentBalance(ctx, {
      month: '2026-12',
      totalCents: 1000000,
      banks: [{ name: 'Nubank', amountCents: 1000000 }],
    });
    await engine.upsertRecurringItem(ctx, { kind: 'income', name: 'Salário', amountCents: 800000 });
    await engine.upsertRecurringItem(ctx, { kind: 'expense', name: 'Aluguel', amountCents: 300000 });
    await engine.upsertCard(ctx, { nickname: 'C6', goalCents: 200000 });
    // Sobra mensal do Mês Base = 8000 - 3000 - 2000 = 3000 (300000 centavos)

    const current = await engine.getFinancialOverview('user_proj', '2026-12');
    expect(current.investments.projection).toBeNull();

    const future = await engine.getFinancialOverview('user_proj', '2027-03');
    // 3 meses futuros após dez/2026: jan, fev, mar -> +900000
    expect(future.investments.currentTotalCents).toBe(1000000);
    expect(future.investments.informedMonth).toBe('2026-12');
    expect(future.investments.projection).not.toBeNull();
    expect(future.investments.projection?.month).toBe('2027-03');
    expect(future.investments.projection?.addedCents).toBe(900000);
    expect(future.investments.projection?.projectedTotalCents).toBe(1900000);
    expect(future.investments.projection?.note.length).toBeGreaterThan(0);
  });

  it('recusa update_investment_balance pelo MCP com 101 bancos sem gravar e aceita 100 bancos', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store, fixedNow);
    const server = createCarteiraMcpServer({
      engine,
      uid: 'user_banks_limit',
      clientName: 'Claude',
    });
    const client = new Client({ name: 'test-client', version: '1.0.0' });
    const [clientTransport, serverTransport] = InMemoryTransport.createLinkedPair();

    const makeBanks = (count: number) =>
      Array.from({ length: count }, (_, i) => ({
        name: `Banco ${i + 1}`,
        amountCents: 1000,
      }));

    await server.connect(serverTransport);
    await client.connect(clientTransport);
    try {
      // 101 bancos deve ser recusado pela validação do schema Zod antes de gravar
      const rejected = await client.callTool({
        name: 'update_investment_balance',
        arguments: {
          month: '2026-12',
          banks: makeBanks(101),
        },
      });
      expect(rejected.isError).toBe(true);
      const errorText = (rejected.content as Array<{ type: string; text?: string }>)
        .map((c) => c.text ?? '')
        .join('\n');
      expect(errorText).toContain('Input validation error');
      expect(errorText).toContain('banks');

      const overviewAfterReject = await engine.getFinancialOverview('user_banks_limit', '2026-12');
      expect(overviewAfterReject.investments.currentTotalCents).toBeNull();
      expect(overviewAfterReject.investments.history).toHaveLength(0);
      expect(await engine.listRecentMutations('user_banks_limit')).toHaveLength(0);

      // 100 bancos está no limite e deve ser aceito e gravado
      const accepted = await client.callTool({
        name: 'update_investment_balance',
        arguments: {
          month: '2026-12',
          banks: makeBanks(100),
        },
      });
      expect(accepted.isError).not.toBe(true);

      const overviewAfterAccept = await engine.getFinancialOverview('user_banks_limit', '2026-12');
      expect(overviewAfterAccept.investments.currentTotalCents).toBe(100000);
      expect(overviewAfterAccept.investments.banks).toHaveLength(100);
      expect(await engine.listRecentMutations('user_banks_limit')).toHaveLength(1);
    } finally {
      await client.close();
      await server.close();
    }
  });
});

describe('Despesas avulsas e dia do pagamento (D39)', () => {
  const fixedNow = () => new Date('2026-12-17T15:00:00.000Z');

  async function setup(uid: string) {
    const engine = new MutationEngine(new InMemoryDataStore(), fixedNow);
    const ctx = { uid, clientName: 'Claude' };
    const rent = await engine.upsertRecurringItem(ctx, { kind: 'expense', name: 'Aluguel', amountCents: 200000 });
    return { engine, ctx, rentId: rent.result.id };
  }

  it('despesa nova do caixa vira avulsa e o mês devolve o grupo somado', async () => {
    const { engine, ctx, rentId } = await setup('user_avulsa');

    // O item fixo já está no mês: não pode entrar de novo.
    await expect(
      engine.upsertMonthEntry(ctx, {
        month: '2026-12', kind: 'expense', name: 'Aluguel', plannedCents: 200000, source: 'recurring', sourceId: rentId,
      }),
    ).rejects.toThrow('mark_entry_status');
    await expect(
      engine.upsertMonthEntry(ctx, {
        month: '2026-12', kind: 'expense', name: 'Luz', plannedCents: 1000, entryId: 'recurring_nao-existe',
      }),
    ).rejects.toThrow('não encontrado');

    const forced = await engine.upsertMonthEntry(ctx, {
      month: '2026-12', kind: 'expense', name: 'Conserto', plannedCents: 30000, source: 'recurring', sourceId: 'outro',
      status: 'done', paidOn: '2026-12-05',
    });
    expect(forced.result).toMatchObject({ source: 'oneOff', sourceId: null, paidOn: '2026-12-05' });
    await engine.upsertMonthEntry(ctx, { month: '2026-12', kind: 'expense', name: 'Presente', plannedCents: 5000 });

    // Ajustar o fixo que já existe não o transforma em avulsa.
    const adjusted = await engine.upsertMonthEntry(ctx, {
      month: '2026-12', kind: 'expense', name: 'Aluguel', plannedCents: 210000, entryId: `recurring_${rentId}`,
    });
    expect(adjusted.result).toMatchObject({ source: 'recurring', sourceId: rentId });

    const month = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(month.expenses).toHaveLength(3);
    expect(month.oneOffExpenses).toMatchObject({
      label: 'Despesas avulsas', totalCents: 35000, paidCents: 30000, paidCount: 1, pendingCount: 1,
    });
    expect(month.summary.expensesCents).toBe(245000);
  });

  it('guarda o dia do pagamento, valida a data e o Desfazer restaura o anterior', async () => {
    const { engine, ctx, rentId } = await setup('user_dia');
    const entryId = `recurring_${rentId}`;
    const mark = (extra: object) =>
      engine.markEntryStatus(ctx, { month: '2026-12', entryId, status: 'done', ...extra });

    expect((await mark({})).result.paidOn).toBeNull();
    // Gravada sem data e mesmo valor: só completa a data.
    expect((await mark({ paidOn: '2026-12-05' })).result).toMatchObject({ paidOn: '2026-12-05' });
    // Já paga com outro valor e sem novo paidOn: devolve guidance sem gravar.
    expect(await mark({ actualCents: 210000 })).toMatchObject({
      mutation: null, result: { written: false, reason: 'already_paid' }, questions: [],
    });
    await mark({ actualCents: 210000, correction: true });
    expect((await mark({ note: 'ok' })).result.paidOn).toBe('2026-12-05');
    await expect(mark({ paidOn: '2026-02-30' })).rejects.toThrow('inválido');
    await expect(mark({ paidOn: '05/12/2026' })).rejects.toThrow('inválido');
    await expect(mark({ paidOn: '2026-12-25' })).rejects.toThrow('futuro');
    await expect(mark({ status: 'pending', paidOn: '2026-12-05' })).rejects.toThrow('paidOn');

    const reopened = await mark({ status: 'pending' });
    expect(reopened.result.paidOn).toBeNull();
    await engine.undoMutation(ctx.uid, undefined, reopened.mutation.id);
    const month = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(month.expenses.find((e) => e.id === entryId)?.paidOn).toBe('2026-12-05');
  });

  it('fatura e importação também guardam o dia', async () => {
    const { engine, ctx } = await setup('user_fatura_dia');
    const card = await engine.upsertCard(ctx, { nickname: 'Nubank', goalCents: 100000 });
    const cardId = card.result.id;
    const paid = await engine.updateCardInvoice(ctx, {
      cardId, month: '2026-12', actualCents: 90000, status: 'done', paidOn: '2026-12-10',
    });
    expect(paid.result.paidOn).toBe('2026-12-10');
    const batch = await engine.batchUpdateCardInvoices(ctx, {
      items: [{ cardId, month: '2026-12', actualCents: 95000, status: 'done', paidOn: '2026-12-11' }],
    });
    expect(batch.result.entries[0].paidOn).toBe('2026-12-11');
    const series = await engine.scheduleCardSeries(ctx, {
      cardId, startMonth: '2026-12', monthsCount: 1, amountCents: 95000,
    });
    expect(series.result.entries[0].paidOn).toBeNull();

    const imported = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-03', description: 'Farmácia', amountCents: 4000, kind: 'expense' },
        { date: '2026-11-31', description: 'Data que não existe', amountCents: 1000, kind: 'expense' },
        { date: '2026-12-30', description: 'Dia futuro', amountCents: 1000, kind: 'expense' },
      ],
    });
    expect(imported.result).toMatchObject({ importedCount: 1, skippedCount: 2 });
    const month = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(month.oneOffExpenses.entries).toHaveLength(1);
    expect(month.oneOffExpenses.entries[0]).toMatchObject({ name: 'Farmácia', paidOn: '2026-12-03' });
  });
});
