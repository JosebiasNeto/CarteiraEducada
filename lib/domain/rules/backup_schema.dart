/// Estrutura do arquivo único de backup e conversa com IA (formato v3).
///
/// Este catálogo é a fonte das descrições que vão no arquivo, da validação
/// da importação e do resumo mostrado antes de criar o relatório.
library;

const backupFormatVersion = 3;

enum BackupFieldType {
  id,
  cardRef,
  text,
  digits,
  cents,
  rate,
  monthOfYear,
  month,
  dateTime,
  flag,
  order,
  choice,
  versions,
}

class BackupField {
  const BackupField(
    this.key,
    this.type,
    this.description, {
    this.required = false,
    this.choices = const [],
    this.fallback,
    this.versioned = false,
  });

  final String key;
  final BackupFieldType type;
  final String description;
  final bool required;

  /// Valores aceitos, na mesma ordem do enum do domínio.
  final List<String> choices;

  /// Valor de um item novo quando o campo não vem.
  final Object? fallback;

  /// Também faz parte de cada registro de `versoesAnteriores`.
  final bool versioned;

  String get help {
    final format = switch (type) {
      BackupFieldType.id => 'Número inteiro.',
      BackupFieldType.cardRef => 'Id de um cartão da seção "cartoes" ou null.',
      BackupFieldType.text => 'Texto.',
      BackupFieldType.digits => 'Texto com até 4 números.',
      BackupFieldType.cents =>
        'Centavos, inteiro, zero ou mais (R\$ 1.500,00 = 150000).',
      BackupFieldType.rate =>
        'Centésimos de ponto percentual, inteiro de 0 a 10000 (13,75% = 1375).',
      BackupFieldType.monthOfYear => 'Inteiro de 1 a 12.',
      BackupFieldType.month => 'Mês no formato "AAAA-MM".',
      BackupFieldType.dateTime => 'Data e hora ISO 8601.',
      BackupFieldType.flag => 'true ou false.',
      BackupFieldType.order => 'Inteiro.',
      BackupFieldType.choice =>
        'Um destes textos: ${choices.map((c) => '"$c"').join(', ')}.',
      BackupFieldType.versions => 'Lista (normalmente vazia).',
    };
    return '${required ? 'Obrigatório' : 'Opcional'}. $format $description';
  }
}

class BackupSection {
  const BackupSection({
    required this.key,
    required this.title,
    required this.description,
    required this.howTo,
    required this.fields,
    this.example,
    this.idKey = 'id',
    this.single = false,
  });

  final String key;
  final String title;
  final String description;
  final String howTo;
  final List<BackupField> fields;
  final Map<String, Object?>? example;

  /// Campo que identifica o item. `null` se os itens não têm id.
  final String? idKey;

  /// Um único conjunto de valores, em vez de uma lista de itens.
  final bool single;

  String get rowsKey => single ? 'valores' : 'itens';

  Iterable<BackupField> get versionFields => fields.where((f) => f.versioned);

  bool get hasVersions =>
      fields.any((f) => f.type == BackupFieldType.versions);
}

const _id = BackupField(
  'id',
  BackupFieldType.id,
  'Identifica o item no arquivo. Mantenha o id dos itens que já existem; em '
      'item novo, use null.',
);
const _order = BackupField(
  'ordem',
  BackupFieldType.order,
  'Posição na lista.',
  fallback: 0,
);
const _name = BackupField(
  'nome',
  BackupFieldType.text,
  'Ex.: "Salário", "Aluguel".',
  required: true,
  versioned: true,
);
const _amount = BackupField(
  'valorCentavos',
  BackupFieldType.cents,
  'Valor do item.',
  required: true,
  versioned: true,
);
const _paidWith = BackupField(
  'pagoNoCartaoId',
  BackupFieldType.cardRef,
  'Campo opcional legado. Deixe null ao cadastrar a partir de faturas ou '
      'extratos: tudo que vem na fatura fica só em "cartoes" e '
      '"faturasDosMeses" (nunca aparece em Mês atual nem soma no caixa).',
  versioned: true,
);
const _investmentMove = BackupField(
  'movimentoInvestimento',
  BackupFieldType.flag,
  'true se a despesa é um depósito no investimento ou se a receita é um '
      'saque dele.',
  fallback: false,
  versioned: true,
);
const _validFrom = BackupField(
  'validoDesde',
  BackupFieldType.month,
  'Primeiro mês em que vale (null = desde sempre). Em item novo, use o mês '
      'atual.',
  versioned: true,
);
const _validTo = BackupField(
  'validoAte',
  BackupFieldType.month,
  'Último mês em que vale (null = sem fim). Para encerrar um item sem perder '
      'o histórico, preencha este campo em vez de apagar o item.',
  versioned: true,
);
const _versions = BackupField(
  'versoesAnteriores',
  BackupFieldType.versions,
  'Valores antigos do item, do mais velho para o mais novo, com os mesmos '
      'campos (sem id, ordem e versoesAnteriores). Cada um precisa de '
      'validoAte anterior ao validoDesde do seguinte.',
);
const _month = BackupField(
  'mes',
  BackupFieldType.month,
  'Mês em que conta.',
  required: true,
);
const _note = BackupField(
  'observacao',
  BackupFieldType.text,
  'Anotação livre.',
);

