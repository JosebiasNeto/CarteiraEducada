import { describe, expect, it } from 'vitest';
import { dueDateIn } from '../src/domain/types.js';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';

const fixedNow = () => new Date('2026-12-17T15:00:00.000Z');

async function setup() {
  const engine = new MutationEngine(new InMemoryDataStore(), fixedNow);
  const ctx = { uid: 'user_fixas', clientName: 'Claude' };
  const rent = await engine.upsertRecurringItem(ctx, {
    kind: 'expense', name: 'Aluguel', amountCents: 200000, dueDay: 31,
  });
  const itemId = rent.result.id;
  const entryId = `recurring_${itemId}`;
  const month = (m: string) => engine.getMonthDetails(ctx.uid, m);
  const find = async (m: string, id = entryId) => (await month(m)).expenses.find((e) => e.id === id);
  const mutations = async () => (await engine.listRecentMutations(ctx.uid, undefined, 50)).length;
  const pay = (extra: object = {}) =>
    engine.markEntryStatus(ctx, {
      month: '2026-12', entryId, status: 'done', actualCents: 200000, paidOn: '2026-12-05', ...extra,
    });
  return { engine, ctx, itemId, entryId, month, find, mutations, pay };
}

describe('Conta fixa paga de novo no mês (D40)', () => {
  it('novo paidOn vira avulsa + pergunta; outro valor sem data devolve guidance e correction sobrescreve', async () => {
    const t = await setup();
    expect((await t.pay()).result).toMatchObject({ status: 'done' });
    const before = await t.mutations();

    const again = await t.pay({ paidOn: '2026-12-15' });
    expect(again.mutation).not.toBeNull();
    expect(again.questions).toHaveLength(1);
    expect(again.questions[0]).toMatchObject({ reason: 'fixed_paid_again', itemId: t.itemId });
    expect(again.result).toMatchObject({ source: 'oneOff', paidOn: '2026-12-15' });

    const blocked = await t.pay({ actualCents: 210000 });
    expect(blocked.mutation).toBeNull();
    expect(blocked.questions).toEqual([]);
    expect(blocked.result).toMatchObject({
      written: false,
      reason: 'already_paid',
      stored: { valueCents: 200000, paidOn: '2026-12-05' },
    });
    expect((blocked.result as { guidance: string }).guidance).toContain('correction: true');
    expect(await t.mutations()).toBe(before + 1);
    expect((await t.find('2026-12'))?.paidOn).toBe('2026-12-05');

    expect((await t.pay()).mutation).not.toBeNull(); // idêntica continua valendo
    expect((await t.pay({ actualCents: 210000, correction: true })).result).toMatchObject({ actualCents: 210000 });
  });

  it('upsert_month_entry tem a mesma trava e a duplicidade entra como avulsa', async () => {
    const t = await setup();
    await t.pay();
    const base = { month: '2026-12', kind: 'expense' as const, name: 'Aluguel', plannedCents: 200000 };
    expect(
      await t.engine.upsertMonthEntry(t.ctx, { ...base, entryId: t.entryId, status: 'done', actualCents: 5 }),
    ).toMatchObject({ mutation: null, result: { written: false, reason: 'already_paid' }, questions: [] });
    await t.engine.upsertMonthEntry(t.ctx, {
      ...base, status: 'done', actualCents: 200000, note: 'Pagamento em duplicidade',
    });
    const month = await t.month('2026-12');
    expect(month.oneOffExpenses.totalCents).toBe(200000);
    expect(month.summary.realizedExpensesCents).toBe(400000);
  });

  it('fatura de cartão fica fora da trava', async () => {
    const t = await setup();
    const card = await t.engine.upsertCard(t.ctx, { nickname: 'Azul', goalCents: 1000 });
    const mark = (actualCents: number) =>
      t.engine.markEntryStatus(t.ctx, { month: '2026-12', entryId: `card_${card.result.id}`, status: 'done', actualCents });
    await mark(500);
    expect((await mark(900)).result).toMatchObject({ actualCents: 900 });
  });
});

