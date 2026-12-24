import { describe, expect, it } from 'vitest';
import {
  computeMonthSummary,
  entryForecastCents,
  isCardPaymentDescription,
  receivedCents,
} from '../src/domain/calculations.js';
import { MonthEntryDoc } from '../src/domain/types.js';
import { USAGE_TOOLS } from '../src/domain/usage_periods.js';
import { LocalKeyWrapper, UserKeyRing } from '../src/crypto/key_ring.js';
import { EncryptedDataStore } from '../src/engine/encrypted_store.js';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';

const fixedNow = () => new Date('2026-12-20T15:00:00.000Z');
const ctx = { uid: 'user_rules_test', clientName: 'Claude' };

function makeEngine(opts?: { meterUsage?: boolean }) {
  const store = new InMemoryDataStore();
  const engine = new MutationEngine(store, fixedNow, opts);
  return { store, engine };
}

describe('Regras puras: receivedCents, entryForecastCents, computeMonthSummary', () => {
  const baseEntry = (overrides: Partial<MonthEntryDoc>): MonthEntryDoc => ({
    id: 'recurring_income-sal',
    monthKey: 202612,
    referenceMonthKey: null,
    kind: 'income',
    source: 'recurring',
    sourceId: 'income-sal',
    name: 'Salário',
    baseCents: 600000,
    plannedCents: 600000,
    actualCents: null,
    goalCents: null,
    isInvestmentMove: false,
    status: 'pending',
    note: null,
    updatedAt: '2026-12-20T15:00:00.000Z',
    ...overrides,
  });

  it('soma parts em receita pendente e usa max(planned, soma) na previsão', () => {
    const partial = baseEntry({
      parts: [
        { id: 'p1', cents: 200000, paidOn: '2026-12-05' },
        { id: 'p2', cents: 150000, paidOn: '2026-12-10' },
      ],
    });
    expect(receivedCents(partial)).toBe(350000);
    expect(entryForecastCents(partial)).toBe(600000);

    const summary = computeMonthSummary([partial]);
    expect(summary.expectedIncomesCents).toBe(600000);
    expect(summary.realizedIncomesCents).toBe(350000);
    expect(summary.incomesCents).toBe(600000);
    expect(summary.currentBalanceCents).toBe(350000);

    const over = baseEntry({
      parts: [{ id: 'p1', cents: 650000, paidOn: '2026-12-05' }],
    });
    expect(entryForecastCents(over)).toBe(650000);

    expect(receivedCents(baseEntry({}))).toBe(0);
    expect(receivedCents(baseEntry({ status: 'done', actualCents: 590000 }))).toBe(590000);
    expect(receivedCents(baseEntry({ status: 'done', actualCents: null }))).toBe(600000);
  });
});