/// Na mesma ordem dos enums `FlowKind` e `EntryStatus`.
const backupFlowChoices = ['receita', 'despesa'];
const backupStatusChoices = ['previsto', 'executado', 'removido'];

const backupYieldChoices = ['rendimento', 'prejuizo'];
const backupOriginChoices = ['itemFixo', 'itemAnual', 'avulso', 'ajuste'];

const _originMonth = BackupField(
  'mesOrigem',
  BackupFieldType.month,
  'Só em pagamento que passou para outro mês: o mês original.',
);
const _origin = BackupField(
  'origem',
  BackupFieldType.choice,
  '"itemFixo" e "itemAnual" são previstos, criados pelo app. Em item novo, use '
      '"avulso".',
  fallback: 'avulso',
  choices: backupOriginChoices,
);
const _originId = BackupField(
  'origemId',
  BackupFieldType.id,
  'Id do item fixo ou anual. null em avulso e ajuste.',
);
const _entryName = BackupField(
  'nome',
  BackupFieldType.text,
  'Descrição.',
  required: true,
);
const _baseValue = BackupField(
  'valorBaseCentavos',
  BackupFieldType.cents,
  'Valor no mês base. Não altere; em item novo, omita.',
);
const _plannedValue = BackupField(
  'valorPrevistoCentavos',
  BackupFieldType.cents,
  'Valor esperado neste mês.',
  required: true,
);
const _actualValue = BackupField(
  'valorRealCentavos',
  BackupFieldType.cents,
  'Valor que aconteceu. null enquanto não se sabe.',
);
const _status = BackupField(
  'situacao',
  BackupFieldType.choice,
  '"executado" = recebido ou pago, e muda o valor investido. "removido" = não '
      'acontece neste mês e não soma.',
  fallback: 'previsto',
  choices: backupStatusChoices,
);