describe('Pagamento adiantado (D41)', () => {
  const early = (t: Awaited<ReturnType<typeof setup>>, extra: object = {}) =>
    t.engine.registerEarlyPayment(t.ctx, {
      itemId: t.itemId, month: '2026-12', amountCents: 195000, paidOn: '2026-12-16', ...extra,
    });

  it('conta no mês em que foi pago e zera o mês de referência, mesmo ainda não gerado', async () => {
    const t = await setup();
    await t.pay();
    const before = await t.mutations();
    expect((await early(t)).mutation?.toolName).toBe('register_early_payment');
    expect(await t.mutations()).toBe(before + 1);

    const dec = await t.month('2026-12');
    expect(dec.summary.realizedExpensesCents).toBe(395000);
    expect(dec.oneOffExpenses.totalCents).toBe(0);
    expect(await t.find('2026-12', `early_${t.itemId}_202701`)).toMatchObject({
      referenceMonthKey: 202701, status: 'done', paidOn: '2026-12-16',
    });
    const jan = await t.month('2027-01');
    expect(jan.summary.expensesCents).toBe(0);
    expect(await t.find('2027-01')).toMatchObject({ status: 'skipped', paidInMonthKey: 202612, actualCents: null });
    expect((await t.find('2027-02'))?.status).toBe('pending');
  });

  it('não é recriado nem apagado quando o mês é reconciliado', async () => {
    const t = await setup();
    await early(t);
    await t.engine.upsertRecurringItem(t.ctx, { itemId: t.itemId, kind: 'expense', name: 'Aluguel', amountCents: 230000 });
    await t.engine.upsertRecurringItem(t.ctx, { kind: 'expense', name: 'Luz', amountCents: 9000 });
    expect(await t.find('2027-01')).toMatchObject({ status: 'skipped', paidInMonthKey: 202612 });
    expect(await t.find('2026-12', `early_${t.itemId}_202701`)).toMatchObject({ actualCents: 195000 });
    expect((await t.month('2027-01')).expenses).toHaveLength(2);
  });

  it('Desfazer devolve os dois meses de uma vez', async () => {
    const t = await setup();
    const done = await early(t);
    await t.engine.undoMutation(t.ctx.uid, undefined, done.mutation!.id);
    expect(await t.find('2026-12', `early_${t.itemId}_202701`)).toBeUndefined();
    expect((await t.find('2027-01'))?.status).toBe('pending');
  });

  it('repetido igual não grava; diferente pergunta; reabrir devolve a conta ao mês', async () => {
    const t = await setup();
    await early(t);
    const before = await t.mutations();
    expect(await early(t)).toMatchObject({ mutation: null, result: { written: false, alreadyRegistered: true } });
    expect(await early(t, { amountCents: 1 })).toMatchObject({ mutation: null, result: { written: false, reason: 'paid_early' } });
    expect(
      await t.engine.markEntryStatus({ ...t.ctx }, { month: '2027-01', entryId: t.entryId, status: 'done' }),
    ).toMatchObject({ mutation: null, result: { written: false, reason: 'paid_early', stored: { paidInMonth: '2026-12' } } });
    expect(await t.mutations()).toBe(before);

    await t.engine.markEntryStatus(t.ctx, {
      month: '2026-12', entryId: `early_${t.itemId}_202701`, status: 'skipped',
    });
    expect(await t.find('2027-01')).toMatchObject({ status: 'pending', paidInMonthKey: null });
  });

  it('valida meses, dia e item', async () => {
    const t = await setup();
    await expect(early(t, { month: '2027-01', paidOn: null })).rejects.toThrow('futuro');
    await expect(early(t, { referenceMonth: '2026-12' })).rejects.toThrow('referenceMonth');
    await expect(early(t, { paidOn: '2026-11-16' })).rejects.toThrow('paidOn');
    await expect(early(t, { itemId: 'nada' })).rejects.toThrow('não encontrado');
  });
});