describe('import_transactions: deduplicação, ordem, cartão e receitas em partes', () => {
  it('reimportação do mesmo extrato devolve mutation null e questions vazio', async () => {
    const { engine } = makeEngine();
    const items = [
      { date: '2026-12-03', description: 'Padaria Central', amountCents: 3500, kind: 'expense' as const },
      { date: '2026-12-05', description: 'Mercado Verde', amountCents: 18000, kind: 'expense' as const },
    ];
    const first = await engine.importTransactions(ctx, { items });
    expect(first.result).toMatchObject({ importedCount: 2, duplicateCount: 0, matchedCount: 0 });
    expect(first.result.expenseCents).toBe(21500);
    expect(first.questions).toEqual([]);

    const second = await engine.importTransactions(ctx, { items });
    expect(second.mutation).toBeNull();
    expect(second.questions).toEqual([]);
    expect(second.result).toMatchObject({ importedCount: 0, matchedCount: 0, duplicateCount: 2 });
  });

  it('detecta duplicidade de registro antigo (sem parts, sem externalId, sem paidOn, só nota)', async () => {
    const { store, engine } = makeEngine();
    await store.set('users/user_rules_test/reports/default/months/202611/entries/legacy_1', {
      id: 'legacy_1',
      monthKey: 202611,
      referenceMonthKey: null,
      kind: 'expense',
      source: 'oneOff',
      sourceId: null,
      name: 'Farmácia Popular',
      baseCents: 4500,
      plannedCents: 4500,
      actualCents: 4500,
      goalCents: null,
      isInvestmentMove: false,
      status: 'done',
      note: 'Importado do extrato (2026-11-05)',
      updatedAt: '2026-11-05T12:00:00.000Z',
    });

    const dup = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-11-05', description: 'Farmácia Popular', amountCents: 4500, kind: 'expense' },
        {
          date: '2026-11-05',
          description: 'Farmácia Popular',
          amountCents: 4500,
          kind: 'expense',
          externalId: 'ext:99',
        },
      ],
    });
    // O registro antigo absorve no máximo 1 item do lote; o outro entra como novo.
    expect(dup.result).toMatchObject({ duplicateCount: 1, importedCount: 1 });
  });

  it('mesmo Pix em dias diferentes (no mesmo lote e em lotes separados) gera lançamentos distintos', async () => {
    const { engine } = makeEngine();
    const sameBatch = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-01', description: 'Pix Almoço', amountCents: 3000, kind: 'expense' },
        { date: '2026-12-02', description: 'Pix Almoço', amountCents: 3000, kind: 'expense' },
      ],
    });
    expect(sameBatch.result.importedCount).toBe(2);

    const nextBatch = await engine.importTransactions(ctx, {
      items: [{ date: '2026-12-03', description: 'Pix Almoço', amountCents: 3000, kind: 'expense' }],
    });
    expect(nextBatch.result.importedCount).toBe(1);

    const reimport = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-01', description: 'Pix Almoço', amountCents: 3000, kind: 'expense' },
        { date: '2026-12-02', description: 'Pix Almoço', amountCents: 3000, kind: 'expense' },
        { date: '2026-12-03', description: 'Pix Almoço', amountCents: 3000, kind: 'expense' },
      ],
    });
    expect(reimport.mutation).toBeNull();
    expect(reimport.result.duplicateCount).toBe(3);
  });

  it('dois idênticos no mesmo dia e externalIds diferentes no mesmo dia', async () => {
    const { engine } = makeEngine();
    const item = { date: '2026-12-04', description: 'Café', amountCents: 1200, kind: 'expense' as const };
    const batch1 = await engine.importTransactions(ctx, { items: [item, item] });
    expect(batch1.result.importedCount).toBe(2);

    const reimp1 = await engine.importTransactions(ctx, { items: [item] });
    expect(reimp1.result).toMatchObject({ duplicateCount: 1, importedCount: 0 });

    const reimp3 = await engine.importTransactions(ctx, { items: [item, item, item] });
    expect(reimp3.result).toMatchObject({ duplicateCount: 2, importedCount: 1 });

    // externalIds diferentes no mesmo dia: ambos entram mesmo com descrição e valor iguais.
    const extBatch = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-06', description: 'Lanche', amountCents: 2500, kind: 'expense', externalId: 'c1:a' },
        { date: '2026-12-06', description: 'Lanche', amountCents: 2500, kind: 'expense', externalId: 'c1:b' },
      ],
    });
    expect(extBatch.result.importedCount).toBe(2);
    const extReimp = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-06', description: 'Lanche', amountCents: 2500, kind: 'expense', externalId: 'c1:b' },
      ],
    });
    expect(extReimp.result).toMatchObject({ duplicateCount: 1, importedCount: 0 });
  });

  it('receita em 3 partes por dois imports, proteção em reconcile, reimporte e Desfazer em cascata', async () => {
    const { engine } = makeEngine();
    const sal = await engine.upsertRecurringItem(ctx, {
      kind: 'income',
      name: 'Salário',
      amountCents: 600000,
    });
    const entryId = `recurring_${sal.result.id}`;

    // 1º import: 2 partes (incompleto -> pending com parts)
    const imp1 = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-05', description: 'Salário parte 1', amountCents: 200000, kind: 'income', externalId: 's:1' },
        { date: '2026-12-10', description: 'Salário parte 2', amountCents: 200000, kind: 'income', externalId: 's:2' },
      ],
    });
    expect(imp1.result).toMatchObject({ importedCount: 0, matchedCount: 2, incomeCents: 0 });
    let dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    let entry = dec.incomes.find((e) => e.id === entryId)!;
    expect(entry.status).toBe('pending');
    expect(entry.actualCents).toBeNull();
    expect(entry.parts).toHaveLength(2);
    expect(dec.summary.realizedIncomesCents).toBe(400000);

    // reconcile não sobrescreve nem apaga item com parts não vazias.
    await engine.upsertRecurringItem(ctx, {
      itemId: sal.result.id,
      kind: 'income',
      name: 'Salário Mensal',
      amountCents: 700000,
    });
    dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    entry = dec.incomes.find((e) => e.id === entryId)!;
    expect(entry.name).toBe('Salário');
    expect(entry.parts).toHaveLength(2);

    // 2º import: 3ª parte completa a receita (done, actualCents = soma, paidOn da última)
    const imp2 = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-15', description: 'Salário parte 3', amountCents: 200000, kind: 'income', externalId: 's:3' },
      ],
    });
    expect(imp2.result.matched[0]).toMatchObject({
      entryId,
      status: 'done',
      receivedCents: 600000,
      remainingCents: 0,
    });
    dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    entry = dec.incomes.find((e) => e.id === entryId)!;
    expect(entry).toMatchObject({ status: 'done', actualCents: 600000, paidOn: '2026-12-15' });
    expect(entry.parts).toHaveLength(3);

    // Reimportar as 3 partes não duplica.
    const reimp = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-05', description: 'Salário parte 1', amountCents: 200000, kind: 'income', externalId: 's:1' },
        { date: '2026-12-10', description: 'Salário parte 2', amountCents: 200000, kind: 'income', externalId: 's:2' },
        { date: '2026-12-15', description: 'Salário parte 3', amountCents: 200000, kind: 'income', externalId: 's:3' },
      ],
    });
    expect(reimp.mutation).toBeNull();
    expect(reimp.result.duplicateCount).toBe(3);

    // Receita extra após completa vira fora do previsto e gera income_reference.
    const extra = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-18', description: 'Salário extra', amountCents: 100000, kind: 'income', externalId: 's:4' },
      ],
    });
    expect(extra.result).toMatchObject({ importedCount: 1, matchedCount: 0 });
    expect(extra.questions[0]?.reason).toBe('income_reference');

    // Desfazer do 1º import entra em cascata com o 2º e o extra (via touches).
    const preview = await engine.previewUndo(ctx.uid, undefined, imp1.mutation!.id);
    expect(preview.map((m) => m.id)).toContain(imp2.mutation!.id);
    expect(preview.map((m) => m.id)).toContain(imp1.mutation!.id);
    await engine.undoMutation(ctx.uid, undefined, imp1.mutation!.id);
    dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    entry = dec.incomes.find((e) => e.id === entryId)!;
    expect(entry.status).toBe('pending');
    expect(entry.parts ?? null).toBeNull();
  });

  it('receita fixa já done abaixo do previsto (sem parts) preserva total anterior ao somar nova part', async () => {
    const { engine } = makeEngine();
    const sal = await engine.upsertRecurringItem(ctx, { kind: 'income', name: 'Bolsa', amountCents: 300000 });
    const entryId = `recurring_${sal.result.id}`;
    await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId,
      status: 'done',
      actualCents: 150000,
      paidOn: '2026-12-05',
    });

    const imp = await engine.importTransactions(ctx, {
      items: [{ date: '2026-12-15', description: 'Bolsa', amountCents: 150000, kind: 'income' }],
    });
    expect(imp.result.matchedCount).toBe(1);
    const dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(dec.incomes.find((e) => e.id === entryId)).toMatchObject({
      status: 'done',
      actualCents: 300000,
      paidOn: '2026-12-15',
    });
  });

  it('avulsa programada e conta marcada sem valor são completadas pelo extrato, sem duplicar', async () => {
    const { engine } = makeEngine();
    await engine.upsertRecurringItem(ctx, {
      itemId: 'agua', kind: 'expense', name: 'Água', amountCents: 10000, applyFrom: '2026-12',
    });
    await engine.markEntryStatus(ctx, { month: '2026-12', entryId: 'recurring_agua', status: 'done' });
    await engine.upsertMonthEntry(ctx, {
      month: '2026-12', kind: 'expense', name: 'Dentista', plannedCents: 25000,
    });
    const items = [
      { date: '2026-12-08', description: 'Água', amountCents: 10300, kind: 'expense' as const },
      { date: '2026-12-09', description: 'Dentista', amountCents: 25000, kind: 'expense' as const },
    ];
    const first = await engine.importTransactions(ctx, { items });
    expect(first.result).toMatchObject({ matchedCount: 2, importedCount: 0, duplicateCount: 0 });
    expect(first.questions.map((q) => q.reason)).toEqual(['due_day']);
    const again = await engine.importTransactions(ctx, { items });
    expect(again.mutation).toBeNull();
    const details = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(details.expenses).toHaveLength(2);
    expect(details.summary.realizedExpensesCents).toBe(35300);
  });

  it('total corrigido é a base do próximo depósito', async () => {
    const { engine } = makeEngine();
    await engine.upsertRecurringItem(ctx, {
      itemId: 'sal', kind: 'income', name: 'Salário', amountCents: 100000, applyFrom: '2026-12',
    });
    const id = { month: '2026-12', entryId: 'recurring_sal', status: 'done' as const };
    await engine.markEntryStatus(ctx, { ...id, actualCents: 30000, paidOn: '2026-12-05' });
    await engine.markEntryStatus(ctx, { ...id, actualCents: 50000, correction: true });
    const res = await engine.markEntryStatus(ctx, { ...id, actualCents: 20000, paidOn: '2026-12-10' });
    expect(res.result).toMatchObject({ status: 'pending' });
    const details = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(details.summary.realizedIncomesCents).toBe(70000);
  });

  it('editar uma conta já paga, sem valor novo, não é outro pagamento', async () => {
    const { engine } = makeEngine();
    await engine.upsertRecurringItem(ctx, {
      itemId: 'luz', kind: 'expense', name: 'Luz', amountCents: 10000, applyFrom: '2026-12',
    });
    await engine.markEntryStatus(ctx, {
      month: '2026-12', entryId: 'recurring_luz', status: 'done', actualCents: 12000, paidOn: '2026-12-05',
    });
    const res = await engine.upsertMonthEntry(ctx, {
      month: '2026-12', entryId: 'recurring_luz', kind: 'expense', name: 'Luz', plannedCents: 10000, category: 'Moradia',
    });
    expect(res.result).toMatchObject({ actualCents: 12000, category: 'Moradia', status: 'done' });
  });

  it('detecta pagamento de fatura de cartão vs conta de telefone e compra no débito', async () => {
    const { engine } = makeEngine();
    const card = await engine.upsertCard(ctx, { nickname: 'Roxinho', bank: 'Banco Azul', goalCents: 100000 });
    expect(isCardPaymentDescription('Pagamento fatura Banco Azul', [card.result])).toBe(true);
    expect(isCardPaymentDescription('Pagamento fatura Telefone Sul', [card.result])).toBe(false);
    expect(isCardPaymentDescription('Compra cartao debito padaria', [card.result])).toBe(false);

    const imp = await engine.importTransactions(ctx, {
      items: [
        { date: '2026-12-10', description: 'Pagamento cartão', amountCents: 50000, kind: 'expense', confirmedOneOff: true },
        { date: '2026-12-10', description: 'Pgto fatura Roxinho', amountCents: 40000, kind: 'expense', confirmedOneOff: true },
        { date: '2026-12-10', description: 'Uber', amountCents: 3000, kind: 'expense', isCard: true, confirmedOneOff: true },
        { date: '2026-12-10', description: 'Pagamento fatura Telefone Sul', amountCents: 9900, kind: 'expense' },
        { date: '2026-12-10', description: 'Compra cartão débito mercado', amountCents: 5500, kind: 'expense' },
      ],
    });
    expect(imp.result).toMatchObject({ skippedCount: 3, importedCount: 2 });
    expect(imp.result.skipped.every((s) => s.reason.includes('update_card_invoice'))).toBe(true);

    await expect(
      engine.upsertMonthEntry(ctx, {
        month: '2026-12',
        kind: 'expense',
        name: 'Pagamento da fatura Banco Azul',
        plannedCents: 50000,
      }),
    ).rejects.toThrow('update_card_invoice');
  });
});

