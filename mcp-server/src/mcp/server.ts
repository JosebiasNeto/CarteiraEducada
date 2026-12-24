import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js';
import { z } from 'zod';
import { MutationContext, MutationEngine } from '../engine/mutation_engine.js';
import { buildDataImportGuide } from '../guides/data_import.js';

function jsonResult(data: unknown) {
  return {
    content: [{ type: 'text' as const, text: JSON.stringify(data, null, 2) }],
  };
}

export function createCarteiraMcpServer(params: {
  engine: MutationEngine;
  uid: string;
  clientName?: string;
}): McpServer {
  const { engine, uid, clientName = 'IA' } = params;
  const ctx: MutationContext = { uid, clientName };

  const server = new McpServer(
    {
      name: 'carteira-educada',
      version: '2.0.0',
    },
    {
      instructions:
        'Você está conectado ao Carteira Educada v2 (app financeiro AI-first). ' +
        'O app Flutter é 100% leitura nos dados financeiros: toda entrada, atualização e personalização ' +
        'acontece pelas suas tools MCP. REGRAS OBRIGATÓRIAS:\n' +
        '1. Valores monetários SEMPRE inteiros em centavos (R$ 1.500,00 = 150000); meses em "AAAA-MM".\n' +
        '2. CONTA ÚNICA & AS 4 ABAS: Não existe troca ou criação de relatórios separados (trabalhe sempre na conta única do usuário). ' +
        'Mês Base = metas acordadas (cartões com meta e receitas/despesas fixas do caixa; zero dados reais). Itens anuais não aparecem na aba Mês Base do app nem no total do Mês Base — entram só no mês em que ocorrem, como previstos. ' +
        'Mês Atual = realizado × esperado. Esperado vem do Mês Base (fixas, anuais do mês e metas dos cartões; se o gasto atual do cartão passa da meta, vale o atual) e aparece mesmo sem ter acontecido. Realizado é o que a IA marca como "done". Saldo atual = receitas realizadas − despesas realizadas. ' +
        'Quando uma receita/despesa fixa do Mês Base acontecer, marque o lançamento que já existe no mês com `mark_entry_status` (`entryId` de `get_month_details`, com `actualCents`). NUNCA crie lançamento avulso nem use `import_transactions` para ela, senão conta duas vezes. Avulso é só o que não estava previsto. ' +
        'Início = gasto dos cartões × meta, e a previsão do mês: receitas − despesas fixas − cartões (meta ou atual, se maior) − imprevistos. O resultado diz se o mês prevê depósito ou saque dos investimentos. ' +
        'Investimentos = sempre o valor atual informado pelo usuário, total e por banco (`update_investment_balance`), nunca calculado a partir de receitas e despesas. Projeção é separada e nunca deve ser dita como valor investido. O último valor informado em cada mês vira o histórico. ' +
        'Despesa fixa é conta mensal do CAIXA (aluguel, luz, internet, Pix/boleto/débito). Gastos avulsos, anuais (IPVA/IPTU) e TUDO que cai no cartão de crédito ' +
        '(compras, parcelas e assinaturas como Netflix/Spotify) NUNCA são despesas fixas do caixa — ficam 100% em upsert_card + update_card_invoice ' +
        '(ou em lote via batch_update_card_invoices / schedule_card_series). ' +
        'Toda despesa do caixa que não for fixa nem anual do Mês Base é DESPESA AVULSA (`import_transactions` ou `upsert_month_entry`): o app soma todas as avulsas do mês numa única linha, como se fosse uma despesa fixa, com detalhamento. Nunca crie despesa fixa para um gasto avulso nem uma despesa fixa "Avulsas". Informe `paidOn` (AAAA-MM-DD) sempre que souber o dia do pagamento; nunca invente a data.\n' +
        '3. PARCELAS/ASSINATURAS FUTURAS E NOTAS: Para lançar vários meses ou cartões futuros, prefira `batch_update_card_invoices` ou `schedule_card_series` ' +
        'em 1 única chamada (com `archiveAfterLastMonth` quando o cartão acabar após a última parcela). Sempre preencha `note` curta e clara — o app exibe essa nota diretamente nos cartões e lançamentos.\n' +
        '4. FUNIL OPEN FINANCE / EXTRATOS: (a) Verifique se o usuário já tem Open Finance conectado aqui na IA. ' +
        'Se tiver, analise os 3 últimos extratos para sugerir o que é receita fixa, despesa fixa e o gasto dos cartões; ' +
        '(b) Se NÃO tiver Open Finance, recomende que ele conecte a própria IA a um conector gratuito de Open Finance (Cumbuca, Belvo ou UPX; pode usar mais de um se tiver várias contas) para puxar os 3 últimos extratos automaticamente; ' +
        '(c) Se ele não tiver ou não quiser usar conectores de Open Finance, instrua claramente a enviar os extratos bancários dos últimos 3 meses (PDF/CSV) ' +
        'e a fatura ou prints da tela do cartão de crédito. Se o usuário perguntar COMO conectar um conector de Open Finance ou exportar extratos, chame `get_data_import_guide` (passo a passo com links). ' +
        'Para lançar o caixa em lote use `import_transactions` (sempre `dryRun: true` primeiro; ele deduplica).\n' +
        '5. CONFIRMAÇÃO E CHECKLIST FINAL: Mesmo com Open Finance (Cumbuca, Belvo, UPX ou outro), apresente resumo e PEÇA CONFIRMAÇÃO EXPLÍCITA antes de gravar. ' +
        'Antes de concluir o setup, pergunte sobre despesas/receitas **anuais** (IPVA, IPTU, seguros, 13º) e publique 1–2 insights curtos via `publish_insight`.\n' +
        '6. PERSONALIZAÇÃO DO APP (10 modos + categorizador + cores): Pergunte como o usuário gosta de acompanhar seus dados ' +
        '(categorizar cada gasto vs. ver o cartão como número fechado / cartões virtuais como envelopes com `cardFocus` + `cardColors` + `showCategoryBreakdown: false`). ' +
        'Use `update_ui_preferences` e leia o resource `carteira://playbook-assistente` para o guia completo.',
    },
  );

  // =========================================================================
  // Tools de Leitura & Diagnóstico (5)
  // =========================================================================

  server.registerTool(
    'get_onboarding_status',
    {
      description:
        'Verifica o estado da configuração inicial (mês base, valor investido informado, cartões, orientação de Open Finance) e lista os próximos passos recomendados.',
      inputSchema: {
        reportId: z.string().optional().describe('ID do relatório (opcional; padrão é o ativo).'),
      },
    },
    async ({ reportId }) => jsonResult(await engine.getOnboardingStatus(uid, reportId)),
  );

  server.registerTool(
    'get_financial_overview',
    {
      description:
        'Retorna o resumo financeiro completo de um mês (receitas e despesas esperadas × realizadas, saldo atual, faturas vs. metas dos cartões, previsão de depósito/saque, investimentos informados/histórico/projeção separada e sobra do mês base).',
      inputSchema: {
        month: z.string().optional().describe('Mês no formato AAAA-MM (opcional; padrão é o mês atual).'),
        reportId: z.string().optional(),
      },
    },
    async ({ month, reportId }) => jsonResult(await engine.getFinancialOverview(uid, month, reportId)),
  );

  server.registerTool(
    'list_base_month',
    {
      description:
        'Lista o Mês Base (cartões com metas, receitas fixas e despesas fixas do caixa) e a Sobra para investir. Também retorna annualItems para referência de IDs, mas itens anuais não aparecem na aba Mês Base do app nem entram no total do Mês Base: entram só no mês em que ocorrem, como previstos.',
      inputSchema: {
        reportId: z.string().optional(),
      },
    },
    async ({ reportId }) => jsonResult(await engine.listBaseMonth(uid, reportId)),
  );

  server.registerTool(
    'get_month_details',
    {
      description:
        'Lista todas as receitas, despesas do caixa e faturas de cartões de um mês específico (gravado ou projeção). `oneOffExpenses` traz as despesas avulsas somadas como uma só, como no app; elas também estão em `expenses`, então não some as duas.',
      inputSchema: {
        month: z.string().optional().describe('Mês AAAA-MM (padrão: mês atual).'),
        reportId: z.string().optional(),
      },
    },
    async ({ month, reportId }) => jsonResult(await engine.getMonthDetails(uid, month, reportId)),
  );

  server.registerTool(
    'list_recent_mutations',
    {
      description:
        'Lista as últimas alterações gravadas pela IA no histórico auditável (usado para transparência e Desfazer em cascata no app).',
      inputSchema: {
        limit: z.number().int().min(1).max(100).optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ limit, reportId }) => jsonResult(await engine.listRecentMutations(uid, reportId, limit ?? 20)),
  );

  server.registerTool(
    'get_ui_preferences',
    {
      description:
        'Lê as preferências visuais atuais do app do usuário (tema, paleta, um dos 10 modos de layout, categorizador, cores das variâncias do mês, cores de cartões e categorias) e o catálogo completo de modos.',
      inputSchema: {},
    },
    async () => jsonResult(await engine.getUiPreferences(uid)),
  );

  server.registerTool(
    'update_ui_preferences',
    {
      description:
        'Personaliza a interface do aplicativo Flutter ao vivo conforme a conversa com o usuário: escolhe entre os 10 modos de visualização, liga/desliga o categorizador de gastos, troca paleta/tema/densidade e define cores hex (#RRGGBB) para variâncias do mês, cartões e categorias.',
      inputSchema: {
        themeMode: z.enum(['system', 'light', 'dark']).optional(),
        colorPreset: z.enum(['gold', 'emerald', 'sapphire', 'terracotta', 'violet', 'slate']).optional(),
        layoutPreset: z.enum([
          'executive',
          'cardFocus',
          'categoryRadar',
          'investorFirst',
          'cashflowPulse',
          'minimalZen',
          'detailed',
          'visual',
          'budgetEnvelope',
          'aiCoach',
        ]).optional(),
        density: z.enum(['comfortable', 'compact']).optional(),
        showCategoryBreakdown: z.boolean().optional().describe('Exibe o categorizador de gastos na tela inicial.'),
        variancePositiveHex: z.string().nullable().optional().describe('Cor hex (#RRGGBB) para saldo positivo/sobra, ou null para restaurar padrão.'),
        varianceWarningHex: z.string().nullable().optional().describe('Cor hex (#RRGGBB) para atenção/perto da meta, ou null para restaurar padrão.'),
        varianceNegativeHex: z.string().nullable().optional().describe('Cor hex (#RRGGBB) para saldo negativo/estouro, ou null para restaurar padrão.'),
        cardColors: z.record(z.string(), z.string().nullable()).optional().describe('Mapa { "Nubank •1234": "#820AD1" } (ou null para remover).'),
        categoryColors: z.record(z.string(), z.string().nullable()).optional().describe('Mapa { "Alimentação": "#F59E0B" } (ou null para remover).'),
      },
    },
    async (input) => jsonResult(await engine.updateUiPreferences(ctx, input)),
  );

  // =========================================================================
  // Tools de Escrita Transacional (12)
  // =========================================================================

  server.registerTool(
    'update_investment_balance',
    {
      description:
        'Grava o valor atual investido informado pelo usuário (total e/ou por banco) para um mês (passado ou atual; nunca futuro, pois futuro é projeção). ' +
        'Um registro por mês: informar de novo no mesmo mês sobrescreve; o último valor de cada mês vira o histórico. ' +
        'Receitas, despesas e faturas nunca alteram o valor investido. Quando enviar `banks`, envie a posição COMPLETA de todos os bancos com valor > 0 (ou 0 para o que zerou). ' +
        'Prefira sempre enviar `banks`: só com `totalCents`, o mês fica sem divisão por banco.',
      inputSchema: {
        month: z.string().optional().describe('Mês de referência AAAA-MM (padrão: mês atual; não aceita mês futuro).'),
        totalCents: z.number().int().min(0).optional().describe('Total investido em centavos (opcional se informar `banks`).'),
        banks: z
          .array(
            z.object({
              name: z.string().min(1).describe('Nome do banco/corretora (ex.: "Nubank", "XP").'),
              amountCents: z.number().int().min(0).describe('Valor atual em centavos neste banco (envie 0 se zerou).'),
            }),
          )
          .max(100)
          .optional()
          .describe('Posição completa por banco. Bancos com 0 não são gravados, mas servem para confirmar encerramento.'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.updateInvestmentBalance({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'set_onboarding_progress',
    {
      description: 'Atualiza o status da entrevista inicial e da orientação de Open Finance (conector próprio, como Cumbuca, Belvo ou UPX, ou extratos/faturas manuais).',
      inputSchema: {
        onboardingState: z.enum(['not_started', 'in_progress', 'completed']).optional(),
        openFinanceGuidanceStatus: z.enum(['not_asked', 'uses_belvo', 'manual_statements']).optional(),
        annualRateBps: z.number().int().min(0).max(10000).optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.setOnboardingProgress({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'upsert_card',
    {
      description:
        'Cadastra ou atualiza um cartão de crédito e sua meta mensal de gastos. Tudo que vem na fatura (inclusive assinaturas) fica no cartão.',
      inputSchema: {
        cardId: z.string().optional().describe('ID existente (ou omita para criar a partir do apelido).'),
        nickname: z.string().min(1).describe('Apelido do cartão (ex.: "Nubank").'),
        lastDigits: z.string().regex(/^\d{0,4}$/).nullable().optional().describe('Até 4 últimos dígitos, opcional. Nunca envie o número completo.'),
        goalCents: z.number().int().min(0).describe('Meta mensal em centavos.'),
        applyFrom: z.string().optional().describe('Mês AAAA-MM a partir do qual vale (padrão: mês atual).'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.upsertCard({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'archive_card',
    {
      description: 'Encerra um cartão a partir de um mês (AAAA-MM) preservando o histórico anterior.',
      inputSchema: {
        cardId: z.string().min(1),
        endFrom: z.string().optional().describe('Mês AAAA-MM de encerramento (padrão: mês atual).'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.archiveCard({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'update_card_invoice',
    {
      description:
        'Atualiza o total da fatura consolidada de um cartão em um mês (AAAA-MM). Use para faturas em aberto ("previsto") ou pagas ("executado"). Nunca desmembre itens da fatura em despesas.',
      inputSchema: {
        cardId: z.string().min(1).describe('ID do cartão retornado em list_base_month ou upsert_card.'),
        month: z.string().describe('Mês em que a fatura conta (AAAA-MM).'),
        actualCents: z.number().int().min(0).nullable().describe('Total atual ou pago da fatura em centavos (null se sem valor).'),
        status: z.enum(['pending', 'done', 'skipped']).optional().describe('pending = aberta, done = paga, skipped = removida do mês.'),
        note: z.string().nullable().optional().describe('Resumo curto opcional (ex.: assinaturas + parcelas).'),
        categoryTotals: z.record(z.string(), z.number().int().min(0)).nullable().optional().describe('Opcional: totais por categoria dentro da fatura em centavos (ex.: {"Alimentação": 80000, "Assinaturas": 15000}) quando o usuário gostar de categorizar. Nunca duplique em despesas.'),
        paidOn: z.string().nullable().optional().describe('Dia em que foi pago ou recebido (AAAA-MM-DD), só com status done. Nunca invente; omita se não souber.'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.updateCardInvoice({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'batch_update_card_invoices',
    {
      description:
        'Atualiza várias faturas de um ou mais cartões/meses em uma única transação atômica (1 a 24 itens). Ideal para lançar parcelas e assinaturas futuras de uma só vez sem dezenas de chamadas repetidas.',
      inputSchema: {
        items: z
          .array(
            z.object({
              cardId: z.string().min(1),
              month: z.string().describe('Mês em que a fatura conta (AAAA-MM).'),
              actualCents: z.number().int().min(0).nullable(),
              status: z.enum(['pending', 'done', 'skipped']).optional(),
              note: z.string().nullable().optional().describe('Nota curta exibida no app (ex.: "Parcelas já lançadas na fatura C6").'),
              categoryTotals: z.record(z.string(), z.number().int().min(0)).nullable().optional(),
              paidOn: z.string().nullable().optional().describe('Dia em que foi pago ou recebido (AAAA-MM-DD), só com status done. Nunca invente; omita se não souber.'),
            }),
          )
          .min(1)
          .max(24),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) =>
      jsonResult(await engine.batchUpdateCardInvoices({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'schedule_card_series',
    {
      description:
        'Agenda um valor fixo mensal em um cartão por vários meses consecutivos em 1 chamada (ex.: assinatura ou parcela N/M), gerando notas automáticas e opcionalmente encerrando o cartão após o último mês.',
      inputSchema: {
        cardId: z.string().min(1),
        startMonth: z.string().describe('Primeiro mês (AAAA-MM).'),
        monthsCount: z.number().int().min(1).max(24),
        amountCents: z.number().int().min(0),
        status: z.enum(['pending', 'done', 'skipped']).optional(),
        notePrefix: z.string().nullable().optional().describe('Ex.: "App Coders" (gera "App Coders 7/12" se informar numeração).'),
        startInstallmentNumber: z.number().int().min(1).optional(),
        totalInstallments: z.number().int().min(1).optional(),
        archiveAfterLastMonth: z.boolean().optional().describe('Se true, encerra o cartão automaticamente a partir do mês seguinte ao último.'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) =>
      jsonResult(await engine.scheduleCardSeries({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'upsert_recurring_item',
    {
      description:
        'Cadastra ou atualiza receita fixa ou despesa fixa do CAIXA (boleto, Pix, débito automático). Nunca cadastre cartão, fatura ou assinaturas da fatura aqui.',
      inputSchema: {
        itemId: z.string().optional(),
        kind: z.enum(['income', 'expense']),
        name: z.string().min(1),
        amountCents: z.number().int().min(0),
        applyFrom: z.string().optional().describe('Mês AAAA-MM (padrão: mês atual).'),
        isInvestmentMove: z.boolean().optional(),
        category: z.string().nullable().optional().describe('Categoria opcional (ex.: "Moradia", "Alimentação", "Salário").'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.upsertRecurringItem({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'archive_recurring_item',
    {
      description: 'Encerra uma receita ou despesa fixa a partir de um mês preservando o histórico.',
      inputSchema: {
        itemId: z.string().min(1),
        endFrom: z.string().optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.archiveRecurringItem({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'upsert_annual_item',
    {
      description: 'Cadastra ou atualiza item anual (IPVA, IPTU, 13º, férias, seguros). Não aparece na aba Mês Base do app nem no total do Mês Base; entra inteiro só no mês em que ocorre, como previsto.',
      inputSchema: {
        itemId: z.string().optional(),
        kind: z.enum(['income', 'expense']),
        name: z.string().min(1),
        monthOfYear: z.number().int().min(1).max(12),
        amountCents: z.number().int().min(0),
        applyFrom: z.string().optional(),
        isInvestmentMove: z.boolean().optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.upsertAnnualItem({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'archive_annual_item',
    {
      description: 'Encerra um item anual preservando o histórico.',
      inputSchema: {
        itemId: z.string().min(1),
        endFrom: z.string().optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.archiveAnnualItem({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'upsert_month_entry',
    {
      description:
        'Cria lançamento avulso não previsto (toda despesa nova do caixa entra como despesa avulsa) ou ajusta uma receita/despesa do caixa em um mês específico (AAAA-MM). Se uma receita/despesa fixa do Mês Base aconteceu, NÃO crie avulso: use `mark_entry_status` no lançamento existente para não contar duas vezes. Nunca lance compras de cartão ou pagamento de fatura aqui.',
      inputSchema: {
        entryId: z.string().optional(),
        month: z.string().describe('AAAA-MM'),
        kind: z.enum(['income', 'expense']),
        name: z.string().min(1),
        plannedCents: z.number().int().min(0),
        actualCents: z.number().int().min(0).nullable().optional(),
        status: z.enum(['pending', 'done', 'skipped']).optional(),
        note: z.string().nullable().optional(),
        category: z.string().nullable().optional().describe('Categoria opcional (ex.: "Transporte", "Lazer", "Saúde").'),
        sourceId: z.string().nullable().optional(),
        source: z.enum(['oneOff', 'adjustment', 'recurring', 'annual']).optional().describe('Despesa nova é sempre gravada como avulsa (oneOff).'),
        paidOn: z.string().nullable().optional().describe('Dia em que foi pago ou recebido (AAAA-MM-DD), só com status done. Nunca invente; omita se não souber.'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.upsertMonthEntry({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'mark_entry_status',
    {
      description:
        'Marca receita, despesa ou fatura de um mês como executado (done), previsto (pending) ou removido (skipped). Use esta tool (com `entryId` de `get_month_details` e `actualCents`) quando uma receita/despesa fixa ou anual do Mês Base acontecer — nunca crie avulso nem use `import_transactions` para ela.',
      inputSchema: {
        month: z.string().describe('AAAA-MM'),
        entryId: z.string().min(1),
        status: z.enum(['pending', 'done', 'skipped']),
        actualCents: z.number().int().min(0).nullable().optional(),
        note: z.string().nullable().optional(),
        paidOn: z.string().nullable().optional().describe('Dia em que foi pago ou recebido (AAAA-MM-DD), só com status done. Nunca invente; omita se não souber.'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.markEntryStatus({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'publish_insight',
    {
      description: 'Publica um cartão de insight, alerta ou resumo para aparecer em destaque no aplicativo Flutter do usuário.',
      inputSchema: {
        title: z.string().min(1),
        body: z.string().min(1),
        severity: z.enum(['info', 'warning', 'positive']).optional(),
        month: z.string().optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.publishInsight({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'import_transactions',
    {
      description:
        'Importa em lote (até 200) transações AVULSAS NÃO PREVISTAS do CAIXA vindas de extrato ou Open Finance (Cumbuca, Belvo, UPX ou outro conector) como lançamentos executados, com deduplicação automática. NÃO inclua receitas/despesas fixas do Mês Base (use `mark_entry_status` no lançamento existente com `actualCents`, senão conta duas vezes), NÃO inclua compras no cartão nem pagamento de fatura (use update_card_invoice) e não inclua meses futuros. Rode primeiro com dryRun=true, mostre o resumo ao usuário e só grave após a confirmação.',
      inputSchema: {
        items: z
          .array(
            z.object({
              date: z.string().describe('Data da transação (AAAA-MM-DD).'),
              description: z.string().min(1),
              amountCents: z.number().int().min(0).describe('Valor absoluto em centavos.'),
              kind: z.enum(['income', 'expense']),
              category: z.string().nullable().optional(),
              externalId: z.string().nullable().optional().describe('ID da transação na origem (ex.: `cumbuca:123`, prefixado pelo conector), se existir.'),
            }),
          )
          .min(1)
          .max(200),
        dryRun: z.boolean().optional().describe('Se true, só simula e devolve o resumo sem gravar.'),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.importTransactions({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'get_data_import_guide',
    {
      description:
        'Devolve o passo a passo (com links) para o usuário conectar conectores gratuitos de Open Finance (Cumbuca, Belvo, UPX; pode usar mais de um) à IA ou exportar extratos/faturas por banco, mais o fluxo de importação. Use quando o usuário perguntar como enviar os dados.',
      inputSchema: {},
    },
    async () => ({ content: [{ type: 'text' as const, text: buildDataImportGuide() }] }),
  );

  // =========================================================================
  // Resource MCP — Playbook Completo de Conversa e Personalização
  // =========================================================================

  server.registerResource(
    'playbook-assistente',
    'carteira://playbook-assistente',
    {
      title: 'Playbook do Assistente — Carteira Educada v2',
      description: 'Guia completo de entrevista, funil conectores de Open Finance gratuitos → 3 extratos + faturas, confirmação obrigatória e cenários de personalização dos 10 modos de UI e cores.',
      mimeType: 'text/markdown',
    },
    async () => ({
      contents: [
        {
          uri: 'carteira://playbook-assistente',
          mimeType: 'text/markdown',
          text:
            '# Playbook do Assistente — Carteira Educada v2\n\n' +
            '## Regra de Ouro: Confirmar SEMPRE antes de gravar\n' +
            'Mesmo quando os dados vierem do Open Finance (Cumbuca, Belvo, UPX) dos últimos 3 extratos, ' +
            'NUNCA grave receitas fixas, despesas fixas ou metas de cartão automaticamente. ' +
            'Sempre apresente uma tabela/resumo em R$ e peça confirmação explícita do usuário.\n\n' +
            '## Funil de Coleta de Dados\n' +
            '1. **Tem Open Finance conectado aqui na IA?** Analise os últimos 3 extratos, identifique receitas fixas, despesas fixas do caixa e faturas de cartão, e peça confirmação + meta mensal de cada cartão.\n' +
            '2. **Não tem Open Finance?** Recomende conectar a IA a conectores gratuitos de Open Finance (**Cumbuca**, **Belvo** ou **UPX**) para puxar os 3 últimos extratos automaticamente; cada um costuma liberar uma conta grátis, então quem tem mais de uma conta pode usar mais de um (o Carteira Educada nunca pede senha de banco). Use `get_data_import_guide` para os links.\n' +
            '3. **Não tem ou não quer usar conectores?** Oriente o usuário a enviar: (a) extratos bancários dos últimos 3 meses (PDF/CSV); (b) fatura do cartão ou prints da tela do cartão.\n\n' +
            '## Conta Única & Papel das 4 Abas\n' +
            '- Não existe troca ou criação de relatórios separados — trabalhe sempre na conta única do usuário.\n' +
            '- **Mês Base:** metas acordadas (cartões com meta e receitas/despesas fixas do caixa; zero dados reais). Itens anuais não aparecem na aba Mês Base do app nem no total do Mês Base — entram só no mês em que ocorrem, como previstos.\n' +
            '- **Mês Atual:** realizado × esperado. Esperado vem do Mês Base (fixas, anuais do mês e metas dos cartões; se o gasto atual do cartão passa da meta, vale o atual) e aparece mesmo sem ter acontecido. Realizado é o que a IA marca como `done`. Saldo atual = receitas realizadas − despesas realizadas. Quando uma receita/despesa fixa do Mês Base acontecer, marque o lançamento já existente com `mark_entry_status` (`entryId` de `get_month_details`, com `actualCents`) — NUNCA crie avulso nem use `import_transactions` para ela, senão conta duas vezes. Avulso é só o que não estava previsto.\n' +
            '- **Início:** gasto dos cartões × meta, e a previsão do mês: receitas − despesas fixas − cartões (meta ou atual, se maior) − imprevistos. O resultado diz se o mês prevê depósito ou saque dos investimentos.\n' +
            '- **Investimentos:** sempre o valor atual informado pelo usuário, total e por banco (`update_investment_balance`), nunca calculado a partir de receitas e despesas. Projeção é separada e nunca deve ser dita como valor investido. O último valor informado em cada mês vira o histórico.\n' +
            '- **Despesa fixa do caixa:** boleto, Pix ou débito recorrente (aluguel, luz, internet, condomínio).\n' +
            '- **NÃO é despesa fixa:** gastos avulsos, anuais (IPVA/IPTU) e tudo que cai no **cartão de crédito** (fica consolidado em `upsert_card` + `update_card_invoice`, ou em lote via `batch_update_card_invoices` / `schedule_card_series`).\n' +
            '- **Despesa avulsa:** Toda despesa do caixa que não for fixa nem anual do Mês Base é DESPESA AVULSA (`import_transactions` ou `upsert_month_entry`): o app soma todas as avulsas do mês numa única linha, como se fosse uma despesa fixa, com detalhamento. Nunca crie despesa fixa para um gasto avulso nem uma despesa fixa "Avulsas".\n' +
            '- **Dia do pagamento:** Informe `paidOn` (AAAA-MM-DD) sempre que souber o dia do pagamento; nunca invente a data.\n\n' +
            '## Parcelas Futuras e Notas no App\n' +
            '- Para lançar vários meses ou cartões futuros, use **`batch_update_card_invoices`** ou **`schedule_card_series`** (1 chamada atômica, com `archiveAfterLastMonth: true` quando a última parcela encerrar o cartão).\n' +
            '- Sempre preencha o campo `note` com um resumo curto e útil (ex.: `"App Coders 7/12"`, `"Fatura C6 parcial até 20/12"`): ele aparece diretamente nos cartões e lançamentos do app.\n\n' +
            '## Checklist de Fechamento do Setup\n' +
            '- Pergunte explicitamente sobre **despesas anuais** (IPVA, IPTU, seguros, anuidades, matrícula) e **receitas anuais** (13º, restituição, bônus).\n' +
            '- Publique **1 ou 2 insights curtos** via `publish_insight` (ex.: sobra mensal prevista para investir, cartões próximos ou acima da meta) para a tela Início.\n\n' +
            '## Cenários de Personalização (10 modos — use `update_ui_preferences`)\n' +
            '- "Gosto de categorizar cada gasto" → `layoutPreset: "categoryRadar"`, `showCategoryBreakdown: true` + `categoryTotals` nas faturas.\n' +
            '- "Não curto categorizar / uso cartões virtuais como envelopes (Feira, Saúde, Assinaturas, Parcelas)" → `layoutPreset: "cardFocus"`, `showCategoryBreakdown: false` + `cardColors` individuais (evite `#FFFFFF` no tema claro).\n' +
            '- "Foco em patrimônio, aportes e projeção" → `layoutPreset: "investorFirst"`.\n' +
            '- "Quero saber quanto ainda tenho livre no caixa agora" → `layoutPreset: "cashflowPulse"`.\n' +
            '- "Quero tela limpa, só o essencial" → `layoutPreset: "minimalZen"`.\n' +
            '- "Quero conferir tudo linha por linha" → `layoutPreset: "detailed"`.\n' +
            '- "Sou muito visual, gosto de barras e proporções" → `layoutPreset: "visual"`.\n' +
            '- "Penso em envelopes / tetos por bloco" → `layoutPreset: "budgetEnvelope"`.\n' +
            '- "Quero os alertas e recomendações da IA em destaque" → `layoutPreset: "aiCoach"`.\n' +
            '- "Equilíbrio executivo" → `layoutPreset: "executive"`.\n\n' +
            '## Cores Granulares\n' +
            'Pergunte se o usuário quer trocar: paleta geral (`colorPreset`), cores das variâncias do mês (`variancePositiveHex`, `varianceWarningHex`, `varianceNegativeHex`), cor de cada cartão (`cardColors`) e cor de cada categoria (`categoryColors`).',
        },
      ],
    }),
  );

  // =========================================================================
  // Prompts MCP Embutidos (4)
  // =========================================================================

  server.registerPrompt(
    'setup_carteira_educada',
    {
      title: 'Montar Carteira Educada com a IA',
      description: 'Entrevista guiada com funil conectores de Open Finance gratuitos → 3 extratos + faturas, confirmação obrigatória e personalização dos 10 modos de UI.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Conduza a configuração inicial do Carteira Educada comigo:\n' +
              '1. Chame `get_onboarding_status` e leia `carteira://playbook-assistente`.\n' +
              '2. Pergunte se tenho Open Finance conectado aqui na IA. Se não tiver, recomende conectar a conectores gratuitos de Open Finance (Cumbuca, Belvo ou UPX; pode usar mais de um) para puxar os 3 últimos extratos; se eu não quiser/não tiver, me instrua a enviar os extratos bancários dos últimos 3 meses + faturas ou prints do cartão.\n' +
              '3. Mesmo com Open Finance, apresente a sugestão de receitas fixas, despesas fixas do caixa (sem cartão), itens **anuais** (IPVA, IPTU, seguros, 13º — que entram só no mês em que ocorrem, fora da aba Mês Base), metas dos cartões e o valor atual investido (total e por banco para `update_investment_balance`), e PEÇA MINHA CONFIRMAÇÃO antes de gravar.\n' +
              '4. Para parcelas/assinaturas futuras em vários meses, use `batch_update_card_invoices` ou `schedule_card_series` (com notas curtas no campo `note`).\n' +
              '5. No final, publique 1–2 insights curtos via `publish_insight`, faça 2–3 perguntas rápidas sobre como gosto de ver meus dados (categorizar gastos vs. número fechado / cartões virtuais como envelopes, foco em investimentos, visual minimalista, cores de cartões/categorias/variâncias) e configure o app ao vivo via `update_ui_preferences`.',
          },
        },
      ],
    }),
  );

  server.registerPrompt(
    'personalizar_visual_app',
    {
      title: 'Personalizar Visual e Cores do App',
      description: 'Faz perguntas curtas para escolher entre os 10 modos de interface, categorizador e cores de variância/cartões/categorias.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Me ajude a personalizar o visual do meu Carteira Educada conversando comigo:\n' +
              '1. Chame `get_ui_preferences` para ver como o app está agora e os 10 modos disponíveis.\n' +
              '2. Me pergunte se gosto de categorizar gastos ou prefiro ver o cartão fechado + quanto falta da meta, qual é meu foco principal (cartões, categorias, investimentos, caixa, minimalista, detalhado, visual, envelopes ou copiloto IA) e se quero mudar cores das variâncias do mês, dos cartões ou das categorias.\n' +
              '3. Aplique tudo com `update_ui_preferences` e me avise para olhar a tela Início ao vivo.',
          },
        },
      ],
    }),
  );

  server.registerPrompt(
    'importar_fatura_cartao',
    {
      title: 'Analisar e Lançar Fatura de Cartão',
      description: 'Instruções estritas para processar faturas ou prints de cartão sem duplicar assinaturas ou compras em despesas.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Vou te enviar uma fatura ou print de cartão de crédito. Siga estas regras:\n' +
              '- Chame `list_base_month` para localizar o cartão (ou crie com `upsert_card`) e `get_ui_preferences` para saber se o usuário gosta de categorizar (`showCategoryBreakdown`).\n' +
              '- Tudo que está na fatura (compras avulsas, parcelas e assinaturas como Netflix/Spotify) fica 100% no cartão (`update_card_invoice`, ou em lote via `batch_update_card_invoices` / `schedule_card_series` para meses futuros), NUNCA em despesas fixas ou do mês.\n' +
              '- Preencha sempre uma `note` curta e clara (ex.: "Fatura parcial até 20/12", "Parcela 7/12") — o app exibe essa nota diretamente no cartão.\n' +
              '- Se o usuário gostar de categorizar, envie `categoryTotals` dentro da fatura.\n' +
              '- Mostre o resumo, pergunte se está correta (aberta ou paga) e peça confirmação antes de salvar.',
          },
        },
      ],
    }),
  );

  server.registerResource(
    'guia-importacao-dados',
    'carteira://guia-importacao-dados',
    {
      title: 'Guia de importação de dados (conectores e extratos)',
      description: 'Conectores de Open Finance gratuitos (Cumbuca, Belvo, UPX), como usar mais de um e como exportar extratos e faturas.',
      mimeType: 'text/markdown',
    },
    async () => ({
      contents: [{ uri: 'carteira://guia-importacao-dados', mimeType: 'text/markdown', text: buildDataImportGuide() }],
    }),
  );

  server.registerPrompt(
    'importar_extrato_bancario',
    {
      title: 'Analisar e Lançar Extratos (últimos 3 meses)',
      description: 'Identifica receitas fixas, despesas fixas do caixa e faturas nos últimos 3 extratos e exige confirmação antes de gravar.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Vou te enviar os extratos bancários dos últimos 3 meses (ou dados de conectores de Open Finance como Cumbuca, Belvo ou UPX).\n' +
              '- Analise padrões recorrentes (receitas fixas e despesas fixas do caixa), avulsos e pagamentos de fatura de cartão.\n' +
              '- Receita ou despesa fixa do Mês Base que já aconteceu NÃO vira lançamento avulso nem entra em `import_transactions`: marque o lançamento que já existe no mês com `mark_entry_status` (`entryId` de `get_month_details`, com `actualCents`), senão conta duas vezes. Toda outra despesa do caixa é despesa avulsa.\n' +
              '- Informe `paidOn` com o dia de cada pagamento que o extrato mostrar.\n' +
              '- Pagamento de fatura NUNCA vira despesa fixa nem avulsa: atualize a fatura correspondente via `update_card_invoice` com `status: "done"`.\n' +
              '- OBRIGATÓRIO: apresente primeiro a lista proposta para eu confirmar cada item fixo e a meta de cada cartão, e só grave depois do meu OK.',
          },
        },
      ],
    }),
  );

  server.registerPrompt(
    'importar_via_belvo',
    {
      title: 'Importar meus últimos 3 meses pelos conectores de Open Finance',
      description: 'Usa os conectores de Open Finance já ativos na IA (Cumbuca, Belvo, UPX ou outro) para puxar extratos e importar no Carteira Educada, com resumo e confirmação.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Use os conectores de Open Finance ativos nesta conversa (Cumbuca, Belvo, UPX ou outro) para listar minhas contas e transações dos últimos 3 meses; se eu tiver mais de um conector, junte todos. Se nenhum estiver ativo, chame `get_data_import_guide` e me guie.\n' +
              '- Separe caixa avulso não previsto (Pix, boleto, débito), itens fixos do Mês Base (use `mark_entry_status` com `entryId` de `get_month_details` e `actualCents` — NUNCA `import_transactions`, senão conta duas vezes), pagamentos de fatura e compras de cartão.\n' +
              '- Rode `import_transactions` com `dryRun: true` apenas com o caixa avulso não previsto, me mostre o resumo (importadas, duplicadas, ignoradas) e proponha itens fixos e metas dos cartões.\n' +
              '- Só grave depois da minha confirmação explícita.',
          },
        },
      ],
    }),
  );

  return server;
}
