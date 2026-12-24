/// Um analisador do Início: um card com uma leitura curta que abre uma página.
/// Os nomes são os mesmos do servidor MCP (`HOME_ANALYZERS`) e a ordem aqui é
/// a ordem padrão.
enum HomeAnalyzer {
  momentQuestion(
    'Pergunta do momento',
    'A dúvida mais importante para resolver com a IA',
  ),
  spendable(
    'Quanto ainda posso gastar',
    'Metas dos cartões menos o gasto atual e as avulsas',
  ),
  dailySpendable(
    'Quanto por dia',
    'O que ainda dá para gastar, dividido pelos dias que faltam',
  ),
  incomes('Receitas', 'O que entrou e a que se refere'),
  cards('Cartões', 'Gasto e meta de cada cartão, por banco'),
  bills('Contas', 'A vencer, vencidas e pagas adiantado'),
  oneOffs('Despesas avulsas', 'Débito, Pix e boletos fora do Mês base'),
  categories('Categorias', 'Para onde o dinheiro foi'),
  extraIncome('Dinheiro a mais', 'Receitas que não estavam no Mês base'),
  toInvest('Para investir', 'Depósito ou saque previsto e valor investido'),
  monthComparison('Comparação entre meses', 'O que entrou e saiu, mês a mês'),
  recurringSpends(
    'Gastos que se repetem',
    'Avulsas com o mesmo nome em mais de um mês',
  ),
  monthPace('Como o mês deve fechar', 'Estimativa mantendo o ritmo de gasto'),
  aiInsights('Recados da IA', 'Leituras e alertas publicados pela sua IA');

  const HomeAnalyzer(this.label, this.description);

  final String label;
  final String description;
}

/// Ordem e visibilidade dos analisadores do Início.
class HomeAnalyzersPrefs {
  const HomeAnalyzersPrefs({
    this.order = HomeAnalyzer.values,
    this.hidden = const {},
    this.dismissed = const [],
  });

  /// Aceita o que estiver gravado. Analisador que ainda não existia quando a
  /// pessoa personalizou entra ligado, depois do seu vizinho na ordem padrão.
  factory HomeAnalyzersPrefs.fromMap(Object? raw) {
    if (raw is! Map) return const HomeAnalyzersPrefs();
    List<HomeAnalyzer> known(Object? list) => [
      if (list is List)
        for (final id in list.toSet())
          for (final a in HomeAnalyzer.values)
            if (a.name == id) a,
    ];
    final order = known(raw['order']);
    for (final a in HomeAnalyzer.values) {
      if (order.contains(a)) continue;
      final previous = HomeAnalyzer.values
          .take(a.index)
          .toList()
          .reversed
          .where(order.contains)
          .firstOrNull;
      order.insert(previous == null ? 0 : order.indexOf(previous) + 1, a);
    }
    final dismissed = raw['dismissed'];
    return HomeAnalyzersPrefs(
      order: List.unmodifiable(order),
      hidden: Set.unmodifiable(known(raw['hidden'])),
      dismissed: List.unmodifiable([
        if (dismissed is List) ...dismissed.whereType<String>(),
      ]),
    );
  }

  /// Quantas perguntas dispensadas ficam guardadas.
  static const maxDismissed = 20;

  final List<HomeAnalyzer> order;
  final Set<HomeAnalyzer> hidden;

  /// Perguntas do momento que a pessoa dispensou (só o código delas).
  final List<String> dismissed;

  List<HomeAnalyzer> get visible => [
    for (final a in order)
      if (!hidden.contains(a)) a,
  ];

  HomeAnalyzersPrefs withHidden(HomeAnalyzer analyzer, {required bool hide}) =>
      HomeAnalyzersPrefs(
        order: order,
        hidden: hide ? {...hidden, analyzer} : ({...hidden}..remove(analyzer)),
        dismissed: dismissed,
      );

  /// Leva o analisador para a posição `to` da lista já sem ele.
  HomeAnalyzersPrefs moved(HomeAnalyzer analyzer, int to) => HomeAnalyzersPrefs(
    order: [...order]
      ..remove(analyzer)
      ..insert(to, analyzer),
    hidden: hidden,
    dismissed: dismissed,
  );

  HomeAnalyzersPrefs withDismissed(String questionId) {
    final next = [...dismissed.where((id) => id != questionId), questionId];
    return HomeAnalyzersPrefs(
      order: order,
      hidden: hidden,
      dismissed: next.length > maxDismissed
          ? next.sublist(next.length - maxDismissed)
          : next,
    );
  }

  /// Ordem padrão com tudo ligado. As perguntas dispensadas continuam assim.
  HomeAnalyzersPrefs restored() => HomeAnalyzersPrefs(dismissed: dismissed);

  Map<String, Object?> toMap() => {
    'order': [for (final a in order) a.name],
    'hidden': [for (final a in hidden) a.name],
    'dismissed': dismissed,
  };
}