describe('mark_entry_status e upsert_month_entry (Seção D)', () => {
  it('receita com paidOn soma em partes, recusa duplicado e sem paidOn com parts devolve guidance', async () => {
    const { engine } = makeEngine();
    const rec = await engine.upsertRecurringItem(ctx, { kind: 'income', name: 'Freela Fixo', amountCents: 200000 });
    const entryId = `recurring_${rec.result.id}`;

    const p1 = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId,
      status: 'done',
      actualCents: 80000,
      paidOn: '2026-12-03',
    });
    expect(p1.result).toMatchObject({ status: 'pending', actualCents: null });

    // Depósito duplicado (data + centavos)
    const dup = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId,
      status: 'done',
      actualCents: 80000,
      paidOn: '2026-12-03',
    });
    expect(dup).toMatchObject({ mutation: null, result: { written: false, reason: 'duplicate' } });

    // Sem paidOn tendo parts -> não grava com guidance
    const noDate = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId,
      status: 'done',
      actualCents: 200000,
    });
    expect(noDate).toMatchObject({ mutation: null, result: { written: false, reason: 'already_paid' } });

    // actualCents omitido = o que falta (120000)
    const p2 = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId,
      status: 'done',
      paidOn: '2026-12-10',
    });
    expect(p2.result).toMatchObject({ status: 'done', actualCents: 200000, paidOn: '2026-12-10' });

    // correction: true mantém parts como histórico
    const corrected = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId,
      status: 'done',
      actualCents: 210000,
      correction: true,
    });
    expect((corrected.result as MonthEntryDoc).parts).toHaveLength(2);
    expect((corrected.result as MonthEntryDoc).actualCents).toBe(210000);

    // pending limpa parts
    const reset = await engine.markEntryStatus(ctx, { month: '2026-12', entryId, status: 'pending' });
    expect((reset.result as MonthEntryDoc).parts ?? null).toBeNull();
  });

  it('upsert_month_entry de receita avulsa nova aplica limiar de income_reference', async () => {
    const { engine } = makeEngine();
    await engine.upsertRecurringItem(ctx, { kind: 'income', name: 'Salário', amountCents: 1000000 }); // 5% = 50000

    // Abaixo de 5% (49999 < 50000): sem pergunta
    const low = await engine.upsertMonthEntry(ctx, {
      month: '2026-12',
      kind: 'income',
      name: 'Bico pequeno',
      plannedCents: 49999,
      status: 'done',
    });
    expect(low.questions).toEqual([]);

    // No limiar (50000 >= max(10000, 50000)): pergunta
    const high = await engine.upsertMonthEntry(ctx, {
      month: '2026-12',
      kind: 'income',
      name: 'Venda',
      plannedCents: 50000,
      status: 'done',
    });
    expect(high.questions[0]?.reason).toBe('income_reference');

    // Com incomeReference informado: evita pergunta
    const labeled = await engine.upsertMonthEntry(ctx, {
      month: '2026-12',
      kind: 'income',
      name: 'Venda 2',
      plannedCents: 80000,
      status: 'done',
      incomeReference: { description: 'Venda notebook' },
    });
    expect(labeled.questions).toEqual([]);
  });

  it('despesa adiantada: com paidOn vira avulsa + pergunta; sem paidOn devolve guidance', async () => {
    const { engine } = makeEngine();
    const rent = await engine.upsertRecurringItem(ctx, { kind: 'expense', name: 'Aluguel', amountCents: 150000 });
    await engine.registerEarlyPayment(ctx, {
      itemId: rent.result.id,
      month: '2026-11',
      amountCents: 150000,
      paidOn: '2026-11-28',
      referenceMonth: '2026-12',
    });

    const blocked = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `recurring_${rent.result.id}`,
      status: 'done',
    });
    expect(blocked).toMatchObject({ mutation: null, result: { written: false, reason: 'paid_early' } });

    const created = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `recurring_${rent.result.id}`,
      status: 'done',
      actualCents: 150000,
      paidOn: '2026-12-05',
    });
    expect(created.questions[0]?.reason).toBe('fixed_paid_again');
    expect(created.result).toMatchObject({ source: 'oneOff', monthKey: 202612, paidOn: '2026-12-05' });
  });
});