describe('Importação que esbarra em conta fixa (D40)', () => {
  const items = [
    { date: '2026-12-15', description: 'ALUGUEL', amountCents: 200000, kind: 'expense' as const },
    { date: '2026-12-10', description: 'Farmácia', amountCents: 4000, kind: 'expense' as const },
  ];

  it('casa fixa pendente e gera avulsa + pergunta quando fixa já está paga', async () => {
    const t = await setup();
    const dry = await t.engine.importTransactions(t.ctx, { items, dryRun: true });
    expect(dry.questions).toEqual([]);
    expect(dry.result).toMatchObject({ importedCount: 1, matchedCount: 1 });
    expect(dry.result.matched[0]).toMatchObject({
      entryId: t.entryId, status: 'done', receivedCents: 200000, remainingCents: 0,
    });

    await t.pay();
    const real = await t.engine.importTransactions(t.ctx, { items });
    expect(real.result).toMatchObject({ importedCount: 2, matchedCount: 0 });
    expect(real.questions).toHaveLength(1);
    expect(real.questions[0].reason).toBe('fixed_paid_again');
    expect((await t.month('2026-12')).oneOffExpenses.totalCents).toBe(204000);
  });

  it('o mesmo pagamento já marcado é repetido, não gera pergunta', async () => {
    const t = await setup();
    await t.pay();
    const same = await t.engine.importTransactions(t.ctx, { items: [{ ...items[0], date: '2026-12-05' }] });
    expect(same.mutation).toBeNull();
    expect(same.questions).toEqual([]);
    expect(same.result).toMatchObject({ duplicateCount: 1, matchedCount: 0, importedCount: 0 });
  });

  it('confirmedOneOff grava como avulsa, com a nota', async () => {
    const t = await setup();
    await t.pay();
    await t.engine.importTransactions(t.ctx, {
      items: [{ ...items[0], confirmedOneOff: true, note: 'Pagamento em duplicidade' }],
    });
    const group = (await t.month('2026-12')).oneOffExpenses;
    expect(group.totalCents).toBe(200000);
    expect(group.entries[0].note).toBe('Pagamento em duplicidade');
  });
});

describe('Vencimento, banco e origem da receita (D42 a D44)', () => {
  it('vencimento vale o último dia em mês curto, e null apaga', async () => {
    expect(dueDateIn(202702, 31)).toBe('2027-02-28');
    const t = await setup();
    expect(await t.find('2027-02')).toMatchObject({ dueOn: '2027-02-28' });
    const input = { itemId: t.itemId, kind: 'expense' as const, name: 'Aluguel', amountCents: 200000 };
    expect((await t.engine.upsertRecurringItem(t.ctx, input)).result.dueDay).toBe(31);
    expect((await t.engine.upsertRecurringItem(t.ctx, { ...input, dueDay: null })).result.dueDay).toBeNull();
    expect(await t.find('2027-02')).not.toHaveProperty('dueOn');
    await expect(t.engine.upsertRecurringItem(t.ctx, { ...input, dueDay: 32 })).rejects.toThrow('dueDay');
  });

  it('cartões do mesmo banco viram uma fatura, pelo valor real', async () => {
    const t = await setup();
    const add = async (nickname: string, bank: string | undefined, actualCents: number) => {
      const card = await t.engine.upsertCard(t.ctx, { nickname, goalCents: 100000, bank });
      await t.engine.updateCardInvoice(t.ctx, { cardId: card.result.id, month: '2026-12', actualCents });
    };
    await add('Feira', 'Banco Azul', 1000);
    await add('Saúde', 'banco azul', 2000);
    await add('Outro', undefined, 500);
    const { cardInvoicesByBank } = await t.month('2026-12');
    expect(cardInvoicesByBank).toHaveLength(2);
    expect(JSON.stringify(cardInvoicesByBank)).toContain('3000');
  });

  it('receita guarda a que se refere; despesa recusa', async () => {
    const t = await setup();
    const income = await t.engine.upsertMonthEntry(t.ctx, {
      month: '2026-12', kind: 'income', name: 'Pix recebido', plannedCents: 50000, status: 'done',
      incomeReference: { month: '2026-11', description: 'Freela' },
    });
    const incomeId = (income.result as { id: string }).id;
    expect(income.result).toMatchObject({ monthKey: 202612, incomeReference: { monthKey: 202611, description: 'Freela' } });
    const kept = await t.engine.markEntryStatus(t.ctx, { month: '2026-12', entryId: incomeId, status: 'done', note: 'ok' });
    expect(kept.result).toMatchObject({ incomeReference: { monthKey: 202611 } });
    expect((await t.month('2026-12')).incomes).toHaveLength(1);
    await expect(t.pay({ incomeReference: { description: 'x' } })).rejects.toThrow('receita');
  });
});
