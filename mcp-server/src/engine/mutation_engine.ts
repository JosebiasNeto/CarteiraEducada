import { createHash, randomUUID } from 'node:crypto';
import {
  cardLabel,
  computeBaseTotals,
  computeInvestmentBalance,
  computeMonthSummary,
  generateMonthEntries,
} from '../domain/calculations.js';
import {
  AnnualDoc,
  CardDoc,
  ColorPreset,
  currentMonthKey,
  DEFAULT_ANNUAL_RATE_BPS,
  DEFAULT_UI_PREFERENCES,
  EntryKind,
  EntryStatus,
  FlowKind,
  formatCents,
  formatMonth,
  InsightDoc,
  InsightSeverity,
  InvestmentMoveDoc,
  LAYOUT_PRESET_CATALOG,
  LAYOUT_PRESETS,
  LayoutPreset,
  MonthDoc,
  MonthEntryDoc,
  MutationDoc,
  MutationOp,
  nextMonthKey,
  OnboardingState,
  OpenFinanceGuidanceStatus,
  parseMonth,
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
import { DataStore, DocRecord, StoreTransaction } from './store.js';
import { computeUndoCascade } from './undo_cascade.js';

export interface MutationContext {
  uid: string;
  reportId?: string;
  clientName?: string;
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

  private movesCol(uid: string, reportId: string): string {
    return `${this.reportPath(uid, reportId)}/investmentMoves`;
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
    summary: string;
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
  }): Promise<{ reportId: string; mutation: MutationDoc; result: T }> {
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

      const nextSeq = (report.lastSeq ?? 0) + 1;
      const mutationId = `mut_${String(nextSeq).padStart(6, '0')}_${randomUUID().slice(0, 6)}`;
      const mutation: MutationDoc = {
        id: mutationId,
        seq: nextSeq,
        createdAt: now,
        toolName: params.toolName,
        clientName,
        summary: params.summary,
        entityKey: params.entityKey,
        dependsOnEntities: params.dependsOnEntities ?? [],
        ops: rec.buildOps(),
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

      return { reportId, mutation, result };
    });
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

  async setInitialInvestment(
    ctx: MutationContext,
    input: {
      initialInvestmentCents: number;
      firstMonth: string;
      annualRateBps?: number;
      onboardingState?: OnboardingState;
      openFinanceGuidanceStatus?: OpenFinanceGuidanceStatus;
    },
  ) {
    const firstMonth = parseMonth(input.firstMonth);
    return this.applyMutation({
      ctx,
      toolName: 'set_initial_investment',
      summary: `Definiu saldo inicial de ${formatCents(input.initialInvestmentCents)} em ${formatMonth(firstMonth)}`,
      entityKey: 'settings:main',
      mutate: async ({ rec, reportId, settings, now }) => {
        const next: SettingsDoc = {
          ...settings,
          firstMonth,
          initialInvestmentCents: input.initialInvestmentCents,
          annualRateBps: input.annualRateBps ?? settings.annualRateBps,
          onboardingState: input.onboardingState ?? 'in_progress',
          openFinanceGuidanceStatus:
            input.openFinanceGuidanceStatus ?? settings.openFinanceGuidanceStatus,
        };
        await rec.set(this.settingsPath(ctx.uid, reportId), next as unknown as DocRecord);
        await this.reconcileFromMonthInTx(
          // usa mesmo tx
          {
            get: (p) => rec.readBefore(p),
            listCollection: (c) => this.store.listCollection(c),
            set: () => {},
            delete: () => {},
          },
          rec,
          ctx.uid,
          reportId,
          firstMonth,
          now,
        ).catch(() => undefined);
        return next;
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
    },
  ) {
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
    },
  ) {
    const monthKey = parseMonth(input.month);
    const id = input.entryId?.trim() || `${input.source ?? 'oneOff'}_${slugId(input.name)}_${randomUUID().slice(0, 4)}`;
    const dependsOn: string[] = [];
    if (input.sourceId && (input.source === 'recurring' || input.source === 'annual')) {
      dependsOn.push(`${input.source}:${input.sourceId}`);
    }

    return this.applyMutation({
      ctx,
      toolName: 'upsert_month_entry',
      summary: `Lançou ${input.kind === 'income' ? 'receita' : 'despesa'} "${input.name}" em ${formatMonth(monthKey)} (${formatCents(input.actualCents ?? input.plannedCents)})`,
      entityKey: `entry:${monthKey}:${id}`,
      dependsOnEntities: dependsOn,
      mutate: async ({ tx, rec, reportId, now }) => {
        await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, monthKey, now);
        const ePath = `${this.entriesCol(ctx.uid, reportId, monthKey)}/${id}`;
        const existing = (await rec.readBefore(ePath)) as MonthEntryDoc | null;
        const next: MonthEntryDoc = {
          id,
          monthKey,
          referenceMonthKey: existing?.referenceMonthKey ?? null,
          kind: input.kind,
          source: existing?.source ?? input.source ?? 'oneOff',
          sourceId: existing?.sourceId ?? input.sourceId ?? null,
          name: input.name,
          baseCents: existing?.baseCents ?? input.plannedCents,
          plannedCents: input.plannedCents,
          actualCents: input.actualCents !== undefined ? input.actualCents : existing?.actualCents ?? null,
          goalCents: null,
          isInvestmentMove: existing?.isInvestmentMove ?? false,
          status: input.status ?? existing?.status ?? 'pending',
          note: input.note !== undefined ? input.note : existing?.note ?? null,
          category: input.category !== undefined ? input.category : (existing?.category ?? null),
          updatedAt: now,
        };
        await rec.set(ePath, next as unknown as DocRecord);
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
        skipped.push({ index, description, reason: 'Mês futuro: o Mês atual só aceita realizado.' });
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
      });
    });

    const classify = async (
      reader: { listCollection: (c: string) => Promise<Array<{ id: string; data: DocRecord }>> },
      reportId: string,
    ) => {
      const months = [...new Set(planned.map((p) => p.monthKey))];
      const existingByMonth = new Map<number, Array<{ id: string; data: MonthEntryDoc }>>();
      for (const m of months) {
        const rows = await reader.listCollection(this.entriesCol(ctx.uid, reportId, m));
        existingByMonth.set(m, rows.map((r) => ({ id: r.id, data: r.data as unknown as MonthEntryDoc })));
      }
      const toImport: Planned[] = [];
      const duplicates: Array<{ date: string; description: string; amountCents: number }> = [];
      for (const p of planned) {
        const rows = existingByMonth.get(p.monthKey) ?? [];
        const dup = rows.some(
          (r) =>
            r.id === p.id ||
            (r.data.kind === p.kind &&
              (r.data.actualCents ?? r.data.plannedCents) === p.cents &&
              slugId(r.data.name) === slugId(p.name)),
        );
        if (dup) duplicates.push({ date: p.date, description: p.name, amountCents: p.cents });
        else toImport.push(p);
      }
      return { toImport, duplicates };
    };

    const summarize = (toImport: Planned[], duplicates: unknown[], dryRun: boolean) => {
      const sum = (kind: FlowKind) => toImport.filter((p) => p.kind === kind).reduce((a, p) => a + p.cents, 0);
      return {
        dryRun,
        importedCount: toImport.length,
        duplicateCount: duplicates.length,
        skippedCount: skipped.length,
        incomeCents: sum('income'),
        expenseCents: sum('expense'),
        duplicates,
        skipped,
      };
    };

    if (input.dryRun) {
      const reportId = await this.resolveReportId(ctx.uid, ctx.reportId);
      const { toImport, duplicates } = await classify(this.store, reportId);
      return { reportId, mutation: null, result: summarize(toImport, duplicates, true) };
    }

    return this.applyMutation({
      ctx,
      toolName: 'import_transactions',
      summary: `Importou ${planned.length} transações do extrato/Open Finance`,
      entityKey: `import:${randomUUID().slice(0, 8)}`,
      mutate: async ({ tx, rec, reportId, now }) => {
        for (const m of new Set(planned.map((p) => p.monthKey))) {
          await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, m, now);
        }
        const { toImport, duplicates } = await classify(tx, reportId);
        for (const p of toImport) {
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
            note: `Importado do extrato (${p.date})`,
            category: p.category,
            updatedAt: now,
          };
          await rec.set(`${this.entriesCol(ctx.uid, reportId, p.monthKey)}/${p.id}`, entry as unknown as DocRecord);
        }
        return summarize(toImport, duplicates, false);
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
    },
  ) {
    const monthKey = parseMonth(input.month);

    return this.applyMutation({
      ctx,
      toolName: 'mark_entry_status',
      summary: `Marcou "${input.entryId}" em ${formatMonth(monthKey)} como ${
        input.status === 'done' ? 'executado' : input.status === 'skipped' ? 'removido' : 'previsto'
      }`,
      entityKey: `entry:${monthKey}:${input.entryId}`,
      dependsOnEntities: input.entryId.startsWith('card_')
        ? [`card:${input.entryId.slice(5)}`]
        : input.entryId.startsWith('recurring_')
          ? [`recurring:${input.entryId.slice(10)}`]
          : input.entryId.startsWith('annual_')
            ? [`annual:${input.entryId.slice(7)}`]
            : [],
      mutate: async ({ tx, rec, reportId, now }) => {
        await this.reconcileMonthInTx(tx, rec, ctx.uid, reportId, monthKey, now);
        const ePath = `${this.entriesCol(ctx.uid, reportId, monthKey)}/${input.entryId}`;
        const existing = (await rec.readBefore(ePath)) as MonthEntryDoc | null;
        if (!existing) {
          throw new Error(`Lançamento "${input.entryId}" não encontrado em ${formatMonth(monthKey)}.`);
        }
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
          updatedAt: now,
        };
        await rec.set(ePath, next as unknown as DocRecord);
        return next;
      },
    });
  }

  async addInvestmentMove(
    ctx: MutationContext,
    input: {
      month: string;
      type: 'rendimento' | 'prejuizo';
      amountCents: number;
      note?: string | null;
    },
  ) {
    const monthKey = parseMonth(input.month);
    const signedCents = input.type === 'prejuizo' ? -Math.abs(input.amountCents) : Math.abs(input.amountCents);
    const id = `move_${monthKey}_${randomUUID().slice(0, 6)}`;

    return this.applyMutation({
      ctx,
      toolName: 'add_investment_move',
      summary: `Registrou ${input.type} de ${formatCents(Math.abs(signedCents))} em ${formatMonth(monthKey)}`,
      entityKey: `move:${id}`,
      mutate: async ({ rec, reportId, now }) => {
        const move: InvestmentMoveDoc = {
          id,
          monthKey,
          amountCents: signedCents,
          note: input.note ?? null,
          createdAt: now,
        };
        await rec.set(`${this.movesCol(ctx.uid, reportId)}/${id}`, move as unknown as DocRecord);
        return move;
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
        baseMonth:
          'Aba Mês base: 100% metas acordadas (cartões, despesas/receitas fixas do caixa e itens anuais). Zero dados reais.',
        currentMonth:
          'Aba Mês atual: 100% realizado (status "done"). Meses futuros ficam obrigatoriamente zerados aqui.',
        homeComparison:
          'Aba Início: compara Meta × Executado (passado/presente) e Meta × Comprometido (futuro — parcelas e assinaturas lançadas em lote via batch_update_card_invoices ou schedule_card_series).',
        investments:
          'Aba Investimentos: passado e mês atual mostram o saldo real; meses futuros mostram o valor estimado acumulando a sobra mensal positiva do Mês base.',
        fixedExpenseVsVariable:
          'Despesa fixa é conta mensal do caixa (aluguel, luz, internet, Pix/boleto/débito). ' +
          'Gastos avulsos, anuais (IPVA/IPTU) e TUDO que cai no cartão de crédito NÃO são despesas fixas do caixa.',
        cardGoal:
          'Cada cartão tem uma meta mensal de gasto. Todas as compras, parcelas e assinaturas da fatura ficam ' +
          'consolidadas em upsert_card + update_card_invoice (ou batch_update_card_invoices / schedule_card_series). ' +
          'Se o usuário curtir categorizar, preencha categoryTotals na fatura sem duplicar em despesas.',
      },
      virtualCardsPattern:
        'Se o usuário usa vários cartões virtuais como envelopes por finalidade (ex.: Feira, Saúde, Assinaturas, Parcelas), ' +
        'combine com layoutPreset: "cardFocus", showCategoryBreakdown: false e cardColors individuais (evite cores de baixo contraste como #FFFFFF no tema claro).',
      postSetupChecklist: [
        'Sempre perguntar sobre despesas anuais (IPVA, IPTU, seguros, matrícula, anuidades) e receitas anuais (13º, restituição, bônus) antes de concluir o setup.',
        'Preencher o campo `note` com resumo curto e útil nas faturas e ajustes (ex.: "App Coders 7/12", "Fatura C6 parcial até 20/12") — ele aparece diretamente nos cartões e lançamentos do app.',
        'Publicar 1 ou 2 insights curtos via `publish_insight` (ex.: sobra mensal prevista, cartões próximos ou acima da meta) para a tela Início.',
      ],
      personalizationQuestions: [
        'Você prefere categorizar seus gastos por tipo (Moradia, Alimentação, Lazer...) ou prefere ver o cartão como um número fechado + quanto falta para a meta do mês?',
        'Qual é o seu foco principal ao abrir o app: metas dos cartões, categorias, investimentos/patrimônio, saldo do caixa, simplicidade minimalista, visão detalhada, gráficos, envelopes ou orientações da IA?',
        'Quer personalizar as cores das variâncias do mês (sobra/atenção/estouro), dos seus cartões ou das categorias?',
      ],
      availableLayouts: LAYOUT_PRESET_CATALOG,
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
      updatedAt: stored?.updatedAt,
    };
    return {
      preferences,
      availableLayouts: LAYOUT_PRESET_CATALOG,
      availableColorPresets: ['gold', 'emerald', 'sapphire', 'terracotta', 'violet', 'slate'],
    };
  }

  async updateUiPreferences(
    ctx: MutationContext,
    input: {
      themeMode?: ThemeMode;
      colorPreset?: ColorPreset;
      layoutPreset?: LayoutPreset;
      density?: UiDensity;
      showCategoryBreakdown?: boolean;
      variancePositiveHex?: string | null;
      varianceWarningHex?: string | null;
      varianceNegativeHex?: string | null;
      cardColors?: Record<string, string | null>;
      categoryColors?: Record<string, string | null>;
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

    const next: UiPreferencesDoc = {
      themeMode: input.themeMode ?? current.themeMode,
      colorPreset: input.colorPreset ?? current.colorPreset,
      layoutPreset: input.layoutPreset ?? current.layoutPreset,
      density: input.density ?? current.density,
      showCategoryBreakdown:
        input.showCategoryBreakdown !== undefined
          ? input.showCategoryBreakdown
          : (current.showCategoryBreakdown ?? false),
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
      updatedAt: this.nowIso(),
    };

    await this.store.set(this.uiPreferencesPath(ctx.uid), next as unknown as DocRecord);
    return next;
  }

  async getOnboardingStatus(uid: string, reportId?: string) {
    const resolvedId = await this.resolveReportId(uid, reportId);
    const [settingsRow, cards, recurring, annual, months, insights] = await Promise.all([
      this.store.get(this.settingsPath(uid, resolvedId)),
      this.store.listCollection(this.cardsCol(uid, resolvedId)),
      this.store.listCollection(this.recurringCol(uid, resolvedId)),
      this.store.listCollection(this.annualCol(uid, resolvedId)),
      this.store.listCollection(this.monthsCol(uid, resolvedId)),
      this.store.listCollection(this.insightsCol(uid, resolvedId)),
    ]);

    const settings = settingsRow as SettingsDoc | null;
    const hasInitialInvestment = (settings?.initialInvestmentCents ?? 0) > 0 || settings?.onboardingState === 'completed';
    const hasCards = cards.length > 0;
    const hasRecurring = recurring.length > 0;
    const missingSteps: string[] = [];

    if (!settings || settings.openFinanceGuidanceStatus === 'not_asked') {
      missingSteps.push(
        'Perguntar se o usuário usa Open Finance por conta própria (ex.: Cumbuca, Belvo ou UPX conectado na IA) ou se prefere enviar extratos bancários e faturas de cartão dos últimos meses.',
      );
    }
    if (!hasInitialInvestment) {
      missingSteps.push('Perguntar valor investido inicial e mês/ano de início.');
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
      missingSteps.push('Registrar faturas recentes e lançamentos executados/previstos do mês atual.');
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
    const [cardRows, recRows, annRows, storedEntries] = await Promise.all([
      this.store.listCollection(this.cardsCol(uid, resolvedId)),
      this.store.listCollection(this.recurringCol(uid, resolvedId)),
      this.store.listCollection(this.annualCol(uid, resolvedId)),
      this.store.listCollection(this.entriesCol(uid, resolvedId, monthKey)),
    ]);

    const isStored = storedEntries.length > 0;
    const entries: MonthEntryDoc[] = isStored
      ? storedEntries.map((r) => r.data as unknown as MonthEntryDoc)
      : generateMonthEntries({
          monthKey,
          recurring: recRows.map((r) => r.data as unknown as RecurringDoc),
          annual: annRows.map((r) => r.data as unknown as AnnualDoc),
          cards: cardRows.map((r) => r.data as unknown as CardDoc),
          nowIso: this.nowIso(),
        });

    const summary = computeMonthSummary(entries);
    return {
      reportId: resolvedId,
      month: formatMonth(monthKey),
      isProjection: !isStored,
      summary,
      cardInvoices: entries.filter((e) => e.kind === 'card'),
      incomes: entries.filter((e) => e.kind === 'income'),
      expenses: entries.filter((e) => e.kind === 'expense'),
    };
  }

  async getFinancialOverview(uid: string, month: string | undefined, reportId?: string) {
    const resolvedId = await this.resolveReportId(uid, reportId);
    const monthKey = month ? parseMonth(month) : this.todayKey();
    const [base, monthDetails, settingsRow, monthRows, moveRows] = await Promise.all([
      this.listBaseMonth(uid, resolvedId),
      this.getMonthDetails(uid, formatMonth(monthKey), resolvedId),
      this.store.get(this.settingsPath(uid, resolvedId)),
      this.store.listCollection(this.monthsCol(uid, resolvedId)),
      this.store.listCollection(this.movesCol(uid, resolvedId)),
    ]);

    const allEntries: MonthEntryDoc[] = [];
    for (const mRow of monthRows) {
      const m = Number(mRow.id);
      if (!Number.isInteger(m)) continue;
      const entries = await this.store.listCollection(this.entriesCol(uid, resolvedId, m));
      for (const e of entries) {
        allEntries.push(e.data as unknown as MonthEntryDoc);
      }
    }

    const settings: SettingsDoc = (settingsRow as SettingsDoc | null) ?? {
      firstMonth: this.todayKey(),
      initialInvestmentCents: 0,
      annualRateBps: DEFAULT_ANNUAL_RATE_BPS,
      selicUpdatedAt: null,
      onboardingState: 'not_started',
      openFinanceGuidanceStatus: 'not_asked',
    };

    const investmentBalanceCents = computeInvestmentBalance({
      settings,
      entries: allEntries,
      moves: moveRows.map((r) => r.data as unknown as InvestmentMoveDoc),
      untilMonthKey: monthKey,
    });

    return {
      reportId: resolvedId,
      month: formatMonth(monthKey),
      baseTotals: base.baseTotals,
      monthSummary: monthDetails.summary,
      investmentBalanceCents,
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