describe('Perguntas fechadas, answer_question, openQuestions e USAGE_TOOLS (Seção B)', () => {
  it('USAGE_TOOLS inclui answer_question e conta uso', async () => {
    expect(USAGE_TOOLS.has('answer_question')).toBe(true);
    const { store, engine } = makeEngine({ meterUsage: true });
    const rec = await engine.upsertRecurringItem(ctx, { kind: 'expense', name: 'Internet', amountCents: 10000 });
    const paid = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `recurring_${rec.result.id}`,
      status: 'done',
      paidOn: '2026-12-07',
    });
    const q = paid.questions.find((x) => x.reason === 'due_day')!;
    await engine.answerQuestion(ctx, { questionId: q.id, answer: 'accept_suggestion' });
    expect(await store.get(`users/${ctx.uid}/billing/status`)).toMatchObject({ periodsUsed: 1 });
  });

  it('fixed_paid_again: early apaga avulsa, cria early_ com parts e reimporte não duplica', async () => {
    const { engine } = makeEngine();
    const rent = await engine.upsertRecurringItem(ctx, {
      kind: 'expense',
      name: 'Aluguel',
      amountCents: 200000,
      dueDay: 5,
    });
    await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `recurring_${rent.result.id}`,
      status: 'done',
      paidOn: '2026-12-05',
    });

    const txItem = {
      date: '2026-12-19',
      description: 'Aluguel',
      amountCents: 200000,
      kind: 'expense' as const,
      externalId: 'bank:alug-2',
    };
    const imp = await engine.importTransactions(ctx, { items: [txItem] });
    const q = imp.questions.find((x) => x.reason === 'fixed_paid_again')!;
    expect(q.options.some((o) => o.id === 'early')).toBe(true);

    // Resposta early apaga avulsa e cria early_ na mesma mutação.
    const ans = await engine.answerQuestion(ctx, { questionId: q.id, answer: 'early' });
    expect(ans.mutation).not.toBeNull();
    const dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(dec.oneOffExpenses.entries).toHaveLength(0);
    const earlyEntry = dec.expenses.find((e) => e.id === `early_${rent.result.id}_202701`)!;
    expect(earlyEntry.parts?.[0]).toMatchObject({ id: q.entryId, externalId: 'bank:alug-2' });

    // Reimportar o extrato depois NÃO duplica!
    const reimp = await engine.importTransactions(ctx, { items: [txItem] });
    expect(reimp.mutation).toBeNull();
    expect(reimp.result).toMatchObject({ duplicateCount: 1, importedCount: 0 });

    // Pergunta já respondida devolve already_answered.
    const repeat = await engine.answerQuestion(ctx, { questionId: q.id, answer: 'duplicate' });
    expect(repeat).toMatchObject({ mutation: null, result: { written: false, reason: 'already_answered' } });
  });

  it('fixed_paid_again: duplicate põe nota; item anual não oferece early; Desfazer reverte pergunta', async () => {
    const { engine } = makeEngine();
    const ipva = await engine.upsertAnnualItem(ctx, {
      kind: 'expense',
      name: 'IPVA',
      monthOfYear: 12,
      amountCents: 120000,
    });
    await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `annual_${ipva.result.id}`,
      status: 'done',
      paidOn: '2026-12-02',
    });

    const again = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `annual_${ipva.result.id}`,
      status: 'done',
      paidOn: '2026-12-10',
    });
    const q = again.questions.find((x) => x.reason === 'fixed_paid_again')!;
    expect(q.options.some((o) => o.id === 'early')).toBe(false);

    await engine.answerQuestion(ctx, { questionId: q.id, answer: 'duplicate' });
    let dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(dec.oneOffExpenses.entries[0].note).toBe('Pagamento em duplicidade');

    // Desfazer o lançamento que criou a pergunta desfaz pergunta e resposta em cascata.
    await engine.undoMutation(ctx.uid, undefined, again.mutation!.id);
    dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(dec.oneOffExpenses.entries).toHaveLength(0);
    expect(dec.openQuestions).toHaveLength(0);
  });

  it('due_day dispara uma única vez na vida mesmo após Desfazer o pagamento', async () => {
    const { engine } = makeEngine();
    const luz = await engine.upsertRecurringItem(ctx, { kind: 'expense', name: 'Luz', amountCents: 20000 });
    const pay1 = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `recurring_${luz.result.id}`,
      status: 'done',
      paidOn: '2026-12-12',
    });
    const q = pay1.questions.find((x) => x.reason === 'due_day')!;
    expect(q.suggestion).toBe(12);

    // Desfazer o pagamento não apaga a pergunta due_day.
    await engine.undoMutation(ctx.uid, undefined, pay1.mutation!.id);
    const pay2 = await engine.markEntryStatus(ctx, {
      month: '2026-12',
      entryId: `recurring_${luz.result.id}`,
      status: 'done',
      paidOn: '2026-12-14',
    });
    expect(pay2.questions).toEqual([]);

    // Responder accept_suggestion grava dueDay no RecurringDoc.
    const ans = await engine.answerQuestion(ctx, { questionId: q.id, answer: 'accept_suggestion' });
    expect(ans.mutation?.entityKey).toBe(`recurring:${luz.result.id}`);
    const base = await engine.listBaseMonth(ctx.uid);
    expect(base.recurringExpenses.find((r) => r.id === luz.result.id)?.dueDay).toBe(12);
  });

  it('income_reference grava rótulos e openQuestions filtra abertas do mês + due_day', async () => {
    const { engine } = makeEngine();
    const agua = await engine.upsertRecurringItem(ctx, {
      kind: 'expense',
      name: 'Água',
      amountCents: 8000,
      applyFrom: '2026-11',
    });
    await engine.markEntryStatus(ctx, {
      month: '2026-11',
      entryId: `recurring_${agua.result.id}`,
      status: 'done',
      paidOn: '2026-11-08',
    });
    const inc = await engine.upsertMonthEntry(ctx, {
      month: '2026-12',
      kind: 'income',
      name: 'Pix recebido',
      plannedCents: 15000,
      status: 'done',
    });
    const qInc = inc.questions.find((x) => x.reason === 'income_reference')!;

    // Dezembro vê a income_reference de dez E a due_day de nov.
    const dec = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(dec.openQuestions.map((x) => x.reason).sort()).toEqual(['due_day', 'income_reference']);
    // Novembro vê a due_day, mas não a income_reference de dez.
    const nov = await engine.getMonthDetails(ctx.uid, '2026-11');
    expect(nov.openQuestions.map((x) => x.reason)).toEqual(['due_day']);

    await engine.answerQuestion(ctx, {
      questionId: qInc.id,
      answer: 'other_month_salary',
      month: '2026-11',
    });
    const decAfter = await engine.getMonthDetails(ctx.uid, '2026-12');
    const updated = decAfter.incomes.find((e) => e.id === inc.result.id)!;
    expect(updated.incomeReference).toEqual({ monthKey: 202611, description: 'Salário de outro mês' });
    expect(decAfter.openQuestions.map((x) => x.reason)).toEqual(['due_day']);
  });
});