/// Todas as seções do arquivo, sempre exportadas, mesmo vazias.
const backupSections = [
  BackupSection(
    key: 'investimentoInicial',
    title: 'Valor investido inicial',
    single: true,
    description:
        'Quanto a pessoa tinha investido no começo de um mês. O valor investido '
        'depois disso é calculado pelo app: valor inicial + receitas executadas '
        '- despesas executadas + rendimentos - prejuízos.',
    howTo: 'Altere os campos em "valores". Pergunte o valor, o mês e o ano.',
    fields: [
      BackupField(
        'valorCentavos',
        BackupFieldType.cents,
        'Valor no começo do mês informado.',
        fallback: 0,
      ),
      BackupField(
        'mes',
        BackupFieldType.month,
        'Meses antes dele não contam no investimento. Não pode ser futuro.',
      ),
    ],
  ),
  BackupSection(
    key: 'metaInvestimento',
    title: 'Meta de investimento (legado)',
    single: true,
    description:
        'Não é mais usada. A meta mensal é a "Sobra para investir" do mês '
        'base (receitas − cartões − despesas), calculada pelo app.',
    howTo: 'Não altere. Para mudar o quanto sobra, mude o mês base.',
    fields: [
      BackupField(
        'valorMensalCentavos',
        BackupFieldType.cents,
        'Ignorado pelo app. Mantido só para ler arquivos antigos.',
        fallback: 0,
      ),
    ],
  ),
  BackupSection(
    key: 'projecao',
    title: 'Projeção',
    single: true,
    description:
        'Taxa dos juros compostos que projetam o patrimônio e a renda passiva.',
    howTo: 'Altere a taxa em "valores". O padrão do app é a Selic.',
    fields: [
      BackupField('taxaAnual', BackupFieldType.rate, 'Taxa de um ano.'),
      BackupField(
        'selicAtualizadaEm',
        BackupFieldType.dateTime,
        'Quando a taxa veio da Selic. Se mudar a taxa, use null.',
      ),
    ],
  ),
  BackupSection(
    key: 'cartoes',
    title: 'Cartões (mês base)',
    description: 'Cartões de crédito, sem limite de quantidade, cada um com '
        'a sua meta de gasto mensal. Cartão não é despesa fixa: tudo que é '
        'cobrado na fatura (compras avulsas, parcelas e assinaturas como '
        'streaming/academia) fica 100% dentro do cartão e da fatura dele.',
    howTo:
        'Para cadastrar um cartão, pergunte o apelido e a meta mensal. Os '
        'últimos dígitos são opcionais (até 4 números, nunca o número '
        'completo). Se o cartão novo já tiver fatura informada em '
        '"faturasDosMeses", dê a ele um "id" numérico inteiro livre (ex.: 1) e '
        'use esse mesmo número em "cartaoId" na fatura; caso contrário, use '
        'id = null.',
    fields: [
      BackupField(
        'id',
        BackupFieldType.id,
        'Mantenha o id dos cartões que já existem. Em cartão novo, use null '
            'ou, se já for lançar a fatura dele em "faturasDosMeses", um '
            'número inteiro positivo que nenhum outro cartão use.',
      ),
      BackupField(
        'apelido',
        BackupFieldType.text,
        'Como a pessoa chama o cartão.',
        required: true,
        versioned: true,
      ),
      BackupField(
        'ultimosDigitos',
        BackupFieldType.digits,
        'Só o final do cartão.',
        versioned: true,
      ),
      BackupField(
        'metaCentavos',
        BackupFieldType.cents,
        'Quanto a pessoa quer gastar, no máximo, por mês neste cartão.',
        required: true,
        versioned: true,
      ),
      _validFrom,
      _validTo,
      _order,
      _versions,
    ],
    example: {
      'id': null,
      'apelido': 'Roxinho',
      'ultimosDigitos': '1234',
      'metaCentavos': 150000,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'receitasFixas',
    title: 'Receitas fixas (mês base)',
    description: 'Receitas que se repetem todo mês.',
    howTo:
        'Para cadastrar, pergunte o nome e o valor. O dia do pagamento não '
        'existe no app: se a pessoa quiser, ela escreve no nome.',
    fields: [
      _id,
      _name,
      _amount,
      _investmentMove,
      _validFrom,
      _validTo,
      _order,
      _versions,
    ],
    example: {
      'id': null,
      'nome': 'Salário',
      'valorCentavos': 500000,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'despesasFixas',
    title: 'Despesas fixas (mês base)',
    description: 'Contas recorrentes que saem da conta bancária/caixa todo '
        'mês (boleto, débito automático, Pix, transferência — ex.: aluguel, '
        'condomínio, luz, água, escola). Cartão, fatura e qualquer cobrança '
        'que venha na fatura do cartão (inclusive assinaturas como Netflix, '
        'Spotify, iCloud) NUNCA entram aqui: ficam só em "cartoes" e '
        '"faturasDosMeses".',
    howTo:
        'Para cadastrar, pergunte o nome e o valor (e deixe pagoNoCartaoId = '
        'null). O dia do pagamento não existe no app: se a pessoa quiser, ela '
        'escreve no nome.',
    fields: [
      _id,
      _name,
      _amount,
      _paidWith,
      _investmentMove,
      _validFrom,
      _validTo,
      _order,
      _versions,
    ],
    example: {
      'id': null,
      'nome': 'Aluguel',
      'valorCentavos': 200000,
      'pagoNoCartaoId': null,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'itensAnuais',
    title: 'Itens anuais',
    description: 'Receitas e despesas que acontecem uma vez por ano e entram '
        'inteiras no mês delas.',
    howTo: 'Para cadastrar, pergunte o nome, o tipo, o valor inteiro e o mês.',
    fields: [
      _id,
      BackupField(
        'tipo',
        BackupFieldType.choice,
        '',
        required: true,
        choices: backupFlowChoices,
        versioned: true,
      ),
      _name,
      BackupField(
        'mesDoAno',
        BackupFieldType.monthOfYear,
        '1 = janeiro.',
        required: true,
        versioned: true,
      ),
      _amount,
      _paidWith,
      _investmentMove,
      _validFrom,
      _validTo,
      _versions,
    ],
    example: {
      'id': null,
      'tipo': 'despesa',
      'nome': 'IPVA',
      'mesDoAno': 1,
      'valorCentavos': 180000,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'receitasDosMeses',
    title: 'Receitas dos meses',
    idKey: null,
    description:
        'Receitas de cada mês, previstas e avulsas, dos meses anteriores aos '
        'próximos 12.',
    howTo:
        'Para cadastrar uma receita que só acontece num mês, crie um item com '
        'mes, nome e valorPrevistoCentavos. Para tirar uma '
        'prevista de um mês, use situacao = "removido".',
    fields: [
      _month,
      _originMonth,
      _origin,
      _originId,
      _entryName,
      _baseValue,
      _plannedValue,
      _actualValue,
      _investmentMove,
      _status,
      _note,
    ],
    example: {
      'mes': '2026-12',
      'nome': 'Freela',
      'valorPrevistoCentavos': 80000,
    },
  ),
  BackupSection(
    key: 'despesasDosMeses',
    title: 'Despesas dos meses',
    idKey: null,
    description:
        'Despesas do caixa/extrato bancário em cada mês (previstas e avulsas, '
        'dos meses anteriores aos próximos 12). Compras individuais da fatura '
        'do cartão e pagamento de fatura NUNCA entram aqui: faturas ficam '
        'somente em "faturasDosMeses".',
    howTo:
        'Para cadastrar uma despesa avulsa que saiu do caixa num mês, crie um '
        'item com mes, nome, valorPrevistoCentavos (e valorRealCentavos + '
        'situacao = "executado" se já foi paga). Para tirar uma prevista de um '
        'mês, use situacao = "removido".',
    fields: [
      _month,
      _originMonth,
      _origin,
      _originId,
      _entryName,
      _baseValue,
      _plannedValue,
      _actualValue,
      _paidWith,
      _investmentMove,
      _status,
      _note,
    ],
    example: {
      'mes': '2026-12',
      'nome': 'Presente de Natal',
      'valorPrevistoCentavos': 20000,
    },
  ),
  BackupSection(
    key: 'faturasDosMeses',
    title: 'Faturas dos meses',
    idKey: null,
    description: 'A fatura consolidada de cada cartão em cada mês. Tudo que '
        'está na fatura (compras avulsas, parcelamentos e assinaturas) conta '
        'apenas aqui.',
    howTo:
        'Se já existir uma fatura desse cartão no mês, atualize '
        'valorAtualCentavos, situacao ("previsto" se aberta, "executado" se '
        'paga) e observacao sem duplicar. Se você cadastrou um cartão novo em '
        '"cartoes" (com id numérico) e já tem o valor de uma fatura dele '
        '(ex.: usuário enviou a fatura), crie a linha aqui usando o mesmo '
        'cartaoId, mes, nome, metaCentavos, valorAtualCentavos e situacao. '
        'Para meses futuros sem valor conhecido, não precisa criar: o app '
        'gera automaticamente.',
    fields: [
      _month,
      _originMonth,
      BackupField(
        'cartaoId',
        BackupFieldType.id,
        'Id do cartão em "cartoes".',
        required: true,
      ),
      _entryName,
      BackupField(
        'metaCentavos',
        BackupFieldType.cents,
        'Meta do cartão neste mês (igual à metaCentavos do cartão; se '
            'omitido na leitura, o app tenta herdar do cartão).',
        required: true,
      ),
      BackupField(
        'valorPrevistoCentavos',
        BackupFieldType.cents,
        'Normalmente igual à metaCentavos.',
      ),
      BackupField(
        'valorAtualCentavos',
        BackupFieldType.cents,
        'Total atual ou pago da fatura até agora. null enquanto não se sabe.',
      ),
      _status,
      _note,
    ],
  ),
  BackupSection(
    key: 'rendimentosEPrejuizos',
    title: 'Rendimentos e prejuízos',
    idKey: null,
    description: 'Quanto o investimento rendeu ou perdeu em cada mês.',
    howTo: 'Para cadastrar, pergunte o tipo, o valor e o mês.',
    fields: [
      _month,
      BackupField(
        'tipo',
        BackupFieldType.choice,
        '',
        fallback: 'rendimento',
        choices: backupYieldChoices,
      ),
      BackupField(
        'valorCentavos',
        BackupFieldType.cents,
        'Quanto rendeu ou perdeu, sempre positivo.',
        required: true,
      ),
      _note,
    ],
    example: {
      'mes': '2026-12',
      'tipo': 'rendimento',
      'valorCentavos': 7500,
      'observacao': 'CDB',
    },
  ),
];

/// Instruções que vão no topo do arquivo, para a IA que a pessoa já usa.
const backupAiInstructions = <String, Object?>{
  'oQueEEsteArquivo':
      'Um relatório completo do Carteira Educada, um app 100% offline de '
      'organização financeira mensal que guarda tudo no celular. Este JSON '
      'serve tanto como backup quanto como documento vivo para conversar com '
      'você sobre as finanças da pessoa, analisar faturas/extratos, simular '
      'cenários e devolver um arquivo atualizado para ela importar no app.',
  'arquiteturaDoCarteiraEducada': <String, Object?>{
    'as5Abas': <String, String>{
      '1_Inicio':
          'Mostra as metas dos cartões (com progresso em % e botão para '
          'atualizar ou marcar fatura como paga), o total de despesas gerais, '
          'o total de receitas e o resumo do mês (receita prevista − gasto '
          'até agora, e receita prevista − gasto previsto).',
      '2_MesAtual':
          'Mostra APENAS 4 seções do caixa: receitas previstas, receitas '
          'avulsas, despesas previstas e despesas avulsas. Não lista cartões '
          'nem faturas.',
      '3_MesBase':
          'É o modelo mensal recorrente: cartões com meta, despesas fixas e '
          'receitas fixas. A meta de investimento não é digitada; o app '
          'calcula a "Sobra para investir".',
      '4_Investimentos':
          'Mostra apenas o saldo investido no mês, rendimentos, prejuízos e '
          'a projeção de patrimônio/renda passiva com juros compostos '
          '(descontando inflação fixa de 4,5% ao ano em valores de hoje).',
      '5_Configuracoes':
          'Guarda valor investido inicial (com mês e ano), itens anuais, '
          'relatórios isolados e exportação/importação deste JSON.',
    },
    'formulasPrincipais': <String, String>{
      'sobraParaInvestirMesBase':
          'receitasFixas - metasDosCartoes - despesasFixas',
      'valorInvestido':
          'investimentoInicial + receitasExecutadas - despesasExecutadas '
          '- faturasPagas + rendimentos - prejuizos',
    },
  },
  'comoOAppFunciona': [
    'O usuário monta um mês base (cartões com meta, despesas fixas e '
        'receitas fixas). A partir dele e dos itens anuais, o app gera cada '
        'mês e calcula automaticamente a "Sobra para investir".',
    'REGRA DE OURO DO CARTÃO: cartão não é despesa fixa. Tudo que vem na '
        'fatura do cartão (compras avulsas, parcelamentos e assinaturas como '
        'Netflix, Spotify, academia) fica 100% no cartão ("cartoes" e '
        '"faturasDosMeses"). Despesas fixas e despesas do mês são APENAS o '
        'que sai direto da conta bancária/caixa (boleto, Pix, débito '
        'automático, transferência, dinheiro).',
    'A fatura do cartão é tratada como um pagamento único mensal e conta no '
        'mês em que é paga (sem lógica de data de fechamento).',
    'Enquanto a fatura está em aberto ("previsto"), o gasto previsto usa o '
        'maior entre a meta e o valor atual. Depois de paga ("executado"), '
        'vale o valorAtualCentavos real (mesmo abaixo da meta; se null, vale '
        'zero).',
    'Não existe dia nem data de pagamento no app: tudo é amarrado ao mês '
        '("AAAA-MM"). Se a pessoa quiser lembrar o vencimento, anote no nome '
        '(ex.: "Aluguel (dia 10)").',
    'Itens anuais ("itensAnuais") entram inteiros no mês deles ("mesDoAno").',
    'Valor de um item do mês = valorRealCentavos; se for null, '
        'valorPrevistoCentavos. O que tem situacao "removido" não soma.',
    'Só o que está "executado" muda o valor investido. Rendimentos somam e '
        'prejuízos diminuem. Não existe reserva de emergência separada: o '
        'investimento é um saldo único.',
    'Todo valor monetário é SEMPRE número inteiro em centavos (R\$ 1.500,00 '
        '= 150000). Nunca use ponto decimal, vírgula ou texto.',
  ],
  'comoLerAsSecoes':
      'Cada seção tem "descricao", "comoCadastrar", "campos" (o que cada campo '
      'significa) e os dados reais em "itens" ou "valores". Lista vazia [] '
      'significa que não há nada cadastrado. "exemploDeItemNovo" é apenas um '
      'modelo ilustrativo, nunca um dado da pessoa.',
  'comoMontarComFaturaDeCartao': <String, Object?>{
    'quandoUsar':
        'Quando a pessoa enviar este JSON junto com uma fatura de cartão de '
        'crédito (PDF, imagem, CSV ou texto copiado).',
    'passoAPasso': [
      '1. Identifique o cartão na seção "cartoes" pelo apelido ou pelos 4 '
          'últimos dígitos. Se já existir, preserve o id dele; se não existir, '
          'crie um novo item em "cartoes" com um "id" inteiro positivo livre '
          '(ex.: 1, ou maior id existente + 1), "apelido", "ultimosDigitos" '
          '(opcional, só os 4 finais), "metaCentavos" (pergunte ou sugira '
          'baseado no histórico/fatura e peça confirmação) e "validoDesde".',
      '2. Registre APENAS a fatura consolidada em "faturasDosMeses" no mês em '
          'que ela é/será paga. Se a fatura daquele cartaoId + mes já existir, '
          'atualize "valorAtualCentavos", "situacao" e "observacao" sem criar '
          'duplicata. Se o cartão for novo e você já tiver o valor dessa fatura, '
          'crie o registro em "faturasDosMeses" com o mesmo "cartaoId".',
      '3. NUNCA desmembre compras da fatura em "despesasFixas" ou '
          '"despesasDosMeses" — NEM MESMO assinaturas recorrentes (Netflix, '
          'Spotify, iCloud, academia etc.) que estejam na fatura. Se é fatura, '
          'fica 100% no cartão.',
      '4. USE OS DETALHES DA FATURA NA CONVERSA: analise os lançamentos para '
          'resumir por categoria, apontar quanto da meta já está comprometido '
          'por parcelas e assinaturas nos próximos meses, sugerir ajustes na '
          'meta e, se ajudar, gravar um resumo curto no campo "observacao" da '
          'fatura (ex.: "Assinaturas R\$ 120 + parcelas R\$ 480 + avulsos").',
      '5. Em "situacao" da fatura: use "executado" se a pessoa já pagou a '
          'fatura, ou "previsto" se a fatura ainda está aberta/a vencer.',
    ],
    'exemploCartaoNovoComFatura': <String, Object?>{
      'em_cartoes': <String, Object?>{
        'id': 1,
        'apelido': 'Nubank',
        'ultimosDigitos': '1234',
        'metaCentavos': 250000,
        'validoDesde': '2026-12',
      },
      'em_faturasDosMeses': <String, Object?>{
        'mes': '2026-12',
        'cartaoId': 1,
        'nome': 'Nubank •1234',
        'metaCentavos': 250000,
        'valorPrevistoCentavos': 250000,
        'valorAtualCentavos': 234050,
        'situacao': 'previsto',
        'observacao': 'Assinaturas R\$ 140 + parcelas R\$ 600',
      },
    },
  },
  'comoMontarComExtratoBancario': <String, Object?>{
    'quandoUsar':
        'Quando a pessoa enviar um extrato de conta corrente/Pix/débito '
        'automático junto com este JSON.',
    'regras': [
      'Entradas recorrentes (salário, pró-labore) → "receitasFixas". Entradas '
          'pontuais (reembolso, freela) → "receitasDosMeses" com '
          'origem = "avulso", valorPrevistoCentavos, valorRealCentavos e '
          'situacao = "executado".',
      'Contas fixas que saem direto da conta (aluguel, boleto, condomínio, '
          'energia, água, escola) → "despesasFixas" com pagoNoCartaoId = null.',
      'Gastos pontuais da conta/Pix/débito → "despesasDosMeses" com '
          'origem = "avulso", pagoNoCartaoId = null, situacao = "executado".',
      'PAGAMENTO DE FATURA DE CARTÃO NO EXTRATO: NUNCA crie uma despesa fixa '
          'nem avulsa para ele. Apenas localize/crie a fatura correspondente '
          'em "faturasDosMeses" e marque situacao = "executado" com '
          'valorAtualCentavos = valor pago.',
    ],
  },
  'comoMontarEmConversaDoZero': [
    'Conduza em etapas curtas (uma pergunta ou grupo por mensagem, sem '
        'sobrecarregar a pessoa):',
    '1. Quanto tinha investido no início do mês atual (ou de um mês anterior) '
        '→ "investimentoInicial".',
    '2. Receitas fixas mensais (nome e valor) → "receitasFixas".',
    '3. Despesas fixas pagas fora do cartão (boleto, Pix, débito automático) '
        '→ "despesasFixas".',
    '4. Cartões de crédito (apelido, últimos 4 dígitos opcionais e meta mensal '
        'de gastos) → "cartoes". Avise que ela pode mandar faturas em PDF/foto '
        'se quiser.',
    '5. Itens anuais (IPVA, IPTU, 13º, férias, seguros) → "itensAnuais".',
    '6. Ajustes ou lançamentos pontuais do mês atual → "receitasDosMeses", '
        '"despesasDosMeses", "faturasDosMeses" e "rendimentosEPrejuizos".',
    'Antes de gerar o JSON final, mostre um resumo em R\$ com a "Sobra para '
        'investir" calculada e peça confirmação.',
  ],
  'comoDevolverUmArquivo': [
    'O arquivo que você devolver vira um relatório NOVO e completo no app, do '
        'zero. Ele não é mesclado com os relatórios existentes e não apaga '
        'nada do que já está salvo.',
    'Por isso, devolva TODAS as seções e TODOS os itens existentes com o '
        'mesmo id (além do que foi criado/editado). Nunca devolva só o diff.',
    'Para economizar tokens e evitar cortes: você PODE OMITIR '
        '"instrucoesParaIA", "descricao", "comoCadastrar", "campos" e '
        '"exemploDeItemNovo", devolvendo apenas o cabeçalho ("app", '
        '"versaoFormato", "versaoApp", "nomeRelatorio", "exportadoEm") e os '
        'dados ("valores" ou "itens") de cada seção.',
    'Preencha "nomeRelatorio" com um nome curto que a pessoa reconheça (ex.: '
        '"Dezembro 2026 - Atualizado"). O app usa esse nome ao colar o JSON.',
    'Devolva o JSON completo dentro de um único bloco de código ```json ... ``` '
        '(para a pessoa usar o botão "Colar JSON" no app) e, se a plataforma '
        'permitir, também para download como .json UTF-8 válido, sem '
        'comentários e sem "...".',
    'Mantenha "app": "carteira_educada" e "versaoFormato": 3.',
    'Dinheiro é sempre inteiro em centavos: R\$ 1.500,00 é 150000.',
    'Pergunte o que faltar antes de cadastrar. Não invente valores.',
    'Para mudar um item fixo, anual ou cartão a partir de hoje, mude o item; '
        'do mês atual em diante, lançamentos previstos sem alteração '
        'acompanham sozinhos. Para mudar só a partir de um mês futuro, copie '
        'os valores antigos para "versoesAnteriores" (com validoAte no mês '
        'anterior à mudança) e preencha validoDesde com o mês da mudança. Para '
        'encerrar um item sem perder histórico, preencha validoAte.',
    'Não crie lançamentos mensais para itens fixos, anuais ou cartões novos '
        'que ainda não tenham valor real/fatura informados: o app gera.',
    'O app valida tudo e mostra a tela de conferência (com resumo das '
        'alterações) antes de criar o relatório.',
  ],
};
