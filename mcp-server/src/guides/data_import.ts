/**
 * Guia de coleta de dados do usuário (Belvo e extratos/faturas manuais).
 * Texto único reutilizado pela tool `get_data_import_guide`, pelo resource
 * `carteira://guia-importacao-dados` e pela orientação do onboarding.
 */

export const BELVO_PANORAMA_URL = 'https://panorama.belvo.com';
export const BELVO_MCP_URL = 'https://panorama-mcp.belvo.com/mcp';
export const CLAUDE_CONNECTORS_URL = 'https://claude.ai/settings/connectors';
export const CHATGPT_CONNECTORS_URL = 'https://chatgpt.com/#settings/Connectors';

export const BELVO_STEPS_PT = [
  `1. Autorize seus dados no portal da Belvo: ${BELVO_PANORAMA_URL} (escolha o Open Finance do seu banco e conclua o consentimento).`,
  `2. No Claude, abra ${CLAUDE_CONNECTORS_URL} > "Adicionar conector personalizado" e cole ${BELVO_MCP_URL}. No ChatGPT, abra ${CHATGPT_CONNECTORS_URL} (Modo Desenvolvedor, se pedir) e crie um conector MCP com a mesma URL.`,
  '3. Faça login/aprove a conexão quando a Belvo pedir. O acesso é só de leitura e você revoga quando quiser no painel da Belvo.',
  '4. Volte para esta conversa e diga: "Importe meus últimos 3 meses pela Belvo no Carteira Educada".',
];

export const MANUAL_EXPORT_TIPS_PT = [
  'Prefira CSV ou OFX; PDF também funciona. Abra o app ou o internet banking do banco e procure por "Extrato" > "Exportar/Compartilhar".',
  'Nubank: app > Conta > "Extrato" > Exportar (CSV/OFX); fatura: Cartão > Fatura > Exportar CSV.',
  'Itaú, Bradesco, Banco do Brasil, Santander, Caixa: internet banking > Extrato > "Salvar/Exportar" (OFX ou PDF).',
  'Inter, C6, PicPay, Mercado Pago: app > Extrato > ícone de compartilhar/baixar > PDF ou CSV.',
  'Fatura do cartão: baixe o PDF da fatura fechada e da aberta, ou envie prints legíveis com data e total.',
  'Envie os últimos 3 meses de cada conta e a fatura de cada cartão. Apague senhas de PDFs protegidos só se você mesmo as retirar; nunca nos passe senhas bancárias.',
];

export const IMPORT_WORKFLOW_PT = [
  'a) Colete os dados (Belvo ou extratos) dos últimos 3 meses.',
  'b) Separe: receitas/despesas do CAIXA (Pix, boleto, débito, salário), pagamentos de fatura e compras de cartão.',
  'c) Receitas e despesas recorrentes viram itens fixos (`upsert_recurring_item`) depois da confirmação do usuário.',
  'd) Lançamentos avulsos do caixa entram em lote com `import_transactions`. Rode primeiro com `dryRun: true`, mostre o resumo (importadas, duplicadas, ignoradas) e só grave depois do OK.',
  'e) Pagamento de fatura e compras no cartão NÃO entram em `import_transactions`: use `update_card_invoice` / `batch_update_card_invoices`.',
  'f) Feche com o resumo do que foi importado e publique 1 ou 2 insights.',
];

export function buildDataImportGuide(): string {
  return (
    '# Guia de importação de dados — Carteira Educada\n\n' +
    '## Opção A — Belvo (Open Finance, automático)\n' +
    BELVO_STEPS_PT.join('\n') +
    '\n\n## Opção B — Extratos e faturas (manual)\n' +
    MANUAL_EXPORT_TIPS_PT.map((t) => `- ${t}`).join('\n') +
    '\n\n## Fluxo da IA ao importar\n' +
    IMPORT_WORKFLOW_PT.join('\n') +
    '\n\n## Privacidade\n' +
    '- Os dados passam pela IA do próprio usuário e pelo conector que ele escolheu; o Carteira Educada só recebe o que a IA gravar aqui.\n' +
    '- O Carteira Educada nunca pede senha de banco e não contrata nem opera a Belvo.\n'
  );
}
