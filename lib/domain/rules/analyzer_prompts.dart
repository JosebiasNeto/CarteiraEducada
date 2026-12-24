import '../../core/month/month_key.dart';
import '../models/home_analyzers.dart';

/// O pedido que o botão "Organizar com a IA" leva pronto. O texto vai na URL
/// que abre a IA, então nunca traz nomes nem valores: ela busca os dados.
String buildAnalyzerPrompt(
  HomeAnalyzer analyzer,
  MonthKey month, {
  String? request,
}) {
  final when = '${month.year}-${month.month.toString().padLeft(2, '0')}';
  return 'No meu Carteira Educada (via MCP), chame `get_month_details` do mês '
      '$when e `list_base_month`.\n'
      '${request ?? _request(analyzer)}\n'
      'Lance pelas regras do Carteira Educada, sem pedir confirmação, e mostre '
      'um resumo no fim. Confirme comigo antes só para mudar o Mês base, uma '
      'meta ou arquivar algo.';
}

String _request(HomeAnalyzer analyzer) => switch (analyzer) {
  HomeAnalyzer.momentQuestion => 'Compare o mês com o Mês base, me mostre o que não encaixa e me faça as perguntas em aberto (`openQuestions`).',
  HomeAnalyzer.spendable || HomeAnalyzer.dailySpendable => 'Me ajude a planejar o que ainda posso gastar até o fim do mês sem mexer no que está previsto para investir.',
  HomeAnalyzer.incomes => 'Vamos organizar minhas receitas: confira o que era previsto e o que não era, e me faça as perguntas em aberto (`openQuestions`) sobre elas.',
  HomeAnalyzer.cards => 'Vamos revisar meus cartões: atualize as faturas, me diga quais passaram da meta e de qual com folga dá para tirar. Pergunte o banco dos que não têm.',
  HomeAnalyzer.bills => 'Vamos organizar minhas contas fixas: o que falta pagar, o que paguei adiantado e as perguntas em aberto (`openQuestions`), como o dia do vencimento.',
  HomeAnalyzer.oneOffs => 'Vamos revisar minhas despesas avulsas: confira se alguma é conta fixa, se falta alguma e a categoria de cada uma.',
  HomeAnalyzer.categories => 'Vamos categorizar meus gastos: preencha a categoria das despesas e os totais por categoria das faturas.',
  HomeAnalyzer.extraIncome => 'Entrou dinheiro fora do Mês base. Me faça as perguntas em aberto (`openQuestions`) sobre ele e me ajude a decidir se vai para investimento.',
  HomeAnalyzer.toInvest => 'Vamos ver quanto devo investir ou sacar neste mês e atualizar o valor investido, total e por banco.',
  HomeAnalyzer.monthComparison =>
    'Compare com os meses anteriores e me mostre o que mais mudou.',
  HomeAnalyzer.recurringSpends => 'Algumas despesas avulsas se repetem em vários meses. Me ajude a decidir quais devem virar conta fixa no Mês base.',
  HomeAnalyzer.monthPace =>
    'Me ajude a ajustar o ritmo de gasto para o mês fechar como planejei.',
  HomeAnalyzer.aiInsights =>
    'Analise o mês e publique 1 ou 2 recados curtos com `publish_insight`.',
};