describe('validTo e reopen em card, recurring e annual (Seção E)', () => {
  it('preserva validTo dentro da vigência, exige reopen após fim e permite metadados sem recriar mês', async () => {
    const { engine } = makeEngine();

    // Cartão
    const card = await engine.upsertCard(ctx, {
      nickname: 'Azul',
      goalCents: 100000,
      applyFrom: '2026-09',
    });
    await engine.archiveCard(ctx, { cardId: card.result.id, endFrom: '2026-11' }); // validTo = 202610
    const updInRange = await engine.upsertCard(ctx, {
      cardId: card.result.id,
      nickname: 'Azul Novo',
      goalCents: 120000,
      applyFrom: '2026-10',
    });
    expect(updInRange.result.validTo).toBe(202610);
    expect(updInRange.result.versions.at(-1)?.validTo).toBe(202610);

    await expect(
      engine.upsertCard(ctx, {
        cardId: card.result.id,
        nickname: 'Azul',
        goalCents: 150000,
        applyFrom: '2026-12',
      }),
    ).rejects.toThrow('reopen: true');

    // Sem cardId também falha pedindo reopen
    await expect(
      engine.upsertCard(ctx, { nickname: 'Azul', goalCents: 120000, applyFrom: '2026-12' }),
    ).rejects.toThrow('reopen: true');

    // Mesmo id e mesmo valor: só metadados, sem criar versão nem recriar fatura em 2026-12.
    const metaCard = await engine.upsertCard(ctx, {
      cardId: card.result.id,
      nickname: 'Azul Renomeado',
      goalCents: 120000,
      bank: 'Banco A',
      applyFrom: '2026-12',
    });
    expect(metaCard.result.versions).toHaveLength(updInRange.result.versions.length);
    expect(metaCard.result.versions.at(-1)?.nickname).toBe('Azul Renomeado');
    expect((await engine.getMonthDetails(ctx.uid, '2026-12')).cardInvoices).toHaveLength(0);

    // reopen: true reabre preservando o gap (2026-11 continua sem o cartão).
    const reopenedCard = await engine.upsertCard(ctx, {
      cardId: card.result.id,
      nickname: 'Azul Reaberto',
      goalCents: 130000,
      applyFrom: '2026-12',
      reopen: true,
    });
    expect(reopenedCard.result.validTo).toBeNull();
    expect((await engine.getMonthDetails(ctx.uid, '2026-11')).cardInvoices).toHaveLength(0);
    expect((await engine.getMonthDetails(ctx.uid, '2026-12')).cardInvoices).toHaveLength(1);

    // Recurring
    const rec = await engine.upsertRecurringItem(ctx, {
      kind: 'expense',
      name: 'Academia',
      amountCents: 15000,
      applyFrom: '2026-09',
    });
    await engine.archiveRecurringItem(ctx, { itemId: rec.result.id, endFrom: '2026-11' });
    await expect(
      engine.upsertRecurringItem(ctx, {
        itemId: rec.result.id,
        kind: 'expense',
        name: 'Academia',
        amountCents: 18000,
        applyFrom: '2026-12',
      }),
    ).rejects.toThrow('reopen: true');
    const metaRec = await engine.upsertRecurringItem(ctx, {
      itemId: rec.result.id,
      kind: 'expense',
      name: 'Academia Fit',
      amountCents: 15000,
      dueDay: 10,
      applyFrom: '2026-12',
    });
    expect(metaRec.result.validTo).toBe(202610);
    expect(metaRec.result.versions.at(-1)?.name).toBe('Academia Fit');
    expect((await engine.getMonthDetails(ctx.uid, '2026-12')).expenses).toHaveLength(0);
    const reRec = await engine.upsertRecurringItem(ctx, {
      itemId: rec.result.id,
      kind: 'expense',
      name: 'Academia Fit',
      amountCents: 18000,
      applyFrom: '2026-12',
      reopen: true,
    });
    expect(reRec.result.validTo).toBeNull();

    // Annual
    const ann = await engine.upsertAnnualItem(ctx, {
      kind: 'expense',
      name: 'Seguro',
      monthOfYear: 12,
      amountCents: 90000,
      applyFrom: '2026-09',
    });
    await engine.archiveAnnualItem(ctx, { itemId: ann.result.id, endFrom: '2026-11' });
    await expect(
      engine.upsertAnnualItem(ctx, {
        itemId: ann.result.id,
        kind: 'expense',
        name: 'Seguro',
        monthOfYear: 12,
        amountCents: 95000,
        applyFrom: '2026-12',
      }),
    ).rejects.toThrow('reopen: true');
    const metaAnn = await engine.upsertAnnualItem(ctx, {
      itemId: ann.result.id,
      kind: 'expense',
      name: 'Seguro Auto',
      monthOfYear: 12,
      amountCents: 90000,
      applyFrom: '2026-12',
    });
    expect(metaAnn.result.validTo).toBe(202610);
    expect(metaAnn.result.versions.at(-1)?.name).toBe('Seguro Auto');
    const reAnn = await engine.upsertAnnualItem(ctx, {
      itemId: ann.result.id,
      kind: 'expense',
      name: 'Seguro Auto',
      monthOfYear: 12,
      amountCents: 95000,
      applyFrom: '2026-12',
      reopen: true,
    });
    expect(reAnn.result.validTo).toBeNull();
  });
});

