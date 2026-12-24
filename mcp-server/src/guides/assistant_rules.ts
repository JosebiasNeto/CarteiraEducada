/**
 * Regras de conversa com a pessoa. Texto único usado nas instruções do servidor,
 * no playbook e no `assistantGuidance`, para os três nunca divergirem.
 */

export const TAB_RULES_PT = {
  baseMonth:
    'Mês base: o combinado de todo mês (cartões com meta e receitas/despesas fixas do caixa; zero dados reais). ' +
    'As metas só aparecem aqui e no Início. Itens anuais não aparecem na aba Mês base do app nem no total do Mês base; entram só no mês em que ocorrem, como previstos.',
  currentMonth:
    'Mês atual: a verdade do que aconteceu, no mês em que aconteceu, sem nenhuma meta de cartão. Separa só o que estava previsto no Mês base do que não estava. ' +
    'As faturas aparecem por banco, sempre com o valor real. `expectedExpensesCents` do resumo inclui as metas: não o apresente como o total desta aba. ' +
    'Saldo atual = receitas realizadas − despesas realizadas (o que está como "done").',
  home:
    'Início: não tem mês nem data. É uma lista de analisadores que falam de agora (pergunta do momento, quanto ainda posso gastar, quanto por dia, receitas, cartões, contas, avulsas, categorias, dinheiro a mais, para investir e outros). ' +
    'Cada um abre uma página com o detalhe, e algumas páginas deixam ver outros meses.',
  spendable:
    'Quanto ainda posso gastar = soma das metas dos cartões − gasto atual nos cartões − despesas avulsas do mês. Negativo quer dizer que passou do planejado. ' +
    'O que está previsto para investir fica protegido, e dinheiro a mais não entra nessa conta.',
  investments:
    'Investimentos: sempre o valor atual informado pelo usuário, total e por banco (`update_investment_balance`), nunca calculado a partir de receitas e despesas. ' +
    'Projeção é separada e nunca deve ser dita como valor investido. O último valor informado em cada mês vira o histórico.',
} as const;

export const CONTROL_RULES_PT = [
  'O produto dá controle, não só mostra: compare o que chegou com o Mês base (`list_base_month`) e com o mês (`get_month_details`) e PERGUNTE quando algo não encaixar. Uma pergunta por vez, a mais importante primeiro, e nunca decida pela pessoa.',
  'Conta fixa aconteceu: use `mark_entry_status` no lançamento que já existe no mês (`entryId` de `get_month_details`, com `actualCents` e `paidOn`). NUNCA crie avulsa nem use `import_transactions` para ela, senão conta duas vezes.',
  'Conta fixa paga de novo no mês: o servidor não grava e devolve `needsDecision`. Faça a pergunta que veio em `question` e siga a opção escolhida. Duplicidade: grave como avulsa com a nota "Pagamento em duplicidade". Adiantamento: `register_early_payment`. Só use `correction: true` se a pessoa disser que era para corrigir o que já estava gravado.',
  'Conta adiantada (`register_early_payment`): o dinheiro conta no mês em que FOI PAGO. No mês a que ela se refere, deixa de ser esperada e aparece como já paga, com valor zero.',
  'Vencimento (`dueDay`): a conta pertence ao mês em que vence. Sugira o dia a partir de quando a pessoa costuma pagar e confirme uma vez. Nunca presuma nem grave sem a resposta.',
  'Banco do cartão (`bank`): cartões do mesmo banco são uma fatura só. Informe em `upsert_card`; pergunte se não souber.',
  'Receita fora do Mês base: pergunte a que ela se refere (salário de outro mês, adiantamento, venda, reembolso) e se vai para investimento ou será gasta. Grave a resposta em `incomeReference` (mês de referência e descrição curta). É só um rótulo: o dinheiro conta sempre no mês em que entrou.',
  'Cartão acima da meta: mostre de qual cartão com folga dá para tirar e pergunte se quer ajustar as metas. A meta só muda com `upsert_card`, depois do sim.',
] as const;

export const PERSONALIZATION_RULES_PT = [
  'O visual das abas Mês atual, Mês base e Investimentos é igual para todos. O que muda por pessoa é o Início: quais analisadores aparecem e em que ordem (`homeAnalyzers` com `order` e `hidden` em `update_ui_preferences`; ids em `availableAnalyzers` de `get_ui_preferences`; `null` restaura o padrão). Todos começam ligados.',
  'Não gosta de categorizar gastos: esconda `categories`. Gosta: mantenha e envie `categoryTotals` nas faturas.',
  'Quer uma tela curta: deixe só `momentQuestion`, `spendable` e `cards`. Foco em patrimônio: suba `toInvest`. Quer os recados da IA primeiro: suba `aiInsights`.',
  'Também dá para mudar tema, paleta, densidade, cores dos cartões (`cardColors`), das categorias (`categoryColors`) e das variâncias do mês.',
] as const;
