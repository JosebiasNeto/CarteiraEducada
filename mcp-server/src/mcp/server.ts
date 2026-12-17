import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js';
import { z } from 'zod';
import { MutationContext, MutationEngine } from '../engine/mutation_engine.js';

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
        'Você está conectado ao Carteira Educada (app de organização financeira AI-first). ' +
        'O aplicativo Flutter é 100% leitura nos dados financeiros: toda entrada e atualização ' +
        'acontece através das suas tools MCP. Regras obrigatórias: (1) valores monetários são SEMPRE ' +
        'inteiros em centavos (R$ 1.500,00 = 150000); (2) meses são "AAAA-MM"; (3) cartão de crédito ' +
        'não é despesa fixa — tudo que vem na fatura (compras, parcelas e assinaturas como Netflix/Spotify) ' +
        'fica 100% em upsert_card + update_card_invoice, NUNCA em despesas fixas ou do mês; ' +
        '(4) não acessamos Open Finance diretamente: oriente que o usuário pode conectar Belvo por conta própria ' +
        'se quiser, ou enviar extratos e faturas dos últimos meses na conversa.',
    },
  );

  // =========================================================================
  // Tools de Leitura & Diagnóstico (5)
  // =========================================================================

  server.registerTool(
    'get_onboarding_status',
    {
      description:
        'Verifica o estado da configuração inicial (mês base, saldo inicial, cartões, orientação de Open Finance) e lista os próximos passos recomendados.',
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
        'Retorna o resumo financeiro completo de um mês (receitas, despesas do caixa, faturas vs. metas dos cartões, saldo investido acumulado e sobra do mês base).',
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
        'Lista o Mês Base (cartões com metas, receitas fixas, despesas fixas do caixa e itens anuais) e a Sobra para investir.',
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
        'Lista todas as receitas, despesas do caixa e faturas de cartões de um mês específico (gravado ou projeção).',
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

  // =========================================================================
  // Tools de Escrita Transacional (13)
  // =========================================================================

  server.registerTool(
    'set_initial_investment',
    {
      description: 'Define o valor investido inicial (em centavos) e o mês/ano de referência (AAAA-MM).',
      inputSchema: {
        initialInvestmentCents: z.number().int().min(0).describe('Valor em centavos (ex.: R$ 10.000,00 = 1000000).'),
        firstMonth: z.string().describe('Mês inicial no formato AAAA-MM.'),
        annualRateBps: z.number().int().min(0).max(10000).optional().describe('Taxa anual em bps (13,75% = 1375).'),
        onboardingState: z.enum(['not_started', 'in_progress', 'completed']).optional(),
        openFinanceGuidanceStatus: z.enum(['not_asked', 'uses_belvo', 'manual_statements']).optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.setInitialInvestment({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'set_onboarding_progress',
    {
      description: 'Atualiza o status da entrevista inicial e da orientação de Open Finance (Belvo próprio ou extratos/faturas manuais).',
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
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.updateCardInvoice({ ...ctx, reportId }, input)),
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
      description: 'Cadastra ou atualiza item anual (IPVA, IPTU, 13º, férias, seguros), que entra inteiro no mês escolhido.',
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
        'Cria lançamento avulso ou ajusta uma receita/despesa do caixa em um mês específico (AAAA-MM). Nunca lance compras de cartão ou pagamento de fatura aqui.',
      inputSchema: {
        entryId: z.string().optional(),
        month: z.string().describe('AAAA-MM'),
        kind: z.enum(['income', 'expense']),
        name: z.string().min(1),
        plannedCents: z.number().int().min(0),
        actualCents: z.number().int().min(0).nullable().optional(),
        status: z.enum(['pending', 'done', 'skipped']).optional(),
        note: z.string().nullable().optional(),
        sourceId: z.string().nullable().optional(),
        source: z.enum(['oneOff', 'adjustment', 'recurring', 'annual']).optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.upsertMonthEntry({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'mark_entry_status',
    {
      description: 'Marca receita, despesa ou fatura de um mês como executado (done), previsto (pending) ou removido (skipped).',
      inputSchema: {
        month: z.string().describe('AAAA-MM'),
        entryId: z.string().min(1),
        status: z.enum(['pending', 'done', 'skipped']),
        actualCents: z.number().int().min(0).nullable().optional(),
        note: z.string().nullable().optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.markEntryStatus({ ...ctx, reportId }, input)),
  );

  server.registerTool(
    'add_investment_move',
    {
      description: 'Registra rendimento positivo ou prejuízo no saldo único de Investimento em um mês (AAAA-MM).',
      inputSchema: {
        month: z.string().describe('AAAA-MM'),
        type: z.enum(['rendimento', 'prejuizo']),
        amountCents: z.number().int().min(1),
        note: z.string().nullable().optional(),
        reportId: z.string().optional(),
      },
    },
    async ({ reportId, ...input }) => jsonResult(await engine.addInvestmentMove({ ...ctx, reportId }, input)),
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
    'switch_or_create_report',
    {
      description: 'Cria um novo relatório financeiro isolado ou alterna o relatório ativo do usuário.',
      inputSchema: {
        reportId: z.string().optional(),
        name: z.string().min(1),
        activate: z.boolean().optional(),
      },
    },
    async (input) => jsonResult(await engine.switchOrCreateReport(ctx, input)),
  );

  // =========================================================================
  // Prompts MCP Embutidos (3)
  // =========================================================================

  server.registerPrompt(
    'setup_carteira_educada',
    {
      title: 'Montar Carteira Educada com a IA',
      description: 'Roteiro guiado para entrevista inicial, orientação de Open Finance (Belvo próprio ou extratos/faturas) e montagem do mês base.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Conduza a configuração inicial do Carteira Educada comigo:\n' +
              '1. Primeiro chame `get_onboarding_status` para ver o que já existe.\n' +
              '2. Pergunte se eu já tenho Open Finance conectado aqui na IA (ex.: Belvo por conta própria) — explique que o Carteira Educada não acessa bancos diretamente; se eu tiver Belvo conectado, você lê dele e organiza aqui, e se eu não tiver, posso te mandar os extratos bancários e faturas de cartão dos últimos meses (ou responder por etapas).\n' +
              '3. Colete uma etapa por vez: investimento inicial (valor e mês/ano), receitas fixas, despesas fixas do caixa (Pix/boleto/débito), cartões com metas e itens anuais.\n' +
              '4. Sempre mostre um resumo em R$ com a Sobra para investir antes de concluir e avise que tudo pode ser conferido ao vivo no app (ou desfeito em cascata no Histórico da IA).',
          },
        },
      ],
    }),
  );

  server.registerPrompt(
    'importar_fatura_cartao',
    {
      title: 'Analisar e Lançar Fatura de Cartão',
      description: 'Instruções estritas para processar faturas de cartão sem duplicar assinaturas ou compras em despesas.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Vou te enviar uma fatura de cartão de crédito. Siga estas regras:\n' +
              '- Chame `list_base_month` para localizar o cartão (ou crie com `upsert_card`).\n' +
              '- Tudo que está na fatura (compras avulsas, parcelas e assinaturas como Netflix/Spotify) fica 100% no cartão e na fatura (`update_card_invoice`), NUNCA em `upsert_recurring_item` ou `upsert_month_entry` de despesa.\n' +
              '- Resuma para mim os gastos por categoria, quanto da meta dos próximos meses já está comprometido e confirme se a fatura está em aberto ("pending") ou paga ("done") antes/ao atualizar.',
          },
        },
      ],
    }),
  );

  server.registerPrompt(
    'importar_extrato_bancario',
    {
      title: 'Analisar e Lançar Extrato Bancário',
      description: 'Separa receitas, despesas fixas/avulsas do caixa e reconhece pagamentos de fatura sem duplicar.',
    },
    async () => ({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text:
              'Vou te enviar meu extrato bancário dos últimos meses.\n' +
              '- Separe receitas fixas (`upsert_recurring_item`), entradas avulsas (`upsert_month_entry`), contas fixas do caixa (`upsert_recurring_item`) e gastos avulsos do caixa.\n' +
              '- Se houver pagamento de fatura de cartão no extrato, NÃO crie despesa fixa nem avulsa: atualize a fatura correspondente via `update_card_invoice` com `status: "done"`.',
          },
        },
      ],
    }),
  );

  return server;
}
