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

export const CONFIRMATION_RULE_PT =
  'Dia a dia: grave direto seguindo as regras, sem pedir confirmação e sem `dryRun`, e mostre no fim um resumo do que foi lançado; o Desfazer cobre erros. ' +
  'Confirmação antes de gravar SÓ na configuração inicial (mesmo com dados do Open Finance como Cumbuca, Belvo, UPX ou outro) e ao criar/alterar item do Mês base, meta de cartão ou arquivar algo: NUNCA grave essas mudanças sem apresentar um resumo claro e pedir confirmação explícita do usuário.';

export const CONTROL_RULES_PT = [
  CONFIRMATION_RULE_PT,
  'Envie em `import_transactions` TODAS as transações do CAIXA (fixas inclusive): o servidor casa com o Mês base automaticamente, evita duplicidades e separa o que é novo. Use `mark_entry_status` para o que a pessoa contar na conversa.',
  'Compras e pagamento de fatura de cartão entram sempre em `update_card_invoice` (ou em lote), nunca como despesa avulsa.',
  'Lista fechada de perguntas: só pergunte o que vier em `questions` na resposta das tools, tudo junto, uma vez, no fim, com as opções dadas; registre a resposta com `answer_question`. Não invente perguntas fora dessa lista e não repita as de `openQuestions`, a menos que a pessoa peça para vê-las. Sem resposta, nada trava.',
  'Conta adiantada (`register_early_payment`): o dinheiro conta no mês em que FOI PAGO. No mês a que ela se refere, deixa de ser esperada e aparece como já paga, com valor zero.',
  'Cartão acima da meta: apenas mostre no resumo de qual cartão com folga dá para tirar (a meta só muda com confirmação via `upsert_card`).',
] as const;

export const PERSONALIZATION_RULES_PT = [
  'O visual das abas Mês atual, Mês base e Investimentos é igual para todos. O que muda por pessoa é o Início: quais analisadores aparecem e em que ordem (`homeAnalyzers` com `order` e `hidden` em `update_ui_preferences`; ids em `availableAnalyzers` de `get_ui_preferences`; `null` restaura o padrão). Todos começam ligados.',
  'Não gosta de categorizar gastos: esconda `categories`. Gosta: mantenha e envie `categoryTotals` nas faturas.',
  'Quer uma tela curta: deixe só `momentQuestion`, `spendable` e `cards`. Foco em patrimônio: suba `toInvest`. Quer os recados da IA primeiro: suba `aiInsights`.',
  'Também dá para mudar tema, paleta, densidade, cores dos cartões (`cardColors`), das categorias (`categoryColors`) e das variâncias do mês.',
] as const;
