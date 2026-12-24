import { createHash, randomUUID } from 'node:crypto';
import {
  FREE_PERIODS,
  LAST_FREE_PERIOD_NOTICE,
  openPeriodIfNeeded,
  PlanRequiredError,
  USAGE_TOOLS,
  UsageStatusDoc,
} from '../domain/usage_periods.js';
import {
  cardLabel,
  computeBaseTotals,
  computeMonthSummary,
  effectiveInvestmentSnapshots,
  generateMonthEntries,
  groupInvoicesByBank,
  groupOneOffExpenses,
  investedAt,
  looksLikeFixedEntry,
} from '../domain/calculations.js';
import {
  AnnualDoc,
  assertHomeAnalyzerIds,
  CardDoc,
  ColorPreset,
  currentMonthKey,
  DEFAULT_ANNUAL_RATE_BPS,
  DEFAULT_UI_PREFERENCES,
  EntryKind,
  EntryStatus,
  dueDateIn,
  FlowKind,
  formatCents,
  formatMonth,
  HOME_ANALYZERS,
  IncomeReference,
  InsightDoc,
  InsightSeverity,
  InvestmentBankPosition,
  InvestmentSnapshotDoc,
  LAYOUT_PRESETS,
  LayoutPreset,
  MonthDoc,
  MonthEntryDoc,
  MutationDoc,
  MutationOp,
  nextMonthKey,
  normalizeHomeAnalyzers,
  OnboardingState,
  OpenFinanceGuidanceStatus,
  parseMonth,
  parsePaidOn,
  previousMonthKey,
  RecurringDoc,
  ReportDoc,
  SettingsDoc,
  slugId,
  ThemeMode,
  UiDensity,
  UiPreferencesDoc,
  UserProfileDoc,
} from '../domain/types.js';
import { CONTROL_RULES_PT, PERSONALIZATION_RULES_PT, TAB_RULES_PT } from '../guides/assistant_rules.js';
import { DataStore, DocRecord, StoreTransaction } from './store.js';
import { computeUndoCascade } from './undo_cascade.js';

export interface MutationContext {
  uid: string;
  reportId?: string;
  clientName?: string;
}

/** Dia do pagamento a gravar: só existe em lançamento feito e nunca é presumido. */
function resolvePaidOn(
  input: string | null | undefined,
  status: EntryStatus,
  current: string | null | undefined,
  nowIso: string,
): string | null {
  if (input && status !== 'done') {
    throw new Error('paidOn só vale para lançamento pago ou recebido (status "done").');
  }
  if (status !== 'done') return null;
  if (input === undefined) return current ?? null;
  return input === null ? null : parsePaidOn(input, nowIso);
}

/** Rótulo do que uma receita é. `undefined` mantém o que estava gravado. */
export interface IncomeReferenceInput {
  month?: string | null;
  description?: string | null;
}

function resolveIncomeReference(
  input: IncomeReferenceInput | null | undefined,
  kind: EntryKind,
  current: IncomeReference | null | undefined,
): IncomeReference | null {
  if (input === undefined) return current ?? null;
  if (input === null) return null;
  if (kind !== 'income') throw new Error('incomeReference só vale para receita.');
  const monthKey = input.month ? parseMonth(input.month) : null;
  const description = input.description?.trim().slice(0, 120) || null;
  if (monthKey === null && description === null) {
    throw new Error('Informe em incomeReference o mês de referência, a descrição ou os dois.');
  }
  return { monthKey, description };
}

/** Campo opcional: só entra no documento quando há o que gravar ou apagar. */
function incomeReferenceField(
  input: IncomeReferenceInput | null | undefined,
  kind: EntryKind,
  current: IncomeReference | null | undefined,
): { incomeReference?: IncomeReference | null } {
  const next = resolveIncomeReference(input, kind, current);
  return next === null && current === undefined ? {} : { incomeReference: next };
}

/** O que a IA precisa perguntar antes de gravar. */
export interface PaymentDecision {
  needsDecision: true;
  reason: 'already_paid' | 'paid_early';
  month: string;
  entryId: string;
  name: string;
  stored: { valueCents: number; paidOn: string | null; paidInMonth: string | null };
  received: { valueCents: number | null; paidOn: string | null };
  question: string;
  options: Array<{ answer: string; action: string }>;
}

/** Interrompe a transação: nada é gravado e o resultado volta para a IA. */
class NoWriteResult extends Error {
  constructor(readonly result: unknown) {
    super('Nada foi gravado.');
  }
}

const DUPLICATE_NOTE = 'Pagamento em duplicidade';

function isFixedEntry(e: MonthEntryDoc): boolean {
  return e.kind !== 'card' && (e.source === 'recurring' || e.source === 'annual');
}

function buildPaymentDecision(
  entry: MonthEntryDoc,
  received: { valueCents: number | null; paidOn: string | null },
): PaymentDecision {
  const early = entry.paidInMonthKey ?? null;
  const month = formatMonth(entry.monthKey);
  const income = entry.kind === 'income';
  const done = income ? 'recebida' : 'paga';
  const question = early
    ? `"${entry.name}" de ${month} já foi ${done} adiantada em ${formatMonth(early)}. ` +
      `Este é um ${income ? 'recebimento' : 'pagamento'} em duplicidade ou uma correção?`
    : `"${entry.name}" já está ${done} em ${month}. ` +
      (income
        ? 'Foi recebida em duplicidade ou é a do mês seguinte, adiantada?'
        : 'Foi pago em duplicidade ou você adiantou o do mês seguinte?');
  return {
    needsDecision: true,
    reason: early ? 'paid_early' : 'already_paid',
    month,
    entryId: entry.id,
    name: entry.name,
    stored: {
      valueCents: entry.actualCents ?? entry.plannedCents,
      paidOn: entry.paidOn ?? null,
      paidInMonth: early ? formatMonth(early) : null,
    },
    received,
    question,
    options: [
      {
        answer: 'Duplicidade',
        action:
          `upsert_month_entry com kind "${entry.kind}", status "done", source "oneOff" ` +
          `e note "${DUPLICATE_NOTE}", sem entryId.`,
      },
      ...(entry.source === 'recurring'
        ? [
            {
              answer: 'Adiantou o de outro mês',
              action: `register_early_payment com itemId "${entry.sourceId}" e o mês em que foi pago.`,
            },
          ]
        : []),
      {
        answer: 'Era para corrigir ou completar o que já está gravado',
        action: 'Repita a mesma chamada com correction: true.',
      },
    ],
  };
}

/**
 * Trava do pagamento repetido: conta fixa já paga só muda de valor ou de dia
 * com `correction`. Fatura de cartão fica de fora.
 */
function guardRepeatedPayment(
  existing: MonthEntryDoc,
  input: {
    status: EntryStatus;
    actualCents?: number | null;
    paidOn?: string | null;
    correction?: boolean;
  },
  nowIso: string,
): void {
  // Dia inválido é erro, não dúvida.
  resolvePaidOn(input.paidOn, input.status, existing.paidOn, nowIso);
  if (input.correction || !isFixedEntry(existing)) return;
  const received = { valueCents: input.actualCents ?? null, paidOn: input.paidOn ?? null };
  if (existing.status === 'skipped' && existing.paidInMonthKey) {
    if (input.status !== 'skipped') {
      throw new NoWriteResult(buildPaymentDecision(existing, received));
    }
    return;
  }
  if (existing.status !== 'done' || input.status !== 'done') return;
  const storedCents = existing.actualCents ?? existing.plannedCents;
  const otherValue = typeof input.actualCents === 'number' && input.actualCents !== storedCents;
  const otherDay = !!input.paidOn && input.paidOn !== (existing.paidOn ?? null);
  if (otherValue || otherDay) throw new NoWriteResult(buildPaymentDecision(existing, received));
}

const earlyEntryId = (itemId: string, referenceKey: number) => `early_${itemId}_${referenceKey}`;

/** De que itens depende um lançamento, para o Desfazer em cascata. */
function entryDependencies(entryId: string): string[] {
  const early = /^early_(.+)_(\d{6})$/.exec(entryId);
  if (early) return [`recurring:${early[1]}`, `entry:${early[2]}:recurring_${early[1]}`];
  const base = /^(card|recurring|annual)_(.+)$/.exec(entryId);
  return base ? [`${base[1]}:${base[2]}`] : [];
}

class TxOpRecorder {
  private readonly ops: MutationOp[] = [];
  private readonly seenBefore = new Map<string, DocRecord | null>();

  constructor(private readonly tx: StoreTransaction) {}

  async readBefore(path: string): Promise<DocRecord | null> {
    if (!this.seenBefore.has(path)) {
      const existing = await this.tx.get(path);
      this.seenBefore.set(path, existing);
    }
    return this.seenBefore.get(path) ?? null;
  }

  /** O documento como está agora, já com o que esta transação gravou. */
  async readNow(path: string): Promise<DocRecord | null> {
    await this.readBefore(path);
    return this.tx.get(path);
  }

  async set(path: string, data: DocRecord): Promise<void> {
    const before = await this.readBefore(path);
    this.tx.set(path, data);
    const existingIdx = this.ops.findIndex((o) => o.path === path);
    if (existingIdx >= 0) {
      this.ops[existingIdx] = { path, before: this.ops[existingIdx].before, after: data };
    } else {
      this.ops.push({ path, before, after: data });
    }
  }

  async delete(path: string): Promise<void> {
    const before = await this.readBefore(path);
    this.tx.delete(path);
    const existingIdx = this.ops.findIndex((o) => o.path === path);
    if (existingIdx >= 0) {
      this.ops[existingIdx] = { path, before: this.ops[existingIdx].before, after: null };
    } else {
      this.ops.push({ path, before, after: null });
    }
  }

  buildOps(): MutationOp[] {
    return this.ops;
  }
}

export class MutationEngine {
  constructor(
    private readonly store: DataStore,
    private readonly nowFn: () => Date = () => new Date(),
    private readonly options: { meterUsage?: boolean; enforcePlan?: boolean } = {},
  ) {}

  private nowIso(): string {
    return this.nowFn().toISOString();
  }

  private todayKey(): number {
    return currentMonthKey(this.nowFn());
  }

  private userPath(uid: string): string {
    return `users/${uid}`;
  }

  private reportPath(uid: string, reportId: string): string {
    return `users/${uid}/reports/${reportId}`;
  }

  private settingsPath(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/settings/main`;
  }

  private cardsCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/cards`;
  }

