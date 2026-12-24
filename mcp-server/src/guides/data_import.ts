import { CONFIRMATION_RULE_PT, CONTROL_RULES_PT } from './assistant_rules.js';

/**
 * Guia de coleta de dados do usuário (conectores de Open Finance e extratos/faturas manuais).
 * Texto único reutilizado pela tool `get_data_import_guide`, pelo resource
 * `carteira://guia-importacao-dados` e pela orientação do onboarding.
 */

export const CLAUDE_CONNECTORS_URL = 'https://claude.ai/settings/connectors';
export const CHATGPT_CONNECTORS_URL = 'https://chatgpt.com/#settings/Connectors';

export interface OpenFinanceConnector {
  id: string;
  name: string;
  /** URL do servidor MCP para colar no conector personalizado (null = copiar do painel do provedor). */
  mcpUrl: string | null;
  /** Onde o usuário cria a conta/consentimento (quando necessário). */
  siteUrl: string;
  summary: string;
}

/** Conectores de Open Finance gratuitos que a IA do usuário pode usar para alimentar o app. */
export const OPEN_FINANCE_CONNECTORS: OpenFinanceConnector[] = [
  {
    id: 'cumbuca',
    name: 'Cumbuca (Open Finance Data MCP)',
    mcpUrl: 'https://mcp.cumbuca.com/mcp',
    siteUrl: 'https://cumbuca.com',
    summary: 'Gratuito e sem criar conta: informa o CPF e autoriza o banco. Extratos e faturas de cartão.',
  },
  {
    id: 'belvo',
    name: 'Belvo (Panorama MCP)',
    mcpUrl: 'https://panorama-mcp.belvo.com/mcp',
    siteUrl: 'https://panorama.belvo.com',
    summary: 'Autorize primeiro seus dados no portal da Belvo; depois adicione o conector. Somente leitura.',
  },
  {
    id: 'upx',
    name: 'UPX (Banco MCP)',
    mcpUrl: null,
    siteUrl: 'https://banco.mcp.ai',
    summary: 'Crie a conta grátis, conecte o banco e copie a URL personalizada mostrada no painel. O plano grátis costuma ter limite de contas e consultas.',
  },
];

export const MULTI_CONNECTOR_TIP_PT =
  'Esses conectores costumam liberar de graça o acesso a uma conta (ou a um número limitado de consultas). ' +
  'Se você tem mais de uma conta ou banco, use mais de um conector (por exemplo, um para cada banco) e peça à IA para juntar tudo no Carteira Educada. ' +
  'As condições mudam com o tempo: confirme os limites no site de cada provedor.';

export const CONNECT_STEPS_PT = [
  '1. Escolha um conector da lista (ou mais de um, se tiver várias contas).',
  `2. No Claude: ${CLAUDE_CONNECTORS_URL} > "Adicionar conector personalizado" e cole a URL do conector. No ChatGPT: ${CHATGPT_CONNECTORS_URL} (Modo Desenvolvedor, se pedir) e crie um conector MCP com a mesma URL.`,
  '3. Faça login/autorize seu banco quando o conector pedir. O acesso é só de leitura e você revoga quando quiser.',
  '4. Volte para esta conversa e diga: "Importe meus últimos 3 meses no Carteira Educada".',
];

export const MANUAL_EXPORT_TIPS_PT = [
  'Prefira CSV ou OFX; PDF também funciona. Abra o app ou o internet banking do banco e procure por "Extrato" > "Exportar/Compartilhar".',
  'Nubank: app > Conta > "Extrato" > Exportar (CSV/OFX); fatura: Cartão > Fatura > Exportar CSV.',
  'Itaú, Bradesco, Banco do Brasil, Santander, Caixa: internet banking > Extrato > "Salvar/Exportar" (OFX ou PDF).',
  'Inter, C6, PicPay, Mercado Pago: app > Extrato > ícone de compartilhar/baixar > PDF ou CSV.',
  'Fatura do cartão: baixe o PDF da fatura fechada e da aberta, ou envie prints legíveis com data e total.',
  'Envie os últimos 3 meses de cada conta e a fatura de cada cartão. Nunca nos passe senhas bancárias.',
];

export const IMPORT_WORKFLOW_PT = [
  'a) Colete os dados (conectores de Open Finance ou extratos) dos últimos 3 meses. Com mais de um conector, junte as contas de todos antes de resumir.',
  'b) Separe: transações do CAIXA (Pix, boleto, débito, salário, inclusive contas fixas) e pagamentos de fatura / compras de cartão.',
  'c) Na configuração inicial ou ao criar/alterar itens do Mês base / metas de cartão, siga a confirmação: ' + CONFIRMATION_RULE_PT,
  'd) Envie TODAS as transações do CAIXA (fixas inclusive) direto em `import_transactions`, sem `dryRun` no dia a dia: o servidor casa automaticamente com o Mês base, deduplica e soma todas as avulsas do mês numa única linha. Passe `externalId` com o ID da transação no conector, prefixado pelo nome dele (ex.: `cumbuca:123`). Use `mark_entry_status` apenas para o que a pessoa contar na conversa.',
  'e) Pagamento de fatura e compras no cartão NÃO entram em `import_transactions`: use `update_card_invoice` / `batch_update_card_invoices` (ou marque `isCard: true` se vier misturado, para ser ignorado).',
  'f) Não importe a mesma conta por dois conectores ao mesmo tempo; se acontecer, a deduplicação evita lançamentos repetidos, mas confira o resumo.',
  'g) Se a resposta trouxer `questions`, pergunte tudo junto no fim com as opções dadas e registre com `answer_question` (conforme as regras: ' + CONTROL_RULES_PT[3] + '). Feche com o resumo do que foi lançado e, no setup inicial, publique 1 ou 2 insights.',
];

function connectorLines(): string[] {
  return OPEN_FINANCE_CONNECTORS.map((c) => {
    const url = c.mcpUrl ? `URL do conector: ${c.mcpUrl}` : 'URL: copie a URL personalizada no painel do provedor';
    return `- **${c.name}** — ${c.summary} (${url}; site: ${c.siteUrl})`;
  });
}

export function buildDataImportGuide(): string {
  return (
    '# Guia de importação de dados — Carteira Educada\n\n' +
    '## Opção A — Conectores de Open Finance gratuitos (automático)\n' +
    connectorLines().join('\n') +
    '\n\n' +
    `${MULTI_CONNECTOR_TIP_PT}\n\n` +
    CONNECT_STEPS_PT.join('\n') +
    '\n\n## Opção B — Extratos e faturas (manual)\n' +
    MANUAL_EXPORT_TIPS_PT.map((t) => `- ${t}`).join('\n') +
    '\n\n## Fluxo da IA ao importar\n' +
    IMPORT_WORKFLOW_PT.join('\n') +
    '\n\n## Privacidade\n' +
    '- Os dados passam pela IA do próprio usuário e pelo conector que ele escolher; o Carteira Educada só recebe o que a IA gravar aqui.\n' +
    '- Os conectores são serviços independentes do Carteira Educada, que nunca pede senha de banco nem opera Open Finance em nome do usuário.\n'
  );
}
