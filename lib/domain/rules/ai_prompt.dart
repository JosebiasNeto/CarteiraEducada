import '../../core/month/month_key.dart';

/// Objetivo da conversa com a IA externa ao exportar o JSON.
enum AiPromptMode {
  general(
    title: 'Conversar e atualizar',
    subtitle: 'Editar contas, simular cenários ou atualizar o mês',
  ),
  creditCardBill(
    title: 'Fatura de cartão',
    subtitle: 'Ler fatura (PDF, foto ou texto) e atualizar cartão',
  ),
  guidedSetup(
    title: 'Montar do zero',
    subtitle: 'Conversa guiada passo a passo para criar seu plano',
  ),
  bankStatement(
    title: 'Extrato bancário',
    subtitle: 'Separar receitas, contas fixas e pagamentos do caixa',
  );

  const AiPromptMode({required this.title, required this.subtitle});

  final String title;
  final String subtitle;
}

/// Sugere o modo padrão de acordo com o estado do relatório ativo.
AiPromptMode defaultAiPromptMode({required bool isEmptyReport}) =>
    isEmptyReport ? AiPromptMode.guidedSetup : AiPromptMode.general;

/// Gera o prompt pronto em português para colar no app de IA junto ao JSON.
String buildAiPrompt(
  AiPromptMode mode, {
  required String reportName,
  required MonthKey today,
  required bool isEmptyReport,
  required bool inlineJson,
}) {
  final monthIso = '${today.year}-${today.month.toString().padLeft(2, '0')}';
  final attachmentLine = inlineJson
      ? 'Abaixo está o JSON completo do meu relatório "$reportName" do app Carteira Educada (mês atual: ${today.label} / $monthIso).'
      : 'Estou te enviando o arquivo JSON do meu relatório "$reportName" do app Carteira Educada (mês atual: ${today.label} / $monthIso).';

  final objective = switch (mode) {
    AiPromptMode.general =>
      'Quero conversar sobre as minhas finanças e, quando eu pedir alterações, atualizar este relatório para eu importar de volta no app.\n'
          'Comece fazendo um resumo curto da minha situação atual (cartões, despesas fixas, receitas e sobra para investir) e pergunte o que eu quero ajustar.',
    AiPromptMode.creditCardBill =>
      'Vou te enviar agora uma ou mais faturas de cartão de crédito (em PDF, imagem, CSV ou texto).\n'
          'Quero que você:\n'
          '1. Analise os lançamentos da fatura, resuma por categoria e aponte quanto da meta dos próximos meses já está comprometido com assinaturas e parcelamentos.\n'
          '2. Atualize (ou cadastre) o cartão em "cartoes" e registre o total da fatura em "faturasDosMeses" (sem desmembrar compras ou assinaturas da fatura em despesas fixas ou do mês).\n'
          '3. Confirme comigo a meta mensal do cartão e se a fatura já foi paga ("executado") ou ainda está aberta ("previsto") antes de gerar o JSON final.',
    AiPromptMode.guidedSetup =>
      isEmptyReport
          ? 'Meu relatório ainda está vazio e quero montar meu plano financeiro do zero em uma conversa guiada comigo.\n'
                'Conduza passo a passo, uma etapa por vez (sem mandar todas as perguntas de uma vez): '
                '(1) valor investido inicial e mês/ano, (2) receitas fixas, (3) despesas fixas que saem do caixa, '
                '(4) cartões de crédito e metas (posso mandar faturas depois), (5) itens anuais e (6) ajustes do mês atual. '
                'Antes de gerar o JSON final, me mostre o resumo em reais (R\$) com a "Sobra para investir" calculada para eu confirmar.'
          : 'Quero revisar e montar/reorganizar meu planejamento financeiro em etapas guiadas com base neste relatório.\n'
                'Conduza uma etapa por vez, conferindo comigo investimento inicial, receitas fixas, despesas fixas do caixa, cartões com metas, itens anuais e o mês atual. '
                'Antes de gerar o JSON final, mostre o resumo em reais (R\$) com a "Sobra para investir" para confirmação.',
    AiPromptMode.bankStatement =>
      'Vou te enviar agora meu extrato bancário.\n'
          'Quero que você separe:\n'
          '1. Receitas fixas ("receitasFixas") e entradas pontuais ("receitasDosMeses" como "avulso").\n'
          '2. Contas fixas que saem direto da conta/caixa ("despesasFixas": aluguel, boletos, débito automático, Pix recorrente) e gastos avulsos do caixa ("despesasDosMeses").\n'
          '3. Se aparecer pagamento de fatura de cartão de crédito no extrato, NÃO crie despesa fixa nem avulsa: apenas marque a fatura correspondente em "faturasDosMeses" como "executado" com o valor pago.',
  };

  return '''$attachmentLine

Leia primeiro o bloco "instrucoesParaIA" dentro do JSON para entender exatamente a estrutura do app.

Objetivo agora:
$objective

Regras obrigatórias do Carteira Educada ao montar/atualizar o JSON:
- Cartão de crédito NÃO é despesa fixa: tudo que está na fatura do cartão (compras, parcelas e INCLUSIVE assinaturas recorrentes como Netflix, Spotify, iCloud) fica 100% em "cartoes" e "faturasDosMeses". Nunca lance itens da fatura em "despesasFixas" ou "despesasDosMeses".
- "despesasFixas" e "despesasDosMeses" são apenas contas que saem direto da conta bancária/caixa (Pix, boleto, débito automático, dinheiro).
- Todos os valores monetários são inteiros em centavos (ex.: R\$ 1.500,00 = 150000).
- O JSON devolvido cria um relatório NOVO e completo: devolva TODAS as seções e TODOS os itens preservando os "id"s existentes (não devolva só o que mudou).
- Para economizar espaço e evitar corte, você pode omitir "instrucoesParaIA", "descricao", "comoCadastrar", "campos" e "exemploDeItemNovo", mantendo "app", "versaoFormato", "versaoApp", "nomeRelatorio", "exportadoEm" e os "valores"/"itens" de cada seção.
- Preencha "nomeRelatorio" com um nome curto que eu reconheça e devolva o JSON completo em um único bloco ```json ... ``` pronto para eu copiar e colar no app.''';
}

/// Junta o prompt pronto e o JSON completo para copiar tudo de uma vez.
String buildPromptWithJson(
  AiPromptMode mode, {
  required String reportName,
  required MonthKey today,
  required bool isEmptyReport,
  required String jsonContent,
}) {
  final prompt = buildAiPrompt(
    mode,
    reportName: reportName,
    today: today,
    isEmptyReport: isEmptyReport,
    inlineJson: true,
  );
  return '$prompt\n\n```json\n${jsonContent.trimRight()}\n```';
}
