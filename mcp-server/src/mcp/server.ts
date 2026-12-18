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
        'Você está conectado ao Carteira Educada v2 (app financeiro AI-first). ' +
        'O app Flutter é 100% leitura nos dados financeiros: toda entrada, atualização e personalização ' +
        'acontece pelas suas tools MCP. REGRAS OBRIGATÓRIAS:\n' +
        '1. Valores monetários SEMPRE inteiros em centavos (R$ 1.500,00 = 150000); meses em "AAAA-MM".\n' +
        '2. MÉTODO: Mês Base é o plano que se repete todo mês e gera os próximos meses. Despesa fixa é conta mensal do CAIXA ' +
        '(aluguel, luz, internet, Pix/boleto/débito). Gastos avulsos, anuais (IPVA/IPTU) e TUDO que cai no cartão de crédito ' +
        '(compras, parcelas e assinaturas como Netflix/Spotify) NUNCA são despesas fixas do caixa — ficam 100% em upsert_card + update_card_invoice.\n' +
        '3. FUNIL OPEN FINANCE / EXTRATOS: (a) Verifique se o usuário já tem Open Finance conectado aqui na IA. ' +
        'Se tiver, analise os 3 últimos extratos para sugerir o que é receita fixa, despesa fixa e o gasto dos cartões; ' +
        '(b) Se NÃO tiver Open Finance, recomende que ele conecte a própria IA ao Belvo para puxar os 3 últimos extratos automaticamente; ' +
        '(c) Se ele não tiver ou não quiser usar Belvo, instrua claramente a enviar os extratos bancários dos últimos 3 meses (PDF/CSV) ' +
        'e a fatura ou prints da tela do cartão de crédito.\n' +
        '4. CONFIRMAÇÃO OBRIGATÓRIA ANTES DE GRAVAR: Mesmo quando os dados vierem do Open Finance (Belvo), ' +
        'apresente um resumo com receitas fixas, despesas fixas e metas de cartão sugeridas e PEÇA CONFIRMAÇÃO EXPLÍCITA antes de gravar.\n' +
        '5. PERSONALIZAÇÃO DO APP (10 modos + categorizador + cores): Pergunte como o usuário gosta de acompanhar seus dados ' +
        '(categorizar cada gasto vs. ver o cartão como número fechado e quanto falta da meta; foco em investimentos, caixa, minimalista, etc.) ' +
        'e se quer personalizar cores das variâncias do mês (sobra/atenção/estouro), dos cartões ou das categorias. Use `update_ui_preferences` ' +
        'e leia o resource `carteira://playbook-assistente` para o guia completo.',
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
        cardColors: z.record(z.string().nullable()).optional().describe('Mapa { "Nubank •1234": "#820AD1" } (ou null para remover).'),
        categoryColors: z.record(z.string().nullable()).optional().describe('Mapa { "Alimentação": "#F59E0B" } (ou null para remover).'),
      },
    },
    async (input) => jsonResult(await engine.updateUiPreferences(ctx, input)),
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
        categoryTotals: z.record(z.number().int().min(0)).nullable().optional().describe('Opcional: totais por categoria dentro da fatura em centavos (ex.: {"Alimentação": 80000, "Assinaturas": 15000}) quando o usuário gostar de categorizar. Nunca duplique em despesas.'),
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
        category: z.string().nullable().optional().describe('Categoria opcional (ex.: "Transporte", "Lazer", "Saúde").'),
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
  // Resource MCP — Playbook Completo de Conversa e Personalização
  // =========================================================================

  server.registerResource(
    'playbook-assistente',
    'carteira://playbook-assistente',
    {
      title: 'Playbook do Assistente — Carteira Educada v2',
      description: 'Guia completo de entrevista, funil Open Finance/Belvo → 3 extratos + faturas, confirmação obrigatória e cenários de personalização dos 10 modos de UI e cores.',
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
            'Mesmo quando os dados vierem do Open Finance (Belvo) dos últimos 3 extratos, ' +
            'NUNCA grave receitas fixas, despesas fixas ou metas de cartão automaticamente. ' +
            'Sempre apresente uma tabela/resumo em R$ e peça confirmação explícita do usuário.\n\n' +
            '## Funil de Coleta de Dados\n' +
            '1. **Tem Open Finance conectado aqui na IA?** Analise os últimos 3 extratos, identifique receitas fixas, despesas fixas do caixa e faturas de cartão, e peça confirmação + meta mensal de cada cartão.\n' +
            '2. **Não tem Open Finance?** Recomende conectar a IA ao **Belvo** para puxar os 3 últimos extratos automaticamente (o Carteira Educada nunca pede senha de banco).\n' +
            '3. **Não tem ou não quer Belvo?** Oriente o usuário a enviar: (a) extratos bancários dos últimos 3 meses (PDF/CSV); (b) fatura do cartão ou prints da tela do cartão.\n\n' +
            '## Método Financeiro\n' +
            '- **Mês Base:** plano recorrente que gera os próximos meses automaticamente.\n' +
            '- **Despesa fixa do caixa:** boleto, Pix ou débito recorrente (aluguel, luz, internet, condomínio).\n' +
            '- **NÃO é despesa fixa:** gastos avulsos, anuais (IPVA/IPTU) e tudo que cai no **cartão de crédito** (fica consolidado em `upsert_card` + `update_card_invoice`).\n\n' +
            '## Cenários de Personalização (10 modos — use `update_ui_preferences`)\n' +
            '- "Gosto de categorizar cada gasto" → `layoutPreset: "categoryRadar"`, `showCategoryBreakdown: true` + `categoryTotals` nas faturas.\n' +
            '- "Não curto categorizar, quero só o número fechado do cartão e quanto falta da meta" → `layoutPreset: "cardFocus"`, `showCategoryBreakdown: false`.\n' +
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
      description: 'Entrevista guiada com funil Open Finance/Belvo → 3 extratos + faturas, confirmação obrigatória e personalização dos 10 modos de UI.',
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
              '2. Pergunte se tenho Open Finance conectado aqui na IA. Se não tiver, recomende conectar ao Belvo para puxar os 3 últimos extratos; se eu não quiser/não tiver, me instrua a enviar os extratos bancários dos últimos 3 meses + faturas ou prints do cartão.\n' +
              '3. Mesmo com Open Finance, apresente a sugestão de receitas fixas, despesas fixas do caixa (sem cartão) e metas dos cartões, e PEÇA MINHA CONFIRMAÇÃO antes de gravar.\n' +
              '4. No final, faça 2–3 perguntas rápidas sobre como gosto de ver meus dados (categorizar gastos vs. número fechado do cartão, foco em investimentos, visual minimalista, cores de cartões/categorias/variâncias) e configure o app ao vivo via `update_ui_preferences`.',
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
              '- Tudo que está na fatura (compras avulsas, parcelas e assinaturas como Netflix/Spotify) fica 100% no cartão (`update_card_invoice`), NUNCA em despesas fixas ou do mês.\n' +
              '- Se o usuário gostar de categorizar, envie `categoryTotals` dentro da fatura.\n' +
              '- Mostre o resumo, pergunte se está correta (aberta ou paga) e peça confirmação antes de salvar.',
          },
        },
      ],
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
              'Vou te enviar os extratos bancários dos últimos 3 meses (ou dados do Open Finance/Belvo).\n' +
              '- Analise padrões recorrentes (receitas fixas e despesas fixas do caixa), avulsos e pagamentos de fatura de cartão.\n' +
              '- Pagamento de fatura NUNCA vira despesa fixa nem avulsa: atualize a fatura correspondente via `update_card_invoice` com `status: "done"`.\n' +
              '- OBRIGATÓRIO: apresente primeiro a lista proposta para eu confirmar cada item fixo e a meta de cada cartão, e só grave depois do meu OK.',
          },
        },
      ],
    }),
  );

  return server;
}