describe('fixed_paid_again: "é o mesmo pagamento"', () => {
  const bill = (date: string, amountCents = 10300, description = 'Luz') => ({
    date, description, amountCents, kind: 'expense' as const,
  });
  const luz = { itemId: 'luz', kind: 'expense' as const, name: 'Luz', amountCents: 10000, applyFrom: '2026-11' };
  const same = (questionId: string) => ({ questionId, answer: 'same_payment' });
  const december = async (engine: MutationEngine) => engine.getMonthDetails(ctx.uid, '2026-12');

  async function toldThenImported(engine: MutationEngine) {
    await engine.upsertRecurringItem(ctx, { ...luz, dueDay: 10 });
    await engine.markEntryStatus(ctx, {
      month: '2026-12', entryId: 'recurring_luz', status: 'done', actualCents: 10000, paidOn: '2026-12-08',
    });
    const res = await engine.importTransactions(ctx, { items: [bill('2026-12-10')] });
    expect(res.questions).toHaveLength(1);
    expect(res.questions[0].options.map((o) => o.id)).toContain('same_payment');
    expect((await december(engine)).summary.realizedExpensesCents).toBe(20300);
    return res.questions[0].id;
  }

  it('conta uma vez, não volta na reimportação e pode ser desfeita', async () => {
    const { engine } = makeEngine();
    const id = await toldThenImported(engine);
    const answered = await engine.answerQuestion(ctx, same(id));
    expect(answered.mutation?.summary).toBe('Juntou o pagamento de "Luz" ao que já estava registrado');

    const after = await december(engine);
    expect(after.expenses).toMatchObject([
      { id: 'recurring_luz', status: 'done', actualCents: 10300, paidOn: '2026-12-10' },
    ]);
    expect(after.summary.realizedExpensesCents).toBe(10300);
    expect(after.openQuestions).toEqual([]);

    const again = await engine.importTransactions(ctx, { items: [bill('2026-12-10')] });
    expect(again.mutation).toBeNull();
    expect(again.questions).toEqual([]);

    await engine.undoMutation(ctx.uid, undefined, answered.mutation!.id);
    const undone = await december(engine);
    expect(undone.expenses).toHaveLength(2);
    expect(undone.expenses.find((e) => e.id === 'recurring_luz')).toMatchObject({
      actualCents: 10000, paidOn: '2026-12-08',
    });
    expect(undone.openQuestions.map((q) => q.id)).toEqual([id]);

    await engine.answerQuestion(ctx, same(id));
    expect((await december(engine)).summary.realizedExpensesCents).toBe(10300);
  });

  it('outro pagamento real, em outro dia, ainda gera avulsa e pergunta', async () => {
    const { engine } = makeEngine();
    await engine.answerQuestion(ctx, same(await toldThenImported(engine)));
    const res = await engine.importTransactions(ctx, { items: [bill('2026-12-10'), bill('2026-12-18')] });
    expect(res.result).toMatchObject({ duplicateCount: 1, importedCount: 1 });
    expect(res.questions).toHaveLength(1);
  });

  it('conta já casada com o extrato fica como está; o segundo registro não volta', async () => {
    const { engine } = makeEngine();
    await engine.upsertRecurringItem(ctx, { ...luz, dueDay: 10 });
    const items = [bill('2026-12-10'), bill('2026-12-11')];
    const res = await engine.importTransactions(ctx, { items });
    await engine.answerQuestion(ctx, same(res.questions[0].id));
    expect((await december(engine)).expenses).toMatchObject([
      { id: 'recurring_luz', actualCents: 10300, paidOn: '2026-12-10' },
    ]);
    const again = await engine.importTransactions(ctx, { items });
    expect([again.mutation, again.questions]).toEqual([null, []]);
  });

  it('vale para item anual e para pergunta gravada antes desta opção', async () => {
    const { store, engine } = makeEngine();
    await engine.upsertAnnualItem(ctx, {
      itemId: 'ipva', kind: 'expense', name: 'IPVA', amountCents: 50000, monthOfYear: 12,
    });
    await engine.markEntryStatus(ctx, {
      month: '2026-12', entryId: 'annual_ipva', status: 'done', paidOn: '2026-12-01',
    });
    const items = [bill('2026-12-03', 50000, 'IPVA')];
    const { questions, reportId } = await engine.importTransactions(ctx, { items });
    const path = `users/${ctx.uid}/reports/${reportId}/questions/${questions[0].id}`;
    const { fixedMonthKey: _m, fixedEntryId: _e, ...old } = questions[0];
    await store.runTransaction(async (tx) => {
      tx.set(path, { ...old, options: old.options.filter((o) => o.id !== 'same_payment') });
    });
    const open = (await december(engine)).openQuestions;
    expect(open[0].options.map((o) => o.id)).toContain('same_payment');
    await engine.answerQuestion(ctx, same(open[0].id));
    expect((await december(engine)).summary.realizedExpensesCents).toBe(50000);
    expect((await engine.importTransactions(ctx, { items })).mutation).toBeNull();
  });

  it('conta paga adiantado, ou com o dia em outro mês, também conta uma vez só', async () => {
    const { engine } = makeEngine();
    await engine.upsertRecurringItem(ctx, { ...luz, dueDay: 10 });
    await engine.registerEarlyPayment(ctx, {
      itemId: 'luz', month: '2026-11', amountCents: 10300, paidOn: '2026-11-30',
    });
    const early = await engine.importTransactions(ctx, { items: [bill('2026-12-01')] });
    await engine.answerQuestion(ctx, same(early.questions[0].id));
    const dec = await december(engine);
    expect(dec.summary.realizedExpensesCents).toBe(0);
    expect(dec.expenses).toMatchObject([{ id: 'recurring_luz', status: 'skipped', paidInMonthKey: 202611 }]);
    expect((await engine.importTransactions(ctx, { items: [bill('2026-12-01')] })).mutation).toBeNull();

    await engine.markEntryStatus(ctx, {
      month: '2026-11', entryId: 'recurring_luz', status: 'done', actualCents: 10000, paidOn: '2026-11-10',
    });
    const late = await engine.markEntryStatus(ctx, {
      month: '2026-11', entryId: 'recurring_luz', status: 'done', actualCents: 10000, paidOn: '2026-12-02',
    });
    await engine.answerQuestion(ctx, same(late.questions[0].id));
    expect((await december(engine)).summary.realizedExpensesCents).toBe(0);
    const nov = await engine.getMonthDetails(ctx.uid, '2026-11');
    expect(nov.expenses.find((e) => e.id === 'recurring_luz')).toMatchObject({ status: 'done', actualCents: 10000 });
    expect((await engine.importTransactions(ctx, { items: [bill('2026-12-02', 10000)] })).mutation).toBeNull();
  });
});