  private recurringCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/recurring`;
  }

  private annualCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/annual`;
  }

  private monthsCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/months`;
  }

  private entriesCol(uid: string, reportId: string, monthKey: number): string {
    return `${this.monthsCol(uid, reportId)}/${monthKey}/entries`;
  }

  private investmentSnapshotsCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/investmentSnapshots`;
  }

  private insightsCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/insights`;
  }

  private mutationsCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/mutations`;
  }

  async resolveReportId(uid: string, explicitReportId?: string): Promise<string> {
    if (explicitReportId && explicitReportId.trim().length > 0) {
      return explicitReportId.trim();
    }
    const profile = (await this.store.get(this.userPath(uid))) as UserProfileDoc | null;
    return profile?.activeReportId ?? 'default';
  }

  private async ensureReportInTx(
    tx: StoreTransaction,
    uid: string,
    reportId: string,
  ): Promise<{ profile: UserProfileDoc; report: ReportDoc; settings: SettingsDoc }> {
    const now = this.nowIso();
    const today = this.todayKey();
    const uPath = this.userPath(uid);
    const rPath = this.reportPath(uid, reportId);
    const sPath = this.settingsPath(uid, reportId);

    let profile = (await tx.get(uPath)) as UserProfileDoc | null;
    if (!profile) {
      profile = { activeReportId: reportId, createdAt: now, updatedAt: now };
      tx.set(uPath, profile as unknown as DocRecord);
    }

    let report = (await tx.get(rPath)) as ReportDoc | null;
    if (!report) {
      report = {
        id: reportId,
        name: reportId === 'default' ? 'Relatório padrão' : reportId,
        lastSeq: 0,
        createdAt: now,
        updatedAt: now,
      };
      tx.set(rPath, report as unknown as DocRecord);
    }

    let settings = (await tx.get(sPath)) as SettingsDoc | null;
    if (!settings) {
      settings = {
        firstMonth: today,
        initialInvestmentCents: 0,
        annualRateBps: DEFAULT_ANNUAL_RATE_BPS,
        selicUpdatedAt: null,
        onboardingState: 'not_started',
        openFinanceGuidanceStatus: 'not_asked',
      };
      tx.set(sPath, settings as unknown as DocRecord);
    }

    return { profile, report, settings };
  }

  private async applyMutation<T>(params: {
    ctx: MutationContext;
    toolName: string;
    summary: string | ((result: T) => string);
    entityKey: string;
    dependsOnEntities?: string[];
    mutate: (helpers: {
      tx: StoreTransaction;
      rec: TxOpRecorder;
      reportId: string;
      settings: SettingsDoc;
      now: string;
      today: number;
    }) => Promise<T>;
  }): Promise<{ reportId: string; mutation: MutationDoc; result: T; notice?: string }> {
    const reportId = await this.resolveReportId(params.ctx.uid, params.ctx.reportId);
    const clientName = params.ctx.clientName?.trim() || 'IA';

    return this.store.runTransaction(async (tx) => {
      const { report, settings } = await this.ensureReportInTx(tx, params.ctx.uid, reportId);
      const rec = new TxOpRecorder(tx);
      const now = this.nowIso();
      const today = this.todayKey();

      const result = await params.mutate({
        tx,
        rec,
        reportId,
        settings,
        now,
        today,
      });

      const ops = rec.buildOps();
      let notice: string | undefined;
      if (this.options.meterUsage && ops.length > 0 && USAGE_TOOLS.has(params.toolName)) {
        // Direto no `tx`, fora de `ops`: o Desfazer não pode mexer na contagem.
        const usagePath = `${this.userPath(params.ctx.uid)}/billing/status`;
        const current = (await tx.get(usagePath)) as UsageStatusDoc | null;
        const opened = openPeriodIfNeeded(current, now);
        if (opened) {
          if (this.options.enforcePlan && opened.periodsUsed > FREE_PERIODS) {
            throw new PlanRequiredError();
          }
          tx.set(usagePath, opened as unknown as DocRecord);
          if (this.options.enforcePlan && opened.periodsUsed === FREE_PERIODS) {
            notice = LAST_FREE_PERIOD_NOTICE;
          }
        }
      }

      const nextSeq = (report.lastSeq ?? 0) + 1;
      const mutationId = `mut_${String(nextSeq).padStart(6, '0')}_${randomUUID().slice(0, 6)}`;
      const mutation: MutationDoc = {
        id: mutationId,
        seq: nextSeq,
        createdAt: now,
        toolName: params.toolName,
        clientName,
        summary: typeof params.summary === 'function' ? params.summary(result) : params.summary,
        entityKey: params.entityKey,
        dependsOnEntities: params.dependsOnEntities ?? [],
        ops,
        status: 'applied',
        undoneAt: null,
        undoneByRootId: null,
      };

      tx.set(this.reportPath(params.ctx.uid, reportId), {
        ...report,
        lastSeq: nextSeq,
        updatedAt: now,
      });
      tx.set(`${this.mutationsCol(params.ctx.uid, reportId)}/${mutationId}`, mutation as unknown as DocRecord);

      return notice ? { reportId, mutation, result, notice } : { reportId, mutation, result };
    });
  }

  /**
   * Como `applyMutation`, mas `mutate` pode desistir com `NoWriteResult`: aí a
   * transação inteira é descartada (nem mutação, nem período de uso).
   */
  private async applyOrAsk<T, D>(
    params: Parameters<typeof this.applyMutation<T>>[0],
  ): Promise<{ reportId: string; mutation: MutationDoc | null; result: T | D; notice?: string }> {
    try {
      return await this.applyMutation<T>(params);
    } catch (err) {
      if (!(err instanceof NoWriteResult)) throw err;
      const reportId = await this.resolveReportId(params.ctx.uid, params.ctx.reportId);
      return { reportId, mutation: null, result: err.result as D };
    }
  }

  /**
   * Garante que o mês exista no Firestore e reconcilia apenas lançamentos ainda
   * intocados vindos do mês base/anuais/cartões.
   */
  private async reconcileMonthInTx(
    tx: StoreTransaction,
    rec: TxOpRecorder,
    uid: string,
    reportId: string,
    monthKey: number,
    now: string,
  ): Promise<void> {
    const mPath = `${this.monthsCol(uid, reportId)}/${monthKey}`;
    const existingMonth = (await tx.get(mPath)) as MonthDoc | null;
    if (!existingMonth) {
      await rec.set(mPath, { monthKey, generatedAt: now });
    }

    const [cardRows, recRows, annRows, entryRows] = await Promise.all([
      tx.listCollection(this.cardsCol(uid, reportId)),
      tx.listCollection(this.recurringCol(uid, reportId)),
      tx.listCollection(this.annualCol(uid, reportId)),
      tx.listCollection(this.entriesCol(uid, reportId, monthKey)),
    ]);

    const cards = cardRows.map((r) => r.data as unknown as CardDoc);
    const recurring = recRows.map((r) => r.data as unknown as RecurringDoc);
    const annual = annRows.map((r) => r.data as unknown as AnnualDoc);
    const existing = entryRows.map((r) => r.data as unknown as MonthEntryDoc);

    const generated = generateMonthEntries({
      monthKey,
      recurring,
      annual,
      cards,
      nowIso: now,
    });

    const byOrigin = new Map<string, MonthEntryDoc>();
    for (const e of existing) {
      if (e.sourceId && (e.source === 'recurring' || e.source === 'annual' || e.source === 'card') && e.referenceMonthKey === null) {
        byOrigin.set(`${e.source}:${e.sourceId}`, e);
      }
    }

    const generatedKeys = new Set<string>();
    for (const g of generated) {
      const originKey = `${g.source}:${g.sourceId}`;
      generatedKeys.add(originKey);
      const current = byOrigin.get(originKey);
      const ePath = `${this.entriesCol(uid, reportId, monthKey)}/${current?.id ?? g.id}`;

      if (!current) {
        await rec.set(ePath, g as unknown as DocRecord);
        continue;
      }

      const untouched =
        current.referenceMonthKey === null &&
        current.status === 'pending' &&
        current.actualCents === null &&
        current.plannedCents === current.baseCents;

      if (!untouched) continue;

      const changed =
        current.name !== g.name ||
        current.baseCents !== g.baseCents ||
        current.goalCents !== g.goalCents ||
        current.isInvestmentMove !== g.isInvestmentMove ||
        (current.category ?? null) !== (g.category ?? null);

      if (changed) {
        await rec.set(ePath, {
          ...current,
          name: g.name,
          baseCents: g.baseCents,
          plannedCents: g.plannedCents,
          goalCents: g.goalCents,
          isInvestmentMove: g.isInvestmentMove,
          category: g.category ?? null,
          updatedAt: now,
        });
      }
    }

    for (const e of existing) {
      if (!e.sourceId || e.referenceMonthKey !== null) continue;
      if (e.source !== 'recurring' && e.source !== 'annual' && e.source !== 'card') continue;
      const originKey = `${e.source}:${e.sourceId}`;
      const untouched =
        e.status === 'pending' &&
        e.actualCents === null &&
        e.plannedCents === e.baseCents;
      if (!generatedKeys.has(originKey) && untouched) {
        await rec.delete(`${this.entriesCol(uid, reportId, monthKey)}/${e.id}`);
      }
    }
  }

  private async readBaseItems(
    reader: { listCollection: (c: string) => Promise<Array<{ id: string; data: DocRecord }>> },
    uid: string,
    reportId: string,
  ): Promise<{ cards: CardDoc[]; recurring: RecurringDoc[]; annual: AnnualDoc[] }> {
    const [cards, recurring, annual] = await Promise.all([
      reader.listCollection(this.cardsCol(uid, reportId)),
      reader.listCollection(this.recurringCol(uid, reportId)),
      reader.listCollection(this.annualCol(uid, reportId)),
    ]);
    return {
      cards: cards.map((r) => r.data as unknown as CardDoc),
      recurring: recurring.map((r) => r.data as unknown as RecurringDoc),
      annual: annual.map((r) => r.data as unknown as AnnualDoc),
    };
  }

  private async reconcileFromMonthInTx(
    tx: StoreTransaction,
    rec: TxOpRecorder,
    uid: string,
    reportId: string,
    fromMonthKey: number,
    now: string,
  ): Promise<void> {
    const monthRows = await tx.listCollection(this.monthsCol(uid, reportId));
    const months = new Set<number>([fromMonthKey, this.todayKey()]);
    for (const row of monthRows) {
      const m = Number(row.id);
      if (Number.isInteger(m) && m >= fromMonthKey) {
        months.add(m);
      }
    }
    const sorted = [...months].sort((a, b) => a - b);
    for (const m of sorted) {
      if (m >= fromMonthKey) {
        await this.reconcileMonthInTx(tx, rec, uid, reportId, m, now);
      }
    }
  }

  // =========================================================================
  // Tools de Escrita Transacional
  // =========================================================================

  async updateInvestmentBalance(
    ctx: MutationContext,
    input: {
      month?: string;
      totalCents?: number;
      banks?: Array<{ name: string; amountCents: number }>;
    },
  ) {
    const today = this.todayKey();
    const monthKey = input.month ? parseMonth(input.month) : today;
    if (monthKey > today) {
      throw new Error('Não é possível gravar valor investido para mês futuro: valor futuro é projeção.');
    }

    if (
      input.totalCents !== undefined &&
      (!Number.isInteger(input.totalCents) || input.totalCents < 0)
    ) {
      throw new Error('totalCents deve ser um inteiro maior ou igual a zero (em centavos).');
    }

    const hasTotal = input.totalCents !== undefined;
    const hasBanks = input.banks !== undefined && input.banks.length > 0;
    if (!hasTotal && !hasBanks) {
      throw new Error('Informe totalCents ou uma lista não vazia de bancos (banks).');
    }

    const normalizedBanks: InvestmentBankPosition[] = [];
    const providedSlugs = new Set<string>();
    let banksSum = 0;

    if (input.banks !== undefined) {
      for (const b of input.banks) {
        const name = b.name.trim();
        if (!name) {
          throw new Error('Nome do banco não pode ficar vazio.');
        }
        if (!Number.isInteger(b.amountCents) || b.amountCents < 0) {
          throw new Error(
            `Valor inválido para o banco "${name}": informe um inteiro maior ou igual a zero (em centavos).`,
          );
        }
        const slug = slugId(name);
        if (providedSlugs.has(slug)) {
          throw new Error(`Banco duplicado informado: "${name}". Informe cada banco apenas uma vez.`);
        }
        providedSlugs.add(slug);
        normalizedBanks.push({ name, amountCents: b.amountCents });
        banksSum += b.amountCents;
      }

      if (input.totalCents !== undefined && banksSum > input.totalCents) {
        throw new Error(
          `Soma dos bancos (${formatCents(banksSum)}) não pode ser maior que o total informado (${formatCents(input.totalCents)}).`,
        );
      }
    }

    const finalTotalCents = input.totalCents ?? banksSum;
    const savedBanks: InvestmentBankPosition[] =
      input.banks !== undefined ? normalizedBanks.filter((b) => b.amountCents > 0) : [];

    return this.applyMutation({
      ctx,
      toolName: 'update_investment_balance',
      summary: `Atualizou valor investido em ${formatMonth(monthKey)} para ${formatCents(finalTotalCents)}`,
      entityKey: `investment:${monthKey}`,
      mutate: async ({ tx, rec, reportId, settings, now }) => {
        const snapRows = await tx.listCollection(this.investmentSnapshotsCol(ctx.uid, reportId));
        const effective = effectiveInvestmentSnapshots(
          settings,
          snapRows.map((r) => r.data as unknown as InvestmentSnapshotDoc),
        );
        const latest = investedAt(effective, monthKey);

        if (input.banks !== undefined && latest) {
          const missing = latest.banks.filter(
            (b) => b.amountCents > 0 && !providedSlugs.has(slugId(b.name)),
          );
          if (missing.length > 0) {
            throw new Error(
              `Faltam bancos do último registro (${missing.map((b) => b.name).join(', ')}). ` +
                'Informe o valor atual de cada um ou 0 se zerou.',
            );
          }
        }

        const snapshot: InvestmentSnapshotDoc = {
          monthKey,
          totalCents: finalTotalCents,
          banks: savedBanks,
          updatedAt: now,
        };
        await rec.set(
          `${this.investmentSnapshotsCol(ctx.uid, reportId)}/${monthKey}`,
          snapshot as unknown as DocRecord,
        );
        return {
          snapshot,
          previousTotalCents: latest ? latest.totalCents : null,
        };
      },
    });
  }

  async setOnboardingProgress(
    ctx: MutationContext,
    input: {
      onboardingState?: OnboardingState;
      openFinanceGuidanceStatus?: OpenFinanceGuidanceStatus;
      annualRateBps?: number;
    },
  ) {
    return this.applyMutation({
      ctx,
      toolName: 'set_onboarding_progress',
      summary: 'Atualizou andamento da configuração inicial com a IA',
      entityKey: 'settings:main',
      mutate: async ({ rec, reportId, settings }) => {
        const next: SettingsDoc = {
          ...settings,
          onboardingState: input.onboardingState ?? settings.onboardingState,
          openFinanceGuidanceStatus:
            input.openFinanceGuidanceStatus ?? settings.openFinanceGuidanceStatus,
          annualRateBps: input.annualRateBps ?? settings.annualRateBps,
        };
        await rec.set(this.settingsPath(ctx.uid, reportId), next as unknown as DocRecord);
        return next;
      },
    });
  }

  async upsertCard(
    ctx: MutationContext,
    input: {
      cardId?: string;
      nickname: string;
      lastDigits?: string | null;
      goalCents: number;
      applyFrom?: string;
      sortOrder?: number;
      bank?: string | null;
    },
  ) {
    const applyFrom = input.applyFrom ? parseMonth(input.applyFrom) : this.todayKey();
    const id = input.cardId?.trim() || slugId(`${input.nickname}-${input.lastDigits ?? ''}`);
    const label = cardLabel(input.nickname, input.lastDigits ?? null);

    return this.applyMutation({
      ctx,
      toolName: 'upsert_card',
      summary: `${input.cardId ? 'Atualizou' : 'Adicionou'} cartão ${label} (meta ${formatCents(input.goalCents)})`,
      entityKey: `card:${id}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        const cPath = `${this.cardsCol(ctx.uid, reportId)}/${id}`;
        const existing = (await rec.readBefore(cPath)) as CardDoc | null;
        const lastDigits = input.lastDigits ?? existing?.lastDigits ?? null;
        const bank =
          input.bank !== undefined ? input.bank?.trim().slice(0, 40) || null : (existing?.bank ?? null);

        let nextCard: CardDoc;
        if (!existing) {
          const allCards = await tx.listCollection(this.cardsCol(ctx.uid, reportId));
          nextCard = {
            id,
            nickname: input.nickname,
            lastDigits,
            goalCents: input.goalCents,
            validFrom: applyFrom,
            validTo: null,
            sortOrder: input.sortOrder ?? allCards.length,
            bank,
            versions: [
              {
                nickname: input.nickname,
                lastDigits,
                goalCents: input.goalCents,
                validFrom: applyFrom,
                validTo: null,
              },
            ],
          };
        } else {
          const versions = existing.versions.filter(
            (v) => v.validFrom === null || v.validFrom < applyFrom,
          );
          if (versions.length > 0) {
            const prev = versions[versions.length - 1];
            versions[versions.length - 1] = {
              ...prev,
              validTo: previousMonthKey(applyFrom),
            };
          }
          versions.push({
            nickname: input.nickname,
            lastDigits,
            goalCents: input.goalCents,
            validFrom: applyFrom,
            validTo: null,
          });
          nextCard = {
            ...existing,
            nickname: input.nickname,
            lastDigits,
            goalCents: input.goalCents,
            validFrom: versions[0]?.validFrom ?? existing.validFrom,
            validTo: null,
            sortOrder: input.sortOrder ?? existing.sortOrder,
            bank,
            versions,
          };
        }

        await rec.set(cPath, nextCard as unknown as DocRecord);
        await this.reconcileFromMonthInTx(tx, rec, ctx.uid, reportId, applyFrom, now);
        return nextCard;
      },
    });
  }

  async archiveCard(
    ctx: MutationContext,
    input: { cardId: string; endFrom?: string },
  ) {
    const endFrom = input.endFrom ? parseMonth(input.endFrom) : this.todayKey();
    const validTo = previousMonthKey(endFrom);

    return this.applyMutation({
      ctx,
      toolName: 'archive_card',
      summary: `Encerrou cartão ${input.cardId} a partir de ${formatMonth(endFrom)}`,
      entityKey: `card:${input.cardId}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        const cPath = `${this.cardsCol(ctx.uid, reportId)}/${input.cardId}`;
        const existing = (await rec.readBefore(cPath)) as CardDoc | null;
        if (!existing) throw new Error(`Cartão "${input.cardId}" não encontrado.`);

        const versions = existing.versions
          .filter((v) => v.validFrom === null || v.validFrom < endFrom)
          .map((v, idx, arr) =>
            idx === arr.length - 1 ? { ...v, validTo } : v,
          );
        const nextCard: CardDoc = { ...existing, validTo, versions };
        await rec.set(cPath, nextCard as unknown as DocRecord);
        await this.reconcileFromMonthInTx(tx, rec, ctx.uid, reportId, endFrom, now);
        return nextCard;
      },
    });
  }

  async updateCardInvoice(
    ctx: MutationContext,
    input: {
      cardId: string;
      month: string;
      actualCents: number | null;
      status?: EntryStatus;
      note?: string | null;
      categoryTotals?: Record<string, number> | null;
      paidOn?: string | null;
    },
  ) {
    const monthKey = parseMonth(input.month);
    const status = input.status ?? 'pending';

    return this.applyMutation({
      ctx,
      toolName: 'update_card_invoice',
      summary: `Atualizou fatura ${input.cardId} (${formatMonth(monthKey)}): ${
        input.actualCents !== null ? formatCents(input.actualCents) : 'em aberto'
      } (${status === 'done' ? 'paga' : status === 'skipped' ? 'removida' : 'em aberto'})`,
      entityKey: `entry:${monthKey}:card:${input.cardId}`,
      dependsOnEntities: [`card:${input.cardId}`],
      mutate: async ({ tx, rec, reportId, now }) => {
        const cardPath = `${this.cardsCol(ctx.uid, reportId)}/${input.cardId}`;
        const card = (await rec.readBefore(cardPath)) as CardDoc | null;
        if (!card) {
          throw new Error(`Cartão "${input.cardId}" não encontrado. Cadastre o cartão antes com upsert_card.`);
        }

        await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, monthKey, now);

        const ePath = `${this.entriesCol(ctx.uid, reportId, monthKey)}/card_${input.cardId}`;
        const current = (await rec.readBefore(ePath)) as MonthEntryDoc | null;
        const next: MonthEntryDoc = current
          ? {
              ...current,
              actualCents: input.actualCents,
              status,
              note: input.note !== undefined ? input.note : current.note,
              categoryTotals:
                input.categoryTotals !== undefined
                  ? input.categoryTotals
                  : (current.categoryTotals ?? null),
              paidOn: resolvePaidOn(input.paidOn, status, current.paidOn, now),
              updatedAt: now,
            }
          : {
              id: `card_${input.cardId}`,
              monthKey,
              referenceMonthKey: null,
              kind: 'card',
              source: 'card',
              sourceId: input.cardId,
              name: cardLabel(card.nickname, card.lastDigits),
              baseCents: card.goalCents,
              plannedCents: card.goalCents,
              actualCents: input.actualCents,
              goalCents: card.goalCents,
              isInvestmentMove: false,
              status,
              note: input.note ?? null,
              categoryTotals: input.categoryTotals ?? null,
              paidOn: resolvePaidOn(input.paidOn, status, null, now),
              updatedAt: now,
            };

        await rec.set(ePath, next as unknown as DocRecord);
        return next;
      },
    });
  }

  async batchUpdateCardInvoices(
    ctx: MutationContext,
    input: {
      items: Array<{
        cardId: string;
        month: string;
        actualCents: number | null;
        status?: EntryStatus;
        note?: string | null;
        categoryTotals?: Record<string, number> | null;
        paidOn?: string | null;
      }>;
    },
  ) {
    if (input.items.length < 1 || input.items.length > 24) {
      throw new Error('Envie entre 1 e 24 faturas por chamada em batch_update_card_invoices.');
    }

    const parsedItems = input.items.map((item) => ({
      ...item,
      monthKey: parseMonth(item.month),
      status: item.status ?? ('pending' as EntryStatus),
    }));
    const uniqueCardIds = [...new Set(parsedItems.map((i) => i.cardId))];
    const uniqueMonths = [...new Set(parsedItems.map((i) => i.monthKey))].sort((a, b) => a - b);
    const minMonth = uniqueMonths[0];
    const maxMonth = uniqueMonths[uniqueMonths.length - 1];

    return this.applyMutation({
      ctx,
      toolName: 'batch_update_card_invoices',
      summary: `Atualizou ${parsedItems.length} fatura(s) em lote (${formatMonth(minMonth)} a ${formatMonth(maxMonth)})`,
      entityKey: `batch:cards:${uniqueCardIds.join(',')}:${minMonth}-${maxMonth}`,
      dependsOnEntities: uniqueCardIds.map((id) => `card:${id}`),
      mutate: async ({ tx, rec, reportId, now }) => {
        const cardsById = new Map<string, CardDoc>();
        for (const cardId of uniqueCardIds) {
          const cardPath = `${this.cardsCol(ctx.uid, reportId)}/${cardId}`;
          const card = (await rec.readBefore(cardPath)) as CardDoc | null;
          if (!card) {
            throw new Error(`Cartão "${cardId}" não encontrado. Cadastre o cartão antes com upsert_card.`);
          }
          cardsById.set(cardId, card);
        }

        // Reconcilia cada mês único apenas uma vez dentro da transação.
        for (const monthKey of uniqueMonths) {
          await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, monthKey, now);
        }

        const results: MonthEntryDoc[] = [];
        for (const item of parsedItems) {
          const card = cardsById.get(item.cardId)!;
          const ePath = `${this.entriesCol(ctx.uid, reportId, item.monthKey)}/card_${item.cardId}`;
          const current = (await rec.readBefore(ePath)) as MonthEntryDoc | null;
          const next: MonthEntryDoc = current
            ? {
                ...current,
                actualCents: item.actualCents,
                status: item.status,
                note: item.note !== undefined ? item.note : current.note,
                categoryTotals:
                  item.categoryTotals !== undefined
                    ? item.categoryTotals
                    : (current.categoryTotals ?? null),
                paidOn: resolvePaidOn(item.paidOn, item.status, current.paidOn, now),
                updatedAt: now,
              }
            : {
                id: `card_${item.cardId}`,
                monthKey: item.monthKey,
                referenceMonthKey: null,
                kind: 'card',
                source: 'card',
                sourceId: item.cardId,
                name: cardLabel(card.nickname, card.lastDigits),
                baseCents: card.goalCents,
                plannedCents: card.goalCents,
                actualCents: item.actualCents,
                goalCents: card.goalCents,
                isInvestmentMove: false,
                status: item.status,
                note: item.note ?? null,
                categoryTotals: item.categoryTotals ?? null,
                paidOn: resolvePaidOn(item.paidOn, item.status, null, now),
                updatedAt: now,
              };
          await rec.set(ePath, next as unknown as DocRecord);
          results.push(next);
        }

        return { updatedCount: results.length, entries: results };
      },
    });
  }

  async scheduleCardSeries(
    ctx: MutationContext,
    input: {
      cardId: string;
      startMonth: string;
      monthsCount: number;
      amountCents: number;
      status?: EntryStatus;
      notePrefix?: string | null;
      startInstallmentNumber?: number;
      totalInstallments?: number;
      archiveAfterLastMonth?: boolean;
    },
  ) {
    if (input.monthsCount < 1 || input.monthsCount > 24) {
      throw new Error('monthsCount deve estar entre 1 e 24.');
    }

    const startMonthKey = parseMonth(input.startMonth);
    const months: number[] = [];
    let cursor = startMonthKey;
    for (let i = 0; i < input.monthsCount; i++) {
      months.push(cursor);
      cursor = nextMonthKey(cursor);
    }
    const lastMonthKey = months[months.length - 1];
    const status: EntryStatus = input.status ?? 'pending';
    const hasInstallmentCounter =
      input.startInstallmentNumber !== undefined && input.totalInstallments !== undefined;
    const archivedFromKey = input.archiveAfterLastMonth ? nextMonthKey(lastMonthKey) : null;

    return this.applyMutation({
      ctx,
      toolName: 'schedule_card_series',
      summary: `Agendou ${months.length} fatura(s) de ${input.cardId} (${formatMonth(startMonthKey)} a ${formatMonth(lastMonthKey)}): ${formatCents(input.amountCents)}${
        archivedFromKey ? ` e encerrou em ${formatMonth(archivedFromKey)}` : ''
      }`,
      entityKey: `series:card:${input.cardId}:${startMonthKey}-${lastMonthKey}`,
      dependsOnEntities: [`card:${input.cardId}`],
      mutate: async ({ tx, rec, reportId, now }) => {
        const cardPath = `${this.cardsCol(ctx.uid, reportId)}/${input.cardId}`;
        const card = (await rec.readBefore(cardPath)) as CardDoc | null;
        if (!card) {
          throw new Error(`Cartão "${input.cardId}" não encontrado. Cadastre o cartão antes com upsert_card.`);
        }

        const results: MonthEntryDoc[] = [];
        for (let i = 0; i < months.length; i++) {
          const monthKey = months[i];
          await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, monthKey, now);

          let note: string | null | undefined;
          if (input.notePrefix !== undefined) {
            if (input.notePrefix === null) {
              note = null;
            } else if (hasInstallmentCounter) {
              const num = input.startInstallmentNumber! + i;
              note = `${input.notePrefix} ${num}/${input.totalInstallments}`;
            } else {
              note = input.notePrefix;
            }
          }

          const ePath = `${this.entriesCol(ctx.uid, reportId, monthKey)}/card_${input.cardId}`;
          const current = (await rec.readBefore(ePath)) as MonthEntryDoc | null;
          const next: MonthEntryDoc = current
            ? {
                ...current,
                actualCents: input.amountCents,
                status,
                note: note !== undefined ? note : current.note,
                paidOn: resolvePaidOn(undefined, status, current.paidOn, now),
                updatedAt: now,
              }
            : {
                id: `card_${input.cardId}`,
                monthKey,
                referenceMonthKey: null,
                kind: 'card',
                source: 'card',
                sourceId: input.cardId,
                name: cardLabel(card.nickname, card.lastDigits),
                baseCents: card.goalCents,
                plannedCents: card.goalCents,
                actualCents: input.amountCents,
                goalCents: card.goalCents,
                isInvestmentMove: false,
                status,
                note: note ?? null,
                categoryTotals: null,
                updatedAt: now,
              };
          await rec.set(ePath, next as unknown as DocRecord);
          results.push(next);
        }

        if (archivedFromKey !== null) {
          const versions = card.versions
            .filter((v) => v.validFrom === null || v.validFrom < archivedFromKey)
            .map((v, idx, arr) =>
              idx === arr.length - 1 ? { ...v, validTo: lastMonthKey } : v,
            );
          const nextCard: CardDoc = { ...card, validTo: lastMonthKey, versions };
          await rec.set(cardPath, nextCard as unknown as DocRecord);
          await this.reconcileFromMonthInTx(tx, rec, ctx.uid, reportId, archivedFromKey, now);
        }

        return {
          cardId: input.cardId,
          scheduledMonths: months.map(formatMonth),
          archivedFrom: archivedFromKey ? formatMonth(archivedFromKey) : null,
          entries: results,
        };
      },
    });
  }

  async upsertRecurringItem(
    ctx: MutationContext,
    input: {
      itemId?: string;
      kind: FlowKind;
      name: string;
      amountCents: number;
      applyFrom?: string;
      isInvestmentMove?: boolean;
      category?: string | null;
      sortOrder?: number;
      dueDay?: number | null;
    },
  ) {
    if (
      typeof input.dueDay === 'number' &&
      (!Number.isInteger(input.dueDay) || input.dueDay < 1 || input.dueDay > 31)
    ) {
      throw new Error('dueDay deve ser um dia de 1 a 31.');
    }
    const applyFrom = input.applyFrom ? parseMonth(input.applyFrom) : this.todayKey();
    const id = input.itemId?.trim() || `${input.kind}-${slugId(input.name)}`;

    return this.applyMutation({
      ctx,
      toolName: 'upsert_recurring_item',
      summary: `${input.itemId ? 'Atualizou' : 'Adicionou'} ${
        input.kind === 'income' ? 'receita fixa' : 'despesa fixa'
      } "${input.name}" (${formatCents(input.amountCents)})`,
      entityKey: `recurring:${id}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        const rPath = `${this.recurringCol(ctx.uid, reportId)}/${id}`;
        const existing = (await rec.readBefore(rPath)) as RecurringDoc | null;
        const isInv = input.isInvestmentMove ?? existing?.isInvestmentMove ?? false;
        const category = input.category !== undefined ? input.category : (existing?.category ?? null);
        const dueDay = input.dueDay !== undefined ? input.dueDay : (existing?.dueDay ?? null);

        let nextDoc: RecurringDoc;
        if (!existing) {
          const all = await tx.listCollection(this.recurringCol(ctx.uid, reportId));
          nextDoc = {
            id,
            kind: input.kind,
            name: input.name,
            amountCents: input.amountCents,
            isInvestmentMove: isInv,
            category,
            validFrom: applyFrom,
            validTo: null,
            sortOrder: input.sortOrder ?? all.length,
            dueDay,
            versions: [
              {
                name: input.name,
                amountCents: input.amountCents,
                isInvestmentMove: isInv,
                category,
                validFrom: applyFrom,
                validTo: null,
              },
            ],
          };
        } else {
          const versions = existing.versions.filter(
            (v) => v.validFrom === null || v.validFrom < applyFrom,
          );
          if (versions.length > 0) {
            const prev = versions[versions.length - 1];
            versions[versions.length - 1] = {
              ...prev,
              validTo: previousMonthKey(applyFrom),
            };
          }
          versions.push({
            name: input.name,
            amountCents: input.amountCents,
            isInvestmentMove: isInv,
            category,
            validFrom: applyFrom,
            validTo: null,
          });
          nextDoc = {
            ...existing,
            kind: input.kind,
            name: input.name,
            amountCents: input.amountCents,
            isInvestmentMove: isInv,
            category,
            validFrom: versions[0]?.validFrom ?? existing.validFrom,
            validTo: null,
            sortOrder: input.sortOrder ?? existing.sortOrder,
            dueDay,
            versions,
          };
        }

        await rec.set(rPath, nextDoc as unknown as DocRecord);
        await this.reconcileFromMonthInTx(tx, rec, ctx.uid, reportId, applyFrom, now);
        return nextDoc;
      },
    });
  }

  async archiveRecurringItem(
    ctx: MutationContext,
    input: { itemId: string; endFrom?: string },
  ) {
    const endFrom = input.endFrom ? parseMonth(input.endFrom) : this.todayKey();
    const validTo = previousMonthKey(endFrom);

    return this.applyMutation({
      ctx,
      toolName: 'archive_recurring_item',
      summary: `Encerrou item fixo ${input.itemId} a partir de ${formatMonth(endFrom)}`,
      entityKey: `recurring:${input.itemId}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        const rPath = `${this.recurringCol(ctx.uid, reportId)}/${input.itemId}`;
        const existing = (await rec.readBefore(rPath)) as RecurringDoc | null;
        if (!existing) throw new Error(`Item fixo "${input.itemId}" não encontrado.`);

        const versions = existing.versions
          .filter((v) => v.validFrom === null || v.validFrom < endFrom)
          .map((v, idx, arr) => (idx === arr.length - 1 ? { ...v, validTo } : v));
        const nextDoc: RecurringDoc = { ...existing, validTo, versions };
        await rec.set(rPath, nextDoc as unknown as DocRecord);
        await this.reconcileFromMonthInTx(tx, rec, ctx.uid, reportId, endFrom, now);
        return nextDoc;
      },
    });
  }

  async upsertAnnualItem(
    ctx: MutationContext,
    input: {
      itemId?: string;
      kind: FlowKind;
      name: string;
      monthOfYear: number;
      amountCents: number;
      applyFrom?: string;
      isInvestmentMove?: boolean;
    },
  ) {
    const applyFrom = input.applyFrom ? parseMonth(input.applyFrom) : this.todayKey();
    const id = input.itemId?.trim() || `${input.kind}-${slugId(input.name)}`;

    return this.applyMutation({
      ctx,
      toolName: 'upsert_annual_item',
      summary: `${input.itemId ? 'Atualizou' : 'Adicionou'} item anual "${input.name}" (mês ${input.monthOfYear}, ${formatCents(input.amountCents)})`,
      entityKey: `annual:${id}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        const aPath = `${this.annualCol(ctx.uid, reportId)}/${id}`;
        const existing = (await rec.readBefore(aPath)) as AnnualDoc | null;
        const isInv = input.isInvestmentMove ?? existing?.isInvestmentMove ?? false;

        let nextDoc: AnnualDoc;
        if (!existing) {
          nextDoc = {
            id,
            kind: input.kind,
            name: input.name,
            monthOfYear: input.monthOfYear,
            amountCents: input.amountCents,
            isInvestmentMove: isInv,
            validFrom: applyFrom,
            validTo: null,
            versions: [
              {
                kind: input.kind,
                name: input.name,
                monthOfYear: input.monthOfYear,
                amountCents: input.amountCents,
                isInvestmentMove: isInv,
                validFrom: applyFrom,
                validTo: null,
              },
            ],
          };
        } else {
          const versions = existing.versions.filter(
            (v) => v.validFrom === null || v.validFrom < applyFrom,
          );
          if (versions.length > 0) {
            const prev = versions[versions.length - 1];
            versions[versions.length - 1] = {
              ...prev,
              validTo: previousMonthKey(applyFrom),
            };
          }
          versions.push({
            kind: input.kind,
            name: input.name,
            monthOfYear: input.monthOfYear,
            amountCents: input.amountCents,
            isInvestmentMove: isInv,
            validFrom: applyFrom,
            validTo: null,
          });
          nextDoc = {
            ...existing,
            kind: input.kind,
            name: input.name,
            monthOfYear: input.monthOfYear,
            amountCents: input.amountCents,
            isInvestmentMove: isInv,
            validFrom: versions[0]?.validFrom ?? existing.validFrom,
            validTo: null,
            versions,
          };
        }

        await rec.set(aPath, nextDoc as unknown as DocRecord);
        await this.reconcileFromMonthInTx(tx, rec, ctx.uid, reportId, applyFrom, now);
        return nextDoc;
      },
    });
  }

  async archiveAnnualItem(
    ctx: MutationContext,
    input: { itemId: string; endFrom?: string },
  ) {
    const endFrom = input.endFrom ? parseMonth(input.endFrom) : this.todayKey();
    const validTo = previousMonthKey(endFrom);

    return this.applyMutation({
      ctx,
      toolName: 'archive_annual_item',
      summary: `Encerrou item anual ${input.itemId} a partir de ${formatMonth(endFrom)}`,
      entityKey: `annual:${input.itemId}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        const aPath = `${this.annualCol(ctx.uid, reportId)}/${input.itemId}`;
        const existing = (await rec.readBefore(aPath)) as AnnualDoc | null;
        if (!existing) throw new Error(`Item anual "${input.itemId}" não encontrado.`);

        const versions = existing.versions
          .filter((v) => v.validFrom === null || v.validFrom < endFrom)
          .map((v, idx, arr) => (idx === arr.length - 1 ? { ...v, validTo } : v));
        const nextDoc: AnnualDoc = { ...existing, validTo, versions };
        await rec.set(aPath, nextDoc as unknown as DocRecord);
        await this.reconcileFromMonthInTx(tx, rec, ctx.uid, reportId, endFrom, now);
        return nextDoc;
      },
    });
  }

  async upsertMonthEntry(
    ctx: MutationContext,
    input: {
      entryId?: string;
      month: string;
      kind: FlowKind;
      name: string;
      plannedCents: number;
      actualCents?: number | null;
      status?: EntryStatus;
      note?: string | null;
      category?: string | null;
      sourceId?: string | null;
      source?: 'oneOff' | 'adjustment' | 'recurring' | 'annual';
      paidOn?: string | null;
      incomeReference?: IncomeReferenceInput | null;
      correction?: boolean;
    },
  ) {
    const monthKey = parseMonth(input.month);
    const id = input.entryId?.trim() || `${input.source ?? 'oneOff'}_${slugId(input.name)}_${randomUUID().slice(0, 4)}`;
    const linked: string[] = [];
    if (input.sourceId && (input.source === 'recurring' || input.source === 'annual')) {
      linked.push(`${input.source}:${input.sourceId}`);
    }
    const dependsOn = [...new Set([...linked, ...entryDependencies(input.entryId?.trim() ?? '')])];

    return this.applyOrAsk<MonthEntryDoc, PaymentDecision>({
      ctx,
      toolName: 'upsert_month_entry',
      summary: `Lançou ${input.kind === 'income' ? 'receita' : 'despesa'} "${input.name}" em ${formatMonth(monthKey)} (${formatCents(input.actualCents ?? input.plannedCents)})`,
      entityKey: `entry:${monthKey}:${id}`,
      dependsOnEntities: dependsOn,
      mutate: async ({ tx, rec, reportId, now }) => {
        await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, monthKey, now);
        const ePath = `${this.entriesCol(ctx.uid, reportId, monthKey)}/${id}`;
        const existing = (await rec.readNow(ePath)) as MonthEntryDoc | null;
        if (!existing && /^(recurring|annual|card|early)_/.test(input.entryId?.trim() ?? '')) {
          throw new Error(`Lançamento "${id}" não encontrado em ${formatMonth(monthKey)}.`);
        }
        // Despesa nova do caixa é sempre avulsa: as fixas e anuais já vêm do Mês Base.
        const newOneOffExpense = !existing && input.kind === 'expense';
        if (newOneOffExpense && linked.length > 0) {
          const rows = await tx.listCollection(this.entriesCol(ctx.uid, reportId, monthKey));
          const fixed = rows
            .map((r) => r.data as unknown as MonthEntryDoc)
            .find((e) => e.source === input.source && e.sourceId === input.sourceId);
          if (fixed) {
            throw new Error(
              `"${fixed.name}" já está em ${formatMonth(monthKey)} (entryId "${fixed.id}"). ` +
                'Use mark_entry_status nesse lançamento para não contar duas vezes.',
            );
          }
        }
        const status = input.status ?? existing?.status ?? 'pending';
        if (existing) guardRepeatedPayment(existing, { ...input, status }, now);
        const next: MonthEntryDoc = {
          ...(existing ?? {}),
          id,
          monthKey,
          referenceMonthKey: existing?.referenceMonthKey ?? null,
          kind: input.kind,
          source: existing?.source ?? (newOneOffExpense ? 'oneOff' : (input.source ?? 'oneOff')),
          sourceId: existing?.sourceId ?? (newOneOffExpense ? null : (input.sourceId ?? null)),
          name: input.name,
          baseCents: existing?.baseCents ?? input.plannedCents,
          plannedCents: input.plannedCents,
          actualCents: input.actualCents !== undefined ? input.actualCents : existing?.actualCents ?? null,
          goalCents: null,
          isInvestmentMove: existing?.isInvestmentMove ?? false,
          status,
          note: input.note !== undefined ? input.note : existing?.note ?? null,
          category: input.category !== undefined ? input.category : (existing?.category ?? null),
          paidOn: resolvePaidOn(input.paidOn, status, existing?.paidOn, now),
          ...incomeReferenceField(input.incomeReference, input.kind, existing?.incomeReference),
          ...(existing?.paidInMonthKey && status !== 'skipped' ? { paidInMonthKey: null } : {}),
          updatedAt: now,
        };
        await rec.set(ePath, next as unknown as DocRecord);
        if (existing) await this.releaseEarlyReference(rec, ctx.uid, reportId, existing, status, now);
        return next;
      },
    });
  }

  /**
   * Importa em lote transações do CAIXA (extrato/Open Finance) como lançamentos
   * executados, com deduplicação determinística (reimportar o mesmo extrato não
   * duplica). Compras de cartão e pagamento de fatura ficam de fora.
   */
  async importTransactions(
    ctx: MutationContext,
    input: {
      items: Array<{
        date: string;
        description: string;
        amountCents: number;
        kind: FlowKind;
        category?: string | null;
        externalId?: string | null;
        confirmedOneOff?: boolean;
        note?: string | null;
      }>;
      dryRun?: boolean;
    },
  ) {
    const todayMonth = this.todayKey();
    const occurrences = new Map<string, number>();
    type Planned = {
      id: string;
      monthKey: number;
      date: string;
      name: string;
      kind: FlowKind;
      cents: number;
      category: string | null;
      index: number;
      confirmedOneOff: boolean;
      note: string | null;
    };
    type NeedsDecision = {
      index: number;
      date: string;
      description: string;
      amountCents: number;
      kind: FlowKind;
      entryId: string;
      name: string;
      expectedCents: number;
      reason: 'pending' | PaymentDecision['reason'];
      question: string;
      howToResolve: string;
    };
    const planned: Planned[] = [];
    const skipped: Array<{ index: number; description: string; reason: string }> = [];

    input.items.forEach((item, index) => {
      const description = item.description.trim();
      const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(item.date);
      if (!match || Number(match[2]) < 1 || Number(match[2]) > 12) {
        skipped.push({ index, description, reason: 'Data inválida (use AAAA-MM-DD).' });
        return;
      }
      const monthKey = parseMonth(`${match[1]}-${match[2]}`);
      if (monthKey > todayMonth) {
        skipped.push({
          index,
          description,
          reason: 'Mês futuro: import_transactions aceita apenas lançamentos já realizados (passado ou mês atual).',
        });
        return;
      }
      try {
        parsePaidOn(item.date, this.nowIso());
      } catch (err) {
        skipped.push({ index, description, reason: (err as Error).message });
        return;
      }
      if (!description) {
        skipped.push({ index, description, reason: 'Descrição vazia.' });
        return;
      }
      const baseKey = item.externalId?.trim()
        ? `ext|${item.externalId.trim()}`
        : `${item.date}|${slugId(description)}|${item.kind}|${item.amountCents}`;
      const n = (occurrences.get(baseKey) ?? 0) + 1;
      occurrences.set(baseKey, n);
      const digest = createHash('sha1').update(`${baseKey}|${n}`).digest('hex').slice(0, 16);
      planned.push({
        id: `imp_${digest}`,
        monthKey,
        date: item.date,
        name: description,
        kind: item.kind,
        cents: item.amountCents,
        category: item.category?.trim() || null,
        index,
        confirmedOneOff: item.confirmedOneOff === true,
        note: item.note?.trim() || null,
      });
    });

    const describeDecision = (p: Planned, entry: MonthEntryDoc): NeedsDecision => {
      const pending = entry.status === 'pending';
      const decision = buildPaymentDecision(entry, { valueCents: p.cents, paidOn: p.date });
      const settled = p.kind === 'income' ? 'recebida' : 'paga';
      return {
        index: p.index,
        date: p.date,
        description: p.name,
        amountCents: p.cents,
        kind: p.kind,
        entryId: entry.id,
        name: entry.name,
        expectedCents: entry.actualCents ?? entry.plannedCents,
        reason: pending ? 'pending' : decision.reason,
        question: pending
          ? `"${p.name}" é a conta "${entry.name}", que ainda está pendente em ${formatMonth(p.monthKey)}?`
          : decision.question,
        howToResolve: pending
          ? `Se for, use mark_entry_status com entryId "${entry.id}", status "done", actualCents ${p.cents} e paidOn "${p.date}" para marcar como ${settled}. Se não for, reenvie o item com confirmedOneOff: true.`
          : `Duplicidade: reenvie o item com confirmedOneOff: true e note "${DUPLICATE_NOTE}". ` +
            (entry.source === 'recurring'
              ? `Adiantamento: register_early_payment com itemId "${entry.sourceId}". `
              : '') +
            'Se for outra coisa, reenvie com confirmedOneOff: true.',
      };
    };

    const classify = async (
      reader: { listCollection: (c: string) => Promise<Array<{ id: string; data: DocRecord }>> },
      reportId: string,
    ) => {
      const months = [...new Set(planned.map((p) => p.monthKey))];
      const base = await this.readBaseItems(reader, ctx.uid, reportId);
      const existingByMonth = new Map<number, MonthEntryDoc[]>();
      for (const m of months) {
        const rows = await reader.listCollection(this.entriesCol(ctx.uid, reportId, m));
        const stored = rows.map((r) => r.data as unknown as MonthEntryDoc);
        const storedIds = new Set(stored.map((e) => e.id));
        // Na simulação o mês pode não ter sido gerado ainda.
        const missing = generateMonthEntries({ monthKey: m, ...base, nowIso: '' }).filter(
          (e) => !storedIds.has(e.id),
        );
        existingByMonth.set(m, [...stored, ...missing]);
      }
      const toImport: Planned[] = [];
      const duplicates: Array<{ date: string; description: string; amountCents: number }> = [];
      const needsDecision: NeedsDecision[] = [];
      const valueOf = (e: MonthEntryDoc) => e.actualCents ?? e.plannedCents;
      for (const p of planned) {
        const entries = existingByMonth.get(p.monthKey) ?? [];
        const duplicate = () =>
          duplicates.push({ date: p.date, description: p.name, amountCents: p.cents });
        if (entries.some((e) => e.id === p.id)) {
          duplicate();
          continue;
        }
        if (!p.confirmedOneOff) {
          const fixed = entries.filter(
            (e) =>
              isFixedEntry(e) &&
              e.kind === p.kind &&
              (e.status !== 'skipped' || !!e.paidInMonthKey) &&
              looksLikeFixedEntry(p, e),
          );
          if (fixed.some((e) => e.status === 'done' && e.paidOn === p.date && valueOf(e) === p.cents)) {
            duplicate();
            continue;
          }
          const match =
            fixed.find((e) => e.status === 'pending') ??
            fixed.find((e) => e.status === 'done') ??
            fixed[0];
          if (match) {
            needsDecision.push(describeDecision(p, match));
            continue;
          }
        }
        const sameOneOff = entries.some(
          (e) =>
            !isFixedEntry(e) &&
            e.kind === p.kind &&
            valueOf(e) === p.cents &&
            slugId(e.name) === slugId(p.name),
        );
        if (sameOneOff) duplicate();
        else toImport.push(p);
      }
      return { toImport, duplicates, needsDecision };
    };

    const summarize = (
      { toImport, duplicates, needsDecision }: Awaited<ReturnType<typeof classify>>,
      dryRun: boolean,
    ) => {
      const sum = (kind: FlowKind) => toImport.filter((p) => p.kind === kind).reduce((a, p) => a + p.cents, 0);
      return {
        dryRun,
        importedCount: toImport.length,
        duplicateCount: duplicates.length,
        skippedCount: skipped.length,
        needsDecisionCount: needsDecision.length,
        incomeCents: sum('income'),
        expenseCents: sum('expense'),
        needsDecision,
        duplicates,
        skipped,
      };
    };

    if (input.dryRun) {
      const reportId = await this.resolveReportId(ctx.uid, ctx.reportId);
      return { reportId, mutation: null, result: summarize(await classify(this.store, reportId), true) };
    }

    type ImportResult = ReturnType<typeof summarize>;
    return this.applyOrAsk<ImportResult, ImportResult>({
      ctx,
      toolName: 'import_transactions',
      summary: (result) => `Importou ${result.importedCount} transações do extrato/Open Finance`,
      entityKey: `import:${randomUUID().slice(0, 8)}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        for (const m of new Set(planned.map((p) => p.monthKey))) {
          await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, m, now);
        }
        const classified = await classify(tx, reportId);
        if (classified.toImport.length === 0) throw new NoWriteResult(summarize(classified, false));
        for (const p of classified.toImport) {
          const entry: MonthEntryDoc = {
            id: p.id,
            monthKey: p.monthKey,
            referenceMonthKey: null,
            kind: p.kind,
            source: 'oneOff',
            sourceId: null,
            name: p.name,
            baseCents: p.cents,
            plannedCents: p.cents,
            actualCents: p.cents,
            goalCents: null,
            isInvestmentMove: false,
            status: 'done',
            note: p.note ?? `Importado do extrato (${p.date})`,
            category: p.category,
            paidOn: p.date,
            updatedAt: now,
          };
          await rec.set(`${this.entriesCol(ctx.uid, reportId, p.monthKey)}/${p.id}`, entry as unknown as DocRecord);
        }
        return summarize(classified, false);
      },
    });
  }

  async markEntryStatus(
    ctx: MutationContext,
    input: {
      month: string;
      entryId: string;
      status: EntryStatus;
      actualCents?: number | null;
      note?: string | null;
      paidOn?: string | null;
      incomeReference?: IncomeReferenceInput | null;
      correction?: boolean;
    },
  ) {
    const monthKey = parseMonth(input.month);

    return this.applyOrAsk<MonthEntryDoc, PaymentDecision>({
      ctx,
      toolName: 'mark_entry_status',
      summary: `Marcou "${input.entryId}" em ${formatMonth(monthKey)} como ${
        input.status === 'done' ? 'executado' : input.status === 'skipped' ? 'removido' : 'previsto'
      }`,
      entityKey: `entry:${monthKey}:${input.entryId}`,
      dependsOnEntities: entryDependencies(input.entryId),
      mutate: async ({ tx, rec, reportId, now }) => {
        await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, monthKey, now);
        const ePath = `${this.entriesCol(ctx.uid, reportId, monthKey)}/${input.entryId}`;
        const existing = (await rec.readNow(ePath)) as MonthEntryDoc | null;
        if (!existing) {
          throw new Error(`Lançamento "${input.entryId}" não encontrado em ${formatMonth(monthKey)}.`);
        }
        guardRepeatedPayment(existing, input, now);
        const nextActual =
          input.actualCents !== undefined
            ? input.actualCents
            : input.status === 'done' && existing.kind === 'card' && existing.actualCents === null
              ? 0
              : input.status === 'pending' && existing.kind !== 'card'
                ? null
                : existing.actualCents;

        const next: MonthEntryDoc = {
          ...existing,
          status: input.status,
          actualCents: nextActual,
          note: input.note !== undefined ? input.note : existing.note,
          paidOn: resolvePaidOn(input.paidOn, input.status, existing.paidOn, now),
          ...incomeReferenceField(input.incomeReference, existing.kind, existing.incomeReference),
          ...(existing.paidInMonthKey && input.status !== 'skipped' ? { paidInMonthKey: null } : {}),
          updatedAt: now,
        };
        await rec.set(ePath, next as unknown as DocRecord);
        await this.releaseEarlyReference(rec, ctx.uid, reportId, existing, input.status, now);
        return next;
      },
    });
  }

  /**
   * O pagamento adiantado deixou de valer: a conta volta a ser esperada no mês
   * a que se referia.
   */
  private async releaseEarlyReference(
    rec: TxOpRecorder,
    uid: string,
    reportId: string,
    entry: MonthEntryDoc,
    nextStatus: EntryStatus,
    now: string,
  ): Promise<void> {
    if (nextStatus === 'done' || !entry.id.startsWith('early_') || !entry.referenceMonthKey) return;
    const path = `${this.entriesCol(uid, reportId, entry.referenceMonthKey)}/recurring_${entry.sourceId}`;
    const reference = (await rec.readNow(path)) as MonthEntryDoc | null;
    if (reference?.status !== 'skipped' || reference.paidInMonthKey !== entry.monthKey) return;
    await rec.set(path, {
      ...reference,
      status: 'pending',
      paidInMonthKey: null,
      updatedAt: now,
    });
  }

  /**
   * Conta fixa de um mês paga antes, em outro. O dinheiro conta no mês em que
   * saiu; no mês de referência a conta deixa de ser esperada e vale zero.
   */
  async registerEarlyPayment(
    ctx: MutationContext,
    input: {
      itemId: string;
      month: string;
      amountCents: number;
      paidOn?: string | null;
      referenceMonth?: string;
      note?: string | null;
    },
  ) {
    const itemId = input.itemId.trim().replace(/^recurring_/, '');
    const paidKey = parseMonth(input.month);
    const referenceKey = input.referenceMonth
      ? parseMonth(input.referenceMonth)
      : nextMonthKey(paidKey);
    if (paidKey > this.todayKey()) {
      throw new Error('O mês do pagamento não pode ser futuro.');
    }
    if (referenceKey <= paidKey) {
      throw new Error('referenceMonth precisa ser depois do mês em que foi pago.');
    }
    const paidOn = input.paidOn ? parsePaidOn(input.paidOn, this.nowIso()) : null;
    if (paidOn && !paidOn.startsWith(formatMonth(paidKey))) {
      throw new Error(`paidOn (${paidOn}) não é do mês do pagamento (${formatMonth(paidKey)}).`);
    }

    type Registered = { paidEntry: MonthEntryDoc; referenceEntry: MonthEntryDoc };
    return this.applyOrAsk<
      Registered,
      PaymentDecision | (Registered & { alreadyRegistered: true })
    >({
      ctx,
      toolName: 'register_early_payment',
      summary: ({ paidEntry }) =>
        `Registrou "${paidEntry.name}" de ${formatMonth(referenceKey)}, adiantada em ${formatMonth(paidKey)} (${formatCents(input.amountCents)})`,
      // A mesma entidade do mês de referência: quem mexer nele depois entra no Desfazer.
      entityKey: `entry:${referenceKey}:recurring_${itemId}`,
      dependsOnEntities: [`recurring:${itemId}`],
      mutate: async ({ tx, rec, reportId, now }) => {
        await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, paidKey, now);
        await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, referenceKey, now);
        const paidPath = `${this.entriesCol(ctx.uid, reportId, paidKey)}/${earlyEntryId(itemId, referenceKey)}`;
        const refPath = `${this.entriesCol(ctx.uid, reportId, referenceKey)}/recurring_${itemId}`;
        const reference = (await rec.readNow(refPath)) as MonthEntryDoc | null;
        if (!reference) {
          throw new Error(
            `Item fixo "${itemId}" não encontrado em ${formatMonth(referenceKey)}. Confira o itemId em list_base_month.`,
          );
        }
        const registered = (await rec.readNow(paidPath)) as MonthEntryDoc | null;
        const alreadyEarly = reference.status === 'skipped' && !!reference.paidInMonthKey;
        if (
          alreadyEarly &&
          registered?.status === 'done' &&
          registered.actualCents === input.amountCents &&
          (registered.paidOn ?? null) === paidOn
        ) {
          throw new NoWriteResult({
            alreadyRegistered: true,
            paidEntry: registered,
            referenceEntry: reference,
          });
        }
        if (reference.status === 'done' || alreadyEarly) {
          throw new NoWriteResult(
            buildPaymentDecision(reference, { valueCents: input.amountCents, paidOn }),
          );
        }

        const referenceEntry: MonthEntryDoc = {
          ...reference,
          status: 'skipped',
          actualCents: null,
          paidOn: null,
          paidInMonthKey: paidKey,
          updatedAt: now,
        };
        const paidEntry: MonthEntryDoc = {
          id: earlyEntryId(itemId, referenceKey),
          monthKey: paidKey,
          referenceMonthKey: referenceKey,
          kind: reference.kind,
          source: 'recurring',
          sourceId: itemId,
          name: reference.name,
          baseCents: 0,
          plannedCents: input.amountCents,
          actualCents: input.amountCents,
          goalCents: null,
          isInvestmentMove: reference.isInvestmentMove,
          status: 'done',
          note: input.note?.trim() || null,
          category: reference.category ?? null,
          paidOn,
          updatedAt: now,
        };
        await rec.set(paidPath, paidEntry as unknown as DocRecord);
        await rec.set(refPath, referenceEntry as unknown as DocRecord);
        return { paidEntry, referenceEntry };
      },
    });
  }

  async publishInsight(
    ctx: MutationContext,
    input: {
      title: string;
      body: string;
      severity?: InsightSeverity;
      month?: string;
    },
  ) {
    const monthKey = input.month ? parseMonth(input.month) : null;
    const id = `ins_${randomUUID().slice(0, 8)}`;
    return this.applyMutation({
      ctx,
      toolName: 'publish_insight',
      summary: `Publicou insight "${input.title}"`,
      entityKey: `insight:${id}`,
      mutate: async ({ rec, reportId, now }) => {
        const insight: InsightDoc = {
          id,
          title: input.title,
          body: input.body,
          severity: input.severity ?? 'info',
          monthKey,
          createdAt: now,
          dismissed: false,
        };
        await rec.set(`${this.insightsCol(ctx.uid, reportId)}/${id}`, insight as unknown as DocRecord);
        return insight;
      },
    });
  }

  async switchOrCreateReport(
    ctx: MutationContext,
    input: { reportId?: string; name: string; activate?: boolean },
  ) {
    const targetId = input.reportId?.trim() || slugId(input.name);
    return this.applyMutation({
      ctx: { ...ctx, reportId: targetId },
      toolName: 'switch_or_create_report',
      summary: `Criou/selecionou relatório "${input.name}"`,
      entityKey: `report:${targetId}`,
      mutate: async ({ rec, now }) => {
        const rPath = this.reportPath(ctx.uid, targetId);
        const existing = (await rec.readBefore(rPath)) as ReportDoc | null;
        const report: ReportDoc = existing
          ? { ...existing, name: input.name, updatedAt: now }
          : { id: targetId, name: input.name, lastSeq: 0, createdAt: now, updatedAt: now };
        await rec.set(rPath, report as unknown as DocRecord);

        if (input.activate !== false) {
          const uPath = this.userPath(ctx.uid);
          const profile = (await rec.readBefore(uPath)) as UserProfileDoc | null;
          await rec.set(uPath, {
            activeReportId: targetId,
            createdAt: profile?.createdAt ?? now,
            updatedAt: now,
          });
        }
        return report;
      },
    });
  }

  // =========================================================================
  // Preview e Execução de Undo Ordenado em Cascata
  // =========================================================================

  async previewUndo(
    uid: string,
    reportId: string | undefined,
    mutationId: string,
  ): Promise<MutationDoc[]> {
    const resolvedReportId = await this.resolveReportId(uid, reportId);
    const rows = await this.store.listCollection(this.mutationsCol(uid, resolvedReportId));
    const mutations = rows.map((r) => r.data as unknown as MutationDoc);
    return computeUndoCascade(mutations, mutationId);
  }

  async undoMutation(
    uid: string,
    reportId: string | undefined,
    mutationId: string,
  ): Promise<MutationDoc[]> {
    const resolvedReportId = await this.resolveReportId(uid, reportId);
    const now = this.nowIso();

    return this.store.runTransaction(async (tx) => {
      const rows = await tx.listCollection(this.mutationsCol(uid, resolvedReportId));
      const mutations = rows.map((r) => r.data as unknown as MutationDoc);
      const cascade = computeUndoCascade(mutations, mutationId);

      // Reverte na ordem exata de `cascade` (seq decrescente)
      for (const mut of cascade) {
        const opsReversed = [...mut.ops].reverse();
        for (const op of opsReversed) {
          if (op.before === null) {
            tx.delete(op.path);
          } else {
            tx.set(op.path, op.before);
          }
        }
        tx.set(`${this.mutationsCol(uid, resolvedReportId)}/${mut.id}`, {
          ...mut,
          status: 'undone',
          undoneAt: now,
          undoneByRootId: mutationId,
        });
      }

      return cascade.map((m) => ({
        ...m,
        status: 'undone',
        undoneAt: now,
        undoneByRootId: mutationId,
      }));
    });
  }

  // =========================================================================
  // Tools de Leitura & Diagnóstico
  // =========================================================================

  private buildAssistantGuidance(openFinanceStatus: OpenFinanceGuidanceStatus) {
    return {
      confirmationRule:
        'OBRIGATÓRIO: Mesmo quando os dados vierem do Open Finance (Cumbuca, Belvo, UPX ou outro) dos últimos 3 extratos, ' +
        'NUNCA grave receitas fixas, despesas fixas ou metas de cartão automaticamente antes de apresentar ' +
        'um resumo claro e pedir confirmação explícita do usuário ("posso confirmar e salvar assim?").',
      dataCollectionFunnel: {
        currentStatus: openFinanceStatus,
        step1_ifHasOpenFinance:
          'Se o usuário já tem Open Finance conectado na IA, analise os 3 últimos extratos para identificar ' +
          'padrões de receitas fixas, despesas fixas do caixa e faturas de cartão. Mostre a lista sugerida ' +
          'e peça confirmação item a item (e qual meta mensal ele quer para cada cartão) antes de gravar.',
        step2_recommendBelvo:
          'Se o usuário NÃO tiver Open Finance conectado, recomende primeiro que ele conecte a própria IA a conectores gratuitos de Open Finance (Cumbuca, Belvo ou UPX; se tiver mais de uma conta, pode usar mais de um) ' +
          'para importar os 3 últimos extratos com segurança (sem o Carteira Educada pedir senha de banco). ' +
          'Chame `get_data_import_guide` para entregar o passo a passo com links.',
        step3_manualFallback:
          'Se ele não tiver ou não quiser usar conectores de Open Finance, instrua de forma prática: ' +
          '(a) baixar e enviar os extratos bancários dos últimos 3 meses (PDF/CSV); ' +
          '(b) enviar a fatura do cartão de crédito ou prints da tela do cartão para definir as metas e o gasto atual. ' +
          'Para lançar o caixa em lote use `import_transactions` (dryRun primeiro, com deduplicação).',
      },
      methodExplanation: {
        baseMonth: TAB_RULES_PT.baseMonth,
        currentMonth: TAB_RULES_PT.currentMonth,
        home: `${TAB_RULES_PT.home} ${TAB_RULES_PT.spendable}`,
        investments: TAB_RULES_PT.investments,
        fixedExpenseVsVariable:
          'Despesa fixa é conta mensal do caixa (aluguel, luz, internet, Pix/boleto/débito). ' +
          'Gastos avulsos, anuais (IPVA/IPTU) e TUDO que cai no cartão de crédito NÃO são despesas fixas do caixa. ' +
          'Toda despesa do caixa que não for fixa nem anual do Mês base é DESPESA AVULSA (import_transactions ou upsert_month_entry): o app soma todas as avulsas do mês numa única linha, como se fosse uma despesa fixa, com detalhamento. Nunca crie despesa fixa para um gasto avulso nem uma despesa fixa "Avulsas". ' +
          'Informe paidOn (AAAA-MM-DD) sempre que souber o dia do pagamento; nunca invente a data.',
        cardGoal:
          'Cada cartão tem uma meta mensal de gasto. Todas as compras, parcelas e assinaturas da fatura ficam ' +
          'consolidadas em upsert_card + update_card_invoice (ou batch_update_card_invoices / schedule_card_series). ' +
          'Se o usuário curtir categorizar, preencha categoryTotals na fatura sem duplicar em despesas.',
      },
      controlRules: CONTROL_RULES_PT,
      personalizationRules: PERSONALIZATION_RULES_PT,
      virtualCardsPattern:
        'Se o usuário usa vários cartões virtuais como envelopes por finalidade (ex.: Feira, Saúde, Assinaturas, Parcelas), ' +
        'informe o mesmo `bank` em todos (uma fatura só), use cardColors individuais (evite #FFFFFF no tema claro) e, se ele não categoriza, esconda o analisador `categories`.',
      postSetupChecklist: [
        'Sempre perguntar sobre despesas anuais (IPVA, IPTU, seguros, matrícula, anuidades) e receitas anuais (13º, restituição, bônus) antes de concluir o setup.',
        'Preencher o campo `note` com resumo curto e útil nas faturas e ajustes (ex.: "App Coders 7/12", "Fatura C6 parcial até 20/12") — ele aparece diretamente nos cartões e lançamentos do app.',
        'Publicar 1 ou 2 insights curtos via `publish_insight` (ex.: sobra mensal prevista, cartões próximos ou acima da meta) para a tela Início.',
      ],
      personalizationQuestions: [
        'Você prefere categorizar seus gastos por tipo (Moradia, Alimentação, Lazer...) ou posso esconder o analisador de categorias?',
        'O que você quer ver primeiro no Início: quanto ainda pode gastar, cartões, contas a vencer, receitas, para investir ou os recados da IA?',
        'Quer personalizar as cores das variâncias do mês (sobra/atenção/estouro), dos seus cartões ou das categorias?',
      ],
    };
  }

  private uiPreferencesPath(uid: string): string {
    return `${this.userPath(uid)}/preferences/ui`;
  }

  private validateHexColor(value: string, field: string): string {
    const trimmed = value.trim();
    if (!/^#[0-9A-Fa-f]{6}$/.test(trimmed)) {
      throw new Error(`Cor inválida para ${field}: "${value}". Use formato #RRGGBB (ex.: #10B981).`);
    }
    return trimmed.toUpperCase();
  }

  async getUiPreferences(uid: string) {
    const stored = (await this.store.get(this.uiPreferencesPath(uid))) as Partial<UiPreferencesDoc> | null;
    const preferences: UiPreferencesDoc = {
      themeMode: (stored?.themeMode as ThemeMode) ?? DEFAULT_UI_PREFERENCES.themeMode,
      colorPreset: (stored?.colorPreset as ColorPreset) ?? DEFAULT_UI_PREFERENCES.colorPreset,
      layoutPreset:
        stored?.layoutPreset && LAYOUT_PRESETS.includes(stored.layoutPreset as LayoutPreset)
          ? (stored.layoutPreset as LayoutPreset)
          : DEFAULT_UI_PREFERENCES.layoutPreset,
      density: (stored?.density as UiDensity) ?? DEFAULT_UI_PREFERENCES.density,
      showCategoryBreakdown:
        typeof stored?.showCategoryBreakdown === 'boolean'
          ? stored.showCategoryBreakdown
          : DEFAULT_UI_PREFERENCES.showCategoryBreakdown,
      variancePositiveHex: stored?.variancePositiveHex ?? null,
      varianceWarningHex: stored?.varianceWarningHex ?? null,
      varianceNegativeHex: stored?.varianceNegativeHex ?? null,
      cardColors: stored?.cardColors ?? {},
      categoryColors: stored?.categoryColors ?? {},
      homeAnalyzers: normalizeHomeAnalyzers(stored?.homeAnalyzers),
      updatedAt: stored?.updatedAt,
    };
    return {
      preferences,
      availableAnalyzers: HOME_ANALYZERS,
      availableColorPresets: ['gold', 'emerald', 'sapphire', 'terracotta', 'violet', 'slate'],
    };
  }

  async updateUiPreferences(
    ctx: MutationContext,
    input: {
      themeMode?: ThemeMode;
      colorPreset?: ColorPreset;
      density?: UiDensity;
      variancePositiveHex?: string | null;
      varianceWarningHex?: string | null;
      varianceNegativeHex?: string | null;
      cardColors?: Record<string, string | null>;
      categoryColors?: Record<string, string | null>;
      homeAnalyzers?: { order?: string[]; hidden?: string[] } | null;
    },
  ) {
    const currentResp = await this.getUiPreferences(ctx.uid);
    const current = currentResp.preferences;

    const nextCardColors: Record<string, string> = { ...(current.cardColors ?? {}) };
    if (input.cardColors) {
      for (const [k, v] of Object.entries(input.cardColors)) {
        const key = k.trim();
        if (!key) continue;
        if (v === null) {
          delete nextCardColors[key];
        } else {
          nextCardColors[key] = this.validateHexColor(v, `cardColors.${key}`);
        }
      }
      if (Object.keys(nextCardColors).length > 30) {
        throw new Error('Limite máximo de 30 cores de cartão excedido.');
      }
    }

    const nextCategoryColors: Record<string, string> = { ...(current.categoryColors ?? {}) };
    if (input.categoryColors) {
      for (const [k, v] of Object.entries(input.categoryColors)) {
        const key = k.trim();
        if (!key) continue;
        if (v === null) {
          delete nextCategoryColors[key];
        } else {
          nextCategoryColors[key] = this.validateHexColor(v, `categoryColors.${key}`);
        }
      }
      if (Object.keys(nextCategoryColors).length > 40) {
        throw new Error('Limite máximo de 40 cores de categoria excedido.');
      }
    }

    if (input.homeAnalyzers) {
      assertHomeAnalyzerIds([
        ...(input.homeAnalyzers.order ?? []),
        ...(input.homeAnalyzers.hidden ?? []),
      ]);
    }
    const homeAnalyzers = normalizeHomeAnalyzers(
      input.homeAnalyzers === null
        ? { dismissed: current.homeAnalyzers?.dismissed }
        : { ...current.homeAnalyzers, ...input.homeAnalyzers },
    );

    const next: UiPreferencesDoc = {
      themeMode: input.themeMode ?? current.themeMode,
      colorPreset: input.colorPreset ?? current.colorPreset,
      layoutPreset: current.layoutPreset,
      density: input.density ?? current.density,
      showCategoryBreakdown: current.showCategoryBreakdown ?? false,
      variancePositiveHex:
        input.variancePositiveHex === undefined
          ? (current.variancePositiveHex ?? null)
          : input.variancePositiveHex === null
            ? null
            : this.validateHexColor(input.variancePositiveHex, 'variancePositiveHex'),
      varianceWarningHex:
        input.varianceWarningHex === undefined
          ? (current.varianceWarningHex ?? null)
          : input.varianceWarningHex === null
            ? null
            : this.validateHexColor(input.varianceWarningHex, 'varianceWarningHex'),
      varianceNegativeHex:
        input.varianceNegativeHex === undefined
          ? (current.varianceNegativeHex ?? null)
          : input.varianceNegativeHex === null
            ? null
            : this.validateHexColor(input.varianceNegativeHex, 'varianceNegativeHex'),
      cardColors: nextCardColors,
      categoryColors: nextCategoryColors,
      homeAnalyzers,
      updatedAt: this.nowIso(),
    };

    await this.store.set(this.uiPreferencesPath(ctx.uid), next as unknown as DocRecord);
    return next;
  }

  async getOnboardingStatus(uid: string, reportId?: string) {
    const resolvedId = await this.resolveReportId(uid, reportId);
    const [settingsRow, cards, recurring, annual, months, insights, snapRows] = await Promise.all([
      this.store.get(this.settingsPath(uid, resolvedId)),
      this.store.listCollection(this.cardsCol(uid, resolvedId)),
      this.store.listCollection(this.recurringCol(uid, resolvedId)),
      this.store.listCollection(this.annualCol(uid, resolvedId)),
      this.store.listCollection(this.monthsCol(uid, resolvedId)),
      this.store.listCollection(this.insightsCol(uid, resolvedId)),
      this.store.listCollection(this.investmentSnapshotsCol(uid, resolvedId)),
    ]);

    const settings = settingsRow as SettingsDoc | null;
    const effectiveSnapshots = effectiveInvestmentSnapshots(
      settings,
      snapRows.map((r) => r.data as unknown as InvestmentSnapshotDoc),
    );
    const hasInvestment = effectiveSnapshots.length > 0;
    const hasCards = cards.length > 0;
    const hasRecurring = recurring.length > 0;
    const missingSteps: string[] = [];

    if (!settings || settings.openFinanceGuidanceStatus === 'not_asked') {
      missingSteps.push(
        'Perguntar se o usuário usa Open Finance por conta própria (ex.: Cumbuca, Belvo ou UPX conectado na IA) ou se prefere enviar extratos bancários e faturas de cartão dos últimos meses.',
      );
    }
    if (!hasInvestment) {
      missingSteps.push(
        'Perguntar o valor atual investido, total e por banco, e gravar com update_investment_balance.',
      );
    }
    if (!hasRecurring) {
      missingSteps.push('Levantar receitas fixas e despesas fixas do caixa (Pix/boleto/débito, sem cartões).');
    }
    if (!hasCards) {
      missingSteps.push('Cadastrar cartões de crédito com apelido, últimos 4 dígitos opcionais e meta mensal.');
    }
    if (annual.length === 0) {
      missingSteps.push(
        'Perguntar sobre despesas anuais (IPVA, IPTU, seguros, anuidades, matrícula) e receitas anuais (13º, restituição, bônus) — confirmar explicitamente com o usuário antes de concluir.',
      );
    }
    if (months.length === 0) {
      missingSteps.push('Registrar faturas recentes e marcar os lançamentos do mês atual já realizados via mark_entry_status.');
    }
    if (insights.length === 0 && (hasCards || hasRecurring)) {
      missingSteps.push(
        'Publicar 1 ou 2 insights curtos via publish_insight (ex.: sobra mensal prevista para investir, cartões próximos ou acima da meta) para aparecerem na tela Início.',
      );
    }

    return {
      reportId: resolvedId,
      currentMonth: formatMonth(this.todayKey()),
      onboardingState: settings?.onboardingState ?? 'not_started',
      openFinanceGuidanceStatus: settings?.openFinanceGuidanceStatus ?? 'not_asked',
      counts: {
        cards: cards.length,
        recurring: recurring.length,
        annual: annual.length,
        recordedMonths: months.length,
        insights: insights.length,
      },
      missingSteps,
      assistantGuidance: this.buildAssistantGuidance(
        settings?.openFinanceGuidanceStatus ?? 'not_asked',
      ),
    };
  }

  async listBaseMonth(uid: string, reportId?: string) {
    const resolvedId = await this.resolveReportId(uid, reportId);
    const [settingsRow, cardRows, recRows, annRows] = await Promise.all([
      this.store.get(this.settingsPath(uid, resolvedId)),
      this.store.listCollection(this.cardsCol(uid, resolvedId)),
      this.store.listCollection(this.recurringCol(uid, resolvedId)),
      this.store.listCollection(this.annualCol(uid, resolvedId)),
    ]);

    const cards = cardRows.map((r) => r.data as unknown as CardDoc);
    const recurring = recRows.map((r) => r.data as unknown as RecurringDoc);
    const annual = annRows.map((r) => r.data as unknown as AnnualDoc);
    const totals = computeBaseTotals({
      monthKey: this.todayKey(),
      recurring,
      cards,
    });

    return {
      reportId: resolvedId,
      settings: settingsRow,
      cards,
      recurringIncomes: recurring.filter((r) => r.kind === 'income'),
      recurringExpenses: recurring.filter((r) => r.kind === 'expense'),
      annualItems: annual,
      baseTotals: {
        incomesCents: totals.incomesCents,
        expensesCents: totals.expensesCents,
        cardGoalsCents: totals.invoicesCents,
        monthlySurplusToInvestCents: totals.forecastBalanceCents,
      },
    };
  }

  async getMonthDetails(uid: string, month: string | undefined, reportId?: string) {
    const resolvedId = await this.resolveReportId(uid, reportId);
    const monthKey = month ? parseMonth(month) : this.todayKey();
    const [base, storedEntries] = await Promise.all([
      this.readBaseItems(this.store, uid, resolvedId),
      this.store.listCollection(this.entriesCol(uid, resolvedId, monthKey)),
    ]);

    const isStored = storedEntries.length > 0;
    const entries: MonthEntryDoc[] = isStored
      ? storedEntries.map((r) => r.data as unknown as MonthEntryDoc)
      : generateMonthEntries({ monthKey, ...base, nowIso: this.nowIso() });

    // Só na leitura: o vencimento e o banco moram no item e no cartão.
    const withDueOn = (e: MonthEntryDoc) => {
      const dueDay =
        e.source === 'recurring' && e.referenceMonthKey === null
          ? base.recurring.find((r) => r.id === e.sourceId)?.dueDay
          : null;
      return dueDay ? { ...e, dueOn: dueDateIn(monthKey, dueDay) } : e;
    };
    const invoices = entries.filter((e) => e.kind === 'card');

    const summary = computeMonthSummary(entries);
    return {
      reportId: resolvedId,
      month: formatMonth(monthKey),
      isProjection: !isStored,
      summary,
      cardInvoices: invoices.map((e) => ({
        ...e,
        bank: base.cards.find((c) => c.id === e.sourceId)?.bank ?? null,
      })),
      cardInvoicesByBank: groupInvoicesByBank(invoices, base.cards),
      incomes: entries.filter((e) => e.kind === 'income').map(withDueOn),
      expenses: entries.filter((e) => e.kind === 'expense').map(withDueOn),
      oneOffExpenses: groupOneOffExpenses(entries),
    };
  }

  async getFinancialOverview(uid: string, month: string | undefined, reportId?: string) {
    const resolvedId = await this.resolveReportId(uid, reportId);
    const today = this.todayKey();
    const monthKey = month ? parseMonth(month) : today;
    const [base, monthDetails, settingsRow, snapRows] = await Promise.all([
      this.listBaseMonth(uid, resolvedId),
      this.getMonthDetails(uid, formatMonth(monthKey), resolvedId),
      this.store.get(this.settingsPath(uid, resolvedId)),
      this.store.listCollection(this.investmentSnapshotsCol(uid, resolvedId)),
    ]);

    const settings: SettingsDoc = (settingsRow as SettingsDoc | null) ?? {
      firstMonth: today,
      initialInvestmentCents: 0,
      annualRateBps: DEFAULT_ANNUAL_RATE_BPS,
      selicUpdatedAt: null,
      onboardingState: 'not_started',
      openFinanceGuidanceStatus: 'not_asked',
    };

    const effective = effectiveInvestmentSnapshots(
      settings,
      snapRows.map((r) => r.data as unknown as InvestmentSnapshotDoc),
    );
    const currentSnap = investedAt(effective, Math.min(monthKey, today));
    const currentTotalCents = currentSnap ? currentSnap.totalCents : null;
    const informedMonth = currentSnap ? formatMonth(currentSnap.monthKey) : null;
    const banks = currentSnap ? currentSnap.banks : [];
    const banksSum = banks.reduce((acc, b) => acc + b.amountCents, 0);
    const unallocatedCents = currentTotalCents !== null ? currentTotalCents - banksSum : 0;
    const history = effective.map((s) => ({
      month: formatMonth(s.monthKey),
      totalCents: s.totalCents,
      banks: s.banks,
    }));

    let projection: {
      month: string;
      projectedTotalCents: number;
      addedCents: number;
      note: string;
    } | null = null;
    if (monthKey > today) {
      const recurring = [...base.recurringIncomes, ...base.recurringExpenses];
      let addedCents = 0;
      let cursor = nextMonthKey(today);
      let count = 0;
      while (cursor <= monthKey && count < 240) {
        const mBase = computeBaseTotals({
          monthKey: cursor,
          recurring,
          cards: base.cards,
        });
        addedCents += Math.max(0, mBase.forecastBalanceCents);
        cursor = nextMonthKey(cursor);
        count += 1;
      }
      projection = {
        month: formatMonth(monthKey),
        projectedTotalCents: (currentTotalCents ?? 0) + addedCents,
        addedCents,
        note:
          'Projeção estimada somando a sobra mensal positiva do Mês Base a partir do último valor investido informado. ' +
          'Não é valor investido realizado.',
      };
    }

    return {
      reportId: resolvedId,
      month: formatMonth(monthKey),
      baseTotals: base.baseTotals,
      monthSummary: monthDetails.summary,
      investments: {
        currentTotalCents,
        informedMonth,
        banks,
        unallocatedCents,
        history,
        projection,
      },
      annualRateBps: settings.annualRateBps,
      cards: monthDetails.cardInvoices,
      assistantGuidance: this.buildAssistantGuidance(settings.openFinanceGuidanceStatus),
    };
  }

  async listRecentMutations(uid: string, reportId?: string, limit = 20) {
    const resolvedId = await this.resolveReportId(uid, reportId);
    const rows = await this.store.listCollection(this.mutationsCol(uid, resolvedId));
    return rows
      .map((r) => r.data as unknown as MutationDoc)
      .sort((a, b) => b.seq - a.seq)
      .slice(0, limit);
  }
}