describe('Criptografia dos campos das regras de lançamento', () => {
  it('grava parts, externalId, touches e perguntas sem nada legível, e lê tudo de volta', async () => {
    const raw = new InMemoryDataStore();
    const enc = new EncryptedDataStore({
      inner: raw,
      keyRing: new UserKeyRing({ store: raw, wrapper: new LocalKeyWrapper(Buffer.alloc(32, 3)) }),
      writeEncrypted: true,
    });
    const engine = new MutationEngine(enc, fixedNow);
    await engine.upsertRecurringItem(ctx, {
      itemId: 'aluguelsecreto', kind: 'expense', name: 'Aluguelsecreto', amountCents: 100000, applyFrom: '2026-12',
    });
    await engine.upsertRecurringItem(ctx, {
      itemId: 'salariosecreto', kind: 'income', name: 'Salariosecreto', amountCents: 500000, applyFrom: '2026-12',
    });
    const items = [
      { date: '2026-12-05', description: 'Aluguelsecreto', amountCents: 100000, kind: 'expense' as const, externalId: 'conectorsecreto:1' },
      { date: '2026-12-06', description: 'Salariosecreto', amountCents: 200000, kind: 'income' as const, externalId: 'conectorsecreto:2' },
      { date: '2026-12-07', description: 'Bonussecreto', amountCents: 90000, kind: 'income' as const },
      { date: '2026-12-08', description: 'Aluguelsecreto', amountCents: 100000, kind: 'expense' as const },
    ];
    const res = await engine.importTransactions(ctx, { items });
    expect(res.questions.map((q) => q.reason).sort()).toEqual(['due_day', 'fixed_paid_again', 'income_reference']);

    const rawDump = () => JSON.stringify(
      [...((raw as unknown as { docs: Map<string, unknown> }).docs)],
      (_k, v: unknown) => (v instanceof Uint8Array ? Buffer.from(v).toString('latin1') : v),
    );
    expect(rawDump()).not.toMatch(/secreto|parts|externalId|touches|paid_again|due_|income_/i);

    const details = await engine.getMonthDetails(ctx.uid, '2026-12');
    expect(details.openQuestions).toHaveLength(3);
    expect(details.incomes.find((e) => e.id === 'recurring_salariosecreto')?.parts).toMatchObject([
      { cents: 200000, paidOn: '2026-12-06', externalId: 'conectorsecreto:2' },
    ]);
    expect((await engine.importTransactions(ctx, { items })).mutation).toBeNull();
    await engine.answerQuestion(ctx, { questionId: 'due_aluguelsecreto', answer: 'accept_suggestion' });
    expect((await engine.getMonthDetails(ctx.uid, '2026-12')).openQuestions).toHaveLength(2);
    const paidAgain = res.questions.find((q) => q.reason === 'fixed_paid_again')!;
    await engine.answerQuestion(ctx, { questionId: paidAgain.id, answer: 'same_payment' });
    expect(rawDump()).not.toMatch(/secreto|absorbed|same_payment/i);
    expect((await engine.importTransactions(ctx, { items })).mutation).toBeNull();
  });
});
